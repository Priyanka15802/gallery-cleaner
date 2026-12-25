# The store pack, as a reviewer (C5)

25 December 2026

**Summary.** The store pack is careful work. Every text fits both stores' limits in both languages, the pictures have the right sizes and formats, the in-app product texts fit, and the forms' answers on data safety, app privacy, ads, age rating and the one non-consumable product agree with the current help pages. The problems are mostly in the app around the pack, not in the pack's words. Five of them would stop or reject a submission today. (1) The iPhone app has no photo purpose string, so App Store Connect refuses the upload, or the app closes when it asks for photos. (2) Neither app shows a privacy policy inside the app, and both stores now ask for one there. (3) The Android manifest asks for no photo permission at all, although the forms describe `READ_MEDIA_IMAGES`. (4) Google allows broad photo access only to apps that "manage and maintain" the whole library, so the declaration should use those words. (5) The calendar: a personal Google account needs a 14-day closed test with 12 testers, the real release key is only made on 4 January, and the name waits for a lawyer. Production on Google Play is therefore late January at the earliest. Below are 21 risks, worst first, then what was checked and is fine, then a character count for every limited field.

How this was checked: every file under `store/` was read (`README.md`, `words/`, `ready/` with the forms and the reviewer notes) and the screenshots were opened. Also read: the Android manifests, `build.gradle.kts`, the iOS `Info.plist` and project settings, `pubspec.yaml` and its lock file, and the settings and Pro screens, only to test what the forms claim. Nothing under `packages/engine` was opened, so anything that the engine will add to the merged manifest was not seen. The help pages were read on 24 and 25 December 2026, India time. Where a page shows no date, this file says so.

## Risks, worst first

### 1. iPhone: no photo purpose string, so the upload is refused or the app closes (blocks submission)

- **Where:** `apps/app/ios/Runner/Info.plist`. The key `NSPhotoLibraryUsageDescription` is missing (it would go after line 33). The app also has no Hindi `InfoPlist.strings` or string catalogue, although lines 17–21 list `hi`. `store/ready/forms/app_store_forms.md` line 45 already says it is missing (task B8).
- **What is wrong:** When the PhotoKit engine (A10) is linked in, an upload without the key is refused by App Store Connect, and an app that asks for photos without it is closed by iOS. A reviewer sees the crash at the first step.
- **The rule:** App Review Guidelines 5.1.1(ii): purpose strings must "clearly and completely describe your use of the data". https://developer.apple.com/app-store/review/guidelines/ (last updated 16 October 2026).
- **Fix:** In B8, add `NSPhotoLibraryUsageDescription` with the English `permissionWhy` sentence, and add `hi.lproj/InfoPlist.strings` (or an `InfoPlist.xcstrings`) with the Hindi one, as in `app_store_forms.md` lines 47–49. Then look at the system prompt on a phone set to Hindi.

### 2. No privacy policy inside the app, which both stores require (rejection on both)

- **Where:** `apps/app/lib/l10n/app_en.arb` lines 336–345 (the settings keys) and `apps/app/lib/src/screens/settings_screen.dart`. Settings has language, text size, licences, about and version, but no privacy policy. The forms give only store-field URLs (`google_play_forms.md` line 34, `app_store_forms.md` line 18).
- **What is wrong:** Both stores want the policy in the store field and also reachable inside the app.
- **The rules:**
  - Apple 5.1.1(i): "All apps must include a link to their privacy policy in the App Store Connect metadata field and within the app in an easily accessible manner." https://developer.apple.com/app-store/review/guidelines/ (last updated 16 October 2026).
  - Google User Data policy: a link in Play Console and "a privacy policy link or text within the app itself". The policy must be on an active public URL that is not geofenced and not a PDF, must be labelled as a privacy policy, and must name the developer entity from the listing or the app. https://support.google.com/googleplay/android-developer/answer/10144311 (no date shown).
- **Fix:** Add a "Privacy" row in Settings that shows the policy text inside the app, in both languages. This is the easiest choice, and it keeps the app free of internet access. Use the same words as `privacy.html` on the website, and add a line with the web address. Make sure the web policy names the developer exactly as the store listing does.

