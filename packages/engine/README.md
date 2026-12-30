# engine

The real `EngineApi` from `packages/contracts`. Decisions live in Dart, with tests. Kotlin and Swift only fetch pixels, text and labels, and talk to the system.

| Where | What |
| --- | --- |
| `lib/engine.dart` | The public face. Also names what the phone starts by itself, or a release build leaves it out. |
| `lib/src/<part>/` | One folder per part, such as `repeats`. Pure Dart, tested in `test/<part>/` with `flutter_test`. |
| `lib/src/gallery/` | Photo permission, listing in pages, and where an image came from. |
| `lib/src/scan/` | The scan: its stages, and the database that remembers them. |
| `lib/src/iphone/` | The iPhone's own gallery, image reader and bin, behind the same interfaces. |
| `lib/src/videos/` | Listing videos and finding exact copies. |
| `lib/src/memories/` | One of the person's own photos from the same week of an earlier year. |
| `lib/src/reminders/` | The notices after a festival and after a search. |
| `assets/rules/` | Words, festivals and festival dates, as data. `tool/make_festival_dates.py` writes the dates and checks each one against a second source. |
| `pigeon/messages.dart` | What Dart may ask of the phone. |
| `android/`, `ios/` | The phone's side of the bridge. |

`pigeon/safety_messages.dart` is the part of the bridge for guards.

After changing a file in `pigeon/`, run `dart run pigeon --input pigeon/<file>` in this folder and commit the generated files. Never edit a `*.g.*` file by hand.

## Decision rules

`DecisionRules(book).decide(ImageFacts(...))` gives a `Finding`, or null for an image that is left alone. Load the book once with `loadRuleBook()`.

- Leave `text` null until the image was read. Nothing is ticked before that, because a copy of a bill looks like any other copy.
- Leave `safety` null until `SafetyReader` has looked at the image. Nothing is ticked before that.
- Leave `designed` null, unless something measures it better than `ImageLook`. A smooth image with words then counts as a drawn card.
- For `RepeatFacts.sameBytes`, say true for exact copies only. A near copy is ticked only if `bestText` says the same.

To teach the rules a new word, add a line to `assets/rules/words.csv` and a case to `test/rules/cases.csv`. If it is also a first name or a word for a relative, add a second line with the heading `name`, so that a birthday card with it is not ticked.

Sayings without a heading are found with `saying` (hardly anything else is put like this), `saying_hint` (it takes several) and `no_saying` (one is enough against it). They only choose the shelf and never lead to a tick. `test/rules/plain_cards.csv` has the examples.

`test/rules/exam_test.dart` prints the score on Track C's exam, `docs/input/exam.csv`. Never write a rule or a word from its rows.

## Guards

`SafetyReader().read(uri)` asks the phone for favourites, faces, camera details and a small preview. Turn a good answer into facts for the rules with `SafetyFacts.fromPhone(row, keptByPerson: ...)`. Null means the image is gone or could not be looked at. The same preview can go into `ImageFingerprint.fromRgba`, so that an image is opened once. The iPhone answers through `IphoneApi.read` instead.

`DecisionRules` decides what these facts mean. Nothing with a face on it is ever ticked. A face is a guard unless everything says it could be on a card: the words are a greeting, a festival, a quote or faith, there are at most two faces, each is small, the image is smooth, and no camera details are in the file. Then the person decides, on Take a look.

The look for faces in `read` is quick and misses some. So `ImageSource.lookCloser` looks again, slowly and on a larger picture, before an image gets its tick. It also finds people whose face cannot be seen, on Android with `PeopleModel.kt` and on an iPhone with Apple's Vision. The rules tick nothing without it (`SafetyFacts.lookedTwice`). `tool/people_photos.py` tries both on real photos with greetings on them.

`test/guards/gallery_test.dart` needs the drawn test gallery (`python3 testdata/make_gallery.py`) and is skipped without it. GitHub always draws it.

## The scan

`StagedScan` runs three stages. It lists the gallery, finds equal files, then opens every image that no earlier run has finished, the likeliest forwards first (`ReadingOrder`): chat images from a morning or a festival day, then other chat images, then the rest. Copies that were resized or compressed again are found at the end, because that needs a look at every image.

What the first shelf waits for (B65), and what not:

