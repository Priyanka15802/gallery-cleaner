package org.tensorflow.lite;

import java.nio.ByteBuffer;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;

/** Answers after a tenth of a second that nobody is there. */
public class Interpreter implements AutoCloseable {
    public static class Options {
        public Options setNumThreads(int threads) { return this; }

        public Options setUseXNNPACK(boolean use) { return this; }
    }

    public static final long ONE_LOOK = 100;

    /** Opened and not closed. */
    public static final AtomicInteger open = new AtomicInteger();

    public Interpreter(ByteBuffer model, Options options) { open.incrementAndGet(); }

    public int getOutputTensorCount() { return 1; }

    public Tensor getOutputTensor(int index) {
        return new Tensor() {
            public int numBytes() { return 90 * 4; }

            public int[] shape() { return new int[] {1, 1, 90}; }
        };
    }

    public void runForMultipleInputsOutputs(Object[] in, Map<Integer, Object> out) {
        // It is busy, so it hears nothing of an interrupt.
        long end = System.nanoTime() + ONE_LOOK * 1_000_000;
        while (System.nanoTime() < end) Thread.onSpinWait();
    }

    public void close() { open.decrementAndGet(); }
}