### 3. The Android manifest asks for no photo permission, although the forms say it does

- **Where:** `apps/app/android/app/src/main/AndroidManifest.xml` lines 1–48 hold no `<uses-permission>` at all. `store/ready/forms/google_play_forms.md` line 56 says "The app asks for `READ_MEDIA_IMAGES`". The release manifest only removes `INTERNET`.
- **What is wrong:** As things stand, the release app cannot read the gallery on any Android version. The engine is joined in B8, and its plugin manifest may bring permissions in, but that part was not opened. The minimum set for Android 11 to 16 is:
  - `READ_EXTERNAL_STORAGE` with `android:maxSdkVersion="32"`, for Android 11 and 12;
  - `READ_MEDIA_IMAGES`, for Android 13 and later;
  - `READ_MEDIA_VISUAL_USER_SELECTED`, so that "selected photos only" on Android 14 and later works as the descriptions promise ("You can also share only some of them").
  - Not `READ_MEDIA_VIDEO`, `ACCESS_MEDIA_LOCATION` or `MANAGE_EXTERNAL_STORAGE`.
- **The rule:** Google's Photo and Video Permissions policy, below. Apps must also make "a reasonable effort to accommodate users who do not grant broad access". https://support.google.com/googleplay/android-developer/answer/14115180 (no date shown; full compliance from 28 May 2025).
- **Fix:** Add the three permissions above in the app's manifest, or check that the engine's manifest adds exactly these. Then run `aapt2 dump permissions` on the release build and compare with the forms. Make that dump part of `tool/check_no_internet.sh`, so the forms and the build cannot drift apart.

### 4. Broad photo access on Google Play: say it in the policy's own words

- **Where:** `store/words/shared.json` lines 2–3 (`photoReason`, `photoReasonLong`), used in `google_play_forms.md` lines 58 and 62 and in both reviewer notes.
- **What is wrong:** The policy names one eligible kind of app: apps whose core function is "managing and maintaining all of users' photos/videos (such as 'gallery apps')". A gallery cleaner fits, because finding copies needs every image and the app moves, restores and empties the bin. But "cleaner" and "duplicate finder" are not named anywhere, so the declaration has to make the case itself. Today's text explains the picker well but never uses the policy's words. Reviewers check declarations against the policy text.
- **The rules:**
  - https://support.google.com/googleplay/android-developer/answer/14115180 (no date shown): apps targeting Android 13+ "may only request" `READ_MEDIA_IMAGES` when system pickers are not sufficient for core functionality; "Apps whose core functionality revolves around broad access to Photos and Videos may use the permissions"; apps without such a core use must remove the permissions.
  - https://support.google.com/googleplay/android-developer/answer/16935362 (no date shown; newest dated entry 29 October 2026) repeats this.
  - https://support.google.com/googleplay/android-developer/answer/9888170 (no date shown; says "Changes are coming to this article"): photos may be accessed only "for purposes directly related to app functionality", and occasional needs should use the picker.
- **Fix:** Rewrite `photoReason` along these lines, keeping it true to the app:
  > The app's core purpose is to manage and maintain the person's whole photo library. It finds forwarded images and exact copies among all images on the phone, and the person moves the ones they choose to the system bin, brings them back, or empties the bin. Finding copies means comparing every image with every other, so they cannot be picked in advance with the photo picker: finding them is the work the app does. Images are read only on the phone, and the app has no internet permission. If the person shares only some photos, the app works on just those.

  Keep the one-minute video plan (`google_play_forms.md` line 64). If Google asks, it is the strongest evidence.

### 5. Calendar: Google Play production is late January at the earliest

