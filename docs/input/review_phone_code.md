# The code that talks to the phone, read with fresh eyes (C35)

28 December 2026, Track C, on `main` at 49a03ff. Written without a phone: Kotlin and Swift cannot run where Track C works, so every finding comes from reading, and one of them also from a Dart test through the bridge.

Written before C35 was given to Track B (B61) on 28 December, and kept as input for it.

## What was read

Every line of the hand-written native code, 3,489 lines:

| Android, `packages/engine/android/src/main/kotlin/app/shuddhify/engine/` | Lines |
| --- | --- |
| `SafetyReader.kt` | 334 |
| `SearchBehindService.kt` | 206 |
| `SearchBehind.kt` | 189 |
| `Reminders.kt` | 169 |
| `Bin.kt` | 161 |
| `PhotoPermission.kt` | 144 |
| `Gallery.kt` | 127 |
| `EnginePlugin.kt` | 124 |
| `TextReader.kt` | 103 |
| `LaterSearch.kt` | 100 |
| `ClosedSearch.kt`, `PeopleModel.kt` | 93 each |
| `FinishSearchService.kt` | 85 |
| `ImageOpener.kt` | 67 |
| `FestivalCheckService.kt`, `Videos.kt` | 55 each |
| `Condition.kt` | 29 |
| **Kotlin in all** | **2,134** |

| iPhone, `packages/engine/ios/engine/Sources/engine/` | Lines |
| --- | --- |
| `PhotoReader.swift` | 315 |
| `PhotoLibrary.swift` | 246 |
| `LaterSearch.swift` | 155 |
| `LineFinder.swift` | 129 |
| `EnginePlugin.swift` | 99 |
| `LocalModel.swift` | 94 |
| `HindiReader.swift` | 92 |
| `Reminders.swift` | 85 |
| `ClosedSearch.swift` | 57 |
| `Presence.swift` | 40 |
| `VideoLibrary.swift` | 26 |
| `Condition.swift` | 17 |
| **Swift in all** | **1,355** |

Also read: both `AndroidManifest.xml` files of the engine (`src/main`, 26 lines, and `src/behind`, 17), `build.gradle.kts`, `engine.podspec`, `Package.swift`, `PrivacyInfo.xcprivacy`; the app's `AndroidManifest.xml`, `MainActivity.kt`, `AppDelegate.swift` and `Info.plist` (for the activity's `configChanges` and the iPhone's background keys); how the generated pigeon code calls each handler (`*Messages.g.kt`, `*Messages.g.swift`: every `suspend`/`async` handler is wrapped in one `try`/`catch` of all `Throwable`s and replies once); the eleven pigeon definitions in `packages/engine/pigeon/`; and the Dart that calls each channel: `real_engine.dart`, `bin/bin.dart`, `bin/phone_bin.dart`, `scan/closed_search.dart`, `text/text_reader.dart`, `guards/safety_reader.dart`, `gallery/gallery_reader.dart`, `gallery/photo_access.dart`, `reminders/real_reminders.dart`, `iphone/iphone_images.dart`, `iphone/iphone_bin.dart`, `iphone/iphone_gallery.dart`, `iphone/iphone_words.dart` and the parts of `videos/` that ask for content keys. Checked against `docs/input/indian_phones.md` and the open lines in `for_track_a.md`, so that nothing below repeats them.

## Findings, worst first

### 1. A yes that the phone carries out a moment later is forgotten (Android, possible)

**What a person would see.** They tap Move, allow it in the phone's question, and Done says that some or all images "could not be moved". The images are gone from the gallery all the same, because they are in the phone's bin. The app's Bin does not list them, "Bring back" cannot reach them, and "Free the space" leaves them. After 30 days the phone deletes them. To get one back, the person has to find the phone's own bin, and on Samsung and Xiaomi our moves may not show there at all (C31, open line of 27 Dec).

**Steps.** A phone whose question answers `RESULT_OK` before the images have changed. A test of this through the bridge is in `docs/input/c35_tests/packages_engine_test_bin_late_yes_test.dart` (for `packages/engine/test/bin/late_yes_test.dart`): the fake phone says yes and moves each image 300 ms later. **It fails on `main`**: `binState().count` is 0, expected 3.

**Cause.** `packages/engine/lib/src/bin/bin.dart:81-83`: after a no the engine waits until nothing moves any more (`_lookUntilStill`), after a yes it looks once, at once (`_look`). Then `:91-92` drops the notes of every image that is not in the bin yet (`leaveBin`). `Bin.kt:99` passes on whatever the question returns.

**How sure.** Possible. On Google's own Android, the system's question (`PermissionActivity` in MediaProvider) applies the change and only then returns OK, so the emulators cannot show this. It needs a maker whose own version of that question answers before it has finished; nobody has tried the question on a Xiaomi, vivo, Oppo or Samsung phone.

