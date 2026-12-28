package io.flutter.embedding.engine;

import android.content.Context;
import android.os.Handler;
import io.flutter.embedding.engine.dart.DartExecutor;
import java.util.ArrayList;
import java.util.List;

/** Notes when each one came and went, by the test's clock. */
public class FlutterEngine {
    public static final List<FlutterEngine> all = new ArrayList<>();

    public final long startedAt = Handler.now;
    public Long destroyedAt;
    private final DartExecutor dart = new DartExecutor();

    public FlutterEngine(Context context) { all.add(this); }

    public DartExecutor getDartExecutor() { return dart; }

    public void destroy() { destroyedAt = Handler.now; }
}
