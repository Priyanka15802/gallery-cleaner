# engine

The real `EngineApi` from `packages/contracts`. Decisions live in Dart, with tests. Kotlin and Swift only fetch pixels, text and labels, and talk to the system.

| Where | What |
| --- | --- |
| `lib/engine.dart` | The public face. Exports `RealEngine` only. |
| `lib/src/<part>/` | One folder per part, such as `repeats`. Pure Dart, tested in `test/<part>/` with `flutter_test`. |
| `lib/src/gallery/` | Photo permission, listing in pages, and where an image came from. |
| `pigeon/messages.dart` | What Dart may ask of the phone. |
| `android/`, `ios/` | The phone's side of the bridge. |

After changing `pigeon/messages.dart`, run `dart run pigeon --input pigeon/messages.dart` in this folder and commit the generated files. Never edit a `*.g.*` file by hand.