- `access()` before the first answer and `requestAccess()` open the database, read the rules and load the models, with `assets/warm_up.png` and no image of the person's. iPhone: without the models.
- The first images are opened while the phone is still listing. Until the list is complete and its copies are known, none gets its second look, so none is ticked. The first of them that has a size of its own gets that look as soon as the list is complete, also while others are still open.
- The first image of a search is shown before its second look, without a tick, and looked at next.
- Files of equal size are compared one at a time until that first image is there, then four. In a gallery that was never searched, copies go to their shelf as soon as some are certain, without a tick.
- `scanMoments` says when each part was done first and last. The `speed` workflow measures only the beginning with its input `first`.

- `ScanStore` saves the first image at once and then up to eight at a time, together with their findings, so the app can be closed at any moment. The database is `scan.db`, in a folder that the phone leaves out of its backups.
- Only images that are about to be ticked, or offered as old screenshots, get the second look for people, most of them right after their words were read. Changed copies, and images from before an update, are marked `second_look` in the database and come at the end or at the start of the next search.
- The second look searches the whole image and parts of it that overlap, because heads narrower than 6 in 100 of the longer side and people on panoramas cannot be found on the whole. `tool/people_on_emulator.sh` and the `people` job of `iphone_engine.yml` try it with real photos.
- Copies of a picture share what is known about people. When one shows somebody, `showsPerson` is written down for every copy in its group, and stays when that copy leaves the gallery. A changed copy is ticked only after the copy that stays had its second look too: `second_look` 3 waits for that.
- `imagesBySource()` and `spaceBySource()` add up what the search has listed so far, without listing the gallery again. The index `by_place` holds all they need, so they take no longer when many words are saved. Before iOS 27 an iPhone's list has no sizes: a place then has 0 bytes until the size of every image in it is known.
- `screenshots()` gives what `DecisionRules.isOldScreenshot` allows. It is decided with everything else and saved in the column `offered`. `screenshot_rules.dart` says why it leaves out whatever is in doubt. Its words are in `words.csv` under `screenshot_app` (only apps write this), `screenshot_topic` (everyday words on such pages) and `screenshot_matters` (one is enough to leave it out). They change nothing for other images. `test/rules/screenshots.csv` has the examples. One is offered only after the second look for people, and never when `SafetyFacts.seesUnreadWriting`: Android's reader is unsure of a line, which is how Tamil or Telugu comes out. `testdata/other_scripts.py` draws such images for the `text` workflow.
- `year()` counts the images on the shelves of `yearKinds` by the day they came (`arrivalOf`), and those that this app moved to the bin since. The table `binned_forwards` holds the kind and the day of each of those, and its id only while it can come back. `crowded_minutes` remembers which times say nothing about the day, because after a clean too few images are left to show it. None of these tables has a part in `ScanStore.version`.
- Raise `ScanStore.version` when the tables, the rules or a reader change enough that every image should be looked at again. What the person kept stays.
- Findings come from what is saved. A new favourite or a Keep changes them without opening the image again.
- Keep also covers images that look like the kept one, now and later, even when the kept one has left the gallery. They get the same guard and move to Kept safe. Only an extra file with exactly the same bytes is still offered, as a copy, and never on Devotional or Take a look. `kept_looks` holds what is needed for this, a hash and 24 by 24 colours, until `wipeAppData()`. A mostly plain image has no such look, so only its equal files are recognised.
- The words of bills, documents, tickets and medical papers are used once and not stored.
- Reading words is by far the slowest part (`docs/BENCH.md`). It is left out when `SafetyFacts.isSafeWithoutWords`, and of files with equal bytes only one is opened.
- A search that the person has started goes on without the app while the phone charges. `LaterSearchApi` tells the phone how the app's search stands, `LaterSearch` plans the rest of it there, and `finishSearch` in `closed_search.dart` does the work without a screen. Only one of the two has the database open: the app calls `takeTurn` before it opens it. `tool/closed_search_on_emulator.sh` tries all this on an emulator.
- `PaceKeeper` asks the phone how warm it is and how full its battery. A warm phone gets one image at a time, with a break as long after each. On a hot one, or below 15% without a cable, the search rests and goes on by itself. What is open is finished and saved first. `RealEngine.pace` says how it stands, for the lab app.
- `scanTimes` says what the latest scan spent its time on. `ScanTimes` collects it.
- An image that cannot be opened is tried in three scans and then left alone until a fresh one.
- The scan never opens a photo from the camera folder. It is always kept safe. Only `ownPhoto()` opens a few.

