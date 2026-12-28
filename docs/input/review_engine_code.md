# The engine's decisions, and the code behind the screens, read with fresh eyes (C36)

28 December 2026, Track C, on `main` at 49a03ff. Every line of hand-written Dart in `apps/app/lib` and `packages/engine/lib` was read, the bin first. Each test below was copied into place, run, seen to fail, and taken out again. Nothing was tried on a phone.

This read covers `packages/engine/lib` as C36 asks (findings 2 and 3, for Track A), and also `apps/app/lib`, which it began with before the plan of 28 December gave the app's code to Track A (A51). Finding 1 is in the app and stands in `for_track_b.md`.

## What was read

| Part | Files | Lines |
| --- | --- | --- |
| `packages/engine/lib`, without `*.g.dart` | 44 | 9,587 |
| `apps/app/lib`, without `l10n/` and `brand.g.dart` | 53 | 10,302 |
| **Read line by line** | **97** | **19,889** |

The largest files: `scan/scan_store.dart` (2,050), `rules/decision_rules.dart` (1,009), `screens/review_screen.dart` (852), `real_engine.dart` (783), `state/scan_controller.dart` (714), `scan/staged_scan.dart` (677), `screens/shelves_screen.dart` (614), `rules/rule_book.dart` (518), `screens/swipe_screen.dart` (490), `screens/settings_screen.dart` (482), `widgets/bin_panel.dart` (433), `widgets/year_cards.dart` and `reminders/real_reminders.dart` (375 each), `bin/bin.dart` (326) and `state/review_controller.dart` (308).

The order was the bin flow: `review_controller.dart`, the Confirm sheet in `review_screen.dart`, `swipe_session.dart` and `swipe_screen.dart`, `bin_log.dart`, `bin_panel.dart`, `done_screen.dart`, `bin_screen.dart`, then the engine's `bin.dart`, `phone_bin.dart`, `iphone_bin.dart`, the bin part of `scan_store.dart` (`noteAsked`, `markMoved`, `leaveBin`, `forget`, `binNotes`, `_dropBrokenGroups`) and `RealEngine.moveToBin`, `restoreFromBin`, `emptyBin`, `binState`; then the space card (`places.dart`, `space_screen.dart`, `spaceBySource`); then everything else. Generated code (`*.g.dart`, 3,875 lines in the engine, and `l10n/`, 11,327) was not read line by line, only how it is called: the pigeon classes, `AppText` with its placeholders (for example, each of the seven languages has exactly one `{number}` in the four sentences that `yearSentence` splits). Also read where needed: `packages/contracts` (`FakeEngine`, `Finding.tickedInAdvance`), `ui_kit`'s `showKitSheet`, Flutter's `ModalRoute` (what a second tap during a closing sheet does), and the open lines in `for_track_a.md` and `for_track_b.md`, C35's `review_phone_code.md` and both DECISIONS files, so that nothing below repeats them.

## Findings, worst first

### 1. A tick that the search takes back after a shelf was opened still goes to the bin (app, likely)

**What a person would see.** Amit opens Good morning while the search is still running, as the app invites him to. Among the ticked cards is a smaller copy of a photo of his parents with "Good morning" written across it. While he looks, the search ends, and the engine learns from the HD copy of the same photo that it shows two people: it takes the tick away and puts the image on Take a look. His screen does not change. He presses Move and confirms, and the photo of his parents is in the bin. It can be brought back for 30 days, but only if he notices.

**Steps, with the real engine.** A gallery with the smaller copy first and the HD copy, on which the careful look sees the people, a little later (the case of test 3 in `docs/input/c26_tests/`). Read `findings(Shelf.goodMorning)` while the search runs: the smaller copy is there, ticked. After the search it is on Take a look, not ticked. `moveToBin` with its id still moves it. Tried on `FakePhone` in `packages/engine/test`, not kept as a test, because the engine is right to move what the person asks for.

**The test**, `docs/input/c36_tests/apps_app_test_c36_ticks_checked_before_move_test.dart` (for `apps/app/test/c36_ticks_checked_before_move_test.dart`), acts this out with the pretend engine: the shelf is opened, then the engine stops ticking one image and the search runs again and ends, then Move and Move. **It fails on `main`:** the image that the person never tapped is among the ids given to `moveToBin`.

