# The app's own code, read with fresh eyes (C40, was A51)

29 December 2026, Track C, on `main` at c7f4788. This file is new. The app's code was read once before, by C36 on 28 December at 49a03ff, together with the engine (`docs/input/review_engine_code.md`). Its one finding in the app, ticks taken back by the search, is mended since (#263). Since 49a03ff only `review_controller.dart`, `review_screen.dart` and `large_view.dart` changed in `apps/app/lib`, and they were read again. Nothing below repeats C36, C35 or an open line in `for_track_a.md` or `for_track_b.md`. No finding of A51 stands anywhere yet.

**The tests below were written but not run.** Flutter is not installed on Track C's computer tonight, so each one is built on the pattern of a test that runs today (`c36_ticks_checked_before_move_test.dart`, `leave_the_bin_test.dart`, `settings_test.dart`). Please run each one once before you rely on it failing. Nothing was tried on a phone.

## What was read

| How | Files | Lines |
| --- | --- | --- |
| Line by line: the bin flow first (`review_controller`, `review_screen`, `swipe_session`, `swipe_screen`, `large_view`, `bin_log`, `bin_panel`, `done_screen`, `bin_screen`), then `scan_controller`, `phone_store`, `pro_counter`, `kept_photo`, `rating_question`, `videos_screen`, `places`, `app`, `main`, `routes`, `phone_notes`, `phone_language`, `search_notice_controller`, `search_behind`, `reminder_controller`, `screen_on`, `tell_me`, `thumbnail`, `year_back` | 28 | 5,562 |
| Every `await`, `mounted`, `setState`, `Navigator` and button: `settings_screen`, `shelves_screen`, `space_screen`, `more_list`, `welcome_screen`, `permission_screen`, `pro_screen`, `first_win`, `kept_photo_card`, `share_card`, `rating_card`, `year_cards`, `year_screen`, `source_screen`, `privacy_screen`, `how_screen`, `mail_app` | 17 | about 4,300 |
| Not read: drawings and words only (`gallery_drawing`, `words`, `page_body`, `steps`, `answer_note`), and `pretend_gallery`, which no release build has | 8 | about 540 |
| **`apps/app/lib`, without `l10n/` and `brand.g.dart`** | **53** | **10,402** |

Also read where a call leads: `packages/engine/lib/src/bin/bin.dart` (`moveIn`, `_Outcome`, `_ask`), `RealEngine.cancelScan`, `FakeEngine`'s bin, and `ui_kit`'s `KitButton` and `showKitSheet`.

## Findings, worst first

### 1. One image deleted elsewhere while a shelf is open takes the pictures off the Bin screen, from a month later on (app, likely)

**What a person would see.** Asha opens Good morning. While it is open, a WhatsApp group clears its media, and one of the ticked cards leaves her phone. She presses Move and confirms; the others go to the bin, and Done says that one could not be moved. Thirty days later Android deletes the oldest of them from its bin, as it always does. From then on Tidymento's Bin screen shows only "N images in the bin" and "Bring all back", and no pictures. She wants back just one image that she moved by mistake, and cannot pick it: she has to bring back all of them. It stays so until the bin is empty. On Samsung, Xiaomi, vivo, Oppo and realme the gallery's own bin may not show what this app moved (C31), so there is no other place to pick it.

**Steps.** `docs/input/c40_tests/apps_app_test_c40_bin_pictures_after_a_month_test.dart` (for `apps/app/test/c40_bin_pictures_after_a_month_test.dart`): the pretend engine, one ticked image deleted in another app before Move, then the two oldest images deleted by the phone itself, then the Bin. It expects pictures on the Bin screen. **On `main` it should fail: no picture** (not run, see above).

**Cause.** `apps/app/lib/src/screens/review_screen.dart:183-201`: every image is written into `asked_to_move` before the phone asks (`BinLog.asking`), and after the answer only the moved ones, and after a "no" the ones that surely stayed, are taken out (`BinLog.answered`). An image that the engine reports as failed without a "no" stays in `asked_to_move`, on purpose, because the phone may still move it. The engine reports as failed, without asking the phone, every image that is no longer there or has been numbered anew (`packages/engine/lib/src/bin/bin.dart:58-72`, `outcome.failed`). Such an image never moves, is never brought back and is never deleted, so nothing ever takes it out of the list (`bin_log.dart`: only `answered`, `restored`, `deleted` and `clear` do). And `BinLog.dropOldest` returns at once while that list is not empty (`bin_log.dart:110`), so the images the phone deleted itself stay in `moved_to_bin`. `BinPanel` shows pictures only when one of its lists has exactly as many images as the bin (`bin_panel.dart:195-200`), which is never true again.

