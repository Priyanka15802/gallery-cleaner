# Decisions: Track A

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: The test gallery is drawn by one pinned Pillow version (13.0.0, MIT-CMU licence, released 2026-10-16), because another version changes the bytes. It is a tool only and never enters the app. Undo: change `testdata/requirements.txt` and commit the new `labels.csv`.
- 25 Dec: `labels.csv` is in the repository and the 190 MB of images are not, so tests can read the answers without drawing. Undo: change `testdata/.gitignore`.
- 25 Dec: Eight open fonts (SIL Open Font License, from Ubuntu's font packages, 3 MB) are in `testdata/fonts`, so that Hindi looks the same on every computer. Undo: delete the folder and name other fonts in `testdata/art.py`.
- 25 Dec: A card with both a greeting and words of faith is labelled devotional, so it is never ticked. Undo: change the `devotional` rows in `testdata/words.py`.
- 25 Dec: Calls that are not built yet throw an error naming their task instead of returning empty lists, so nobody mistakes them for an empty gallery. To undo, change `_notBuilt` in `real_engine.dart`.
- 25 Dec: `pigeon` 31.1.0 (BSD-3-Clause, released 18 Dec 2026), only while developing: it writes the Dart, Kotlin and Swift sides of the bridge from one file, so they cannot disagree.
- 25 Dec: `material_ui` 1.14.0 (BSD-3-Clause, released 14 Dec 2026), only in `engine_lab`: Flutter 3.50's own app template takes its Material widgets from there.
- 25 Dec: `RealEngine` has one call outside the contract, `describePhone()`, because timings in the lab app and `docs/BENCH.md` mean little without the phone's model. To undo, delete it and its button.
- 25 Dec: `kotlinx-coroutines-android` 1.11.0 (Apache-2.0, released 7 May 2026): the code Pigeon 31 writes for slow calls needs it.
- 25 Dec: An app's own folder decides the source first, then a WhatsApp file name, then screenshots, camera and downloads. So `IMG-20261223-WA0001.jpg` counts as WhatsApp even inside `DCIM/Camera`, because cameras never use that name. To undo, reorder `mediaSourceOf`.
- 25 Dec: Two empty marker files outside the phone's backup remember that the photo question was asked and refused, because Android does not say so itself. `wipeAppData()` (A8) should leave them, or a blocked app looks like one that was only refused.
- 25 Dec: We ask for images only. Videos need `READ_MEDIA_VIDEO`, which arrives with A14.
- 25 Dec: `RealEngine.countBySource()` is outside the contract, for the lab app only. To undo, delete it and its button.
