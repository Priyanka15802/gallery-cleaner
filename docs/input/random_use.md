# Random use (Track C, C13)

25 December 2026. Run on `main` at b4dae77. C23 ran it again on 26 December with the search, phones on their side and wide screens: see `random_use2.md`. The test is `apps/app/test/random_use_test.dart`, with `apps/app/test/support/random_phone.dart`.

**Fixed in B28 on 25 December:** all four findings. Their tests are now `apps/app/test/random_use_*_test.dart`, and `knownBugs` is empty. The rest of this file describes the app before that.

## Summary

The three promises held in every one of 24,000 random steps. Nothing went into or out of the bin unless the person had just pressed the button for it and the phone's own box said yes. Each move was exactly the ticks that the person could see, and its question showed that number. Nothing that the rules never tick in advance was ticked unless the person touched it. The count and size above the Move button always matched the ticks in the grid.

The test found four other problems. None of them moves an image by itself. The first one can make a person tick an image they did not aim at:

| # | What breaks | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | After the first tick on a shelf, the grid moves down under the finger | A quick second tap ticks another image, also on Devotional and Take a look | Sure | yes, fails |
| 2 | After the person changes the phone's text size, the words on the open screen keep their old size | Text can be cut off or overlap. Debug builds stop with an assertion | Sure in tests, likely on a phone | yes, fails |
| 3 | One by one does not fit an Android phone on its side with large text | The image gets no room, and Undo is cut off | Sure | yes, fails |
| 4 | On a phone on its side with large text, "The phone did not confirm…" is put off the screen | The person is not told that images may be in the bin | Sure | yes, fails |

`random_use_test.dart` reports these four but does not fail on them, so that it still guards everything else. Each one has an entry in its `knownBugs` list that points to its section below. The failing tests are in `c13_tests/`. Copy them into the repository under the path in their names. When a bug is fixed, delete its `knownBugs` entry.

## How the test works

- It starts the real `GalleryApp` on the pretend engine (`PretendGallery`, which extends `FakeEngine`), with a `FakeStore` and notes kept in memory. Notes survive a restart, so the bin's list does too.
- `RandomPhone` watches the engine. It records every id that the phone moves to the bin, brings back or deletes. The phone's own box says no 15% of the time. When it says yes, it sometimes keeps a few images where they are. On a "flaky phone", reading a later page of a shelf, or reading the bin, sometimes fails. A Pro purchase ends at random in bought, cancelled, pending or failed.
- At each step the test collects everything a finger can reach on the screen. It picks one thing with `Random(seed)` and acts on it, then waits until the screen is still, for at most 30 seconds. Most steps tap a button, an image, a shelf, a settings row, an icon or a link, and one tap in ten is a double tap. Other steps go back, scroll, swipe or flick in "Go one by one", hold an image to enlarge it, or tap outside a sheet. One step in fifty changes the phone: text size 1, 1.3 or 2 times, turning it on its side, leaving the app and coming back, or restarting the app.
- What the person touched comes from a hit test at the moment of each touch, not from what was aimed at. A short drag (under 18 px) counts as a tap, because Flutter treats it as one.
- **Promise 1.** The engine refuses nothing, but it notes a problem when any of these happens:
  - It is asked to move images, and the step was not a press on Move inside the question "Move N images to the bin?".
  - The ids it was asked to move differ from the ticks in the grid when the question was answered.
  - The question's N differs from those ticks.
  - It is asked to bring images back without a press on "Bring all back" or "Bring back N", or with a different N.
  - It is asked to empty the bin without a press on "Free the space now".
  - After each step, the phone's bin holds anything other than what those presses moved.
- **Promise 2.** After each step, on every open shelf, including those under another screen: every ticked image is in the grid. An image that `Finding.tickedInAdvance` would not tick, or that was brought back from the bin since the last erasing, is ticked only if the person touched it on that very screen. That covers kept safe, devotional, Take a look, the copy that stays, and confidence below 80.
- **Promise 3.** On every open shelf, the words above Move are "N images ticked" or "N videos ticked", where N counts the ticks in the grid. The size is the size of those ticks. The controller's count and size are the same, and every built tile shows the tick that the controller has.
- **Also.** Any error that Flutter reports fails the step. After a single tap on an image, the image must still be where it was.
- When a promise breaks, the message gives the seed, the step, the screen size and text size, the problem, a command that repeats the run up to that step, and the last 20 actions. The same seed always does the same steps. `--dart-define=RANDOM_SEED=<n>` runs one seed. A seed that is not one of the six makes its own phone and person. `RANDOM_STEPS` sets the number of steps. `RANDOM_SURVEY=true` lists every new kind of problem instead of stopping at the first. That is for looking for bugs, not for CI.

