package com.google.mlkit.vision.text;

import com.google.android.gms.tasks.Task;
import com.google.mlkit.vision.common.InputImage;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

/** Finds no words. The first one gets stuck when the test says so, and stays so. */
public class TextRecognizer {
    public static final List<TextRecognizer> all = new CopyOnWriteArrayList<>();
    public static volatile boolean firstIsStuck = false;

    public volatile boolean isClosed = false;

    public TextRecognizer() { all.add(this); }

    public Task<Text> process(InputImage image) {
        Task<Text> task = new Task<>();
        if (!(firstIsStuck && all.get(0) == this)) task.answer.complete(new Text());
        return task;
    }

    public void close() { isClosed = true; }
}
