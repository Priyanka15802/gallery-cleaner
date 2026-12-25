# Random use, again (Track C, C23)

26 December 2026. Run on `main` at 7f55d28 (after B29 #104, B29b #106, B22b #102, A24 #103, B26 #91 and B30 #105). The test is still `apps/app/test/random_use_test.dart`, with `apps/app/test/support/random_phone.dart`. How it works is in `random_use.md` (C13). This file says what is new and what it found.

**The three problems below were fixed on 26 December.** Their tests are now in `apps/app/test/random_use_*_test.dart`, and `knownBugs` is empty.

## Summary

The three promises held in every one of 24,000 random steps, now also while the search ran, stopped, went on while the phone charged, and while the app was left and closed in the middle of it, on phones upright, on their side and on wide screens:

- Nothing went into or out of the bin unless the person had just pressed the button for it and the phone's own box said yes. Each move was exactly the ticks that the person could see.
- Nothing that the rules never tick in advance was ticked unless the person touched it.
- The count and size above the Move button always matched the ticks in the grid.

**C13's four bugs are all fixed on `main`.** B28 fixed them on 25 December, and their tests now live in `apps/app/test/random_use_*_test.dart`. All four pass on 7f55d28, so `knownBugs` had nothing to remove.

The test found three new problems. None of them moves an image by itself. Each is about something that moves under a finger:

| # | What breaks | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | While the search runs, a line on Your forwards takes one more line or one fewer as its numbers grow, and every shelf below it moves | With large text, a tap meant for one shelf opens another | Sure | yes, fails |
| 2 | While the search runs, a shelf that comes back goes in before Kept safe, so Kept safe moves | A tap meant for Kept safe opens the shelf that came back | Sure (test), likely on a phone | yes, fails |
| 3 | With large text, the first tick in the bin changes "Bring all back" to "Bring back 1 image", which takes another line, and the images move down | A quick second tap picks another image to bring back | Sure | yes, fails |

`random_use_test.dart` reports these three but does not fail on them, so that it still guards everything else. Each one has an entry in `knownBugs` that points to its section below. The failing tests are in `c23_tests/`. Copy one into the repository under the path in its name, with `apps_app_test_` standing for `apps/app/test/`. When a bug is fixed, move its test there and delete its `knownBugs` entry.

## What is new in the test

- **The search.** Most seeds now search slowly, at 1, 10 or 30 seconds a step, so the search goes on for hundreds of steps while the person moves around. The pretend phone still hears Stop within a second.
  - The person starts it, presses Stop, Continue, Try again and Look again, and opens the first card's "See them" (B29), at random.
  - The person sometimes only watches the search for up to 8.5 seconds.
- **Leaving in the middle.** These come twice as often while the search runs:
  - Away and back: the app is paused for up to 3 minutes, then resumed.
  - Closed by the phone: the app is paused and ended, and opened again later.
  - Closed with Back: Back until the first screen, then Back once more, which closes the app on Android.
  - Restart.
- **The search while charging (B22b).** The app's Dart code only shows this in one place: when the app closes, it no longer stops the engine's search (`scan_controller.dart:352-362`). So `RandomPhone.searchWhileClosed` acts out the engine's `FinishSearchService`:
  - when the app is closed while a search is unfinished, the phone sometimes goes on with it by itself, for up to 3 minutes or to the end;
  - it stops when the app opens again;
  - after the person's own Stop it does nothing, because the real engine then cancels its plan (`real_engine.dart:301-310`).
- **Screens.**
  - Upright: 360x740, 412x915, 390x844 and 320x568.
  - On its side: 568x320, 640x360, 844x390 and 915x412.
  - Wide: 800x1280, 1280x800, 1024x768 and 884x1104.
  - Text at 1, 1.3 or 2 times. A step changes to any of these, or turns the phone.
  - An iPhone stays upright, as in `Info.plist`. A wide screen on an iPhone seed is an iPad, which turns.
- **Real letters.** The test now loads the app's fonts (`loadFonts`), as the screen tests do. Without them every letter is a square, and words wrap where a phone would not. Two overflows that the first long run saw (Bin and Done at 320x568, text 1.3x) were only that, and went away with real letters.
- **One more check.** While the search runs and the person only watches or comes back from another app, no shelf on Your forwards may move. B29 promises this in `first_win.dart` ("so that no shelf moves away under a finger"), and so does `scan_controller.dart:44-47`. The message says why the shelf moved:
  - words above it changed their height;
  - or a shelf came in before it.
- **A test mistake, fixed.** A drag shorter than 18 px is a tap, and the test already noted the image under it. Now it also notes the button under it. Before this fix, the first CI run reported "150 brought back without the person asking", in seed 2 at step 258. That was the test's own mistake: the drag had landed on "Bring all back". The three promises are checked as before, word for word.
- **Running it.** `--dart-define=RANDOM_SEEDS=1-16` runs a range of seeds. Seeds 7 and up make their own phone and person, as before, and now also their own screen and text size.

## Seeds and steps

| Seed | Phone and person (C23) |
| --- | --- |
| 1 | 300 images, search at once, 360x740, access asked and given, free, Android, English |
| 2 | 600 images, 10 s a step, 844x390 on its side, only some photos shared, Pro, Android, English |
| 3 | 300 images, 30 s a step, 390x844, text 2x, access already given, free, iPhone, Hindi |
| 4 | 1,800 images, search at once, 915x412 on its side, flaky phone, Pro, Android, Marathi |
| 5 | 300 images, 30 s a step, 1280x800 wide, access already given, Pro, Android, English |
| 6 | 120 images, 10 s a step, 568x320 on its side, text 2x, free, Android, Tamil |

**In CI:** these six seeds at 600 steps each, 3,600 steps in all, about 2 minutes 45 seconds on the machine that wrote it. In that run:
- 818 steps began while the search ran;
- 91 presses on Stop and 63 on Continue;
- the app was left or closed mid-search 48 times (10 away, 8 closed, 6 closed while charging, 24 restarts);
- the phone searched on by itself 5 times while charging.

**The long run:** seeds 1 to 16 at 1,500 steps each, which is 24,000 steps.

- How it ran: `--dart-define=RANDOM_SEEDS=1-16 --dart-define=RANDOM_STEPS=1500`, in four processes of four seeds each, 6 minutes 40 seconds in all. Seeds 7 to 16 had 60 to 1,200 images, in Telugu, Hindi, Marathi, Tamil and English. Three are iPhone seeds, and all three began on an iPad's screen.
- It checked an open shelf 9,688 times.
- Bin:
  - The phone was asked 349 times to move, 58 times to bring back and 129 times to empty.
  - Its box said yes 460 times and no 76 times.
- Search:
  - 1,936 steps began while the search ran.
  - The app started 622 searches. The person pressed Stop 240 times and Continue 137 times, and the first card's "See them" 19 times.
  - The app was left or closed mid-search 120 times: 26 away, 20 closed by the phone, 19 closed while charging, 55 restarts.
  - The phone went on by itself 17 times while charging, for 303 steps of the search.
  - 82 times the person only watched while the search ran, and the shelves were compared.
- Screens:
  - Steps upright 10,227, on its side 5,035, wide 8,738.
  - 8,146 of them at double text size.
- Taps and Back:
  - 2,294 taps and 274 double taps on images, and 761 double taps on buttons.
  - 600 presses on the app's Back arrow, 424 on the phone's Back, and 122 times Back out of the app.
- All 16 seeds passed. Known bugs seen:
  - finding 1 in seed 3;
  - finding 3 in seeds 7 and 11;
  - finding 2 only in its own test.
- Seed 9 answered "deny" to the photo question and never left the permission screen, as in C13.

## What broke

### 1. Shelves move while the search runs

**Steps.**
1. On a phone held upright, 360 px wide, set the text to twice its size and the language to Hindi. Or use English on a 320 px phone.
2. Start the search and watch Your forwards without touching it.
3. The line under "Still looking" says how far the search is, for example "300 में से 120". When its numbers grow, it takes a second line, and every shelf moves down 46 px.
4. A shelf's own line, such as "18 images, 1.2 MB", does the same: one line more or less as its count and size grow, and every shelf below it moves by 54 px. It can move back a few seconds later.

The random test saw this in seed 3 (iPhone, Hindi, 320x568 at 2x, while the person only watched, at step 63). A test that watched the whole search found 125 such moves on 320 and 360 px wide screens at 2x, in English, Hindi and Tamil. Marathi, the wider screens and text at 1x had none in that test.

**Harm.** People with large text tap a shelf that moves away just before the finger lands. They open another shelf. Nothing moves to the bin without Move and its question. But Good morning, for example, opens with images ticked in advance, and the person may not notice which shelf they are on.

**Where.**
- `apps/app/lib/src/screens/shelves_screen.dart:314-318` puts the numbers into the label of `KitProgress.quiet`.
- `shelves_screen.dart:246` puts the count and size into each `ShelfTile`'s detail line (`packages/ui_kit/lib/src/shelf_tile.dart:85`).
- Both lines wrap freely, so their height follows their numbers.
- `FirstWin` already reserves room for its largest words (`first_win.dart`, the `room` in `build`). These two lines do not.

Likely fix: reserve the room of the longest these lines can be, as `FirstWin` does (for example, lay them out with "88,888 of 88,888" and "8,888 images, 888 MB" and use that height as the minimum). Or put the numbers on a line of their own that cannot wrap.

**How sure.** Sure. The test uses the app's own fonts. It needs large text and a narrow screen, which is how many of our older users read.

**Test.** `c23_tests/apps_app_test_random_use_search_shelves_stay_test.dart`, "no shelf moves while the search runs".

### 2. Kept safe moves when a shelf comes in before it

**Steps.**
1. Start the search, and let it find something to keep safe.
2. Press Stop. Open Good morning, tick every image, and move them to the bin. The shelf is gone from Your forwards.
3. Press Continue, and watch.
4. The search finds more good morning images. Good morning comes back, just before Kept safe, and Kept safe moves down by one shelf. On a wide screen with two columns it jumps to the other column: 576 px at 1280x800.

The first long run saw this once, without the steps above: Kept safe jumped 430 px sideways on an iPad (884x1104, Tamil, seed 15 of that version) while the person only watched. The test above repeats it every time.

**Harm.** A tap meant for Kept safe opens the shelf that came back. With Good morning, that shelf opens with images ticked in advance, though Move still asks first. This happens on wide screens, and on phones whenever a new shelf arrives after Kept safe is already shown.

**Where.** `apps/app/lib/src/state/scan_controller.dart:297-309`, `_inOrder`: "while the scan runs, a shelf keeps its place and new ones come after it". But Kept safe always takes the last place (line 303), so every shelf that arrives during the search goes before it and pushes it on. The comment at lines 44-47 promises both, and the two cannot both hold. Likely fix: while the search runs, keep Kept safe where it first appeared and put new shelves after it. Sort it to the end only when the search is over, as the other shelves are.

**How sure.** Sure with the pretend engine (test). The pretend engine finds every shelf in its first few steps, so this needs a shelf to empty and come back. The real engine reads in its own order and may find Kept safe before other shelves. If so, it happens more often on a phone. Not seen on a phone.

**Test.** `c23_tests/apps_app_test_random_use_kept_safe_stays_test.dart`, "Kept safe keeps its place while the search runs" (360x740 and 1280x800).

### 3. The bin's images move under the finger

**Steps.**
1. Move some images to the bin, and set the text to twice its size. The app's own "Largest" in Settings does it too.
2. Open Bin. With large text the buttons stand above the images, so that they scroll along (`bin_panel.dart:241-242`, `309-310`).
3. Tap an image to bring back only that one. "Bring all back" becomes "Bring back 1 image".
4. When the new words take one more line, every image moves down. That was 49 px in Bengali at 412x915 and in Tamil at 800x1280, and in English at 360x740 in the long run. With "Largest" in Telugu at 360x740 it was 33 px.
5. A quick second tap lands on another image.

**Harm.** The person picks an image they did not aim at, and "Bring back 2 images" brings it back to the gallery. Nothing is deleted. The image only leaves the bin, and it can be moved again. This is C13's first bug again, on the bin's screen. B28 fixed it on the shelves.

**Where.** `apps/app/lib/src/widgets/bin_panel.dart:189-203`: the button's words change between `binRestoreAll` and `binRestoreSome`, and with large text the button is a sliver above the grid in the same scroll view (lines 241-242). Likely fix: give the button the height of the longer words whatever is ticked, as B28 did for the Move bar. Or keep the buttons below the grid's scroll view when the text is large, if there is room.

**How sure.** Sure (test, with the app's fonts).

**Test.** `c23_tests/apps_app_test_random_use_bin_grid_stays_test.dart`, "a tick in the bin does not move the images".

## What held

- **No move without the question,** also with the search still running behind the shelf:
  - None of the 349 moves came without a press on Move in the question, and each one asked about exactly the ticks in sight.
  - When the phone's box said no, nothing moved.
  - Leaving the app at any point did not move anything. Neither did closing it, closing it with Back, or the phone searching on by itself.
- **Bring back and Free the space now** acted only after their own button. "Bring back N" asked about N.
- **Nothing ticked in advance** that the rules forbid. This held:
  - on any shelf;
  - on shelves opened from the first card;
  - while the search was still adding to Your forwards;
  - after Stop and Continue;
  - after the app was closed and opened again mid-search;
  - after the phone finished the search alone.
- **The count** above Move and its size always matched the ticks in sight. This held in all three screen shapes and at all three text sizes.
- **No crash** or other error from Flutter. On 24,000 steps with real letters there was no overflow at any of the twelve screen sizes and three text sizes.

## What this test does not cover

- **The real engine and Android's job.** The charging search here is acted out by the test. The real one (`FinishSearchService.kt`, `LaterSearch.kt`, `ClosedSearch`) is native code, and the pretend engine has none of its timing.
- **The phone's own bin** on a real phone, and the screen staying on (`ScreenOn` talks to the phone).
- **Two buttons:** "Share now" needs the phone's share sheet, and "Licences" reads files outside the test.
- **Screen readers, thumbnails and timing:** the same as in C13.
