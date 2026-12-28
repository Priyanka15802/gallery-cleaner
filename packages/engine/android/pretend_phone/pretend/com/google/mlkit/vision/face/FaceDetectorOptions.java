package com.google.mlkit.vision.face;

import java.util.concurrent.Executor;

public class FaceDetectorOptions {
    public static final int PERFORMANCE_MODE_FAST = 1;
    public static final int PERFORMANCE_MODE_ACCURATE = 2;

    public static class Builder {
        public Builder setPerformanceMode(int mode) { return this; }

        public Builder setMinFaceSize(float size) { return this; }

        public Builder setExecutor(Executor executor) { return this; }

        public FaceDetectorOptions build() { return new FaceDetectorOptions(); }
    }
}
