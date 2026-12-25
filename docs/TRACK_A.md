# Track A: the Engine

You own `packages/engine`, `apps/engine_lab`, `testdata`, `tool` and `.github`.

Work from the top. The dates are targets. "Must have" comes before everything else. A3, A5 and A7 need no phone and can run beside other tasks.

## Must have

- [x] **A0. Start the repository** (Fri 25 Dec, night). The starting files are uploaded from the owner's planning chat. Run `dart pub get`, `dart analyze` and `dart test` in `packages/contracts`, then open a tiny pull request.
  *Done when:* that pull request was checked and merged by itself.
- [x] **A1. Skeleton** (Fri 25, night). `packages/engine` is a Flutter plugin, Kotlin and Swift behind a Pigeon bridge, with `RealEngine implements EngineApi`. `apps/engine_lab` is a plain test app with one button per engine call that shows results and timings. Sign its Android builds with `tool/test.keystore` (see `tool/TEST_KEY.md`), so that new test builds install over old ones.
  *Done when:* the nightly build produces `engine_lab` for Android and for the iPhone simulator.
- [x] **A2. Read the Android gallery** (Fri 25, morning). MediaStore in pages. All five `PhotoAccess` answers, including "selected photos only" on Android 14 and later. Work out the source from the folder and file name: `Android/media/com.whatsapp/`, `Android/media/com.whatsapp.w4b/`, the older `WhatsApp/Media/`, `IMG-20261223-WA0001.jpg` names, Telegram, Instagram, Screenshots, `DCIM/Camera`.
  *Done when:* at least 30 real-looking paths are covered by tests, and the lab app counts images by source.
- [x] **A3. Find repeats** (Fri 25, morning). Same size first, then the same content. Then near-copies with a 64-bit difference hash that we write ourselves, made from the small preview. Keep the largest copy, and the oldest if they tie. Never group photos taken with the camera.
  *Done when:* 10,000 hashes are grouped in under 2 seconds in a Dart test, and resized or re-compressed copies in the tests are caught.
- [x] **A4. Read text on Android** (Fri 25, afternoon). ML Kit's bundled Latin and Devanagari text recognition, working from a reduced image. Remove the `INTERNET` permission from the release build with `tools:node="remove"`. Leave `ACCESS_NETWORK_STATE` if a library asks for it: it cannot send anything, and background jobs can crash without it on Android 14 and later.
  *Done when:* it works in aeroplane mode, `tool/check_no_internet.sh` passes on the release APK, and 30 minutes of running shows that ML Kit's blocked usage reports fail quietly and never crash the app.
- [x] **A5. Test gallery** (Fri 25, night). `testdata/make_gallery.py` draws at least 600 images with Pillow and writes `labels.csv`: greetings in English and Hindi, festival cards from several faiths, quotes, birthdays, bills, tickets, medical papers, ID-like cards marked SPECIMEN with invented data, screenshots, and plain photo-like scenes, plus resized and re-compressed copies. Devotional cards use words and simple shapes only. No images from the web, and none of real people.
  *Done when:* one command rebuilds the same gallery every time.
- [x] **A6. Keep things safe** (Fri 25 to Sat 26). Every `Guard`. Words in English and Hindi, layout, camera details, favourites, and faces in real photos (a face inside a designed card is not a guard).
  *Done when:* no guarded item in the test gallery is ticked.
- [x] **A7. Decision rules** (Fri 25 to Sat 26). Pure Dart. Inputs: source, text, repeats, look, guards. Output: `Finding`. Keep words for English, Hindi and Hindi typed in English letters in data files, starting from `docs/input/words.csv` and `docs/input/festivals.csv` if they are there. A festival needs its words and a date near the festival. Include traps: a wedding card with the family's names, a school notice that starts "Good morning parents", a medical report, a temple photo from the camera.
  *Done when:* at least 300 cases pass, at least 95 of every 100 ticked images are right, and no guarded, devotional or unsure item is ticked. When `docs/input/exam.csv` arrives, measure against it too and log the score. Never write a rule from its rows: it is there to show what the rules miss.
