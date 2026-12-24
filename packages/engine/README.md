# engine

The real `EngineApi` from `packages/contracts`. Decisions live in Dart, with tests. Kotlin and Swift only fetch pixels, text and labels, and talk to the system.

| Where | What |
| --- | --- |
| `lib/engine.dart` | The public face. Exports `RealEngine` only. |
| `lib/src/<part>/` | One folder per part, such as `repeats`. Pure Dart, tested in `test/<part>/` with `flutter_test`. |
| `lib/src/gallery/` | Photo permission, listing in pages, and where an image came from. |
| `lib/src/scan/` | The scan: its stages, and the database that remembers them. |
| `lib/src/reminders/` | The notice after a festival. |
| `assets/rules/` | Words, festivals and festival dates, as data. `tool/make_festival_dates.py` writes the dates and checks each one against a second source. |
| `pigeon/messages.dart` | What Dart may ask of the phone. |
| `android/`, `ios/` | The phone's side of the bridge. |

`pigeon/safety_messages.dart` is the part of the bridge for guards.

After changing a file in `pigeon/`, run `dart run pigeon --input pigeon/<file>` in this folder and commit the generated files. Never edit a `*.g.*` file by hand.

## Decision rules

`DecisionRules(book).decide(ImageFacts(...))` gives a `Finding`, or null for an image that is left alone. Load the book once with `loadRuleBook()`.

- Leave `text` null until the image was read. Nothing is ticked before that, because a copy of a bill looks like any other copy.
- Leave `safety` null until `SafetyReader` has looked at the image. Nothing is ticked before that.
- Leave `designed` null, unless something measures it better than `ImageLook`. A smooth image with words then counts as a drawn card.
- For `RepeatFacts.sameBytes`, say true for exact copies only. A near copy is ticked only if `bestText` says the same.

To teach the rules a new word, add a line to `assets/rules/words.csv` and a case to `test/rules/cases.csv`.

## Guards

`SafetyReader().read(uri)` asks the phone for favourites, faces, camera details and a small preview. Turn a good answer into facts for the rules with `SafetyFacts.fromPhone(row, keptByPerson: ...)`. Null means the image is gone or could not be looked at. The same preview can go into `ImageFingerprint.fromRgba`, so that an image is opened once. On iPhone nobody answers yet (A10).

`DecisionRules` decides what these facts mean. A face is a guard unless everything says it is on a card: the words are a greeting, a festival, a quote or faith, there are at most two faces, each is small, the image is smooth, and no camera details are in the file.

`test/guards/gallery_test.dart` needs the drawn test gallery (`python3 testdata/make_gallery.py`) and is skipped without it. GitHub always draws it.

## The scan

`StagedScan` runs three stages. It lists the gallery, finds equal files, then opens every image that no earlier run has finished, WhatsApp first and the newest first. Copies that were resized or compressed again are found at the end, because that needs a look at every image.

- `ScanStore` saves eight images at a time together with their findings, so the app can be closed at any moment. The database is `scan.db`, in a folder that the phone leaves out of its backups.
- Raise `ScanStore.version` when the tables, the rules or a reader change enough that every image should be looked at again. What the person kept stays.
- Findings come from what is saved. A new favourite or a Keep changes them without opening the image again.
- The words of bills, documents, tickets and medical papers are used once and not stored.
- An image that cannot be opened is tried in three scans and then left alone until a fresh one.
- A photo from the camera folder is never opened. It is always kept safe.

`test/scan/gallery_test.dart` runs all of it on the drawn test gallery.

## Festival reminders

`RealReminders` is the contract's `ReminderApi`. It shows a quiet notice after a festival. `NoticeCalendar` picks the days: one to three days after a festival, once each, a week apart, two in a calendar month, and never while the next festival is on or starts tomorrow.

- **Android** starts `festivalCheck()` once a day while charging, in `FestivalCheckService`, without the app's screens. It counts images that came in on chat apps since the last clean, and stays silent when fewer than 20 are new. It does not open the images, so the number includes ordinary photos from chats: call them "images", not "forwards".
- **iPhone** gives no dependable time for that. `RealReminders` plans a year of notices from the calendar instead, without a count, and plans again when the app opens.
- The check shares only small files with the app (`ReminderNotes`), never `scan.db`, because the app may be scanning at the same moment.

`tool/reminders_on_emulator.sh` tries the whole path on an emulator.
