# A third look at safety, second part (Track C, C30)

27 December 2026. Read on `main` at d74061f, with the real engine where it matters, and the website repository at 13c71f8. The first part is `docs/input/safety3.md` (on the branch of pull request 192, read on the pretend engine at 638f528). This part checks the engine side of A34 to A37 and checks part 1's six findings again on today's `main`. A38 (`MemoryApi`, the own photo) is not on `main` yet.

## What was read

- The contract parts again: `space_api.dart`, `search_notice_api.dart`, `year_api.dart`, `screenshot_api.dart`, and `Finding.tickedInAdvance` in `models.dart`.
- A34 (#167), `SpaceApi`: `RealEngine.spaceBySource` and `ScanStore.spaceBySource`, the new `by_place` index, and `Gallery.kt` and `PhotoLibrary.swift` for what is listed at all.
- A35 (#181), `SearchNoticeApi`: `real_reminders.dart` (`searchNotice`, `tellWhenDone`, `dontTell`, `searchBegins`, `searchStopped`, `searchDone`, `wipe`), `reminder_notes.dart`, the calls in `real_engine.dart` (`scan`, `finishSearch`, `_stopScan`, `wipeAppData`), `Reminders.kt`, `Reminders.swift`, `FinishSearchService.kt`, the manifest, and the app's `search_notice_controller.dart`.
- A36 (#176, with #183), `YearApi`: `year_count.dart`, `ScanStore.year`, `_noteCleared`, `binned_forwards`, `crowded_minutes`, `finished_search`, `leaveBin`, `forget`, and what `wipeAppData` deletes.
- A37 (#184, #188), `ScreenshotApi`: `screenshot_rules.dart`, `DecisionRules.isOldScreenshot` and `lookNeeded`, the `offered` column in `scan_store.dart` (`_decideOne`, `screenshotSummary`, `screenshots`, `_judgeScreenshots`), `iphone_words.dart` and Android's `_PhoneImages` in `real_engine.dart`.
- A32 (#154, #178) for the closer look on an iPhone (`PhotoReader.swift`, `iphone_images.dart`), B40 (#179), B51 (#186) and `more_list.dart`, `places.dart`, `space_screen.dart`, `scan_controller.dart`, `year_back.dart`, `year_cards.dart`.
- The engine's own tests for these (`search_notice_test.dart`, `year_test.dart`, `scan/screenshots_test.dart`, `rules/screenshots_test.dart`): 54 pass on `main`.
- 37 screenshots of my own invention, through `isOldScreenshot`, aimed at the gaps between what the rules offer and what matters: payments without a ₹ sign, a bank's home page, results, lab values, chats hidden in news or game pages, codes and seed phrases in harmless pages, Hindi messages in a weather page, and so on.

## Part 1's findings on `main` today

Each of part 1's tests was copied into place, run on d74061f and removed again.

| # | Part 1 | Now | Test |
| --- | --- | --- | --- |
| 1 | "Tick all" beside a year ticks a screenshot the person brought back | **Still holds**, with the real engine too: the engine offers a brought-back screenshot again (`isOldScreenshot` does not look at `wasBroughtBack`), and the app's `_ofYear` (`review_controller.dart:219-220`) does not leave it out. Either side can fix it. | fails |
| 2 | Done shows whatever `ownPhoto` hands over | **Still holds** in the app (`kept_photo.dart:145-150` checks the year and `without`, not `source` or `isVideo`). It cannot happen yet, because no real engine is a `MemoryApi` until A38. | fails (4 cases) |
| 3 | "Where the space is" looks at the videos | **Still holds**, and is now easier to reach: since B51 the row "Where the space is" stands under the shelves after every search (`more_list.dart:83-90`), not only on the first card. With the real engine on Android, `readChatVideos` (`places.dart:67-86`) runs `scanVideos()`, which lists every video and writes the list into the app's database (`video_scan.dart:35`). It stops before any video is opened, because the app breaks off at the first `copies` step. So the promise "The app looks at your videos only when you open Videos" is broken by a list, not by a look into the files. Not on an iPhone (`space_screen.dart:46`). | fails |
| 4 | The website's privacy page is behind the app's | **Mostly fixed.** At 13c71f8 the page has the notice, the year's notes and the screenshots' note. Only the section on one of your own photos is missing, in English and Hindi, which is fair until A38. The video sentence of finding 3 is still on the page. | script: 2 gaps left |
| 5 | The pretend notice outlives its search | **Fixed in the real engine** (A35): `searchBegins` forgets an earlier tap unless the same search goes on, `searchDone` and `searchStopped` forget it, and the notice belongs to one search. **Still holds on the pretend engine** (`FakeReminders`), so it matters only for builds with `ENGINE=fake` and for Track B's tests. | fails (pretend engine) |
| 6 | "The app never touches these" under the camera's photos | **Still holds**, in all seven languages. | fails |

## New findings, worst first

Both are about which screenshots are offered under "Screenshots". Neither ticks anything: a screenshot is never ticked in advance, and moving one still needs Pro, a tick, Move and the question. But "Tick all" beside a year ticks every offered screenshot of that year with one tap, and the question before the move gives only a count. The page says "We leave out payments, tickets, papers, chats and anything we are not sure about".

### 1. Screenshots with people far away are offered, because they never get the closer look

**Steps.**
1. Someone screenshots a reel, a video or a photo in a chat in which the family is small: a wedding seen from the back of the hall, a group photo taken from far away. No face is large on it.
2. The first look (`SafetyReader` on Android, Vision at the reading size on an iPhone) finds nobody. That is the very case for which the closer look exists: "The first look works on `_readingSide`. Someone far away is small there" (`iphone_images.dart:37`).
3. The search ends. The screenshot is under "Screenshots" for its year, and "Tick all" ticks it with the others.

**Cause.** `DecisionRules.lookNeeded` (`decision_rules.dart:146-156`) asks for the closer look only for an image that would otherwise be ticked: for a screenshot on no shelf `decide` is null, so the answer is `none` (`:152`). `isOldScreenshot` (`:161-177`) then says "nobody is on it" from the first look alone, and `_decideOne` stores `offered = 1` (`scan_store.dart:1648`). Track A's own test holds this on purpose: "None that is offered had a careful look" (`test/scan/screenshots_test.dart`). On both phones.

**How sure.** Sure that no screenshot that is offered gets the closer look. How often the first look misses people on a screenshot is not measured; the closer look was built because it does on photos. Medium.

**Likely fix.** Give each screenshot that would be offered the closer look before `offered` becomes 1, as for an image that would be ticked. Only a few are offered, so the cost is small.

**Test.** `c30_tests/packages_engine_test_scan_safety3b_screenshot_people_test.dart`, with the engine's own `FakePhone`: three screenshots whose closer look shows a person are all offered on `main`.

### 2. On Android, a screenshot whose writing could not be read is offered

**Steps.**
1. A person who writes in Tamil, Telugu, Bengali or Gujarati (all four are languages of the app) has a screenshot of a chat over a photo wallpaper, or of a payment over a photo.
2. Android's reader knows only Latin and Devanagari letters (`TextReader.kt`, `DevanagariTextRecognizerOptions`). It returns nothing, or a word or so.
3. The picture is not smooth, so the rules take it for "a picture with hardly a word on it" (`screenshot_rules.dart:34-35`, `_isPicture` at `:47`) and it is offered. "Tick all" ticks it.

**Cause.** On an iPhone such an image has `hasUnreadWords`: an image without a word, or with writing that neither reader read, counts as unread (`iphone_words.dart:39-44`), and `isOldScreenshot` never offers it (`decision_rules.dart:167`). On Android nothing sets it: `_PhoneImages.open` returns `OpenedImage(row: row)` (`real_engine.dart:557`), and `words` gives only the text. The same screenshot is left out on an iPhone and offered on Android.

**How sure.** Sure about the code: an empty reading on a photo-like screenshot is offered on Android and not on an iPhone. Whether ML Kit's Devanagari reader returns nothing, or a few made-up words, on Tamil or Telugu script was not tried on a phone. With two unknown words or more the screenshot is not offered. Medium to low.

**Likely fix.** Mark the words as unread on Android, as on an iPhone, when nothing was read on a screenshot or when ML Kit finds writing it cannot place. A blank screenshot of a photo would then not be offered either, which costs one row in Track A's first set of harmless screenshots.

**Test.** `c30_tests/packages_engine_test_scan_safety3b_screenshot_unread_android_test.dart`. It stands in for Android's reader with a photo-like preview and no words, and fails on `main`. With `hasUnreadWords: true`, as an iPhone would give, the same test passes.

## What held

**A34, where the space is.**
- Counts and sizes come from the phone's list, from `images` without what is in the bin (`ScanStore.spaceBySource`). Nothing is opened for them. Videos are not in it.
- Nothing the person cannot see is counted. Android's list leaves out what is trashed or pending, as the system does by default (`Gallery.kt`). The iPhone's list asks for the user library only, and Photos leaves the Hidden album out unless `includeHiddenAssets` is set, which it never is (`PhotoLibrary.swift:28-32`).
- On an iPhone before iOS 27 a place with images of unknown size has 0 bytes, never a part sum, and the app shows no size then (B40).
- The page asks for nothing, ticks nothing and moves nothing.

**A35, "Tell me when it's done".**
- Asked for only on a tap: `tellWhenDone` asks the phone only when notices are not allowed yet, and the app hands the words over again only while the answer is `on`.
- One notice for one search. Forgotten when the search is done (with the app open or not), on Stop, when a fresh search begins, after "Don't tell me" and on Erase. If the phone stops a search that runs without the app, the tap waits for that same search (`_isAlone`), which is what the person asked for.
- Without permission the answer is `blocked`, and the tap is forgotten with its search like any other.
- No notice while the app is on the screen, on both phones. On Android the search without the app runs in the app's own process, so the check sees the app's window.
- Quiet: on Android a channel of low importance, no picture; on an iPhone `.passive`, and only `.alert` is asked for. The words are the app's own ("Your search is done" and a number), with no word or picture of an image. They are fine on a lock screen.
- Nothing leaves the phone. The engine has no network code at all, on either side.

**A36, the year.**
- Only good mornings, festivals, birthdays and quotes are counted (`yearKinds`). Devotional images and Kept safe never are, and a festival name comes from the rule book, not from an image.
- What this app moved keeps only its kind, its day and its festival key (`binned_forwards`). The id stays only while the image is in the bin and is set to null once it has left the phone. Brought back, in this app or in another, its row goes. The policy's new paragraph says this truly. Also kept, and not named in the policy: the minutes in which many images were added (`crowded_minutes`), which say nothing about any image. Erase deletes the whole database, so both go.
- Null until a search has finished. Nothing is shared by the engine; sharing is the app's two-tap card (part 1).

**A37, screenshots.**
- None is ticked in advance: `Finding(shelf: notSure, confidence: 0)`.
- Only what the rules call idle is offered. Of 37 hard screenshots of my own, none that matters was offered (payments without a ₹ sign, a bank's home page, results, lab values, a chat line inside a news, game or music page, seed phrases, a PIN in a note, Hindi news about a family member). Only three plain ones were: a news page with no news in it, a blank picture and a long page of buttons.
- A screenshot on any shelf, kept by the person or looking like one they kept, is not offered. "Always keep" on one may keep look-alikes too (`_learnFromKept`), which only keeps more.
- The new line on the page and the store texts say what the engine does, apart from the two findings above.

**A32 and A19.** The closer look on an iPhone now also searches parts of a large image. A search that the phone finishes without the app and the notice do not get in each other's way.

## What still waits for A38

Everything in part 1's list for `MemoryApi` still stands: only the camera's own photos, never a video, a screenshot or an image from a chat (part 1's finding 2 guards the app); never a hidden photo (`includeHiddenAssets` off on an iPhone, nothing trashed or pending on Android); never a camera photo of a paper (read its words or use the paper guard first); `addedAt` the day it was taken. This second part adds one more: a photo with `hasUnreadWords` on an iPhone, or with no word read on Android, may be a paper in a script the app cannot read, and should not be chosen. The website's privacy page needs its section on one of your own photos once A38 is merged.

## The new lines, in all languages

New since 638f528: `screenshotsNote` in all seven `.arb` files (#188), and in `assets/privacy/{en,hi,mr}.txt` a sentence about screenshots and a paragraph about the year's notes (A36, #183). Each language file has a dated section "C30 part 2" with the reading; none of it replaces a native speaker.

- **English.** `screenshotsNote` is true on an iPhone; on Android "chats" is not quite, until new finding 2 is fixed. The year's paragraph begins "For your year in numbers", but the screen is called "Your 2026 in forwards"; "For “Your year in forwards”" would let a reader find it. Everything else is true to the code (see A36 above).
- **Hindi:** 1 of 3 changed. **Marathi:** 3 of 3. **Gujarati:** 1 of 1. **Bengali:** 1 of 1. **Tamil** and **Telugu:** 0 of 1.
