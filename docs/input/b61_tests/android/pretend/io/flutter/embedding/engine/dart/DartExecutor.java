package io.flutter.embedding.engine.dart;

import io.flutter.plugin.common.BinaryMessenger;
import java.nio.ByteBuffer;

/** Dart that never answers. */
public class DartExecutor {
    public static class DartEntrypoint {
        public DartEntrypoint(String bundle, String library, String function) {}
    }

    public void executeDartEntrypoint(DartEntrypoint entrypoint) {}

    public BinaryMessenger getBinaryMessenger() {
        return new BinaryMessenger() {
            public void send(String channel, ByteBuffer message) {}

            public void send(String channel, ByteBuffer message, BinaryReply reply) {}

            public void setMessageHandler(String channel, BinaryMessageHandler handler) {}
        };
    }
}