- **Where:** `store/README.md` lines 7 and 41; `google_play_forms.md` lines 104–108; `tool/TEST_KEY.md` ("The real release key is made on the owner's Mac on 4 January").
- **What is wrong:** A personal account made after 13 November 2023 needs a closed test with at least 12 testers who stay opted in for 14 days in a row. Only then can it apply for production, and that review "usually takes seven days or less". Three things stack up. The first upload fixes the app id. The README says not to upload until the name is settled. And the release key does not exist until 4 January. If the closed test starts on 4 January, with all 12 testers opted in that day, the earliest application is 18 January, and production follows around 25 January. Testers who leave and rejoin start their 14 days again.
- **The rule:** https://support.google.com/googleplay/android-developer/answer/14151465 (no date shown).
- **Fix:** This is the owner's decision; these are the options. Settle the name first. Make the private upload key as soon as the name is settled, rather than on 4 January. Have the 12 testers' Google accounts ready before the first upload (C8 pack). Alternatively, a company account (organisation) does not have this testing rule, but it costs time to verify.

### 6. The name and a registered trademark

- **Where:** `store/README.md` line 7: "Shuddhi" is a registered trademark for software in India (class 9).
- **What is wrong:** A listing can be taken down after a complaint, at any time after launch. The app id `app.shuddhify.gallery` cannot change after the first upload, so a forced rename later means a new app, with no reviews and no buyers carried over.
- **The rules:** Apple 5.2.1: "Don't use protected third-party material such as trademarks … without permission", and apps "should be submitted by the person or legal entity that owns or has licensed the intellectual property". https://developer.apple.com/app-store/review/guidelines/ (last updated 16 October 2026). Google's metadata policy also forbids using a brand without permission: https://support.google.com/googleplay/android-developer/answer/9898842 (no date shown).
- **Fix:** Already in "Check first". Keep the rule of no upload before the lawyer's answer.

### 7. The descriptions describe an app that is not finished yet

- **Where:** `store/README.md` "Check first" lines 25–28: the app shows a pretend gallery, the iPhone engine (A10) does not exist yet, and text reading on Android (A4) is still open in `docs/TRACK_A.md`. The descriptions promise reading English and Devanagari, exact copies, Kept safe, the WhatsApp folder and so on.
- **What is wrong:** If anything is sent before B8 and A10 are done, reviewers see a demo app, and the listing promises features that are not there.
- **The rules:** Apple 2.1: submissions "should be final versions with all necessary metadata and fully functional URLs", and in-app purchases must be "complete, up-to-date, visible to the reviewer and functional". Apple 2.3.1 forbids marketing features the app does not offer. https://developer.apple.com/app-store/review/guidelines/ (last updated 16 October 2026). Google's metadata policy wants screenshots that "reflect your app's actual experience": https://support.google.com/googleplay/android-developer/answer/9898842 (no date shown).
- **Fix:** Keep the gate. On the day, read each "GOOD TO KNOW" line again beside the real app: iPhone English only, chat files, iCloud deletion.

### 8. Contact details and website: not filled in yet, and the forms cannot be sent without them

- **Where:** `brand/brand.json` has `"supportEmail": ""`. `google_play_forms.md` line 28 says "Email: not filled in yet". `app_store_forms.md` line 25 gives `support.html`, and the site is not live yet (README line 29).
- **What is wrong:** Play needs a contact email on the listing and a working privacy URL. Apple needs a support URL that leads to real contact details.
- **The rules:** Apple: the support URL "must lead to real contact information, such as a legal address, email, or phone number, as local law may require". https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information (no date shown). Google: the privacy policy must be on an "active, publicly accessible" URL that is not geofenced (link in risk 2).
- **Fix:** Fill in `supportEmail`, run `store/make.sh`, and make sure `support.html` and `hi/support.html` show that email. Open all four URLs from a phone on mobile data before sending.

### 9. Release builds are signed with the public test key, and the build is an APK

- **Where:** `apps/app/android/app/build.gradle.kts` lines 51–53 (`release { signingConfig = signingConfigs.getByName("test") }`). The key and its passwords are public in `tool/TEST_KEY.md`. `tool/build_android.sh` line 12 builds `apk --release`.
- **What is wrong:** If a build signed this way is uploaded first, the public key becomes the app's upload key, and anyone could sign updates that Play accepts. Play also takes app bundles (`.aab`) for new apps, not APKs. That comes from general knowledge and was not re-read today.
- **Fix:** Add a `release` signing config that reads the private key from a file outside the repository (for example `key.properties`, git-ignored), used only when that file exists. Build with `flutter build appbundle --release` for upload. Run `tool/check_no_internet.sh` on an APK made from that bundle (`bundletool build-apks --mode=universal`), because the bundle is what Google receives.

