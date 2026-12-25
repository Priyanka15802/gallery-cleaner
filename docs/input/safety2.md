# A second look at safety (Track C, C21)

25 and 26 December 2026. Read on `main` at 7f55d28, where the three tests below fail: `apps/app/lib`, `packages/engine/lib`, `packages/engine/android`, `packages/engine/ios`, `packages/contracts`, the policy in the app, `store/ready`, and the website repository at `bf9ea2e` (`public/` and `public/hi/`).

## What was read

Everything that came in since the first look (`safety.md`, C10):

- Videos: A14 (#56, #68), and the app's side of B18.
- The search that goes on without the app: A19 (#87, `closed_search.dart`, `LaterSearch`, `ClosedSearch` and `FinishSearchService` in Kotlin, `LaterSearch` and `ClosedSearch` in Swift) and B22b (#102).
- The new order: A24 (#100, #103, `reading_order.dart`, `unread()`).
- The first card: B29 (#104) and B29b (#106), with `OverviewApi` (#99).
- Welcome and Done: B25 (#88). Big screens and a turned phone: B26 (#91).
- Papers: A20 (#86). An image in the person's own album or folder: A21 (#90).
- The fixes of the first look: #71, #75 and B21 (`BinLog`).

## Summary

Nothing new moves or deletes an image without the person's Move or "Free the space now", and the phone's own box. The search that goes on without the app only looks and sorts, never while the app holds the database, never without permission and never after Stop in the same run. No word of a recognised paper is written anywhere, also not in a log. The tests of the first look pass on `main`.

I found three things. One ticks a video against a choice the person made; two make a sentence untrue:

| # | What | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | A video the person copied into a folder or album of their own is ticked as an extra copy | That copy goes to the bin with the next Move. If the chat's copy is cleared later, the video is gone | Sure in the code. Rare: it needs a copy, not a move | yes, fails |
| 2 | After Stop, the next Start continues the stopped search, and the phone may then finish it while charging | "After you tap Stop it does not go on" is untrue from the next opening of the app | Sure | yes, fails |
| 3 | The policy names "a very small copy of how they look" only for kept images | The notes hold such a copy of every image that was opened | Sure in the code. Low harm | yes, fails |

Worst first. The tests are in `c21_tests/`. Copy each one into the repository under the path in its name; they live outside `apps/app/test` and `packages/engine/test` so that CI stays green.

## Findings

### 1. A video in the person's own folder or album is ticked as an extra copy

**Steps (Android).**
1. WhatsApp saves a wedding video as `WhatsApp/Media/WhatsApp Video/VID-20260601-WA0001.mp4`.
2. A week later the person copies it with a file manager into `Movies/Wedding/`, a folder they made. The copy keeps its name and its bytes.
3. They buy Pro and open Videos. The two files have the same bytes, so they are copies. The older one, in the WhatsApp folder, "stays". The person's own copy in `Movies/Wedding` is ticked.
4. They press Move and confirm "Move 3 videos to the bin?". The copy they filed on purpose goes to the bin.

On iPhone the same happens with a second file of the video in an album the person made.

**What is lost.** The copy that the person put in a place of their own. One copy stays, in the WhatsApp folder. But people clear WhatsApp's own media to free space, in WhatsApp or in the phone's storage settings. Then the only copy left is the one in the bin, and it is deleted after 30 days. For an image in the same place, A21 says "You chose to keep it" and never ticks it. The website says that Kept safe holds "forwards you have filed in an album or folder of your own", and the Videos screen says "Only extra copies are ticked for you".

**Where.** `packages/engine/lib/src/videos/phone_videos.dart:88-103` (`_video`) builds the video without `isInOwnAlbum`, although `isInOwnFolder` in `media_source.dart:34` already knows the `VID-…-WA…` names. `packages/engine/lib/src/iphone/iphone_videos.dart:61-86` (`_video`) drops the `isInOwnAlbum` that `IphoneGallery` worked out. The `videos` table (`video_store.dart:17`) has no column for it, and `VideoFacts.guards` (`video_findings.dart:29`) has no `Guard.keptByUser` for it. So `_compareForKeeping` (`video_findings.dart:93`) falls back to `compareForKeeping` (`find_repeats.dart:177`), which keeps the oldest of equal files: the chat's.

**How sure.** Sure that the code does this; the test shows it with the real engine. It needs two files with the same bytes, one of them in a folder or album the person made, so it is rare: most people move a file, and a single video is never ticked. The likely fix: carry `isInOwnAlbum` into the `videos` table, and add `Guard.keptByUser` to `VideoFacts.guards` for it. `_compareForKeeping` then keeps the guarded copy, and the chat's copy can still go, as for images.

**Test.** `c21_tests/packages_engine_test_safety_safety2_test.dart`, "a video the person filed in a folder of their own is not ticked, as an image there is not".

### 2. Stop lasts only until the app is closed

**Steps.**
1. Start a search, then tap Stop. The app says "You stopped the search. It can continue from where it stopped." and offers Continue. The engine tells the phone not to finish the search (`searchIs(over)`).
2. Close the app.
3. A day later, open the app to empty the bin. Welcome is the only way in; tap Start.
4. The shelves open and the stopped search goes on at once, without Continue. The engine tells the phone again that a search is running (`searchIs(running)`), so Android plans the job and the iPhone its background task.
5. Close the app before the search ends. The phone finishes it the next time it charges.

**What is wrong.** The policy in the app (all three languages), the website's privacy page (English and Hindi) and the notes for Google and Apple say that after Stop the search does not go on, and the answers for Google's forms say "a search that the person started and did not stop" (`store/ready/forms/google_play_forms.md`). After the next Start it does go on, in the app and then without it. Nothing is moved or deleted, so no image is lost, but a promise about work in the background is broken, and a reviewer at Google or Apple may test exactly this.

**Where.** `apps/app/lib/src/screens/shelves_screen.dart:43` calls `_scan.start()` whenever the shelves open, and `ScanController` (`scan_controller.dart:217`) keeps no note that the person stopped. The engine plans the phone's search at the start of every scan (`packages/engine/lib/src/real_engine.dart:249`).

**How sure.** Sure; the test shows it. The likely fix is in the app: write a note at Stop, and while it is there, open the shelves in the stopped state with Continue instead of starting. Continue, Erase and "Look again" remove the note. Or the sentence is changed to say that Stop lasts until the next Start.

**Test.** `c21_tests/apps_app_test_safety2_stop_test.dart`, "after Stop, opening the app again does not start the search by itself".

### 3. The policy names a small copy of how an image looks only for kept images

**What is wrong.** The policy in the app says the notes hold "which images you asked it to keep and a very small copy of how they look". The website's privacy page says the same in English and Hindi. But the engine keeps a picture of 24 by 24 coloured squares and a 64-bit hash of every image it has opened (except very plain ones), to find copies that were resized. That includes photos with a face that are kept safe. It stays as long as the image is in the gallery or in our part of the bin, and "Erase this app's data" removes it.

**Where.** `packages/engine/lib/src/scan/scan_store.dart:561` (`_saveReadings` writes `prints`), `packages/engine/lib/src/repeats/image_fingerprint.dart` (`colours`, a 24 by 24 grid). The sentence: `apps/app/assets/privacy/en.txt:17`, `hi.txt`, `mr.txt`, and the website's `privacy.html` and `hi/privacy.html`.

**How sure.** Sure about the code; checked on the raw database after a scan. Whether 576 coloured squares are "a copy of how it looks" is a matter of reading, but the policy itself calls the same thing that for kept images. The fix is a sentence, for example: "…which images you asked it to keep, and for every image it has looked at a very small copy of how it looks, to find copies…".

**Test.** `c21_tests/apps_app_test_safety2_policy_test.dart`. It checks the English policy only. If Track B decides that the squares are no copy, delete it.

## Checked and safe

**The search without the app (A19, B22b).**
- It only calls the scan. It never asks the phone a question, never moves, restores or empties, and tells nobody (`closed_search_test.dart`, "it asks nothing, moves nothing and tells nobody").
- Without permission it ends for good before reading (`real_engine.dart:283`), and the scan checks again before each image.
- It never writes while the app holds the database. The app's first use of the database calls `takeTurn`, which stops the search without the app and waits until it is over, at most 5 seconds before its engine is destroyed (`LaterSearch.kt`, `ClosedSearch.kt`, `LaterSearch.swift`, `ClosedSearch.swift`). Erasing takes its turn too.
- Stop and Erase cancel the planned job or background task and stop a search without the app that is running. A scan that was stopped or replaced never tells the phone that it is running (`identical(_scan, scan)`).
- Closing the screen is not Stop (B22b, `scan_controller.dart:357-359`), as the policy says.
- It does not settle the bin first, on purpose. So an image brought back in another app stays hidden, and one that the phone moved after an unanswered question still counts as in the gallery. The app's own scan settles the bin first thing (`real_engine.dart:254`), before any shelf can be read, and that drops a copy group whose best copy is in the bin. So nothing it got wrong reaches a screen.

**Papers (A20).** Every path that writes `words` decides first: `_saveReadings`, `_shareWithEqualFiles` and the second look in `_decideOne` (`scan_store.dart`, `_notes`). No new table or column holds words: `videos`, `kept`, `brought_back` and `kept_looks` have none. Every database error that reaches the system log goes through `withoutValues`; the only report without it (`closed_search.dart:23`) sees errors from asking for the permission and closing, not from saving. The iPhone never fetches from iCloud (`isNetworkAccessAllowed = false`). `papers_test.dart` passes.

**Videos (A14).**
- A video moves only through Move and the question "Move N videos to the bin?", whose N is the ticks (`review_screen.dart`). Nothing else calls `moveToBin`.
- Only an extra file with exactly the same bytes is ticked. Never the copy that stays, a camera video, a favourite, a kept one or one brought back (`video_findings.dart`), apart from finding 1. Protected videos cannot be ticked (`canTick`).
- The copy that stays is chosen among the videos that are not in the bin, so a group never ticks every copy.
- With only some videos shared, the others are left out of the list and of every group, and a video in the bin that we cannot see is never deleted (`_seesEverything`).
- The app looks at videos only once Videos is opened: `scanVideos` is called only from `VideosScreen`, and emptying only reads the permission and our notes.

**The new order (A24).** It only changes which image is opened first. `unread()` still leaves out what is in the bin and what failed three times, and nothing is ticked before its words and safety are known (`decision_rules.dart`, `_finding`: below 80 without safety; `_repeat`: an exact copy needs its own text).

**The first card and `OverviewApi` (B29, B29b, #99).**
- It offers only free shelves, and "Your first N are ready" is the engine's `tickedCount`, which already leaves out what was brought back. "See them" opens the usual shelf, where Move is off while it loads and the number on Move is the ticks in the grid.
- It shows only pictures; a tap on one does nothing.
- `imagesBySource` counts rows in the app's own database by source and leaves out what is in the bin. It sends nothing anywhere, and the card reads it once per search.

**Welcome and Done (B25).** Done shows the phone's count and size of everything we put in the bin, and "Free the space now" still comes after the note that it cannot be undone. "The app is still looking" shows only while the search runs. The share card has no photo on it.

**Big screens (B26).** Only text and buttons are narrowed to 600; the grids use the whole width, so no ticked image is pushed off the screen. The Move bar stays at the bottom. The bin shows its pictures only when our list matches the phone's count, so a tap never brings back an image the person cannot see.

**The first look's fixes (#71, #75, B21).** The tests of findings 1, 2, 3 and 4 pass on `main` (`packages/engine/test/safety/safety_test.dart`, `apps/app/test/hidden_ticks_test.dart`), and the app says "not confirmed" after no answer from the phone (finding 5). The gap that Track A named stays: an image brought back while the very question it is part of is open.
