# Can a photo be lost by mistake? (Track C, C10)

25 December 2026. Read on `main` at 04caf67; the four tests still fail on `main` at 5af3919: `apps/app/lib`, `packages/engine/lib`, `packages/engine/android`, `packages/engine/ios`, `packages/contracts`.

## Summary

The core path is sound. Selection is kept by id everywhere, never by place in a list. Nothing is ticked in advance before an image has been opened. A double tap cannot send two requests. A retry never sends an image that is already in the bin again. Restoring and emptying act only on images this app moved, and they check that an id still belongs to the same file. Nothing reaches the bin without the phone's own confirmation box.

I found five ways in which an image can reach the bin, or be deleted for good, against what the person chose or was told:

| # | Way | What is lost | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | An image the person brought back is ticked for them again | Moved to the bin again; deleted for good if they then free the space | Sure | yes, fails |
| 2 | If a shelf of more than 1,000 does not load completely, images the grid does not show stay ticked | Moved to the bin | Sure (needs a read error) | yes, fails |
| 3 | Emptying more than 2,000 images asks about a list made before the first question | Deleted for good | Possible | yes, fails |
| 4 | A scan that is still running can tick every copy while the copy that stays is in the bin | Moved to the bin (last copy) | Possible | yes, fails |
| 5 | The app says "could not be moved", but the phone moves them anyway; later they cannot be brought back in the app, and "Free the space now" deletes them | Deleted for good | Possible | no (needs a decision first) |

Worst first, by how likely it is and what is lost. Four failing tests are in `c10_tests/`. Copy them into the repository under the path in their names.

## Findings

### 1. An image the person brought back is ticked for them again

**Steps.**
1. Open Good morning. Press Move and confirm. Allow in the phone's box.
2. Open Bin, tap one image they wanted after all, press "Bring 1 back" and allow.
3. A week later, after a reminder, open Good morning again. The image they brought back is ticked again, with the new greetings.
4. Press Move and confirm "Move 37 images to the bin?". It goes back to the bin with the rest. On the Done screen "Free the space now" deletes it for good.

**What is lost.** An image the person said they wanted. It is moved to the bin, and deleted for good if they free the space. They confirm a count, but they never chose this image again. The app chose it, against their last word.

**Where.** `apps/app/lib/src/widgets/bin_panel.dart:102-125` (`_restore`) and `packages/engine/lib/src/bin/bin.dart:77-97` (`bringBack`, which calls only `store.leaveBin` at line 93). Neither calls `keep`. The row in `images` still has its old decision, so `Finding.tickedInAdvance` is true again, and `apps/app/lib/src/state/review_controller.dart:67` ticks it.

**How sure.** Sure. The test shows it with the real engine and a pretend phone. It is likely to happen in real use, because bringing back a few and clearing again later is the normal way to use the app. The likely fix is that `bringBack` also marks what came back as kept (the same as Keep in the one-by-one view). That needs no contract change.

**Test.** `packages_engine_test_safety_safety_test.dart`, "an image the person brought back is not ticked for them again".

### 2. Ticks on images the grid does not show

**Steps.**
1. A shelf has more than 1,000 images, for example Good morning after a year of WhatsApp.
2. Open it. The engine sends 500 at a time. The first 500 show at once. The others are added to the ticks but are not shown until the last page arrives.
3. Reading the third page fails (any database or channel error). The screen says that something went wrong and offers Try again. The Move button is now on, and the count includes the 500 that are ticked but not shown.
4. "Untick all" unticks only what is shown, so the count stays at 500. Press Move: "Move 500 images to the bin?". The person cannot see or untick any of them.

**What is lost.** The images on the pages that loaded after the first one and were ticked in advance. They are moved to the bin. They are all images the rules would tick anyway, but the person never saw them and had no way to untick them. Try again does show them, because the first page builds the grid again from everything loaded.

**Where.** `apps/app/lib/src/state/review_controller.dart:62-86`: ticks are set for every page (line 67), but `_groups` is rebuilt only on the first page and the last page (lines 71-77). The `on Exception` branch (81-86) ends loading without rebuilding `_groups` and without taking back the ticks it added. `apps/app/lib/src/screens/review_screen.dart:480` turns Move on as soon as loading has ended, and line 71 moves every ticked id.

**How sure.** Sure that it happens after such an error. It needs a shelf with more than 1,000 images and a read error on the third page or a later one, so it is rare. The likely fix is to rebuild `_groups` in the error branch too, or to drop the ticks of images that are not shown.

