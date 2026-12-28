package com.google.android.gms.tasks;

import java.util.concurrent.CompletableFuture;

/** Never over when [answer] never comes. */
public class Task<T> {
    public final CompletableFuture<T> answer = new CompletableFuture<>();

    public boolean isComplete() { return answer.isDone(); }
}