**Smallest fix.** Look until still after a yes too, when not every image is in the bin at the first look. On Google's Android that look finds them all, so it costs nothing there.

### 2. On an iPhone with a Shared Library, a move reaches the other people too (iPhone, possible)

**What a person would see.** Priya and her family share an iCloud Shared Photo Library. She clears greetings, and a card that her mother added to the Shared Library disappears from her mother's phone too. Apple: any participant "can move photos and videos to the Recently Deleted album" ([iCloud User Guide](https://support.apple.com/guide/icloud/use-icloud-shared-photo-library-mm544e1bd039/icloud)). It can be brought back for 30 days, but the mother has not been asked.

**Cause.** `PhotoLibrary.swift:32` takes every asset of `.typeUserLibrary`, and `:142-161` deletes every one that `canPerform(.delete)`. Nothing looks at whether an asset belongs to the Shared Library. The comment on `:31` says shared albums cannot be moved, which is true of shared albums but not of the Shared Library.

**How sure.** Possible. Most greetings arrive from WhatsApp in the personal library; a Shared Library that shares camera photos by itself holds camera photos, which are kept safe. But a person can move anything into the Shared Library, and the move then speaks for others.

**Smallest fix.** Find out whether PhotoKit can tell a Shared Library asset (on a real iPhone with a Shared Library, in Engine Lab), and if so leave those out of `imageIds` or put them on Kept safe. Otherwise say on the Confirm screen, on an iPhone only, that images in a Shared Library leave everyone's library. No test: it needs a real Shared Library.

### 3. The iPhone offers to change the photo selection at every start (iPhone, Track B's file, likely)

**What a person would see.** Someone who chose "Limit Access" opens the app, taps Start, and Apple's own sheet "Select more photos / Keep current selection" lies over the Scan screen. It comes again after every new start of the app. Rakesh Uncle does not know what to tap.

**Cause.** `apps/app/ios/Runner/Info.plist` has no `PHPhotoLibraryPreventAutomaticLimitedAccessAlert`. Engine Lab has it set to true (`apps/engine_lab/ios/Runner/Info.plist:35-36`), so the engine was tried without the sheet, and the app was not. Without the key, iOS shows this sheet by itself the first time an app reads a limited library after each launch.

**How sure.** Likely. Not tried on a phone, and Apple may have changed when the sheet comes in iOS 26.

**Smallest fix.** Add the key to the app's `Info.plist` with `true`. The app's Permission screen and Settings already let the person allow more. A line is in `for_track_b.md`, because the file is Track B's.

### 4. When the iPhone's night search runs out of time, it is given back five seconds late (iPhone, possible)

**What a person would see.** Nothing at first. Later, searches left for the night end less often or never on that phone, and Rakesh Uncle's search stays where it was until he opens the app.

**Cause.** `LaterSearch.swift:118-121`: when iOS says the time is up, the expiration handler only asks the search without the app to stop. `ClosedSearch.swift:163` and `:187-195` then wait up to five seconds for it, and only `finish` (through `LaterSearch.swift:142-145`) calls `setTaskCompleted`. iOS gives very little time after the expiration handler, and an app that has not completed its task by then is ended by force; iOS counts that against the app when it plans the next task.

**How sure.** Possible. Apple names no exact time. A simulator never starts such a task (A43).

**Smallest fix.** In the expiration handler, call `setTaskCompleted(success: false)` straight after `closed.stop()`, and cover the remaining seconds of the stop with `beginBackgroundTask`, as `takeSeconds` already does for the app's own search.

### 5. The Hindi reader can fail quietly when the person leaves during a look (iPhone, possible)

**What a person would see.** A card that begins "Good morning" in English and goes on with a personal message in Hindi is ticked under Good morning, because only "Good morning" was read. This happens only to images read at the moment the person switched to another app, and the result is kept.

**Cause.** `PhotoLibrary.swift:113-130` (`withoutChipIfAway`) reads again on the processor when Vision fails because the person left. `PhotoReader.swift:226-242` (`hindi`) catches every error of the Hindi models and returns nil, so that retry never happens for them. `HindiReader.shared` runs with `.all` (`HindiReader.swift:21`), which may use the graphics chip that iOS takes away from an app behind others. Dart then treats nil like a phone without the models: Apple's sure "Good morning" counts as read, and `hasUnread` is false (`iphone_words.dart:12`, held on purpose by "without our models, writing that Apple could not read counts" in `iphone_words_test.dart`).

**How sure.** Possible. Whether Core ML fails or falls back to the processor in that moment can only be seen on a real iPhone.

**Smallest fix.** In `hindi`, when `Presence.timesLeft` has changed since the look began, throw instead of returning nil, so that `withoutChipIfAway` reads the image again on the processor. No Dart test: Dart's behaviour for nil is deliberate and right when the models cannot run at all.

### 6. A Stop sent to a search engine that is already gone waits for good (both, sure, small)

