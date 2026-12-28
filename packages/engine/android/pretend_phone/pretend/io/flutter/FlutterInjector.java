package io.flutter;

import io.flutter.embedding.engine.loader.FlutterLoader;

public class FlutterInjector {
    private static final FlutterInjector ONE = new FlutterInjector();

    public static FlutterInjector instance() { return ONE; }

    public FlutterLoader flutterLoader() { return new FlutterLoader(); }
}
