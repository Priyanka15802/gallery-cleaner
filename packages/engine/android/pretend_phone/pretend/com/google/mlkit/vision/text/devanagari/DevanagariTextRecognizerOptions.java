package com.google.mlkit.vision.text.devanagari;

import java.util.concurrent.Executor;

public class DevanagariTextRecognizerOptions {
    public static class Builder {
        public Builder setExecutor(Executor executor) { return this; }

        public DevanagariTextRecognizerOptions build() {
            return new DevanagariTextRecognizerOptions();
        }
    }
}
