#!/usr/bin/env python3
"""Turns two of PaddleOCR's models into the Core ML files the iPhone uses.

    pip install torch==2.7.0 coremltools==9.0 onnx2torch==1.5.15 onnx onnxruntime \
        paddlepaddle==3.3.1 paddle2onnx==2.1.0 pyyaml
    python3 make_hindi_model.py <finder folder> <reader folder>

Each folder holds inference.json, inference.pdiparams and inference.yml, from
https://huggingface.co/PaddlePaddle/PP-OCRv5_mobile_det and
https://huggingface.co/PaddlePaddle/devanagari_PP-OCRv5_mobile_rec (both Apache 2.0).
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
from onnx2torch import convert

FINDER_WEIGHTS = "afa1820cb16c1fd0dad589d0f8b389139061c1ef6d68019685fd07be997dda5b"
READER_WEIGHTS = "719be7d20bfe9530e2deae324c999e9911087496bce5e70846767c448d023a01"
SIDE = 640
# The width of a line that is 48 pixels high. It is fixed, because on Apple's
# processors a Core ML model with several sizes crashes (macOS 26, in BNNS).
WIDTH = 480
OUT = pathlib.Path(__file__).parent.parent / "ios/engine/Sources/engine"


class Finder(torch.nn.Module):
    """Takes the same colours as the reader, from -1 to 1."""

    def __init__(self, net):
        super().__init__()
        self.net = net
        self.register_buffer("mean", torch.tensor([0.485, 0.456, 0.406]).view(1, 3, 1, 1))
        self.register_buffer("spread", torch.tensor([0.229, 0.224, 0.225]).view(1, 3, 1, 1))

    def forward(self, picture):
        return self.net(((picture + 1) / 2 - self.mean) / self.spread)


class Reader(torch.nn.Module):
    """Answers with the likeliest letter at each step and how sure it is."""

    def __init__(self, net):
        super().__init__()
        self.net = net

    def forward(self, line):
        confidence, letters = self.net(line).max(2)
        return letters.int(), confidence


def as_onnx(folder, weights, height, width):
    """The original network, and a plain copy for one size."""
    if hashlib.sha256((folder / "inference.pdiparams").read_bytes()).hexdigest() != weights:
        sys.exit(f"{folder} does not hold the weights we checked.")
    whole, plain = folder / "whole.onnx", folder / "plain.onnx"
    subprocess.run([str(pathlib.Path(sys.executable).parent / "paddle2onnx"), "--model_dir", str(folder),
                    "--model_filename", "inference.json", "--params_filename", "inference.pdiparams",
                    "--save_file", str(whole), "--opset_version", "14"], check=True)
    options = ort.SessionOptions()
    options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_BASIC
    options.optimized_model_filepath = str(plain)
    sizes = [d for d in onnx.load(str(whole)).graph.input[0].type.tensor_type.shape.dim if d.dim_param]
    values = {2: (1, width), 3: (1, height, width)}[len(sizes)]
    for size, value in zip(sizes, values):
        options.add_free_dimension_override_by_name(size.dim_param, value)
    ort.InferenceSession(str(whole), options)
    return ort.InferenceSession(str(whole)), onnx.load(str(plain))


def pictures(height, width):
    return np.random.default_rng(1).random((1, 3, height, width), np.float32) * 2 - 1


def finder(folder):
    original, plain = as_onnx(folder, FINDER_WEIGHTS, SIDE, SIDE)
    net = Finder(convert(plain)).eval()
    picture = pictures(SIDE, SIDE)
    scaled = ((picture + 1) / 2 - net.mean.numpy()) / net.spread.numpy()
    expected = original.run(None, {original.get_inputs()[0].name: scaled.astype(np.float32)})[0]
    assert np.abs(net(torch.tensor(picture)).detach().numpy() - expected).max() < 1e-3
    return net


def reader(folder):
    original, plain = as_onnx(folder, READER_WEIGHTS, 48, WIDTH)
    net = Reader(convert(plain)).eval()
    line = pictures(48, WIDTH)
    expected = original.run(None, {"x": line})[0]
    letters, confidence = net(torch.tensor(line))
    assert (letters.numpy() == expected.argmax(2)).all()
    assert np.abs(confidence.detach().numpy() - expected.max(2)).max() < 1e-4
    return net


def save(name, about, net, example, inputs, outputs, **notes):
    model = ct.convert(
        torch.jit.trace(net, torch.zeros(example)), convert_to="mlprogram",
        minimum_deployment_target=ct.target.iOS16, compute_precision=ct.precision.FLOAT16,
        inputs=inputs, outputs=outputs)
    model.author = "PaddlePaddle Authors"
    model.license = "Apache License 2.0"
    model.short_description = f"{about}, from PaddleOCR. Converted to Core ML."
    model.user_defined_metadata.update(notes)
    model.save(str(OUT / f"{name}.mlpackage"))


def main():
    folders = [pathlib.Path(x) for x in sys.argv[1:3]]
    save("TextFinder", "PP-OCRv5 mobile text detection", finder(folders[0]), (1, 3, SIDE, SIDE),
         [ct.TensorType("picture", dtype=np.float32, shape=(1, 3, SIDE, SIDE))],
         [ct.TensorType("writing", dtype=np.float32)])

    settings = yaml.safe_load((folders[1] / "inference.yml").read_text(encoding="utf-8"))
    # Number 0 means no letter, so the first of these is number 1.
    letters = "".join(str(x) for x in settings["PostProcess"]["character_dict"]) + " "
    save("DevanagariLines", "PP-OCRv5 mobile text recognition, Devanagari", reader(folders[1]), (1, 3, 48, WIDTH),
         [ct.TensorType("line", dtype=np.float32, shape=(1, 3, 48, WIDTH))],
         [ct.TensorType("letters", dtype=np.int32), ct.TensorType("confidence", dtype=np.float32)],
         letters=letters)


if __name__ == "__main__":
    main()