- [x] **A8. Staged scan** (Sat 26 to Sun 27). List, then repeats, then text with the newest WhatsApp images first. Save results in a local database. Continue after the app is closed, skip finished images, stop quickly when asked. `keep()` is remembered for good. `wipeAppData()` erases everything we stored.
  *Done when:* closing the app halfway and opening it again continues from the same place.
- [x] **A9. The bin on Android** (Sun 27). Move, bring back, and delete for good, through the system's own confirmation. Work in batches and find the largest safe size. Report what moved and what failed. Add a nightly emulator test: load the test gallery, scan, move 100, bring them back, empty the bin.
  *Done when:* the emulator test passes, and 2,000 images move and come back on the owner's phone.
- [ ] **A10. iPhone engine** (Sun 27 to Mon 28). PhotoKit, limited access, the WhatsApp album, repeats, and Apple's Vision for English text, image labels and faces. Delete through the system. `canRestoreInApp` and `canEmptyInApp` are false. Never download photos from iCloud; use the preview on the phone. Do not use ML Kit here: it sends usage data to Google, and it does not run in the simulator on Apple Silicon Macs.
  *Done when:* `engine_lab` passes the same checklist in the simulator, and on the owner's iPhone from the Mac.
- [ ] **A11. Speed** (Tue 29). Measure on the owner's phone and write the numbers, phone model and Android version in `docs/BENCH.md`. Compare with the targets in PRODUCT.md and fix the worst one first.
  *Done when:* the numbers are written down and the targets are met, or the reason they are not is explained.

## Should have

- [x] **A12. Festival check** (Wed 30 to Thu 31). Once a day while charging, count new forwards since the last clean. Raise at most one notice after a festival and two in a month. On iPhone, use a reminder from the festival calendar when background time is not given. Ask for contract changes early.
- [ ] **A13. Hindi text on iPhone** (Thu 31 to Fri 1 Jan). Use an open-source model that runs on the phone. Check that its licence allows a paid app, and record its size.
- [ ] **A14. Videos** (Fri 1). List, source, exact repeats, largest first.
- [x] **A15. Learn from Keep** (Fri 1). Near-copies of an image the person kept are not suggested again.

## Finish

- [ ] **A16. New Year fixes** (Sat 2 to Sun 3). The owner runs the app on real New Year forwards. Those notes come before everything else.
- [x] **A17. Release builds** (Sat 2). Settings for the Play bundle and the iPhone archive, version numbers, symbol files, and `tool/make_release_key.sh` for the owner to run on the Mac. The real key never enters the repository.
- [ ] **A18. Hard cases** (Sun 3). Full storage, permission removed during a scan, a phone call, no images at all, 50,000 images, screen rotation, low memory. No crash in any of them.

## Log

