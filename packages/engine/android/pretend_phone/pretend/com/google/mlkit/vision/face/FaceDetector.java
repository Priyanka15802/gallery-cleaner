package com.google.mlkit.vision.face;

import com.google.android.gms.tasks.Task;
import com.google.mlkit.vision.common.InputImage;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

/** Finds nobody. */
public class FaceDetector {
    /** Opened and not closed. */
    public static final AtomicInteger open = new AtomicInteger();

    public FaceDetector() { open.incrementAndGet(); }

    public Task<List<Face>> process(InputImage image) {
        Task<List<Face>> task = new Task<>();
        task.answer.complete(List.of());
        return task;
    }

    public void close() { open.decrementAndGet(); }
}
