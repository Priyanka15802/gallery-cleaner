# engine

The real `EngineApi` from `packages/contracts`. Decisions live in Dart, with tests. Kotlin and Swift only fetch pixels, text and labels, and talk to the system.

| Where | What |
| --- | --- |
| `lib/engine.dart` | The public face. Exports `RealEngine` only. |
| `lib/src/<part>/` | One folder per part, such as `repeats`. Pure Dart, tested in `test/<part>/` with `flutter_test`. |
| `lib/src/gallery/` | Photo permission, listing in pages, and where an image came from. |
| `assets/rules/` | Words, festivals and festival dates, as data. `tool/make_festival_dates.py` writes the dates and checks each one against a second source. |
| `pigeon/messages.dart` | What Dart may ask of the phone. |
| `android/`, `ios/` | The phone's side of the bridge. |

After changing `pigeon/messages.dart`, run `dart run pigeon --input pigeon/messages.dart` in this folder and commit the generated files. Never edit a `*.g.*` file by hand.

## Decision rules

`DecisionRules(book).decide(ImageFacts(...))` gives a `Finding`, or null for an image that is left alone. Load the book once with `loadRuleBook()`.

- Leave `text` null until the image was read. Nothing is ticked before that, because a copy of a bill looks like any other copy.
- `designed` runs from 0 (photo) to 1 (drawn card). Null is allowed, and then fewer images are ticked.
- Pass guards found elsewhere in `guards`. The rules add those they see in the text and the source.
- For `RepeatFacts.sameBytes`, say true for exact copies only. A near copy is ticked only if `bestText` says the same.

To teach the rules a new word, add a line to `assets/rules/words.csv` and a case to `test/rules/cases.csv`.