## Seeds and steps

| Seed | Phone and person |
| --- | --- |
| 1 | 300 images, access asked and given, free, Android, English |
| 2 | 600 images, scan still running, only some photos shared, Pro, Android, English |
| 3 | 300 images, access already given, free, iPhone, Hindi |
| 4 | 1,800 images (shelves over 500, so read in pages), flaky phone, Pro, Android, Marathi |
| 5 | 300 images, access already given, Pro, Android, English |
| 6 | 120 images, scan still running, free, Android, Tamil |

- **In CI:** these six seeds at 600 steps each, which is 3,600 steps. It takes 2 minutes 20 seconds on the machine that wrote it. That is fewer steps than planned, to stay under 3 minutes.
- **While looking for bugs:** the same six at 1,500 steps each, then seeds 7 to 16 at 1,500 steps each. Those make their own phones, from 60 to 1,200 images, in Telugu, Marathi, Hindi, Tamil and English, three of them iPhones.
  - That is 24,000 steps in all. They checked an open shelf 6,498 times.
  - The phone was asked 193 times to move, 60 times to bring back and 41 times to empty. Its box said yes 261 times and no 33 times.
  - There were 751 taps on images and 52 double taps on them, 388 double taps on buttons, 73 restarts, 72 turns and 82 text size changes.
  - Seed 9 answered "deny" to the photo question and never left the permission screen.

## What broke

### 1. The grid moves under the finger

**Steps.**
1. Open Devotional, where nothing is ticked. Take a look works the same.
2. Tap an image. "Untick all" appears above the grid, and every image moves down 56 px.
3. Quickly tap the image below it. The finger now lands about half a row higher, on another image, and ticks it.

The random test saw this on Devotional, Good morning and Birthdays, with moves of 56 and 65 px. It also saw 8 px moves in Hindi and Tamil, where the button's words change between "Untick all" and "Tick our picks" and take a different number of lines. Removing the last tick moves the grid up again.

**Harm.** The person ticks an image they did not aim at. On Devotional and Take a look, that is an image the app must never choose for them. The count still goes up and Move still asks "Move N images?", so nothing moves without a question. But the question gives only a number, so the person cannot tell which image is extra.

**Where.** `apps/app/lib/src/screens/review_screen.dart:443-451`, `_GroupHead`: the button exists only `if (hasTicks || review.hasPicks(group))`, and its words change with the ticks. The head is a sliver above the grid in the same scroll view (line 210), so any change in its height moves every image. Likely fix: keep the head's height the same whatever is ticked. For example, keep the space for the button when it is not needed, or move the button into the Move bar.

**How sure.** Sure. It happens on every shelf the first time something is ticked. A second tap within a moment is common when people tick images next to each other.

**Test.** `c13_tests/apps_app_test_random_use_grid_stays_test.dart`, "a tick does not move the images under the finger".

### 2. Text keeps its old size

**Steps.**
1. Open any shelf.
2. In the phone's settings, make the text larger, then come back to the app.
3. The words already on the screen keep their old size. The hint under the title is 108 px high before and after. Press "Untick all".
4. A debug build stops with `'debugSize == size': is not true` (`text_painter.dart:1400`). In a release build, the text is then drawn at the new size inside the box measured for the old size.

**Harm.** Cut-off or overlapping words until the screen is built again. That happens to the people who change the text size most often: older people with large text.

**Where.** `apps/app/lib/src/app.dart:100` wraps the phone's text scaler in `LargerText` (`apps/app/lib/src/state/app_settings.dart:101`). `LargerText` keeps the phone's own `SystemTextScaler`, and that scaler reads the phone's setting live, so the same object starts to give larger sizes. On the open screen, text inside a `Scaffold` body kept the `LargerText` from before the change. Flutter's `MediaQuery` inside the Scaffold body still held the old one. I checked with a small probe that replaces the app's scaler:
- with the phone's scaler alone, the text was laid out again and nothing failed;
- with `LargerText` around a fixed `TextScaler.linear`, the same happened;
- only `LargerText` around the live phone scaler failed.