- Any failure ends the scan with `ScanStage.failed`, never with an error in the stream. What was saved stays on the shelves, and the next scan goes on from there.
- A full phone or a lost permission does not count as a failed try of the images that were open.
- Without permission Android gives an empty list and no error. So the permission is checked again after the last page, before images that were not listed are forgotten.
- Only images whose hash is close to another one have their colours loaded for the search for near-copies. All of them would not fit well in memory with 50,000 images.

`tool/hard_cases_on_emulator.sh` tries the hard cases on a real Android: no images, 50,000 images, turning, a phone call, little memory, no permission and full storage. `tool/iphone_hard_cases.sh` does the same in the iPhone simulator, as far as that allows.

An iPhone can keep its graphics chip from an app that is not on the screen, and Vision then fails. `PhotoLibrary.read` waits until the person is back and tries such an image once more.

`test/scan/gallery_test.dart` runs all of it on the drawn test gallery.

`tool/iphone_on_simulator.sh` runs the scan and the bin on the same gallery in an iPhone simulator. The `iphone-engine` workflow does this on GitHub every night. It is too slow for every pull request, so start it by hand on a branch that changes the iPhone side.

## One own photo

`ownPhoto()` finds a photo that the camera took within three days of a date in an earlier year. It starts from the list that the search has saved, opens at most twelve photos spread over the years and days (`photosToOpen`), and answers within ten seconds, also with null. It writes nothing down.

The app asks when a shelf is opened. So the engine opens one photo at a time and rests after each for as long as it took, which leaves the phone to the shelf and to a search. A move to the bin ends it at once, and so does the next question: it then gives the photo that is ready, if there is one.

- **Whose photo:** on Android it is in the camera's folder and the camera's details are in the file. An iPhone does not say which photos its camera took. Live Photos, HDR, portraits and panoramas are its own, and of the others those in which the search has seen a camera's details. A photo that somebody else took and sent with those details can pass there.
- **Which day:** `dayTaken`. After a move to a new phone the date in the name counts. Without one, the photo is left out when the file is older than its place in the list, or when many arrived in the same minute.
- **People first:** the quick look for faces in `ImageSource.open`. The careful one takes too long for twelve photos, and this only decides which photo comes first.
- **Never a paper:** also not one with a face, such as an identity card. `DecisionRules.saysNoPaper` reads the words of a photo before it is given out, and leaves it out when in doubt, also when writing was seen that the phone cannot read. Android sees nothing at all of Urdu.

`tool/people_on_emulator.sh` tries it with real photos and two papers.

## The iPhone

`RealEngine` picks `IphoneGallery`, `IphoneImages` and `IphoneBin` when it runs on an iPhone. They share one bridge file, `pigeon/iphone_messages.dart`, because the photo library differs from Android's: ids are text, there are albums and no folders, and an original may be only in iCloud.

- Nothing is ever downloaded. If the original is not on the phone, the smaller copy that is there gets read. Then the size, equal files and camera details stay unknown.
- An image counts as WhatsApp's only if it is in WhatsApp's album.
- Before iOS 27 the phone does not say how large a file is. The scan counts it when it opens the image, so equal files are found at the end and not at the start.
- Apple's Vision reads no Hindi and overlooks many Hindi lines. Two models from PaddleOCR do that instead: `TextFinder` finds lines in any script, `DevanagariLines` reads them. Together they add 6.6 MB. `IphoneWords` puts both readings together. Xcode makes a Swift class with the name of each model, so no class or file of ours may be called that.
- `SafetyFacts.hasUnreadWords` says that there is, or may be, writing that neither could read: a line in Tamil, a guess, or no word at all. Such an image is never ticked, not even as a copy.
- `tool/make_hindi_model.py` makes the model files from PaddleOCR's own. Keep one fixed input size: with several sizes, Core ML crashed on every processor we tried except an Intel Mac's graphics chip.
- `tool/hindi_on_mac.sh` in the main folder reads the test gallery on a Mac without a simulator. The `iphone` workflow does it for 60 images when the reader changes. Its full result is `test/iphone/gallery_readings.jsonl.gz`.
- The photo library sometimes never calls back. `Answer.swift` gives up on an image after 20 seconds without a sign, and Dart's own limits are longer. Ask every such question through `answer(orElse:)`. `tool/answers_on_mac.sh` tests it on a Mac.
- The Hindi models are closed when a search ends or the person leaves the app, and open again by themselves. If the graphics chip fails, the processor reads the image.
- `LICENSE` holds the models' licence. Flutter shows it on the app's licence page, and it has to stay.
- In the simulator, `ImageLabel` has the same low values for every image. The labels can only be judged on a real iPhone, and no rule uses them yet.
- An app that uses the engine needs `NSPhotoLibraryUsageDescription` in its `Info.plist`, or the iPhone closes it at the permission question.

