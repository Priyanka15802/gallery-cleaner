package android.os;

import java.util.ArrayList;
import java.util.List;

/** The main thread with a clock that the test moves. */
public class Handler {
    private record Task(Handler owner, Runnable work, long at) {}

    private static final List<Task> tasks = new ArrayList<>();
    public static long now = 0;

    public Handler(Looper looper) {}

    public final boolean post(Runnable work) { return postDelayed(work, 0); }

    public final boolean postDelayed(Runnable work, long delay) {
        return tasks.add(new Task(this, work, now + delay));
    }

    public final void removeCallbacksAndMessages(Object token) {
        tasks.removeIf(task -> task.owner == this);
    }

    /** Does everything that is due until then, in order. */
    public static void goTo(long time) {
        while (true) {
            Task first = null;
            for (Task task : tasks) {
                if (task.at <= time && (first == null || task.at < first.at)) first = task;
            }
            if (first == null) break;
            tasks.remove(first);
            now = Math.max(now, first.at);
            first.work.run();
        }
        now = time;
    }

    public static void startAnew() {
        tasks.clear();
        now = 0;
    }
}
