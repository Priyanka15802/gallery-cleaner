# A third look at safety, third part (Track C, C30)

27 December 2026. Read on `main` at 1593760, and the website repository at 09c3a6c. Part 1 is `docs/input/safety3.md` (the app side, on the pretend engine). Part 2 is `docs/input/safety3b.md` (the engine side of A34 to A37). This part checks every earlier finding again on today's `main`, follows the own photo (A38, `MemoryApi`, #187) from end to end on both phones, and takes a quick second look at the year card, the notice and the screenshots after #201, #207, #210 and #213.

## What was read

- A38 (#187) and what came after it: `memory_api.dart`, `own_photo_finder.dart`, `own_photos.dart`, `RealEngine.ownPhoto`, `ScanStore.ownPhotos`, `iphone_gallery.dart`, `iphone_images.dart`, `iphone_bin.dart`, `PhotoLibrary.swift`, `safety_facts.dart`, `media_source.dart`, `DecisionRules.looksLikeNoPaper` and `saysNoPaper`, `text_reader.dart`, and the engine's own tests (`test/memories`, `test/iphone/iphone_engine_test.dart`: 48 pass).
- The app's side: `kept_photo.dart` (#197), `kept_photo_card.dart`, `done_screen.dart`, `review_screen.dart` (where the photo is looked for), `settings_screen.dart` (the switch and Erase), and `kept_photo_test.dart` with the `safety3_*` tests that Track B took over (20 pass).
- The policy in the app (`assets/privacy/{en,hi,mr}.txt`, #203 and #216), the website's `public/privacy.html` and `public/hi/privacy.html`, the store texts in `store/ready`, and `DECISIONS_A.md`.
- #201, #207, #210 and #213: `decision_rules.dart` (`decide`, `lookNeeded`, `isOldScreenshot`), `screenshot_rules.dart`, `scan_store.dart`, `staged_scan.dart`, `large_view.dart`; and #205 and #216 for the notice.
- For the Hidden album on an iPhone: Apple's documentation, as quoted in Apple's developer forum ([thread 802263](https://developer.apple.com/forums/thread/802263)), and the pages on [`includeHiddenAssets`](https://developer.apple.com/tutorials/data/documentation/photos/phfetchoptions/includehiddenassets.md) and [`isHidden`](https://developer.apple.com/documentation/photos/phasset/ishidden.md).

## Earlier findings on today's `main`

Each earlier test was copied into place under a name of its own (Track B keeps its own copies of four of them at the very paths), run on 1593760 and removed again.

| Where | # | What | Now | Test |
| --- | --- | --- | --- | --- |
| safety3.md | 1 | "Tick all" ticks a screenshot that was brought back | **Fixed** (#197): `_ofYear` leaves it out, a single tap still ticks it | passes |
| safety3.md | 2 | Done shows whatever `ownPhoto` hands over | **Fixed** (#197): `kept_photo.dart:152-155` passes over anything that is not a camera photo, or is a video, and asks for the next | passes, 4 cases |
| safety3.md | 3 | "Where the space is" looks at videos | **Fixed** in words: the Android line of the policy (three languages) and the website (English, Hindi) name “Where the space is”; the iPhone line stays, and the page reads no videos there | the old test fails only because it reads the raw file, where the iPhone's line still has the old sentence; Track B's version, which reads the lines for each phone, passes |
| safety3.md | 4 | The website's privacy page is behind | **Fixed** (site 19c10ca): the section on one of your own photos is there in both languages, with the same words as the app | script: no gap |
| safety3.md | 5 | The pretend notice outlives its search | **Still holds**, on the pretend engine only (`fake_reminders.dart:13`, `:37-55`). The real engine forgets the tap (A35). The owner decided on 27 December that the contract stays as it is, so this is closed by decision | fails, as decided |
| safety3.md | 6 | "The app never touches these" | **Fixed** in all seven languages: "The app never ticks or moves these." | the old test fails only on a sentence of the policy that #203 reworded ("up to twelve camera photos"); Track B's version passes |
| safety3b.md | 1 | Screenshots with people far away are offered without the closer look | **Fixed** (#201): `isOldScreenshot` needs `lookedTwice` | passes |
| safety3b.md | 2 | On Android, a screenshot whose writing was not read is offered | **Fixed** (#201): Android now says when it sees writing it is unsure of (`ImageText.seesUnread`), and a picture is offered only when a word on it says what it is (`screenshot_rules.dart`, `isKnown`) | passes, once its stand-in reader returns the new record `(text, seesUnread)` |

So of eight earlier findings, seven are fixed. Only safety3.md finding 5 still fails, on the pretend engine, and it stays so by the owner's decision.

## New findings, worst first

One. Nothing moves or is ticked by it, and nothing leaves the phone.

### 1. Erase brings back the photos that the person sent away, without saying so

**Steps.**
1. After a clean, Done shows an old photo under "You kept this one". It is one the person does not want to see, for example of someone who has died. They tap "Not this one". The policy says: "“Not this one” never shows that photo again."
2. Or they tap "Don't show my photos here", so that no photo comes at all.
3. Later they tap "Erase this app's data" in Settings, perhaps to start the search afresh. The question says: "The app forgets everything it found, and your choices here: language, text size and reminders. Your photos stay as they are." Nothing names the photos after a clean.
4. After the next clean in that week, Done shows the same photo again, or photos come again although they were turned off.

**Cause.** `_erase` in `apps/app/lib/src/screens/settings_screen.dart:112-121` calls `keptPhoto.forget()` (`kept_photo.dart:113-121`), which clears the list of unwanted photos and turns the photos on, and then `notes.forgetAll()`, which removes `kept_photo_unwanted` and `kept_photo_off` (`kept_photo.dart:28-29`). `eraseWhat` (`app_en.arb:479`, the same in the six other languages) names the other choices that go, but not these two.

**Why it matters.** "Not this one" is there because "an old photo can also hurt" (`kept_photo_card.dart:11-12`). A person who said no to a photo, or to all of them, sees them again without having chosen it, and the question before Erase gave no hint. Forgetting both is right for a privacy Erase, so the fix is most likely in the words, not in the code.

**How sure.** Sure: the test acts it out with the app's own `KeptPhotoController`, the same calls as `_erase`, and the pretend engine.

**Likely fix.** Name both in `eraseWhat`, in all seven languages, for example: "…and your choices here: language, text size, reminders, and which of your photos to show after a clean." Or keep `kept_photo_off` and `kept_photo_unwanted` across Erase, and say in the policy that these two stay. The tests pass with either.

**Test.** `c30_tests/apps_app_test_safety3c_erase_brings_photos_back_test.dart`, two cases (the photo sent away, and the switch). Both fail on 1593760.

## The own photo, end to end: what held

**Which photo is chosen.**
- Only photos listed as the camera's: on Android the camera's folder (`DCIM`, `DCIM/Camera` and the like, `media_source.dart:155`); on an iPhone no app's album, and either a camera kind of photo (live, burst, HDR, portrait) or camera details in the file (`scan_store.dart:1259-1264`). Then, for each one opened, the file must name a camera (`own_photo_finder.dart:105-111`); only when an iPhone keeps the original in iCloud is the kind enough. Screenshots, chat albums, downloads and videos never get there, and the app checks once more (part 1, finding 2).
- **Within three days** of today's date in an earlier year (`own_photos.dart:10`, `:34-47`), never this year, and never a photo of last week around New Year. On Android the day comes from the file name or, failing that, from the day it was added when that is trustworthy; a photo whose day is not sure is left out.
- **Nothing in the bin.** What this app moved is left out by the database, what another app moved is left out by asking the phone just before (`real_engine.dart:537-551`: on Android `IS_TRASHED`; on an iPhone, Photos returns nothing for what is in Recently Deleted). A photo whose name changed since the search is left out too. What the person is about to move, or has just moved, is left out by the app (`kept_photo.dart:141`, `:88`).
- **Hidden and locked.** Android lists neither trashed nor pending files, and Google Photos' Locked Folder, Samsung's Secure Folder and Private space are outside the list. On an iPhone the search never lists the Hidden album: its fetch options (`PhotoLibrary.swift:28-32`) leave `includeHiddenAssets` at its default, off. If a photo is hidden after the search, the check just before showing it fetches it by its id; since iOS 16, Photos returns no hidden photo while the Hidden album is locked, which it is unless the person turned that off (Apple's documentation, see the sources). Only if the person turned that lock off could a photo hidden after the search still come, until the next search. This was not tried on an iPhone. A cheap guard, should Track A want one: leave out `asset.isHidden` in `images(ids:)`.
- **Shared and cloud-only.** iCloud shared albums are never listed (`.typeUserLibrary`); Google Photos keeps cloud-only photos outside the phone's list. A photo whose original is only in iCloud is shown from the copy on the phone, and nothing is fetched from the internet (`isNetworkAccessAllowed = false`).
- **Papers, IDs, payments.** A photo is shown only if its look is not that of a page or a plain light sheet, its words are eight or fewer, none of them is on a bill or personal or may be needed, it has no run of four digits (a card, an Aadhaar, an OTP, a phone number), and the reader saw no writing it could not read (`decision_rules.dart:189-208`, `own_photo_finder.dart:113-127`). Track A notes that a paper in Urdu can still pass, because Android's reader does not see Urdu at all; the policy says "It can still miss one".
- **Someone else's photo.** Known and decided (`DECISIONS_A.md`, 27 Dec): "this phone's camera" means the camera's folder and a camera's details, not this phone's model, so that someone with a new phone still sees old photos. On an iPhone a photo that a friend sent by AirDrop or Messages with these details, or one in an iCloud Shared Library, can pass. The policy says "one camera photo from your own gallery", which stays true.
- **A child, or a private moment.** One with people comes first, found with the quick look only. There is no check for a photo that the person would not want on a screen that others may see, such as a baby in the bath or a photo of a wound for a doctor. That is not a fault in the code but a choice for the owner. Both ways out are on the card, the switch is in Settings, and it never comes beside Pro or the question for a rating.
- **Kept safe and Always keep.** A camera photo is on Kept safe anyway ("taken with the camera"); one the person chose to keep may be shown, which fits "You kept this one".

**Shown, shared, saved.** The photo is 1024 pixels at most, held in memory only, shown on Done and nowhere else. It has no button to share or save, no gesture, and a screen reader hears only its two lines (`ExcludeSemantics`). It is never in a notice: the search's notices carry a count only (A35, A43). The app does not show itself over the lock screen. The only other place it can appear is the picture of the last screen that the phone's own list of recent apps keeps, as for any app.

**What it reads, against the policy (#203).** Each answer opens at most twelve photos (`OwnPhotoFinder.most`), and the app asks at most three times for one Done (when a photo cannot be shown); each time the list is nearly the same, so "up to twelve … at a time" holds. It looks only when the confirmation sheet opens before a move (`review_screen.dart:106`), or after "Not this one" (`kept_photo_card.dart:44`), as the policy says. It reads the file's camera details, the faces and whole people of the quick look, the look of a small preview, and the words; "looks at", "prefers one with people in it" and "reads the words on them" cover these. The engine writes nothing down for it. The app notes the ids it showed, with the day, for 30 days, and the ids refused with "Not this one", which the policy names. The website's page has the same words in English and Hindi.

**Can it be ticked or moved.** No. It stands only on Done, which has no ticks. It is not a `Finding` and is on no shelf. It is never one of the images being moved, and Done leaves it out if it was moved after all.

**The engine's other promises.** An answer within two seconds, also while a move runs; null when the time is up; with people first only when that one has passed the paper check too (`own_photo_finder.dart:72-99`).

## The year card, the notice and screenshots again

- **#201** (screenshots): see part 2's two findings above, both fixed. A brought-back screenshot is still offered by the engine, but "Tick all" leaves it out (#197), so it is ticked only by a tap of its own.
- **#207 with #213** ("Always keep" on Exact copies): keeping one copy now spares only that image and the best copy; the other copies stay copies and can be ticked as before. The kept image itself carries `keptByUser`, which `decide` returns before it looks at copies (`decision_rules.dart:115-118`), so it is never ticked again. Nothing that a person chose to keep is moved.
- **#210** (images left out after the app was closed): only changes the order in which images are opened. An image that was never read is still never ticked.
- **The year card**: untouched by these. Still counts, a date and a festival's name, two taps to share, no photo.
- **The notice** (#205, #216): the quiet notice while a search goes on behind other apps says only a title, a count and "Stop". Stop on it after the app was closed no longer shows shelves as if they were up to date.

## Sources

- Apple developer forum, [PHFetchOptions.includeHiddenAssets does not correctly return asset by id](https://developer.apple.com/forums/thread/802263), which quotes Apple's documentation: since iOS 16 the Hidden album needs authentication by default, and then the system does not return hidden assets even with `includeHiddenAssets`.
- Apple, [`includeHiddenAssets`](https://developer.apple.com/tutorials/data/documentation/photos/phfetchoptions/includehiddenassets.md) and [`PHAsset.isHidden`](https://developer.apple.com/documentation/photos/phasset/ishidden.md).