I did not find out why Flutter updates the copy in one case and not the other. Likely fix: build `LargerText` from values that cannot change under it. A fixed linear scale is one way, but it loses Android 14's non-linear scaling. The other is to work out the sizes when the scaler is made.

**How sure.** Sure in tests, with the test and the probe. On a phone it is likely but not seen. In the test it needs a text size change while a screen is open, followed by a change of colour, such as Move turning grey.

**Test.** `c13_tests/apps_app_test_random_use_text_size_test.dart`, "words take the new size when the phone's text size changes".

### 3. One by one does not fit sideways

**Steps.**
1. On an Android phone, turn it on its side (360 px high) and set the text to twice its size.
2. Open Take a look, then "Go one by one".
3. The column needs 311 px and has 296. The image gets no height at all, and Undo is cut off by 15 px.

**Harm.** The person decides Bin or Keep without seeing the image. Bin only ticks, and Move still asks, so nothing moves by itself.

**Where.** `apps/app/lib/src/screens/swipe_screen.dart:180-191`: the column holds `Expanded(_images)`, `_About`, and `_Choices`. With large text (line 386), `_Choices` stacks Bin, Keep and Undo, which do not fit 296 px. The iPhone build is portrait only (`ios/Runner/Info.plist`), but the Android build does not fix the orientation. Likely fix: fix the orientation to portrait on Android too, as on iPhone. Otherwise, put the buttons in a row or let the page scroll when it is low.

**How sure.** Sure (test). Phones on their side are uncommon in this app, but large text is common for our oldest users.

**Test.** `c13_tests/apps_app_test_random_use_swipe_sideways_test.dart`, "one by one fits a phone on its side with large text".

### 4. A message off the screen

**Steps.**
1. On an Android phone on its side with large text, open Good morning and press Move, then Move again in the question.
2. The phone does not confirm the move.
3. The app shows "The phone did not confirm that 95 images were moved. Any that were are in the bin." With text at 2 times, the Move bar takes most of the 360 px, and the floating message is placed off the screen. A debug build stops with "Floating SnackBar presented off screen". The random test also saw this at 1.3 times text, in seed 1 at step 1301.

**Harm.** The message that says images may be in the bin is partly or wholly hidden. The bin screen still says so later ("Some of these may be from a move that the phone did not confirm").

**Where.** `apps/app/lib/src/screens/review_screen.dart:155-158` (`_say`), shown above `bottomNavigationBar: _MoveBar` (lines 235 and 551). Messages float (`packages/ui_kit/lib/src/theme.dart:56`), so they need room above the bar. Likely fix: the same orientation fix as finding 3. Otherwise, keep the bar low when the screen is low, or show the message on the page instead of in a floating bar.

**How sure.** Sure (test). It needs a phone on its side, large text and an unconfirmed move, so it is rare.

**Test.** `c13_tests/apps_app_test_random_use_message_sideways_test.dart`, "the message after a move stays on a phone on its side".

## What held

- **No move without the question.** None of the 193 moves came without a press on Move in the question, and each one asked about exactly the ticks in sight. None of the 388 double taps on buttons got past the question. When the phone's box said no, nothing moved. When the phone kept some images, the bin held only the ones it moved.
- **Bring back and Free the space now** acted only after their own button, and "Bring back N" asked about N. On an iPhone, neither button appears and nothing comes back.
- **Nothing ticked in advance** that the rules forbid, on any shelf or in videos, across restarts, scans still running, pages read with errors, and Erase. Images brought back from the bin were not ticked again. That is C10 finding 1, which the app now guards against, at least with the pretend engine.
- **No hidden ticks.** On the flaky phone with 1,800 images, shelves read in pages, and some reads failed, yet nothing was ticked that the grid did not show. That is C10 finding 2, which is now fixed on `main`.
- **The count** above Move and its size always matched the ticks in sight, also after One by one, Undo, Untick all and Tick our picks.
- **No crash** or other error from Flutter apart from the four above. The runs started in five languages and switched to others in Settings, at three text sizes, upright and on its side, on Android and iPhone.

## What this test does not cover

- **The real engine.** The pretend engine has none of the real engine's copy groups, scan races or bin notes. So C10 findings 3, 4 and 5 are out of its reach.
- **Two buttons:** "Share now" needs the phone's share sheet, and "Licences" reads files outside the test.
- **Screen readers:** no gestures from them.
- **Thumbnails:** they are never decoded in a widget test.
- **Timing:** the second tap of a double tap comes 60 ms after the first.
