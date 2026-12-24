#!/usr/bin/env python3
"""Turns PaddleOCR's Devanagari line reader into the Core ML file the iPhone uses.

    pip install torch==2.7.0 coremltools==9.0 onnx2torch==1.5.15 onnx onnxruntime \
        paddlepaddle==3.3.1 paddle2onnx==2.1.0 pyyaml
    python3 make_hindi_model.py <folder>

<folder> holds inference.json, inference.pdiparams and inference.yml from
https://huggingface.co/PaddlePaddle/devanagari_PP-OCRv5_mobile_rec (Apache 2.0).
"""
import hashlib
import pathlib
import subprocess
import sys

import coremltools as ct
import numpy as np
import onnx
import onnxruntime as ort
import torch
import yaml
from onnx import numpy_helper
from onnx2torch import convert

WEIGHTS = "719be7d20bfe9530e2deae324c999e9911087496bce5e70846767c448d023a01"
# How wide a line may be when it is 48 pixels high.
WIDTHS = (320, 640, 1280)
OUT = pathlib.Path(__file__).parent.parent / "ios/engine/Sources/engine/DevanagariLines.mlpackage"


class Reader(torch.nn.Module):
    """Answers with the likeliest letter at each step and how sure it is."""

    def __init__(self, net):
        super().__init__()
        self.net = net

    def forward(self, line):
        confidence, letters = self.net(line).max(2)
        return letters.int(), confidence


def as_torch(folder):
    """The same network. It reads one line at a time, of any width."""
    whole, plain = folder / "whole.onnx", folder / "plain.onnx"
    subprocess.run([str(pathlib.Path(sys.executable).parent / "paddle2onnx"), "--model_dir", str(folder),
                    "--model_filename", "inference.json", "--params_filename", "inference.pdiparams",
                    "--save_file", str(whole), "--opset_version", "14"], check=True)
    options = ort.SessionOptions()
    options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_BASIC
    options.optimized_model_filepath = str(plain)
    options.add_free_dimension_override_by_name("DynamicDimension.0", 1)
    options.add_free_dimension_override_by_name("DynamicDimension.1", WIDTHS[0])
    ort.InferenceSession(str(whole), options)

    model = onnx.load(str(plain))
    values = {i.name: i for i in model.graph.initializer}
    steps = WIDTHS[0] // 8
    for number, node in enumerate(model.graph.node):
        if node.op_type != "Reshape":
            continue
        shape = numpy_helper.to_array(values[node.input[1]]).copy()
        if steps in shape and -1 not in shape:
            shape[shape == steps] = -1
            model.graph.initializer.append(numpy_helper.from_array(shape, f"shape{number}"))
            node.input[1] = f"shape{number}"
    net = Reader(convert(model)).eval()

    original = ort.InferenceSession(str(whole))
    for width in WIDTHS:
        line = np.random.default_rng(1).random((1, 3, 48, width), np.float32) * 2 - 1
        expected = original.run(None, {"x": line})[0]
        letters, confidence = net(torch.tensor(line))
        assert (letters.numpy() == expected.argmax(2)).all()
        assert np.abs(confidence.detach().numpy() - expected.max(2)).max() < 1e-4
    return net


def main():
    folder = pathlib.Path(sys.argv[1])
    if hashlib.sha256((folder / "inference.pdiparams").read_bytes()).hexdigest() != WEIGHTS:
        sys.exit("These are not the weights we checked.")
    settings = yaml.safe_load((folder / "inference.yml").read_text(encoding="utf-8"))
    letters = "".join(str(x) for x in settings["PostProcess"]["character_dict"]) + " "

    traced = torch.jit.trace(as_torch(folder), torch.zeros(1, 3, 48, WIDTHS[0]))
    model = ct.convert(
        traced,
        convert_to="mlprogram",
        minimum_deployment_target=ct.target.iOS16,
        compute_precision=ct.precision.FLOAT16,
        inputs=[ct.TensorType("line", dtype=np.float32, shape=ct.EnumeratedShapes(
            [[1, 3, 48, width] for width in WIDTHS], default=[1, 3, 48, WIDTHS[0]]))],
        outputs=[ct.TensorType("letters", dtype=np.int32), ct.TensorType("confidence", dtype=np.float32)],
    )
    model.author = "PaddlePaddle Authors"
    model.license = "Apache License 2.0"
    model.short_description = "PP-OCRv5 mobile, Devanagari line reader, from PaddleOCR. Converted to Core ML."
    # Number 0 means no letter, so the first of these is number 1.
    model.user_defined_metadata["letters"] = letters
    model.save(str(OUT))


if __name__ == "__main__":
    main()
