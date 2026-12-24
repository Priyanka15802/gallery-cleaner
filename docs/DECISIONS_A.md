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
- 25 Dec: A greeting that names a god or a holy person goes to Devotional and is never ticked, even "Good Morning, Radhe Radhe". A general "God", "Allah" or "भगवान" inside a wish does not change the shelf, the same for every faith. To undo, change `_topic` in `decision_rules.dart`.
- 25 Dec: A quote without a heading such as "Suvichar" is put on the Quotes shelf but not ticked, because in a fresh set of cases a shop's slogan and a parent's letter looked the same. To undo, make it `clear` in `_topic`.
- 25 Dec: A birthday card with any word we do not know is not ticked. The word is probably a name, and the card may be for someone in the family. To undo, change `namesSomeoneAtBirthday`.
- 25 Dec: One copy of a repeated greeting stays unticked, because the contract says the best copy is never ticked. To undo, change `isBestCopy` in `_finding`.
- 25 Dec: Festival dates come from the `holidays` Python package (MIT), checked against our own sun and moon calculation. Where they differ by a day, the package's date is used. Neither tool is in the app. To undo, edit `festival_dates.csv`.
- 25 Dec: Near-copies must agree on a 24 by 24 grid of colours as well as the 64-bit hash, because cards with the same background and other words have nearly the same hash. On 120 drawn cards this rejected every card with another main message and missed about 1 in 5 copies that were compressed twice and shrunk. The limits are in `image_fingerprint.dart`. Measure them again on real forwards.
- 25 Dec: Images that are mostly one plain colour get no near-copy check, only the exact one, because different bills, reports and ID cards look the same when small. Before this rule 16 papers in the test gallery were wrongly called near-copies, after it none. It costs some greetings on plain backgrounds: all 70 exact copies are found, and 55 of the 70 resized or re-compressed ones. The limits were chosen on that same gallery, so real forwards may differ. To undo, remove `_maxPlainShare`.
- 25 Dec: A changed small line, such as a date, is invisible in a preview, so `RepeatGroup` keeps exact copies and near-copies apart. Being a near-copy should not be enough on its own to tick an item. To undo, join the two lists.
- 25 Dec: iPhone builds run on GitHub's Intel Macs (`macos-26-intel`, free for public repositories, Xcode 26). GitHub gave up on our jobs for Apple Silicon Macs after 15 minutes because none were free. To undo, change `runs-on` back to `macos-latest` in `iphone.yml` and `nightly.yml`.