### 10. Target API level comes from Flutter's default and is not checked

- **Where:** `apps/app/android/app/build.gradle.kts` line 27: `targetSdk = flutter.targetSdkVersion`. CLAUDE.md says "Target API 36 or later". No script checks it.
- **What is wrong:** Since 31 August 2026, new apps and updates must target Android 16 (API 36) or higher. If Flutter's default were lower, the upload would be refused. Flutter was not installed here, so its default could not be read.
- **The rule:** https://developer.android.com/google/play/requirements/target-sdk (last updated 22 December 2026).
- **Fix:** Set `targetSdk = 36` (and `compileSdk = 36` or higher) explicitly, or add a check in `tool/` that `aapt2 dump badging` shows `targetSdkVersion:'36'` or higher on the release build.

### 11. The reviewers may find nothing to clean

- **Where:** `store/ready/forms/notes_for_apple.txt` line 6 and `notes_for_google.txt` line 6 ask the reviewer to save greeting cards themselves.
- **What is wrong:** A review device usually has an empty or stock gallery. If the reviewer skips step 1, every shelf is empty, and Apple rejects with "we were unable to review" under 2.1. The app has no internet, so it cannot bring its own samples.
- **The rule:** Apple 2.1, link above (last updated 16 October 2026).
- **Fix:** Put 15–20 made-up sample cards on the website (for example `review.html`, with no real people or documents): good morning cards in English, one with Hindi, a festival card, one exact pair. Add its address as step 1 in both notes ("Open this page on the device and save the images"). Apple also lets you attach a short screen recording in the review notes. Record one with the same pretend images.

### 12. Data safety "No" holds only while the app truly has no internet (ML Kit)