**Cause.** `apps/app/lib/src/state/review_controller.dart:106-145`: `load` reads the shelf once, when it opens, and ticks in advance what the engine ticked then. Nothing on the Review screen listens to the search (`review_screen.dart` uses `scope.scan` only for `firstCleanDone`), and `_moveTicked` sends `_review.tickedIds` as they are (`review_screen.dart:111` and `:142`). The engine's `Bin.moveIn` (`packages/engine/lib/src/bin/bin.dart:53-71`) checks only that each file is the same one and not in the bin yet. The engine takes ticks back after the reading for good reasons: copies that were resized are grouped only at the end (`staged_scan.dart:193-198`, `_findCopies`, then `_lookAgain`), and a copy of a picture with people loses its tick then (`scan_store.dart:707-808`, `saveCopies` and `_tellNewCopies`). The same gap lets through a card that the person hearts in their phone's Gallery while the shelf stays open (a phone keeps the app open for days, `scan_controller.dart:197`): the engine learns of the heart only at the next listing.

**How sure.** Likely that it happens: the search runs for minutes on a large gallery, the app offers shelves before it ends, and the near-copy groups come at its very end. That it costs a real photo needs a photo of people with a greeting on it in two sizes, as on the owner's phone (A29).

**Smallest fix.** In `ReviewController`, remember which ticks the person made with their own taps (`toggle`, `setTicked`, `tickPicks`, `tickYear`, the swipe). When the search moves on, and once more right before the Confirm question, read the shelf again and take away every other tick that the engine no longer gives, or whose image has left the shelf. Never add a tick that way. If that took one away, say so in one line above the Move bar. In the engine, `moveIn` could also leave out what is on Kept safe now, but Take a look is not Kept safe, so that alone would not catch this case.

### 2. Festival reminders stay silent for good after the clock was once ahead (engine, sure that it happens, possible that a phone gets there)

**What a person would see.** Rakesh Uncle's phone has been flat for days and starts with a wrong date, weeks or months ahead. His family buys Pro and turns on festival reminders that same day. The network puts the clock right a little later. After Lohri and Pongal no notice comes, and none after any festival until the phone's date reaches the wrong day again. Nothing says why. The same happens after a clean, or a notice, on a day when the clock was ahead.

**Steps.** `docs/input/c36_tests/packages_engine_test_reminders_c36_clock_ahead_test.dart` (for `packages/engine/test/reminders/c36_clock_ahead_test.dart`), two cases: reminders turned on while the clock said 20 February 2027, and a clean with the clock on 3 February 2027; then 24 cards on 25 December 2026 and the daily check on the 26th and 27th. **Both fail on `main`:** no notice, where the same days with a right clock give one (the test "one notice after a festival, with the count" in `real_reminders_test.dart`).

**Cause.** `packages/engine/lib/src/reminders/real_reminders.dart:100` (`since: ... ?? _now()`), `:129` (`saveLastClean(_now())`) and `:285-289`: the check counts only images added after the last clean or after reminders were turned on, so with that time in the future nothing is new. The notices noted at `:295-298` have the same effect through `notice_calendar.dart:30`: a notice dated in the future makes `today.difference(at).inDays` negative, so every day counts as too close to it. Turning reminders off and on again mends it, because `turnOff` forgets the time; a change of language turns them on again with the old one (`:100`).

**How sure.** Sure for a clock that was ahead at one of those moments. How often an Indian phone starts with a date ahead is not known; most take the time from the network within minutes.

**Smallest fix.** Treat a saved time that lies after `_now()` as unknown: count from the start of the festival that is due (or from a week before today), and leave such notices out of `festivalFor`. Only Android counts: an iPhone plans its notices from the calendar and corrects them at the next start.

### 3. About a thousand files of the same bytes stop every search on Android 11 (engine, sure in SQLite, possible on a phone)

**What a person would see.** On an Android 11 phone with a very large number of identical files of one card (about a thousand), the search stops at the same image every time with "could not finish" and starts there again the next time. The shelves stay as they were.

**Steps.** `docs/input/c36_tests/packages_engine_test_scan_c36_many_values_test.dart` (for `packages/engine/test/scan/c36_many_values_test.dart`): 1,200 listed files with one content key, then `saveReadings` for the first of them. **It fails on `main`:** one question carries 1,200 values (`SELECT i.id, i.content_key, p.hash ...` from `_learnFromKept`). The computer's SQLite takes 32,766 values, so the test counts them with `sqflite_common`'s logger, which comes with `sqflite_common_ffi`.

**Cause.** `packages/engine/lib/src/scan/scan_store.dart:1171-1175`: `_learnFromKept` puts every id in one `IN (...)`. Its callers pass the image just opened together with every unread file of equal bytes (`_saveReadings`, `:936-943`) or every such file of 200 opened ones (`finishEqualFiles`, `:1066-1078`). Android 11 has SQLite 3.28, which takes at most 999 values; the comment on `_parts` (`:2044`) says so. The save then throws a `DatabaseException`, the search fails, `_giveBackTries` gives the tries back, and the next search does the same.

