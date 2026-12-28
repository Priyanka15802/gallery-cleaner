package com.google.android.gms.tasks;

import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;

public class Tasks {
    public static <T> T await(Task<T> task, long time, TimeUnit unit)
            throws ExecutionException, InterruptedException, TimeoutException {
        return task.answer.get(time, unit);
    }
}
