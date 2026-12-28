package com.google.mlkit.vision.text;

import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions;

public class TextRecognition {
    public static TextRecognizer getClient(DevanagariTextRecognizerOptions options) {
        return new TextRecognizer();
    }
}