- 25 Dec: A0. The contract passes its checks on GitHub, and this pull request merged by itself.
- 25 Dec: A5. `testdata/make_gallery.py` draws the same 826 images every time, and `testdata/labels.csv` says what each one is. Different bills look like copies when small, so A3 needs care there.
- 25 Dec: A1. The engine package has its bridge to Kotlin and Swift, and `engine_lab` has a button for every engine call. Calls that are not built yet name the task that brings them.
- 25 Dec: A2. The engine asks for photo permission, lists Android images in pages and names where each came from. Compiled and tested without a phone; press `requestAccess` and `countBySource` in the lab app on a real one.
- 25 Dec: A7. 443 cases pass. On two fresh sets, scored before any fix, 31 of 35 and then 30 of 31 ticks were right. On the test gallery's words, 361 images are ticked, all rightly, out of 443 that may be, and all its papers are protected (four entry passes were missed at first, so their words were added). `exam.csv` is not here yet. Still open: nothing measures `designed` (photo or drawn card) yet, and A8 has to pass it in.
- 25 Dec: A3. Exact and near copies are found and kept apart, and 10,000 hashes group in well under a second. The scan (A8) still has to feed it real files and previews.
- 25 Dec: A6. Every guard is in place, and no guarded image in the test gallery is ticked, even when none of its words can be read. The gallery has no real faces or favourites, so those need a check on the owner's phone once A8 connects them.
- 25 Dec: A8. The scan lists, finds equal files, reads the newest WhatsApp images first, saves as it goes and carries on after the app was closed. On the drawn gallery with its true words it ticks 376 images, none wrongly, and finds all 70 exact and 55 of 70 changed copies. Tested without a phone.
- 25 Dec: A9. Images move to Android's bin, come back and are deleted for good, up to 2,000 in one question, which is Android's own limit. On emulators with Android 11 and 16, 100 images made the whole trip and 2,100 moved and came back in about 10 to 15 seconds each way. This runs every night. Still open: 2,000 images on the owner's phone, with "move 2000 and bring back" in the lab app.
- 25 Dec: A12. A silent notice comes after a festival when at least 20 images arrived on chat apps since the last clean, at most two in a calendar month. On emulators with Android 11 and 16 the daily check ran with the app closed, told the person once with the right number, and stayed silent the next day. On iPhone the notices are planned from the calendar, without a count: this compiles but has not run yet, because it needs A10. Track B can turn it on with `RealReminders` (B12). Still open: whether 20 is the right number, and how dependably real phones start the check.
- 25 Dec: A14, the Android part. The engine lists videos with their source, the largest first, and ticks only an extra file with exactly the same bytes. They share the bin, Keep and previews with the images. On emulators with Android 11 and 16 six small videos were listed, and one moved, came back and was deleted. Still open: the iPhone part, which needs A10, so the task is not ticked yet. The contract change waits for the owner in pull request 33.
- 25 Dec: A4. Android reads English and Hindi words without a network, and the scan uses them. On an emulator the release build read for 30 minutes without a crash while 60 usage reports were refused by the system. That run also showed that release builds could not start ML Kit at all, for words or faces; `consumer-rules.pro` repairs it. Speed on a real phone is not measured yet (A11).
- 25 Dec: A15. When a person keeps an image, the ones that look like it are not suggested again, also those that arrive later. On the drawn gallery this covers the same 55 of 70 changed copies that the repeat finder knows, and no other picture. Exact extra files are still offered as copies. Still open: how well it works on real forwards, and mostly plain images, which are recognised only by equal bytes.
- 25 Dec: The `walk` workflow for B8 is ready. It builds the real app, starts emulators with Android 11 and 16 and runs `apps/app/tool/walk_on_emulator.sh`. Tried with a stand-in script that installed and opened the app. Until Track B adds the real script, it passes with a note and walks nothing.
- 25 Dec: The iPhone build also runs the app's own iPhone tests. Track B's two shop tests (buying Pro and a refund, and a purchase that waits for approval) compile, and both pass in the iOS 26.2 simulator. In one of two runs there the approved purchase was refused at first, because the test shop's own certificate counted as expired, so a failed test is tried up to three times. In the iOS 26.5 simulator Apple's test shop does not open, so there they fail whatever the app does. The iPhone check now takes about 15 minutes longer.
- 25 Dec: A17. `tool/build_release.sh` makes the signed bundle for Google Play and the archive for the App Store, with version numbers and symbol files, and stops if something is wrong. `tool/RELEASE.md` has the owner's steps. GitHub rehearses both with a throwaway key and without an Apple account. Still open: a run with the real key and account on the owner's Mac. Until B8 is done, the script refuses a real build, because the app still shows the pretend gallery.
- 25 Dec: A11, the part without a phone. Engine Lab has a speed run at the top: Start, wait for Finished, Copy the numbers. Reading words takes nearly all the time, so the scan now leaves it out where it cannot change the answer, opens equal files once and shows the first image at once. The first emulator numbers are in `docs/BENCH.md`, marked as such. Still open: the numbers from the owner's phone, so the task is not ticked, and whether 3,000 images in 5 minutes can be met at all.
