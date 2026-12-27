# A third look at safety (Track C, C30, first part)

27 December 2026. Read on `main` at 638f528, where the tests below fail, and the website repository at 0a396f4.

**The engine side waits for A34 to A38.** `SpaceApi`, `SearchNoticeApi`, `YearApi`, `ScreenshotApi` and `MemoryApi` (contract #147) have no real engine yet. Everything below was read and tried on the app's side, with the pretend engine (`FakeEngine`, `FakeReminders`, `PretendGallery`) and the promises in `packages/contracts`. What the real engine must hold is listed at the end, so that the second part of C30 can check it when A34 to A38 are on `main`.

## What was read

- The contract: `space_api.dart`, `search_notice_api.dart`, `year_api.dart`, `screenshot_api.dart`, `memory_api.dart`, and the new parts of `fake_engine.dart` and `fake_reminders.dart` (#147).
- B40 (#156) where the space is, and the most repeated copies first: `space_screen.dart`, `state/places.dart`, `first_win.dart`, `review_controller.dart`, `review_screen.dart`.
- #157: Exact copies no longer offers "Always keep" (`large_view.dart`).
- B41 (#158) "Tell me when it's done": `search_notice_controller.dart`, `tell_me.dart`, `shelves_screen.dart`, `done_screen.dart`, `how_screen.dart`.
- B42 (#161) the year in forwards: `year_screen.dart`, `year_back.dart`, `year_cards.dart`, `share_card.dart`, `more_list.dart`.
- B43 (#163) screenshots: `review_controller.dart` (`ReviewController.screenshots`, `tickYear`), `review_screen.dart`, `scan_controller.dart`, `large_view.dart`, `words.dart`.
- B44 (#165) "You kept this one": `kept_photo.dart`, `kept_photo_card.dart`, `done_screen.dart`, `settings_screen.dart`.
- B45 (#169) the question for a rating: `rating_question.dart`, `rating_card.dart`, `MainActivity.kt`, `AppDelegate.swift`.
- B46 (#173) still simple, B48 (#172) the Marathi store page, and the store notes and forms they changed.
- B47 (#170) the four guides on the website (`storage-full`, `whatsapp-photos`, `deleted-photo`, `parents-phone`, in English, and the Hindi pages' lines about the app), and `privacy.html` and `hi/privacy.html`.
- The policy in the app, `assets/privacy/{en,hi,mr}.txt`, against all of the above.

## Summary

Nothing new moves an image without Move and the question "Move N images to the bin?": `moveToBin` is still called only from `review_screen.dart:134`. Nothing new shares without two taps, and nothing shared holds a photo, a word of an image or a name. No screenshot is ever ticked in advance. The notice is never asked for without a tap, and the store opens only on a tap on Android.

I found six things. One ticks again what the person took back; one can show a private picture if the engine errs; four make a sentence untrue.

| # | What | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | "Tick all" beside a year ticks a screenshot the person brought back from the bin | The next Move sends it back, inside a count that does not say so | Sure in the code | fails |
| 2 | Done shows whatever `ownPhoto` hands over: a screenshot, an image from a chat or a video | A private picture full size on Done, where others may look | Sure that the app does not check; it happens only if the engine errs | fails (4 cases) |
| 3 | "Where the space is" looks at the videos without the person opening Videos | "The app looks at your videos only when you open Videos" (policy, website) is untrue | Sure | fails |
| 4 | The website's privacy page lacks the notice, the own photo and the year card | The page does not match the app's own policy | Sure; known to Track B, who waits for A35, A36 and A38 | script fails |
| 5 | The pretend notice outlives its search | The next search says "We'll tell you when it's done" without a tap; a real engine that did the same would send a notice nobody asked for | Sure on the pretend engine; the real one waits for A35 | fails |
| 6 | "The app never touches these" under the camera's photos | Untrue since B44, which looks at camera photos and shows one | Sure; low | fails |

Worst first. The tests are in `c30_tests/`. Copy each Dart file into the repository under the path in its name (`apps_app_test_x.dart` goes to `apps/app/test/x.dart`); they live outside the test folders so that CI stays green. Finding 4 is a script, because the website repository has no tests.

## Findings

### 1. "Tick all" ticks a screenshot that the person brought back

**Steps.**
1. Open Screenshots (B43), tick one screenshot from 2023 and move it. On the Bin screen, bring it back: the person wants it after all.
2. Open Screenshots again. Nothing is ticked, as promised.
3. Tap "Tick all" beside 2023, to clear that year. The screenshot that was brought back is ticked with the others.
4. Move, and confirm "Move 30 images to the bin?". It is in the bin again.

**Why it matters.** Bringing an image back is the clearest way a person says "keep this". `BinLog.broughtBack` exists so that "the app does not tick them any more", and on the shelves the button for many ticks only what may be ticked in advance (`_isPick`), which leaves such images out. For screenshots that rule is switched off, because nothing is ticked in advance, and "Tick all" ticks everything but what is kept safe. The person may not see the one tick among thirty, and the question gives only a count. It is back in the bin for 30 days, and gone if they empty it.

**Where.** `apps/app/lib/src/state/review_controller.dart:219-232` (`_ofYear` and `tickYear`) leave out only `canTick` and guards, not `_broughtBack`. `_isPick` at :236-239 is the rule the other shelves use.

**How sure.** Sure; the test shows it with the pretend engine and the app's own `BinLog`. Likely fix: `_ofYear` also leaves out `_broughtBack`. A single tap on that screenshot still ticks it.

**Test.** `c30_tests/apps_app_test_safety3_screenshot_brought_back_test.dart`.

### 2. Done shows whatever the engine hands over as an own photo

**What happens.** `MemoryApi.ownPhoto` promises a photo that the camera took, "never a picture from a chat, a screenshot, a paper or anything in the bin", and the policy says "one photo that your phone's camera took". The app checks the year and the ids the person refused, and then shows the item full size, about a quarter of the screen high, on Done (`kept_photo.dart:136-160`). It does not check `item.source` or `item.isVideo`. With a pretend engine that returns a screenshot, an image from WhatsApp, a download or a camera video, Done shows it.

**Why it matters.** Done is the screen people see right after a clean, often with a son or daughter beside them (PRODUCT.md: "His family installs the app for him"). A payment screenshot, a chat, or a forwarded photo of somebody else there is the opposite of "You kept this one". The engine is where it should be kept out, but one line in the app holds the promise whatever the engine does, as the app already does for the year.

**Where.** `apps/app/lib/src/state/kept_photo.dart:147-149`.

**How sure.** Sure that the app does not check. Whether it ever happens depends on A38. Low cost: `if (item.source != MediaSource.camera || item.isVideo) { without.add(item.id); continue; }`.

**Test.** `c30_tests/apps_app_test_safety3_own_photo_from_camera_test.dart`, four cases.

### 3. "Where the space is" looks at the videos

**Steps.** On Android 11 or 12, or after the person allowed videos once, tap the size line on the first card. The page "Where the space is" lists "Videos from chats". To count them it calls `VideoApi.scanVideos()` and reads every video, although the person never opened Videos.

**What is wrong.** The policy in the app (all three languages) and the website's privacy page say "The app looks at your videos only when you open Videos." On the real engine `scanVideos` also compares videos to find copies (the policy's next sentence). Nothing is moved or ticked and nothing leaves the phone, and the page never asks for videos, so no image is at risk. But the promise is broken, and a reviewer can check it.

**Where.** `apps/app/lib/src/state/places.dart:51-71` (`readChatVideos`), called from `space_screen.dart:59` when `maySeeVideos` is true.

**How sure.** Sure; the test counts the calls. The likely fix is a sentence: "…only when you open Videos or Where the space is", in the app and on the website. Or the page counts videos only after Videos was opened once.

**Test.** `c30_tests/apps_app_test_safety3_space_videos_test.dart`. It passes once either is true.

### 4. The website's privacy page is behind the app's

**What is wrong.** The website's own rules say "The privacy page must match what the app really does on the day it is published", and its date says 27 December 2026. The app's policy on `main` has "If you tap 'Tell me when it's done'" and "One of your own photos after a clean", and its card section names the card about the year. `public/privacy.html` and `public/hi/privacy.html` have none of the three. The rating section is there.

**How sure.** Sure. Track B knows: its requests for A35, A36 and A38 in `for_track_a.md` say "the website's privacy text waits for it", because the features do nothing until the engine has them. That is a fair reason. I list it so that it is not forgotten when A35, A36 and A38 merge, and because the app's own policy already describes them. The video sentence of finding 3 is on the page too.

**Test.** `c30_tests/site_privacy_sections_check.py`. Run `python3 -I site_privacy_sections_check.py <gallery-cleaner> <gallery-cleaner-site>`. It prints the five gaps and exits with 1.

### 5. The pretend notice outlives its search

**Steps (pretend engine).**
1. Start a search, tap "Tell me when it's done". The line says "Still looking. We'll tell you when it's done."
2. The search ends while the app is open, so no notice comes, as promised.
3. Another day, open the app; a new search starts. It says "Still looking. We'll tell you when it's done." and offers "Don't tell me". Nobody tapped for this search.

**What is wrong.** The contract and the policy say the notice comes "once for that search". `FakeReminders` keeps the tap for ever (`fake_reminders.dart:13`, `:36-55`), and the app shows whatever the engine says: it never calls `dontTell()` when a search ends (`search_notice_controller.dart:45-57`). On a real phone this would be a notice the person did not ask for. Track B has already asked A35 to answer `off` once the search is over, also when it ended with the app open (`for_track_a.md`). But the pretend side does not act that out, so no test of Track B can see it, and the app has no guard of its own.

**How sure.** Sure on the pretend engine. On the real one it waits for A35. Either the contract's `FakeReminders` forgets the tap when its search ends, or the app calls `dontTell()` when it sees a search end with the app open. The test passes with either.

**Test.** `c30_tests/apps_app_test_safety3_notice_once_test.dart`.

### 6. "The app never touches these"

Under "Your camera" on "Where the space is" (`spaceCameraNote`, all seven languages). Since B44 the app looks at a few camera photos after a clean and shows one, as the policy says. What stays true is that it never ticks or moves them. Suggested: "The app never ticks or moves these." The language files below have a line for each language.

**Test.** `c30_tests/apps_app_test_safety3_camera_note_test.dart`.

## Checked and safe

**Screenshots (B43).**
- Never ticked in advance: `_isPick` is false for every screenshot, whatever the engine sends, and the large view says "We never tick these".
- "Tick all" leaves out what is kept safe and what the person chose to keep (`Guard.keptByUser`), apart from finding 1. A screenshot on Kept safe cannot be ticked at all (`canTick`).
- Moving them needs Pro, Move and the usual question. Moving them does not count as the first clean.
- The row under the shelves shows no pictures, only a count and a size, and only after a search has finished, never after Stop.
- The large view of a screenshot offers "Always keep" (not left out as on Exact copies). That is right: it is the only way to keep one for good.

**The year (B42).**
- Counts, a date and a festival's name only. No photo, no word of any image, no person's name, in the page or the picture. Faith images are not counted, as the contract says.
- Sharing takes two taps: "Share" opens a sheet that shows the very picture and says what is on it, and only its button opens the phone's share menu. The picture is made from the widget, written to the app's own temporary folder and deleted afterwards. The iPhone's "Save Image" is left out; Android's share menu is the person's choice.
- Nothing is read from the internet, and the site's address on the card is text.

**The own photo (B44).**
- At most once a day; "Not this one" is remembered and never shown again; "Don't show my photos here" and the switch turn it off; when the notes cannot be read it shows nothing.
- It never shows an image that is being moved or was just moved, nor one from this very year.
- It cannot be shared or opened from Done: no button, no gesture, nothing for a screen reader beyond its two lines.
- It never stands beside the Pro card or the question for a rating.
- Apart from finding 2, which photo it is depends on the engine (below).

**The notice (B41).**
- The phone is asked for permission only after a tap on "Tell me when it's done" (or reminders). When the language changes, the words are handed over again only while a notice waits, so the phone never asks without a tap.
- The words have no image and no private text: "Your search is done" and a count, or "Nothing is ticked for you".
- "Don't tell me" stands there while the search runs. Erase ends it.
- After Stop the app shows no notice line. Whether a notice still waits after Stop is the engine's (below).

**The question for a rating (B45).**
- Android: the store opens only on a tap on "Rate", at the app's own page; on a phone without Google Play the browser opens the same page. The app learns nothing back.
- iPhone: Apple's own question, two seconds after Done opens, and only while Done is on top; Apple decides whether it shows.
- At most twice, the second time half a year later at the soonest; never after a clean in which something failed, and never with the Pro card. Each time is written down before it is asked.

**Where the space is, and the most repeated first (B40).**
- Nothing on the page can be tapped (Track B's test), and it never asks for videos.
- The copy that stays is never ticked; "3 times" stands only on it. Exact copies shows nothing until every page has come, so nothing moves under the finger, and Move is off while it loads.
- The sizes come from the phone, and the page never says that space can be freed.

**#157.** "Always keep" is gone from Exact copies, so keeping one copy no longer sends its resized copies to Kept safe from that shelf.

**Store texts (B43, B44, B48).** The new lines in `store/ready` match the app: screenshots ticked by nobody, one tap for a year, Pro for clearing them, the own photo shown on the phone only and not shareable, the Marathi page held until a native speaker reads it.

**Website guides (B47).** The four guides describe Google's, Samsung's, Xiaomi's, Apple's and WhatsApp's own steps, each with its source, and warn before every step that deletes for good. What they say about our app is true: it moves only on a tap, uses the phone's own bin, and is not out yet. One soft point: `parents-phone.html` (and the Hindi page) says the app "lets your parents decide about each one"; it ticks greetings in advance, and they decide with Move. "lets your parents decide before anything moves" would be exact.

## What waits for A34 to A38

For the second part of C30, and for Track A while building them:

- **A34, `SpaceApi`.** Counts and sizes from the list alone, without the bin, and never more than the phone holds.
- **A35, `SearchNoticeApi`.** `off` once its search is over, also when it ended with the app open (finding 5). What happens after Stop: either nothing waits (simplest), or the notice waits for the same search and the app says so on Continue, as it does now. A quiet notice, without sound, with no picture; on Android a channel of low importance. Never after Erase.
- **A36, `YearApi`.** No devotional image in any count, and no festival key from one; images moved by this app since the search counted as the contract says.
- **A37, `ScreenshotApi`.** `tickedInAdvance` false for all (the app ignores it anyway). Payments, tickets, papers and **screenshots with people on them** (a video call with family is a memory, not a screenshot to clear) left out and counted as kept safe; the store text says that they "go to Kept safe", so they should be on that shelf. The pretend engine drops ticket screenshots from every shelf, so nobody can see them anywhere. A screenshot that is on another shelf is not listed twice. `keep` on a screenshot: `_learnFromKept` keeps images that look alike, and chat screenshots of one app look alike, so one "Always keep" may send many others to Kept safe with "You chose to keep it".
- **A38, `MemoryApi`.** Only the camera's own photos, never a video, a screenshot or a picture from a chat (finding 2 guards the app). Never a photo the person hid: on iPhone leave `includeHiddenAssets` off and skip the Hidden album; on Android skip anything trashed or pending. Never a camera photo of a paper (people photograph their Aadhaar, prescriptions and bills with the camera): read its words or use the paper guard before choosing it. `addedAt` the day it was taken.