**How sure.** Sure that the question is too long for SQLite before 3.32. Possible on a phone: it needs Android 11 and about a thousand files with the same bytes among those not read yet. WhatsApp names each saved copy anew, so they can pile up from many groups.

**Smallest fix.** Go through `_parts(ids)` in `_learnFromKept`, as everywhere else.

## Already known, not repeated

- On an iPhone the bin counts what we moved in the last 30 days, also when the person has emptied Recently Deleted sooner (`docs/DECISIONS_A.md`, 25 Dec).
- On Android, a move needs room for its note first (`bin.dart:74-79`); on a full phone that means no move. The engine says so on purpose (`_note`).
- Everything open in `for_track_a.md` and `for_track_b.md`, and C35's six findings, among them the late yes in `bin.dart:81-92`.

## What held

**Moving, bringing back and emptying.**

- `Bin._inTurn` puts every move, bring back, empty, count and settle in one line, so the bin is never read while the phone is asking. A failed step does not block the next, because `_last` swallows its error.
- The images are written down before the phone asks (`noteAsked`), and the app does the same (`BinLog.asking`), so a closed app loses nothing.
- After a no the phone is watched until nothing moves (`_lookUntilStill`); after no answer the notes stay for ten minutes.
- Before each batch of an empty the bin is read again, so an image brought back meanwhile in another app is not deleted.
- A phone that numbers its images anew is caught by name and size (`_same`), in the bin, in Keep and in what was brought back.
- What was brought back is never ticked again, by the engine (`brought_back`) and by the app (`BinLog.broughtBack`, `_isPick`, `_ofYear`).
- The bin is emptied of our images only. An id that now belongs to another image is forgotten, not deleted.
- A refused question and a thrown one both end as "no answer" (`_ask`). After a no, the images that were not asked about are not called failed (`_Outcome`).
- On the app's side, Move cannot run twice (`_asking`, set before the first await) and is off while the shelf is still loading, so nothing is ticked that has not been shown. Free the space and Bring back share `_busy`, set before their first await, and both look at `mounted` after it (A49 mended the last case). A second tap on a closing sheet cannot pop the screen below it: Flutter ignores pointers on a route that is closing (`_shouldIgnoreFocusRequest` in `routes.dart`), from the next frame on.
- Done shows the phone's count and size, says "freed" only after an empty, and the space card shows what is in the bin as still taking space.

**Screens and state.**

- Every `setState`, `Navigator` or `ScaffoldMessenger` after an await is behind `mounted` or `context.mounted`. Controllers check `_disposed` or `_gone` before they tell anyone.
- Timers are cancelled in `dispose`. `ScanController.dispose` cancels the subscription and not the search, so the phone can still finish it.
- An answer that is older than a newer one is dropped: `_refreshes` and `_shown`, `KeptPhotoController._fetch`, and `_endOwnPhoto` in the engine.
- Erasing waits for the search to end. The engine's `_read` asks the new, empty store when the old one closes under a question.

**Lists and paging.**

- No list is changed while it is being gone through. Where a loop awaits, it goes over a copy (`List.of(checks)`, `_owedTries.toList()`), or the list is replaced, not changed (`_shelves`).
- Shelves page by `arrived_at DESC, id DESC`, videos largest first with the id as the last tie-breaker, and screenshots by `arrived_at, id`. All three are stable.
- The Exact copies shelf waits for its last page before it groups.

**Numbers and dates.**

- Sizes are 64-bit integers everywhere. Numbers are grouped with the fixed `en_IN` pattern, and dates are written with Western digits, so nothing depends on the phone's own locale.
- Visits compare with `abs()`, so a clock that jumps back does not make the shelves out of date for ever. Kept-photo days are UTC midnights. The notice calendar and the year count work in days, not hours, so summer time cannot shift them.

**The database.**

- Each change to an image and its decision are saved in one transaction.
- Migrations from version 4 on keep `kept`, `bin`, `brought_back`, `kept_looks` and `binned_forwards`. A downgrade starts the images again but keeps the bin.
- An image that crashes the app is left out after three tries, and a full phone gives its tries back.
- The search without the app hands the database back before the app opens it (`takeTurn`).

Not judged, because it needs a phone: how long the first `ScanStore.open` takes after an update that judges every image again (`_judge`, in steps of 200) on a gallery of 30,000, while the shelves wait for it.

This review does not replace blind taps on real phones (A49) or a test on each maker's phone.