- **Where:** `google_play_forms.md` lines 48–52. `docs/TRACK_A.md` line 17 (A4: ML Kit's bundled Latin and Devanagari text reading; leave `ACCESS_NETWORK_STATE` if a library asks). `docs/DECISIONS_A.md` line 23 (ML Kit face detection).
- **What is wrong:** ML Kit's own disclosure says it collects, for bundled features, per-installation identifiers, device and app information, performance metrics and error codes, "Collected: yes", for diagnostics and analytics. The form's "No" is true only because the release build has no `INTERNET` permission, so nothing can leave. The debug and profile manifests add `INTERNET`, which is fine for testing. If any release build ever ships with it, the Data safety form becomes false. Also, if `ACCESS_NETWORK_STATE` stays, the store's permission list shows "view network connections". That is harmless, but a reader may ask about it, given "does not even have permission to use the internet".
- **The rules:**
  - Data safety: collection means "transmitting data from your app off a user's device"; "User data accessed by your app that is only processed locally on the user's device and not sent off device does not need to be disclosed"; data sent by "libraries and/or SDKs" counts. https://support.google.com/googleplay/android-developer/answer/10787469 (no "last updated" stamp; newest changelog entry 5 December 2023).
  - https://developers.google.com/ml-kit/android-data-disclosure (last updated 15 July 2026).
- **Fix:** Keep `check_no_internet.sh` blocking on every release build, run on the bundle as in risk 9. Remove `ACCESS_NETWORK_STATE` unless A4's 30-minute test shows ML Kit needs it. Keep ML Kit out of the iPhone app (already planned in A10), because iOS cannot remove internet access, and Apple's privacy label would then need ML Kit's data.

### 13. Apple may question full photo access

- **Where:** `app_store_forms.md` lines 51–53; `notes_for_apple.txt` line 15.
- **What is wrong:** Apple now says to use the out-of-process picker "where possible". The reason in the notes is good. Apple may still ask, and that adds a review round.
- **The rule:** Apple 5.1.1(iii): "Where possible, use the out-of-process picker or a share sheet rather than requesting full access to protected resources like Photos". 5.1.1(iv): respect the person's choice. https://developer.apple.com/app-store/review/guidelines/ (last updated 16 October 2026).
- **Fix:** Nothing to change in the words. Make sure the iPhone app really works under "Limited access" and after "Don't allow": it shows a way to Settings and does not block or nag. Then the reviewer can see it.

### 14. iPhone: no privacy manifest for the app's own code

- **Where:** No `PrivacyInfo.xcprivacy` under `apps/app/ios/Runner`.
- **What is wrong:** Since spring 2024, an upload that uses a "required reason" API without an approved reason in a privacy manifest gets a notice, and Apple has said it will refuse such uploads. Flutter and the plugins bring their own manifests. The app's own Swift (A10) may use such APIs, for example file timestamps or free disk space for the "space" figures.
- **The rule:** https://developer.apple.com/news/?id=r1henawx (posted 7 December 2023).
- **Fix:** Add `Runner/PrivacyInfo.xcprivacy` with `NSPrivacyTracking` false, no tracking domains, no collected data types, and a reason for each required-reason API that A10's code calls. Check the warning email after the first TestFlight upload.

### 15. iPhone: export compliance asked for every build

- **Where:** `apps/app/ios/Runner/Info.plist` has no `ITSAppUsesNonExemptEncryption`. `app_store_forms.md` lines 69–71 answer "none".
- **What is wrong:** This won't cause a rejection, but each build waits in App Store Connect until someone answers the encryption question. That can hold a TestFlight build overnight while the owner is away. (General knowledge; not re-read today.)
- **Fix:** Add `<key>ITSAppUsesNonExemptEncryption</key><false/>` to `Info.plist`.

### 16. "Best copy": a word the project forbids

- **Where:** `store/ready/app_store/english/description.txt` line 16 and `store/ready/google_play/english/full_description.txt` line 16 ("The best copy of each image stays."). The Hindi descriptions say the same on line 16 ("सबसे अच्छी कॉपी"). The app string `copiesNote` (`app_en.arb` line 81) shows in screenshot `1_shelves.png`, and `whyBestCopy` is on line 157.
- **What is wrong:** CLAUDE.md lists "best" under "Never". The store rule is narrower: Google forbids ranking words in the title, icon and developer name, and "deceptive claims such as 'best game ever'" (https://support.google.com/googleplay/android-developer/answer/9898842, no date shown). So this is a small store risk but a clear breach of the project's own rule.
- **Fix:** "Exact copies. One copy of each image always stays." In Hindi: "एक जैसी कॉपी। हर तस्वीर की एक कॉपी हमेशा बनी रहती है।" Change `copiesNote` and `whyBestCopy` the same way (Track B), then run `store/make.sh` so the screenshots follow.

### 17. "It never ticks a photo you took with your phone's camera" is an absolute promise

- **Where:** Line 3 of all four descriptions (English and Hindi, both stores).
- **What is wrong:** On iPhone, and for camera photos that were edited or have lost their camera details, the guard depends on metadata that can be missing. The description already says elsewhere that "No app gets every image right". If a reviewer or a user meets one exception, line 3 is a false claim.
- **The rule:** Apple 2.3.1, accurate metadata; Google metadata policy, no misleading claims (links above).
- **Fix:** "It is built never to tick a photo you took with your phone's camera." Hindi: "आपके फ़ोन के कैमरे से ली गई फ़ोटो यह अपने आप न चुने, ऐसा इसे बनाया गया है।" Or keep the line and measure it on the owner's phone on 2 January.

### 18. A third-party brand in the Google description

- **Where:** `store/ready/google_play/english/full_description.txt` line 36 and `hindi/full_description.txt` line 36 ("for example in WhatsApp").
- **What is wrong:** It is a factual mention, not a logo or a claim of partnership, so the risk is low. But Google's metadata policy warns against using a brand without permission, and a reviewer may read the app as tied to that brand.
- **The rule:** https://support.google.com/googleplay/android-developer/answer/9898842 (no date shown).
- **Fix:** Optional: "…it may no longer open in the chat app. Your messages stay." The Apple description already avoids the name.

### 19. iPhone allows landscape, but the screens and pictures are portrait

- **Where:** `apps/app/ios/Runner/Info.plist` lines 62–66 allow landscape left and right on iPhone.
- **What is wrong:** If a screen breaks or clips in landscape, a reviewer who turns the phone sees it. The large text sizes for older users make that more likely.
- **Fix:** If landscape was not designed, keep only `UIInterfaceOrientationPortrait`. Do the same on Android with `android:screenOrientation="portrait"`, or test both.

### 20. 16 KB memory pages from 1 February 2027

- **Where:** The Android release build with ML Kit's native libraries (A4, faces).
- **What is wrong:** This does not affect the first release. But from 1 February 2027, updates to apps targeting API 35 or later that do not support 16 KB page sizes cannot be released. The first bug-fix update after launch would hit it.
- **The rule:** https://developer.android.com/guide/practices/page-sizes (last updated 9 December 2026).
- **Fix:** Check the release bundle once with Android Studio's APK Analyzer (alignment of `.so` files) and keep ML Kit at current versions.

### 21. The forms' "where these answers come from" lists need small corrections

- **Where:**
  - `store/ready/forms/google_play_forms.md` line 115 points to answer 16935362 for the photo permission. The policy itself is answer 14115180.
  - Line 119 says Google's help does not describe the photo form. Answer 16935362 now describes declarations (which feature needs it, and why the picker is not enough).
  - `app_store_forms.md` line 27 calls the 6.9-inch set the main one. Apple's page now names the "medium" (6.3-inch, 1206 × 2622) set as the required one and the 6.9-inch set as optional. Both sets are in the pack, so nothing is missing.
- **Fix:** Update the source lines in `store/words/forms/` and run `make.sh`.

## Checked and fine (no need to check again)

- **Lengths:** All limited fields fit, in both languages (table below).
  - Google: title ≤ 30, short description ≤ 80, full description ≤ 4,000 (https://support.google.com/googleplay/android-developer/answer/13393723 and 9898842; no dates shown). One-time product title ≤ 55 (25 recommended) and description ≤ 200 (https://support.google.com/googleplay/android-developer/answer/1153481; no date shown).
  - Apple: name and subtitle ≤ 30 (https://developer.apple.com/help/app-store-connect/reference/app-information/app-information; no date shown). Promotional text ≤ 170, description ≤ 4,000, keywords ≤ 100 **bytes** (platform-version-information page; no date shown). In-app purchase display name 2–30 and description ≤ 45 (https://www.developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information; no date shown).
- **Google graphics** (https://support.google.com/googleplay/android-developer/answer/9866151; no date shown):
  - Icon: 512 × 512, 32-bit PNG with alpha, 132 KB (limit 1,024 KB).
  - Feature graphic: 1024 × 500, 24-bit PNG without alpha.
  - Phone screenshots: 6 per language, 1080 × 1920 (9:16), PNG without alpha. That meets the "at least four screenshots at a minimum of 1080 px" needed for recommendations.
  - Tablet and foldable screenshots are optional.
- **Apple screenshots** (https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications; no date shown): 1206 × 2622 is an accepted 6.3-inch size, and 1320 × 2868 an accepted 6.9-inch size. Six per set, 1–10 allowed, PNG without alpha. The app is iPhone only (`TARGETED_DEVICE_FAMILY = 1`), so no iPad pictures are needed. Pictures for the folding iPhone become required only from April 2027, for builds made with the iOS 27.1 SDK. The App Store icon `icon_1024.png` is 1024 × 1024 RGB without alpha.
- **Screenshot content:**
  - The pictures show real screens with pretend images.
  - They contain no prices, no ranking words, no religious sign, no real people and no real documents.
  - Captions are short.
  - The pre-permission screen's button says "Continue", not "Allow", which is what Apple expects of a pre-prompt.
  - Apple 2.3.3 ("show the app in use") and 2.3.8 (suitable for 4+) are met.
- **Apple localisations:** Apple has no English (India); its English options are Australia, Canada, U.K. and U.S. Hindi is supported. So "English (U.K.) first, then Hindi" is right (https://developer.apple.com/help/app-store-connect/reference/app-store-localizations/; no date shown).
- **Apple keywords:** 98 of 100 bytes in English and 90 of 100 bytes in Hindi. Neither repeats the app's name or names another app or company, as the rule asks. Hindi letters take 3 bytes each, so add Hindi keywords with care.
- **App privacy (Apple):** "No data collected" fits the definition: data "processed only on device is not 'collected'", and payment entered outside the app "is not collected". Correct only while the iPhone app uses Apple's Vision and not ML Kit, as the form already warns. https://developer.apple.com/app-store/app-privacy-details/ (no date shown).
- **Data safety (Google):**
  - "No" fits the definitions, with the condition in risk 12.
  - The form must still be filled in, and a privacy policy given, even when nothing is collected.
  - Google Play Billing's payment details need no disclosure when the app never sees them.
  - Source: https://support.google.com/googleplay/android-developer/answer/10787469.
- **In-app purchase:**
  - The product is a non-consumable, `pro_lifetime`, and the ID follows Google's rules (lowercase, underscores) and Apple's.
  - "Restore purchase" exists on the Pro screen (`pro_screen.dart` line 98) and in Settings (`settings_screen.dart` line 49 onwards), as Apple 3.1.1 asks.
  - No price appears in any name, subtitle or screenshot (Apple 2.3.7).
  - `in_app_purchase_android` 0.5.5 uses Play Billing Library 9.1.0. Versions 8 and 9 are the supported ones now: https://developer.android.com/google/play/billing/deprecation-faq (last updated 21 December 2026).
- **Not used, so nothing to declare:** `MANAGE_EXTERNAL_STORAGE`, `READ_MEDIA_VIDEO`, the advertising ID, location and contacts. Videos are rightly left out of the texts, because Pro does not have them yet. When videos come, `READ_MEDIA_VIDEO` needs its own declaration.
- **Metadata wording:**
  - No emoji, no ALL CAPS in titles, no "#1", "free", "new", "top" or prices in any title.
  - No testimonials.
  - No unmeasured numbers.
  - "Images in the bin still take up space" is said honestly on both stores.
  - The section headings in capitals (HOW IT WORKS and so on) are inside the description, not the title, and are not keyword lists.
- **Age rating and target audience:** The answers fit both questionnaires as they stand. Apple's list includes the newer questions (age assurance, medical information). 18+ on Google keeps the app out of the Families rules.
- **Minimum Android version:** `minSdk = 30` matches "Android 11 or later" in the descriptions.
- **The forms match `words/`:** `ready/forms` differs from `words/forms` only by the filled-in marks.

## Character counts

Counted as Unicode code points with the trailing line break removed. Apple keywords are also given in UTF-8 bytes, because Apple measures them in bytes. Hindi has no characters outside the basic plane, so UTF-16 units equal code points here.

| Store | Field | Limit | English | Hindi |
| --- | --- | --- | --- | --- |
| Google Play | Title | 30 | 26 | 24 |
| Google Play | Short description | 80 | 70 | 71 |
| Google Play | Full description | 4,000 | 2,439 | 2,408 |
| Google Play | Pro title (one-time product) | 55 (25 advised) | 3 | 4 |
| Google Play | Pro description | 200 | 123 | 117 |
| App Store | Name | 30 | 26 | 24 |
| App Store | Subtitle | 30 | 27 | 27 |
| App Store | Promotional text | 170 | 163 | 149 |
| App Store | Description | 4,000 | 2,507 | 2,522 |
| App Store | Keywords | 100 bytes | 98 chars, 98 bytes | 32 chars, 90 bytes |
| App Store | Pro display name | 2–30 | 3 | 4 |
| App Store | Pro description | 45 | 29 | 37 |

Not limited by either store, for reference: reviewer notes for Apple 1,616 and for Google 1,489 characters. Screenshot descriptions (`picture_descriptions.txt`) are 61–128 characters each in English and 64–109 in Hindi.

Closest to a limit: English promotional text (163 of 170), English keywords (98 of 100 bytes) and Hindi keywords (90 of 100 bytes). A longer name after the lawyer's answer will not touch these, but a new keyword will.
