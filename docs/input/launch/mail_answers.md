# C24: Answers for the support address

26 December 2026. Track C.

Short replies to the ten mails that will probably reach the support address first, in English and Hindi. Each reply says only what the app on `main` does today.

## How to use them

- **Before any of this works:** `brand/brand.json` has no `supportEmail` and no `ownerName` yet, so nobody can write to us today (claims.md F3). **[Owner: open the support mailbox and choose the name to sign with.]** Until then, these are drafts.
- Start with "Hello," / "नमस्ते," and end with "[owner's name], Tidymento" / "[owner's name], टाइडीमेंटो". The greeting and sign-off are not counted in the word limits.
- Reply in the language of the mail. Change a word or two so the reply fits the person. Never paste a reply without reading their mail first.
- Ask people never to send photos of documents or anything private. A description in words is enough.
- Never promise a refund, a date for a language or a feature, or anything the app does not do. Never argue, and never blame the person.
- **Price:** no reply names it, so none waits for the price. Once it is set in both consoles, reply 5 may say what was paid, if it helps.

## How these were checked

- **App:** `main` at `7f55d28` ("B29b: say how many images there are and how many came from chats", #106), read in this branch. The "Checked against" line under each reply gives the files and lines that prove it. It is for us and is not part of the mail.
- **Button and screen names:** copied from `apps/app/lib/l10n/app_en.arb` and `app_hi.arb` as they are today, for example "Move to bin" / “बिन में डालें”, "Bin" / “बिन”, "Bring all back" / “सब वापस लाएँ”, "Go one by one" / “एक-एक करके देखें”, "Keep" / “रखें”, "Restore purchase" / “पहले ख़रीदा प्रो फिर से पाएँ”, "Take a look" / “आप देख लीजिए”, "Kept safe" / “सुरक्षित रखी गईं”. The settings button at the top of "Your forwards" is a gear icon whose name is "Settings" / “सेटिंग”. The iPhone steps use the app's own Hindi, "तस्वीर (Photos) ऐप". hindi.md item 21 says a Hindi iPhone may call it “तस्वीरें”; that is still to be checked on a real iPhone.
- **Refunds:** from Google's and Apple's own help pages, read on 25 December 2026 through a fetch tool that served copies stored on 18 December (Google) and 23 December 2026 (Apple). Read them again before launch.
  - Google Play Help, "Request a refund on Google Play": https://support.google.com/googleplay/answer/15574897
  - Google Play Help, "Apps, games, & in-app purchases (including subscriptions) refund policies": https://support.google.com/googleplay/answer/15574908
  - Apple Support, "Request a refund for apps or content that you bought from Apple": https://support.apple.com/en-us/118223
- **Words:** CLAUDE.md "Never" list and PRODUCT.md ("images" for forwards, "photos" for the person's own, no unmeasured times). Hindi follows `docs/input/hindi.md`: आप, बिन में डालना, चुनाव हटाना, छूना/दबाना, बिन ख़ाली करना.
- **Length:** each English reply is 90 words or fewer. Hindi replies have more words for the same meaning and stay close to the English.

**Totals:** 10 replies. 5 have a line for the owner (1, 4, 5, 9, 10), and all ten need the support address. Replies that say something people will not like: 1, 2, 4, 5, 7, 8 and 10 (listed at the end).

---

## 1. An image is gone

**Likely mail:** "Since I used your app, a photo is missing. Did the app delete it?"

**English**

Sorry for the worry. The app deletes nothing by itself: an image goes to your phone's bin only after you tap "Move to bin" and your phone asks you too. On Android, open the app, tap "Bin" at the top, then "Bring all back", or tap just the images you want. On iPhone, open Photos, under Utilities open Recently Deleted, tap Select, choose the image and tap Recover. This works for 30 days, until the bin is emptied. Can't find it? Reply and tell us when it went missing.

**Hindi**

चिंता के लिए माफ़ कीजिए। ऐप अपने आप कुछ नहीं हटाता: तस्वीर फ़ोन के बिन में तभी जाती है जब आप “बिन में डालें” दबाते हैं और फ़ोन भी आपसे पूछता है। एंड्रॉइड पर ऐप खोलें, ऊपर “बिन” दबाएँ, फिर “सब वापस लाएँ”, या सिर्फ़ अपनी तस्वीरें छूकर चुनें। आईफ़ोन पर तस्वीर (Photos) ऐप में यूटिलिटी (Utilities) के अंदर ‘हाल ही में डिलीट किए गए’ (Recently Deleted) खोलें, ‘चुनें’ (Select) दबाकर तस्वीर चुनें और ‘रिकवर करें’ (Recover) दबाएँ। यह 30 दिन तक, बिन ख़ाली होने से पहले तक हो सकता है। न मिले, तो बस जवाब में बताइए कि तस्वीर कब से नहीं दिख रही।

**[Owner: what we say when the bin was emptied or the 30 days have passed. Then neither the app nor we can bring the image back. Decide whether to say only that, or also to suggest a backup the person may have, such as Google Photos or iCloud, which is not our app.]**

Checked against: `apps/app/lib/src/screens/review_screen.dart:80-119` (Pro check, then the confirm sheet, then `moveToBin`); `packages/contracts/lib/src/models.dart:120-126` (the only rule for ticking in advance); `packages/engine/android/src/main/kotlin/app/shuddhify/engine/Bin.kt:60`, `:63` (the phone's own move and restore requests); `apps/app/lib/src/screens/shelves_screen.dart:104-118` (Bin at the top); `apps/app/lib/src/widgets/bin_panel.dart:180-202` (Bring all back, or the tapped ones), `:384-390` (iPhone steps); `app_en.arb:124`, `:219`, `:309-313`, `:317-318`; `packages/engine/lib/src/bin/bin.dart:14-15` (only images this app moved), `:32` (30 days, set by the phone: claims.md C2, check on a phone). The app's Bin no longer lists images moved before "Erase this app's data" or a reinstall (`app_en.arb:440`), which is why the reply does not say "if it is not there, the app did not move it".

## 2. The wrong image was ticked

**Likely mail:** "Your app ticked a photo of my family. I almost lost it."

**English**

Thank you for telling us, and sorry. A tick is only a suggestion: nothing moves until you tap "Move to bin" and say yes. Tap the image to untick it. If it already went, bring it back from the bin (Android: "Bin" in the app; iPhone: Photos, Recently Deleted, Recover). So it is not suggested again, hold it to see it larger and tap "Always keep". After you leave that view, the app cannot undo it. On "Exact copies" the largest copy stays anyway. To keep another copy as well, mark it as a favourite in your gallery app. Please tell us in words what kind of image it was, without the picture.

**Hindi**

बताने के लिए धन्यवाद, और माफ़ कीजिए। चुनी हुई तस्वीर सिर्फ़ एक सुझाव है: जब तक आप “बिन में डालें” दबाकर हाँ नहीं कहते, कुछ नहीं हटता। तस्वीर छूकर उसका चुनाव हटा दें। अगर वह चली गई हो, तो बिन से वापस ले आएँ (एंड्रॉइड: ऐप में “बिन”; आईफ़ोन: Photos, Recently Deleted, Recover)। ऐप उसे फिर न सुझाए, इसके लिए उसे दबाए रखकर बड़ी करें और “हमेशा रखें” दबाएँ। वह पेज बंद होने के बाद ऐप इसे पहले जैसा नहीं कर सकता। “एक जैसी कॉपी” में सबसे बड़ी कॉपी वैसे भी बनी रहती है। कोई और कॉपी भी रखनी हो, तो उसे अपनी गैलरी ऐप में पसंदीदा (Favourite) बना दें। हो सके तो शब्दों में बताइए कि तस्वीर किस तरह की थी। तस्वीर न भेजें।

Checked against: `apps/app/lib/src/state/review_controller.dart:116-119` (tap to tick or untick), `:130-137` ("Go one by one" shows what is neither ticked nor kept), `:144-160` (keep; "The contract has no way back from this"); `review_screen.dart:172-183` (keeps are saved when the one-by-one view closes; until then "Undo" works, `swipe_screen.dart:431`), `:386` ("Go one by one"); `swipe_screen.dart:409` ("Keep"); `app_en.arb:124`, `:132-135`, `:139` ("We will not suggest it again"), `:207`. Swiping right also keeps (`app_en.arb:133`); the reply names the button because a swipe is harder to explain.

## 3. The search takes too long

**Likely mail:** "It has been looking for ages and is still not done. Is it stuck?"

**English**

It is not stuck. The app reads every image itself, on your phone, so a big gallery takes a while the first time. Images from chats come first. You don't have to wait: when the card at the top says "Your first … are ready", tap "See them" and clear those meanwhile. The screen stays on while "Your forwards" is open. If you close the app, the search can go on by itself while your phone charges. If you pressed "Stop", tap "Continue" to go on.

**Hindi**

ऐप अटका नहीं है। वह हर तस्वीर आपके फ़ोन में ही ख़ुद देखता है, इसलिए बड़ी गैलरी में पहली बार कुछ समय लगता है। चैट से आई तस्वीरें पहले देखी जाती हैं। आपको रुकने की ज़रूरत नहीं: जब ऊपर “आपकी पहली … तस्वीरें तैयार हैं” दिखे, तो “तस्वीरें देखें” दबाएँ और खोज चलते-चलते उन्हें बिन में डाल दें। “आपके फ़ॉरवर्ड” खुला रहे, तो स्क्रीन बंद नहीं होती। ऐप बंद करने पर भी, जब फ़ोन चार्ज हो रहा हो, खोज अपने आप आगे चल सकती है। अगर आपने “रोकें” दबाया था, तो “जारी रखें” दबाएँ, खोज वहीं से आगे बढ़ेगी।

Checked against: `apps/app/lib/src/screens/shelves_screen.dart:132-133` (`ScreenOn` while the scan runs and the page is in front), `:303-311` (the first card), `:316-323` ("Still looking, images from chats first", and the charging line), `:328-333` (Stop), `:344-354` (Continue); `apps/app/lib/src/state/scan_controller.dart:17-22`, `:108-128` (the first card: a free shelf with 50 ticked images, or 10 after a minute; shown only before the first clean); `widgets/first_win.dart:175`, `:188`; `packages/engine/android/src/main/kotlin/app/shuddhify/engine/LaterSearch.kt:63-67` and `packages/engine/ios/engine/Sources/engine/LaterSearch.swift:64-71` (search while charging, both phones; the phone decides when); `app_en.arb:20`, `:41`, `:49-50`, `:63-66`. No time is promised, because none has been measured on a ₹15,000 phone. On iPhone the later search does not run if Background App Refresh is off for the app (`LaterSearch.swift:69-70`); add "keep Background App Refresh on for the app" only if an iPhone user writes, after it has been tried on a real iPhone.

## 4. I paid and Pro is not there

**Likely mail:** "I paid for Pro but the festival shelf still opens the Pro page."

**English**

Sorry about this. The app keeps no record of its own; it asks Google Play or the App Store each time. Check that the phone is online and the store is signed in with the account that paid. Then tap the settings icon at the top of the app, then "Restore purchase". On Android, if you paid by UPI and it says "Your payment is not finished yet", Pro opens when it is. If it says "No earlier purchase was found", reply with the order number from the store's receipt.

**Hindi**

इस परेशानी के लिए माफ़ कीजिए। ऐप प्रो का अपना कोई रिकॉर्ड नहीं रखता, वह हर बार खुलने पर Google Play या App Store से पूछता है। देख लें कि फ़ोन में इंटरनेट चल रहा है और स्टोर में वही खाता है जिससे पैसे दिए थे। फिर ऐप खोलें, ऊपर सेटिंग का निशान दबाएँ और “पहले ख़रीदा प्रो फिर से पाएँ” दबाएँ। एंड्रॉइड पर UPI से पैसे दिए हों और “आपका भुगतान अभी पूरा नहीं हुआ है” दिखे, तो पूरा होते ही प्रो खुल जाएगा। अगर “पहले की कोई ख़रीदारी नहीं मिली” दिखे, तो स्टोर की रसीद वाले ईमेल से ऑर्डर नंबर जवाब में भेज दें।

**[Owner: what we do with an order number. Nothing in the app lets us switch Pro on by hand, and there is no server. We can only look the order up in Play Console or App Store Connect and tell the person what the store says, for example that it was paid from another account, is still pending, or was refunded.]**

Checked against: `apps/app/lib/src/store/phone_store.dart:10-12` ("We keep no copy"), `:16-18` (asks again when the app comes back), `:93-112` (restore), `:128-140` (no answer from the store changes nothing); `apps/app/lib/src/store/pro_counter.dart:87-96` (Android asks Google Play for the account's past purchases; pending only on Google Play, `:113`), `:128-138` (iPhone syncs with the App Store, which may ask the person to sign in); `apps/app/lib/src/screens/settings_screen.dart:259-265` ("Restore purchase" is shown while Pro is not there), `:178-183`; `apps/app/lib/src/screens/shelves_screen.dart:119-122` (the gear icon, "Settings"); `pro_screen.dart:98` (the Pro page has it too); `app_en.arb:362`, `:366-367`. The restore is not yet tried in the stores' test shops (claims.md C8).

## 5. I want my money back

**Likely mail:** "The app is not useful for me. Please refund my money."

**English**

Sorry the app did not work out for you. Google or Apple took the payment and they decide about refunds, so we cannot promise one. Android: in a browser, open play.google.com, tap your profile picture, then "Payments & subscriptions", "Budget & order history", tap "Report a problem" on the order and ask for a refund. Google asks for this within 48 hours; after that, reply to us. iPhone: sign in at reportaproblem.apple.com, tap "I'd like to", "Request a refund", then choose a reason and the item. A refund closes Pro.

**Hindi**

माफ़ कीजिए, ऐप आपके काम नहीं आया। पैसे Google या Apple ने लिए थे, और रिफ़ंड का फ़ैसला वही करते हैं, इसलिए हम इसका वादा नहीं कर सकते। एंड्रॉइड: ब्राउज़र में play.google.com खोलें, अपनी प्रोफ़ाइल फ़ोटो दबाएँ, फिर “Payments & subscriptions”, “Budget & order history”, ऑर्डर पर “Report a problem” दबाएँ और रिफ़ंड माँगें। Google कहता है कि यह ख़रीदने के 48 घंटे के अंदर करें; उसके बाद हमें जवाब में लिखें। आईफ़ोन: reportaproblem.apple.com पर साइन इन करें, “I'd like to” और फिर “Request a refund” दबाएँ, वजह और ऐप चुनें। रिफ़ंड के बाद ऐप में प्रो बंद हो जाता है।

**[Owner: what we do when a Google Play buyer writes after 48 hours. Google's page says to contact the developer then, and the developer can refund from Play Console under its own policy. Decide yes, no, or within how many days, before launch. For the App Store there is nothing to decide: only Apple refunds.]**

Checked against: Google Play Help answers 15574897 (steps on play.google.com, "Report a problem", decision "usually within one day but it can take up to four days") and 15574908 (within 48 hours through Google's form; after that, contact the developer; one refund per app); Apple Support 118223 (reportaproblem.apple.com, "I'd like to", "Request a refund", reason, item, Submit; eligibility varies by country; update in 24 to 48 hours). Pro closing: `phone_store.dart:17` (checked again when the app comes back), `:206-214` (an App Store refund arrives as a revocation date); `pro_counter.dart:107-115` (a refunded Google Play order is no longer "purchased"), `:119` (refunded App Store purchases are not in the list). The Play menu names are Google's English ones; a Hindi Play Store may show them in Hindi, so they stay in English in quotes.

## 6. Do my photos leave the phone?

**Likely mail:** "Is it safe? Does the app send my photos to you or anyone?"

**English**

No. The app looks at your photos only on your phone, and nothing is sent to us or to anyone else. There is no account, no adverts and no tracking. On Android the app does not even have permission to use the internet. On iPhone it has no code that sends anything. Try it in airplane mode: the search works just the same. Only buying Pro or "Restore purchase" needs the store. A card you share from the app shows a number and none of your photos.

**Hindi**

नहीं। ऐप आपकी फ़ोटो सिर्फ़ आपके फ़ोन में ही देखता है, और कुछ भी हमें या किसी और को नहीं भेजा जाता। न खाता बनाना है, न विज्ञापन हैं, न आप पर नज़र रखने वाला कोई कोड। एंड्रॉइड पर इस ऐप के पास इंटरनेट चलाने की अनुमति ही नहीं है। आईफ़ोन पर इसमें कुछ भी भेजने वाला कोई कोड नहीं है। चाहें तो फ़ोन को एयरप्लेन मोड में रखकर देखें: खोज वैसे ही चलती है। सिर्फ़ प्रो ख़रीदने या “पहले ख़रीदा प्रो फिर से पाएँ” के लिए स्टोर चाहिए। ऐप से कार्ड शेयर करें, तो उसमें सिर्फ़ एक संख्या होती है, आपकी कोई फ़ोटो नहीं।

Checked against: `apps/app/android/app/src/release/AndroidManifest.xml:3-4` (INTERNET removed from release builds; `tool/check_no_internet.sh` checks every APK, claims.md T1); no HTTP, socket or `URLSession` code in `apps/app/lib` or `packages/*/lib` (the `http` hits in `*.g.dart` files are licence comments; claims.md T2); `apps/app/pubspec.lock` has no ad, analytics or crash package (claims.md T5); `app_en.arb:6-7`; the search uses only the phone (`packages/engine/lib/src/scan/`, nothing outside it); `pro_counter.dart:52-58` (only the store needs a connection); `apps/app/lib/src/widgets/share_card.dart:7`, `:15` and `app_en.arb:459` (share card, through the phone's share sheet). Airplane mode: follows from the above. **Check on a phone** before sending the airplane sentence the first time.

## 7. It does not find my forwards

**Likely mail:** "Lots of good morning images are still in my gallery. Your app found only a few."

**English**

Sorry it missed some. When unsure, the app leaves an image unticked on "Take a look", and what looks like a real photo, a favourite or an image in an album or folder of your own goes to "Kept safe", so open those too. If you shared only some photos, tap "Allow all photos". The app finds forwards mostly by their words, so a picture with no words is found only if it is there twice. On iPhone it sees chat images only if WhatsApp saved them to Photos.

**Hindi**

माफ़ कीजिए, कुछ छूट गईं। जिस तस्वीर पर ऐप को पक्का भरोसा नहीं होता, उसे वह बिना चुने “आप देख लीजिए” में रखता है, और जो असली फ़ोटो, पसंदीदा या आपके अपने एल्बम या फ़ोल्डर की लगे, वह “सुरक्षित रखी गईं” में जाती है, इसलिए ये शेल्फ़ भी खोलें। अगर आपने ऐप को कुछ ही फ़ोटो देखने दी हैं, तो “सभी फ़ोटो की अनुमति दें” दबाएँ। ऐप फ़ॉरवर्ड को ज़्यादातर उन पर लिखे शब्दों से पहचानता है, इसलिए बिना शब्दों वाली तस्वीर तभी मिलती है जब वह फ़ोन में दो बार हो। आईफ़ोन पर ऐप चैट की वही तस्वीरें देख पाता है जो WhatsApp ने Photos में सेव की हों।

Checked against: `packages/engine/lib/src/rules/decision_rules.dart:103-160` (guards first; not sure goes to Take a look; without words there is no topic, so only `_repeat` or two-word forwards are left, `:151-159`); `packages/engine/lib/src/scan/scan_store.dart:1052-1053` (favourite, own album or folder); `models.dart:120-126`; `shelves_screen.dart:444-448` ("Allow all photos" when only some photos are shared); `packages/engine/lib/src/iphone/iphone_gallery.dart:8-11` (iPhone: an image came from a chat only if the chat app put it in its own album); `app_en.arb:106-107`, `:110-111`, `:16`. Cards in scripts other than English and Devanagari are not read on either phone (claims.md T23, F5), and reading Hindi on iPhone is not yet tried on a real iPhone. Add that line only when the mail is about such cards.

## 8. The app does not open

**Likely mail:** "After installing, the app closes as soon as I open it."

**English**

Sorry about that. Please try this: restart your phone, then update the app in Google Play or the App Store. It needs Android 11 or later, or iOS 16 or later. If it still closes, please reply with your phone's model, its Android or iOS version and what you see on the screen. The app sends us no reports of any kind, so your mail is the only way we learn about this. Your photos are safe either way: the app moves nothing unless you tap "Move to bin".

**Hindi**

इसके लिए माफ़ कीजिए। कृपया यह करके देखें: फ़ोन एक बार बंद करके चालू करें, फिर Google Play या App Store से ऐप अपडेट करें। ऐप के लिए एंड्रॉइड 11 या उसके बाद का, या iOS 16 या उसके बाद का चाहिए। फिर भी बंद हो जाए, तो जवाब में अपने फ़ोन का मॉडल, एंड्रॉइड या iOS का वर्ज़न और स्क्रीन पर क्या दिखता है, लिख भेजें। ऐप हमें किसी तरह की कोई रिपोर्ट नहीं भेजता, इसलिए आपका मेल ही हमें इसके बारे में बताता है। आपकी फ़ोटो हर हाल में सुरक्षित हैं: जब तक आप “बिन में डालें” नहीं दबाते, ऐप कुछ नहीं हटाता।

Checked against: `apps/app/android/app/build.gradle.kts:26` (`minSdk = 30`, Android 11); `packages/engine/ios/engine/Package.swift:8-9` (iOS 16); no crash reporter or network code (claims.md T2, T5, C7); `review_screen.dart:80-119`. Not in the reply, on purpose: removing and installing the app again. It forgets what the app found, and on Android the app can no longer bring back images it put in the bin (`app_en.arb:440`); Pro comes back with "Restore purchase" (`app_en.arb:451`). Suggest it in a second mail, with that warning, only if the first steps did not help. If the person says the app opens but stops at "Let the app see your photos", that is the photo permission: point them to "Open phone settings" (`app_en.arb:5`, `:12`, `:17`).

## 9. Please add my language

**Likely mail:** "Please make the app in Tamil. My parents can't read English."

**English**

Thank you for asking. Today the app is in English, हिन्दी and मराठी: tap the settings icon at the top of the app, then choose under "Language". If your phone is set to another language, the app opens in English. We cannot give a date for new languages. The app also reads words on images only in English and Hindi, so cards in other scripts may be missed for now. Please tell us which language you would like, and who would use it.

**Hindi**

पूछने के लिए धन्यवाद। अभी ऐप अंग्रेज़ी, हिन्दी और मराठी में है: ऐप में ऊपर सेटिंग का निशान दबाएँ और “भाषा” में चुनें। अगर आपके फ़ोन की भाषा कोई और है, तो ऐप अंग्रेज़ी में खुलता है। नई भाषाओं की कोई तारीख़ हम अभी नहीं बता सकते। ऐप तस्वीरों पर लिखे शब्द भी अभी सिर्फ़ अंग्रेज़ी और हिन्दी में पढ़ता है, इसलिए दूसरी लिपि वाले कार्ड छूट सकते हैं। बताइए कि आपको कौन-सी भाषा चाहिए और उसे कौन इस्तेमाल करेगा।

**[Owner: whether to tell people that Gujarati, Bengali, Tamil and Telugu are already written and wait for a native speaker to read them. It is true, but it sounds like a promise. The reply above leaves it out.]**

Checked against: `apps/app/lib/src/state/app_settings.dart:12-16` (en, hi, mr offered), `:18-26` (gu, bn, ta, te written, never offered); `apps/app/lib/src/app.dart:103-111` (a phone in a language that is not offered opens in English); `settings_screen.dart:207-221` (Language, with "Same as the phone"); `app_en.arb:371-372`. Reading words: Android reads English and Devanagari (claims.md T23), iPhone English, and Hindi with its own models, not yet tried on a real iPhone (claims.md F5). "Hindi" in the reply stands for Devanagari; for a Marathi user say "English and Devanagari (Hindi, Marathi)".

## 10. Can I use it on two phones?

**Likely mail:** "I bought Pro on my phone. Can I use it on my second phone too?"

**English**

Yes. Install the app there too; each phone looks through its own gallery. Pro belongs to your store account, not to one phone. On the second phone, sign in to Google Play (Android) or the App Store (iPhone) with the account that paid, then tap the settings icon in the app and "Restore purchase". This works between two Android phones or two iPhones, not from Android to iPhone: Google and Apple keep separate records. With iCloud Photos, an image moved to the bin leaves your other Apple devices too.

**Hindi**

हाँ। दूसरे फ़ोन पर भी ऐप इंस्टॉल करें; हर फ़ोन अपनी गैलरी ख़ुद देखता है। प्रो आपके स्टोर खाते का है, किसी एक फ़ोन का नहीं। दूसरे फ़ोन पर उसी खाते से Google Play (एंड्रॉइड) या App Store (आईफ़ोन) में साइन इन करें जिससे पैसे दिए थे, ऐप खोलें, ऊपर सेटिंग का निशान दबाएँ और “पहले ख़रीदा प्रो फिर से पाएँ” दबाएँ। यह दो एंड्रॉइड फ़ोन या दो आईफ़ोन के बीच होता है, एंड्रॉइड से आईफ़ोन पर नहीं, क्योंकि Google और Apple अलग-अलग हिसाब रखते हैं। iCloud Photos चालू हो, तो एक डिवाइस पर बिन में डाली गई तस्वीर बाक़ी Apple डिवाइस से भी हट जाती है।

**[Owner: two choices. (a) Someone who moves from Android to iPhone, or back, pays again; nothing in the code can carry Pro across. Decide what we say to them. (b) Another family member's phone, with their own store account, needs its own purchase unless Google Play Family Library or Apple Family Sharing is turned on for Pro. Neither is decided; both are set in the consoles, not in the code.]**

Checked against: `pro_counter.dart:10` (one product, `pro_lifetime`, in each store), `:21-25` (Google Play on Android, the App Store on iPhone), `:87-92` (Android: the signed-in Google account's purchases), `:121-126`, `:128-138` (iPhone: the Apple Account's entitlements, after a sync); `phone_store.dart:93-112`; `settings_screen.dart:259-265`; `app_en.arb:362`. Each phone keeps its own notes, left out of backups on Android (claims.md T10). iCloud Photos is Apple's behaviour, not our code (claims.md C11).

---

## Replies that say something people will not like

- **1.** After the bin is emptied, or after the 30 days, neither the app nor we can bring an image back.
- **2.** Once the one-by-one view is closed, the app cannot undo "Keep".
- **4.** We cannot switch Pro on by hand; only the store's record counts.
- **5.** We cannot promise a refund. Apple refunds only through Apple, and Google sends late requests back to us.
- **7.** A forward with no words on it is found only when it is on the phone twice. On iPhone the app sees only what WhatsApp saved to Photos.
- **8.** The app sends us nothing, so we know about a crash only if someone writes.
- **10.** Moving from Android to iPhone, or back, means paying again.