**How sure.** Sure in the code. Likely on phones: forwards are deleted in other apps all the time (WhatsApp's "Delete for everyone", "Clear chat", a cleaner app, a backup app that frees space), and one is enough, once, for good. No photo is lost: "Bring all back" still brings everything back.

**Smallest fix.** In `BinLog.dropOldest`, leave out the early return for `_unconfirmed`. The checks with `isThere` that follow already make sure that only images that are gone from the phone are forgotten. Also forget an image in `asked_to_move` once `isThere` says that it is gone from the phone altogether.

### 2. One failed read of the app's notes, and the next move forgets what is in the bin (app, possible)

**What a person would see.** On the day the phone cannot read one of the app's notes once, as a phone with a full or failing memory sometimes cannot, nothing shows. After the next move the Bin screen knows only the new images: "Bring all back" brings back those, and the ones moved before stay in the phone's bin, where the app no longer offers them and where, on many Android phones, the gallery does not show them (C31). After 30 days the phone deletes them.

**Steps.** `docs/input/c40_tests/apps_app_test_c40_bin_list_kept_after_failed_read_test.dart` (for `apps/app/test/c40_bin_list_kept_after_failed_read_test.dart`): three images in the bin, then a `BinLog` whose first read of `moved_to_bin` fails, then one more move. It expects all four in the list. **On `main` it should fail: only the new one is there** (not run).

**Cause.** `apps/app/lib/src/state/bin_log.dart:148-157`: `_read` reads the four lists one by one and leaves a list empty when its read throws, "the images are still safe in the phone's own bin". `_write` (`:159-167`) then writes all four, so the empty list replaces the saved one. The engine cannot list what it moved, so the app's list is the only way back to those images.

**How sure.** Sure in the code. Possible on a phone: it needs a read that fails while a write works. Rare, but the cost is a photo that can no longer be brought back from the app.

**Smallest fix.** Remember which lists were read. Before writing, try once more to read a list that failed, and never write a list that was not read.

### 3. A double tap on "Erase this app's data" asks twice, and can erase twice at once (app, sure that it asks twice)

**What a person would see.** Settings, "Erase this app's data", tapped twice because nothing happened at once. The question comes up twice, one over the other. After "Erase now" in the first, the same question still stands. A second "Erase now" starts the erasing again while the first one runs.

**Steps.** `docs/input/c40_tests/apps_app_test_c40_erase_asked_once_test.dart` (for `apps/app/test/c40_erase_asked_once_test.dart`): a bin that answers only after both taps. It expects one question. **On `main` it should fail: two** (not run).

**Cause.** `apps/app/lib/src/screens/settings_screen.dart:65-110`: `_askToErase` first waits for `binState()`, which waits its turn behind any move, bringing back or emptying (`bin.dart:46-51`, `_inTurn`), and only then shows the question. Nothing stops a second tap meanwhile. `_erasing` and `AbsorbPointer` (`:205-209`) cover only the Settings page, not a question that is still open above it.

**How sure.** Sure that the question comes twice when the bin is slow. What two erasings at once do with the real engine (`wipeAppData` twice, the notes cleared twice) was not tried.

**Smallest fix.** A flag set before the first `await` in `_askToErase` and cleared when the question is answered, as `_asking` does for Move (`review_screen.dart:120-129`).

## Already known, not repeated

- Everything open in `for_track_a.md` and `for_track_b.md`, C35's six findings (`review_phone_code.md`) and C36's three (`review_engine_code.md`).
- A Stop or an erase while the engine's `cancelScan` never answers waits as long as it does (C35, finding 6, on the native side).

## What held, new since C36

- **Move.** `_asking` is set before the first `await`, the ticks are checked against the engine before the question and again after the yes, and only ticks that still hold go out. A tick made with the person's own tap (`_byHand`) is never taken away, and no tick is ever added by a check. A partly failed shelf shows every image that arrived, so nothing is moved unseen, and Move stays off while a shelf loads.
- **One image at a time.** The swipe only ticks and notes; "Always keep" is saved only when the person leaves, and Undo puts back exactly what was there, also a tick made in advance (`tickPick`).
- **The Bin.** Bring back and Empty share `_busy`, set before their first `await`. `dropOldest` forgets an image only when the phone no longer has it, so it cannot drop one that was brought back meanwhile, also while the phone's question sends the app to the back and `_load` runs twice.
- **Pro.** The store's answers wait at most eight seconds (`patience`), so Move never waits for ever for the store, and a payment cannot be started twice (`_settle` before each new one).
- **Screens that go away.** Every `setState`, message and route after an `await` looks at `mounted` first. When Videos rebuilds its list after the phone's settings changed, the old list's question can still be answered, and then nothing moves (`if (yes != true || !mounted) return`).
- **The clock.** Visits compare with `abs()`, and a wrong date at the first start costs at most one visit's count of new images. The own photo shows nothing when the phone's year is behind.

Not judged, because it needs a phone: how long `binState()` takes on a slow phone while a move is still settling, which decides how often finding 3 can happen.

This review does not replace blind taps on real phones (A49) or a test on each maker's phone.