## Videos

`RealEngine` lists videos on their own, the largest first and never on a shelf. `videoFindings` decides. Only an extra file with exactly the same bytes is ticked. Every other video is only shown. Of a video that came through a chat, `VideoLook` also reads a few still pictures with the readers and rules for images. If all of them say it is a greeting, the video gets a reason such as `greetingText`, and is still not ticked. `tool/video_greetings.py` draws the videos that test this.

- Videos have their own permission from Android 13 on, `READ_MEDIA_VIDEO`. An app that shows videos adds it to its own manifest, as `engine_lab` does. The engine leaves it out, because Google Play wants a reason for it. Ask for it when the person opens their videos.
- `VideoScan` compares only files of equal size, and reads each of them whole. The answer is saved in `scan.db` and used until the file changes.
- Images and videos share one set of ids on Android. So the bin, Keep and `thumbnail` take both, also in one question.
- On iPhone, `IphoneVideos` asks for the size of each video before iOS 27, because the list does not say it. A video that is only in iCloud has size 0 then: it comes last and is never compared. A video counts as the person's own when it is a MOV file, slow motion, a time-lapse or cinematic, and is not in a chat app's album.

`apps/engine_lab/integration_test/video_test.dart` tries it on an emulator with `testdata/video.mp4`, and the `videos` part of `apps/engine_lab/lib/iphone_run.dart` in an iPhone simulator.

## Festival reminders

`RealReminders` is the contract's `ReminderApi`. It shows a quiet notice after a festival. `NoticeCalendar` picks the days: one to three days after a festival, once each, a week apart, two in a calendar month, and never while the next festival is on or starts tomorrow.

- **Android** starts `festivalCheck()` once a day while charging, in `FestivalCheckService`, without the app's screens. It counts images that came in on chat apps since the last clean, and stays silent when fewer than 20 are new. It does not open the images, so the number includes ordinary photos from chats: call them "images", not "forwards".
- **iPhone** gives no dependable time for that. `RealReminders` plans a year of notices from the calendar instead, without a count, and plans again when the app opens.
- The check shares only small files with the app (`ReminderNotes`), never `scan.db`, because the app may be scanning at the same moment.

`tool/reminders_on_emulator.sh` tries the whole path on an emulator.

## The notice after a search

`RealReminders` is the contract's `SearchNoticeApi` too. After "Tell me when it's done" it shows one quiet notice when that search has finished and the app is not on the screen: closed, behind another app, or on a locked phone.

- `search.json` says that a search has begun and is neither done nor stopped. `search_notice.json` holds the words, and is there only while a notice waits. `RealEngine` writes the first and deletes both at the end, before it says `done` and before it shows anything. So the notice comes at most once, and `searchNotice()` answers `off` as soon as the search is over.
- A search that the app or the phone goes on with keeps the notice. Stop, a fresh search and `wipeAppData()` end it.
- `searchNotice()` also takes a shown notice away when the app is on the screen.
- `tellWhenDone()` asks the phone's question only when notices are not allowed yet.

`tool/closed_search_on_emulator.sh` tries it on an emulator, and the `notice` part of `apps/engine_lab/lib/iphone_run.dart` in an iPhone simulator.

## The bin

`Bin` moves images to the phone's bin, brings them back and deletes them for good. The phone asks the person each time, once for every 2,000 images. `PhoneBin` is the phone's side of it, and each phone has its own.

- `ScanStore` notes the images before the phone asks, so we still know them if the app is closed meanwhile. The notes stay when `ScanStore.version` goes up. `wipeAppData()` erases them, and the images stay in the phone's bin.
- After every question `Bin` looks at the images again and reports what really moved. Before every use it compares its notes with the phone, because the person can empty the bin in another app.
- Emptying deletes only what we moved. An image whose name or size no longer fits our note is left alone, because a phone can number its images anew.
- A no ends the call. Images from earlier batches stay moved and are in `changedIds`, and the ones not asked about are not in `failedIds`.
- On a full phone nothing new is moved, because we could not remember it. Bringing back and emptying still work, and the notes are put right later.
- When the best copy goes to the bin, the other copies stop being suggested as copies until the next scan.

`tool/bin_on_emulator.sh` tries all of it on a real Android, every night and when this part changes. It runs the tests in `apps/engine_lab/integration_test` and presses the buttons in Android's own questions.