**What a person would see.** Nothing. A little memory stays taken until the app is closed.

**Cause.** `ClosedSearch.kt:154-157` and `LaterSearch.kt:75-78` start a coroutine that sends Stop to Dart through a generated `suspendCancellableCoroutine`. When the engine is destroyed first (`ClosedSearch.kt:172`), the answer never comes and the coroutine never ends; `runCatching` does not help, because nothing is thrown. The same on the iPhone in `ClosedSearch.swift:190`, after `destroyContext` in `:207`: the Swift runtime warns of a leaked continuation. One per Stop or end of a search without the app.

**How sure.** Sure that it waits; harmless at today's numbers.

**Smallest fix.** Wrap the call in `withTimeoutOrNull` of a few seconds on Android, and in a task that is cancelled in `finish` on the iPhone.

## Already known, not repeated

- On Xiaomi, vivo, Oppo and realme a swipe from Recents often acts as force stop, and no job runs until the app is opened (open line of 27 Dec).
- Whether Samsung and Xiaomi show our bin and set `IS_FAVORITE` (open line of 27 Dec).
- On Android 13 and later, a person who never allowed notices gets no notification for the search behind other apps, so no Stop outside the app; it shows only in Android's list of active apps. Track A tried and logged it (A43, 27 Dec), and the owner decides about the third kind of notice.

## What held

Each call through the bridge, path by path:

| Call | Exactly one answer? |
| --- | --- |
| `PhoneApi` and `VideoPhoneApi`: list, content key, preview | Yes. On `Dispatchers.IO` (at most four at a time); a deleted, damaged or no longer shared file gives null; anything else becomes an error, once, through the generated catch. Cursors are closed with `use`. |
| `requestPermission` (Android) | Yes. Two calls share one question; an interrupted question (empty results, as when another question is open) ends it; a screen gone for good ends it (`detach(true)`). Rotation does not recreate the activity (`configChanges` in the app's manifest); if it ever did, the answer goes to the new activity and its listener. A closed question is not taken for a refusal (`photo_access.dart`). |
| `BinApi` (Android) | Yes. One question at a time behind a mutex; no screen means "no answer"; a screen gone for good means "no answer"; a thrown request is an error that Dart turns into "no answer" (`bin.dart:_ask`). Images that are no longer there are left out before `createDeleteRequest`. Only the late yes above is open. |
| `TextApi`, `SafetyApi` (callbacks) | Yes. Each call runs once on a worker inside `runCatching`, which catches everything including running out of memory, and answers on the main thread with `main.post`. Bitmaps are recycled in `finally`, decoded at a reduced size (`ImageDecoder.setTargetSize`), drawn into one reused square for ML Kit. A zero-byte, damaged or vanished image gives null; one no longer shared gives an error that Dart treats as "not looked at", never as "nobody there". |
| `ReminderPhoneApi` | Yes. The notice question is shared and ended like the photo question. A notice without permission is dropped by Android, not thrown. |
| `LaterSearchApi`, `ClosedSearchApi`, `FestivalCheckApi`, `BehindPhoneApi` | Yes. Synchronous answers; the work they start is posted for later, so the answer goes back first. `takeTurn` waits at most about eleven seconds for a search without the app (`LONGEST_WAIT` plus `LAST_CHANGE`). |
| `IphoneApi`, `IphoneVideoApi` | Yes. `requestImage` with `.highQualityFormat` and `.fastFormat` answers once each (no `.opportunistic`, so no degraded first picture); `requestData` and `requestAVAsset` answer once; nothing allows the network, so an image only in iCloud is read from its smaller copy on the phone and its camera details count as unknown (`fileWasRead`). A cancelled delete is "no", any other error "no answer". |

Background work on Android: the search behind other apps is a `dataSync` service, declared with its type and both permissions, started with `startService` only while a window of the app is visible, and brought to the front inside a `try` that catches Android 12's refusal; it is never `startForegroundService`, so no five-second rule can end the app. `onTimeout` (Android 15) leaves in time. The wake lock has a ten-minute limit and is let go when the search rests. The receiver for the charger listens to a system broadcast only, which Android 14 allows without a flag. Jobs are persisted with the boot permission, reuse fixed ids, end two minutes before Android's ten, and hand over to the next slice. When the process is killed mid-job, the persisted job runs again on the next charge.

Background work on iPhone: the task is registered in `didFinishLaunching`, once, with its identifier in `Info.plist`; the app's own search gets its seconds with `beginBackgroundTask` and gives them back; the database lives in the app's own folder, not in a shared one, so iOS does not end a suspended app for a held lock. Vision is moved to the processor while the person is elsewhere.

Not judged, because it needs a phone: memory on a ₹15,000 phone with two engines at once (the app's and the festival check's), and an iPhone original of 50 to 100 MB (ProRAW), which `PhotoReader.open` reads whole into memory, twice for the second look.

This review does not replace a test on a real phone of each maker.