**Test.** `apps_app_test_safety_hidden_ticks_test.dart`, "nothing is ticked that the grid does not show".

### 3. Emptying more than 2,000 images uses a list made before the first question

**Steps.**
1. The app has moved more than 2,000 images to the bin (Android allows at most 2,000 in one question, so emptying asks twice).
2. Press "Free the space now". The phone asks about the first 2,000.
3. While that box is open, the person switches to the Gallery app and brings back one image from the bin that is in the second part, and then comes back and allows.
4. The phone asks about the second part, which still holds the image that is back in the gallery. They allow it, and it is deleted for good. The phone's box shows only a count.

**What is lost.** An image that is back in the gallery is deleted for good, without going through the bin.

**Where.** `packages/engine/lib/src/bin/bin.dart:100-116` (`empty`): `_settle` reads the bin once (line 103), and each batch is asked about (line 106) without looking again. `moveIn` does look again for each batch (line 49), but `empty` does not. On the phone, `packages/engine/android/src/main/kotlin/app/shuddhify/engine/Bin.kt:65-66` passes the ids to `MediaStore.createDeleteRequest`, which deletes an image that is not in the bin as well. `addresses` (lines 100-106) does not check `IS_TRASHED`.

**How sure.** Possible. The code does it, and the test shows it. A person needs more than 2,000 images in the bin and has to bring one back in another app during the first question, so it will be rare. The same gap exists for the first batch, between reading the bin and the question, but that lasts only milliseconds. The likely fix: look again before each batch and ask only about images that are still in the bin. In Kotlin, leave out ids whose `IS_TRASHED` is 0 before `createDeleteRequest`.

**Test.** `packages_engine_test_safety_safety_test.dart`, "emptying never deletes an image that was brought back meanwhile".

### 4. A scan that is still running can tick every copy while the copy that stays is in the bin

**Steps.**
1. Three copies of one image are on the Exact copies shelf: one says it stays, two are ticked.
2. New images arrive and a scan runs again. While it compares copies, the person ticks the copy that stays by hand and moves only that one. The app correctly unticks the other two at that moment.
3. The scan then saves the copy groups it worked out before the move, with the moved image as the one that stays. Both copies left in the gallery are ticked again.
4. While the new images are still being read, the person opens Exact copies again. Both are ticked. They press Move and confirm.

**What is lost.** The last copy of the image left in the gallery. It goes to the bin, where the other copies already are. The person chose the first one, but the app chose the others on the false ground that a copy stays. The scan fixes the groups once it ends, if it read new images. If the move happened during the final comparison, the groups are fixed only at the next move, the next restore or the next scan.

**Where.** `packages/engine/lib/src/scan/staged_scan.dart:127-152` (`_findCopies`): it reads `store.comparable()` at line 128, takes a long time to make content keys, and saves at line 152. `packages/engine/lib/src/scan/scan_store.dart:343` (`saveCopies`) writes those places without leaving out images that are now in the bin. It does not call `_dropBrokenGroups` (line 629), which only `markMoved` and `leaveBin` run (lines 599 and 611).

**How sure.** Possible. The code does it, and the test shows it with the real engine. It needs a hand tick on the copy that stays, during a scan, and a second move before the scan ends. The likely fix: `saveCopies` ignores ids in the bin and ends with `_dropBrokenGroups`.

**Test.** `packages_engine_test_safety_safety_test.dart`, "a copy is not ticked while its best copy is in the bin, also when the best copy was moved during a scan".

### 5. The app says "could not be moved", but the phone moves them anyway

**Steps.**
1. Tick 300 images, press Move and confirm. The phone shows its box.
2. While the box is open, Android closes the app's screen behind it. This can happen on a phone short of memory, or with "Don't keep activities" turned on. The plugin answers "no answer" at once.
3. The app says "300 images could not be moved." The person then presses Allow in the box that is still open, and the phone moves all 300 to the bin.
4. Later, in Bin: the engine counts 300 more images, but the app's own list of what it moved (`BinLog`) does not have them. With nothing else on that list there is no "Bring all back" button. With older images on it, "Bring all back" brings back only the older ones.
5. "Free the space now" deletes all of them for good, including the 300 the app said it had not moved.

**What is lost.** Images the person was told are still in their gallery are deleted for good when they free the space for something else. They cannot be brought back inside the app, only in the Gallery app. The person did choose them at first, but the app then told them the move had failed.

**Where.** `packages/engine/android/src/main/kotlin/app/shuddhify/engine/Bin.kt:40-45` and line 74 answer `NO_ANSWER`. `packages/engine/lib/src/bin/bin.dart:61-71`: after no answer, the notes are kept, and a later `_settle` (133-171) counts the images as moved. `apps/app/lib/src/screens/review_screen.dart:95-113` writes to `BinLog` only `changedIds`. `apps/app/lib/src/widgets/bin_panel.dart:153-171` restores only ids from `BinLog`, and `_empty` (83-100) deletes everything the engine counts.

**How sure.** Possible. Each step is in the code. Whether Android keeps the trash box open and acts on it after the screen behind it was closed has to be tried on a phone, for example with `tool/bin_on_emulator.sh` and "Don't keep activities" on. There is no test, because the fix needs a choice first: the contract cannot list what the engine has in the bin (see the comment in `bin_log.dart`). Two ways would fix it: `emptyBin` and "Bring all back" act on the same list, or after no answer the app says it cannot tell yet, not "could not be moved".

## Checked and safe

- Ticks are kept by id (`Set<String>`) in `ReviewController`, `SwipeSession` and `BinPanel`. Grid tiles are keyed by id. Nothing is selected by index or position.
- Ticking in advance uses only `Finding.tickedInAdvance` (review_controller.dart:67, 146). The engine also caps confidence below 80 until an image has been opened (decision_rules.dart, `_finding`), so nothing is ticked before its guards are known.
- Guarded, devotional and Take a look items: "Tick picks" ticks only `tickedInAdvance`, and there is no "select all". The Kept safe shelf cannot be ticked at all (`canPick`). Only a person's own tap ticks anything else.
- The confirm count is the list that is moved: `ids` is taken once (review_screen.dart:71) and the sheet is modal, so ticks cannot change between the question and the move.
- Double tap on Move: `_asking` is set before the first await (review_screen.dart:51-52). Emptying and restoring use `_busy` (bin_panel.dart:84, 103). The engine runs bin work one at a time (`Bin._inTurn`), and Kotlin holds a `Mutex` around each question.
- Opening a shelf twice by a quick double tap gives two review screens. A second Move from the lower one finds its images already in the bin and leaves them alone.
- Move is off while a shelf is loading, and the one-by-one view opens only after loading. Images that a running scan finds later are not added to an open shelf, so nothing is ticked without being shown, apart from finding 2.
- One-by-one view: undo unticks the right image (`items[place]` after `removeLast`). Keep only marks as kept and never moves anything.
- A retry or a second move never sends an image that is already in the bin: `moveIn` asks only about images that are not in the bin (bin.dart:52).
- Ids reused by the phone: `moveIn` and `empty` compare name and size with what was listed (bin.dart:53, 159-164). The engine's tests cover both.
- Restore and empty touch only images in the engine's own notes. Images that the person or another app put in the bin are never touched. Images the person brought back by hand are left out (`_settle`, `!found.inBin`).
- Images and videos share one set of MediaStore numbers, and the bin's address is chosen by type (Bin.kt:100-106), so two items cannot share an id. Ids that are not numbers are dropped before reaching the phone (phone_bin.dart:59).
- Some photos only (Android 14 and later): images we cannot see fail to move instead of moving. Images in the bin that we cannot see are counted but never deleted (bin.dart:147-156; test "without full access").
- App closed while the phone asks: the engine notes the images before asking (bin.dart:60) and learns the answer the next time it reads the bin. The engine's test covers this.
- The app has no MANAGE_MEDIA permission, so Android shows its own box for every move and every delete.
- "Erase this app's data" deletes the notes but touches no image (test "erasing our data").
- Copies: the copy that stays is never ticked in advance, and moving it unticks the rest (`_dropBrokenGroups`), apart from the race in finding 4.
- iPhone: there is no Swift bin code yet. `RealEngine` uses `AndroidBin` everywhere (real_engine.dart:55), so on an iPhone every move fails and nothing is moved or deleted. Note for whoever builds it: it needs its own `PhoneBin` with `isOpenToApps` false. Otherwise the app offers "Free the space now" and "Bring all back" on iPhone. `PHAssetChangeRequest.deleteAssets` puts images in Recently Deleted, which fits.
- Videos are not on any screen yet. The engine leaves videos in the bin out of every list (video_store.dart:81).
