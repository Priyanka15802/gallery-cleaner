# C19: Help, the 25 questions people will send

25 December 2026. Track C.

## How these were chosen

- **Where the questions come from.** `docs/input/market.md` (C12): Google's suggestions in English, Hinglish and Hindi are mostly about getting deleted photos back ("wapas kaise laye", "वापस कैसे लाएं") and about "storage full" / "मेमोरी खाली". The nearest apps' reviews complain about adverts, surprise payments, wrong picks and privacy. `docs/input/launch/review_replies.md` lists the reviews we expect. Then the design itself: images in the bin still take space (PRODUCT.md, "Honest numbers"), so "why is my storage still full" is the question this app makes most likely. The same goes for Pro shelves that anyone can open but only Pro can move, the iPhone's Photos-only bin, and a shelf that is never ticked.
- **Order.** Most likely first, judged from those sources for Amit (Android, ₹15,000 phone, family groups), then Priya (iPhone) and Rakesh Uncle. There are no measured volumes yet. Rank the list again after the closed test.
- **Truth.** Every answer was checked against `main` at `30ef63a` ("Find more of the January forwards (A22)", #92), read in a read-only copy. Line numbers are for that commit. Button names are the app's own words from `apps/app/lib/l10n/app_en.arb` and `app_hi.arb`. Claims that depend on the phone or on WhatsApp rather than on our code come from `docs/input/claims.md` (C16) and are marked "Check on a phone".
- **Hindi.** The questions are written the way people type them (फोटो, फुल, डिलीट without the dot, as in market.md). The answers follow `docs/input/hindi.md`: आप, बिन में डालना, चुनाव हटाना, छूना/दबाना, बिन ख़ाली करना. मिटाना is used only for emptying the bin. There is no टैप or स्वाइप, and साफ़ is never used about a shelf.
- **Words.** The answers follow the CLAUDE.md "Never" list and PRODUCT.md: no junk, trash, spam or useless; "clean" only about a gallery; no unmeasured numbers or times; "images" for forwards and "photos" for the person's own.
- **Website.** Checked against the site repository at `e4d2288`, `public/questions.html`, `public/hi/questions.html` and `public/support.html`. "Website: yes" means the question belongs on the public Questions page. Questions about something going wrong belong on the Support page.

**Totals:** 25 questions. Website: yes for 18 (12 already answered there, 6 to add). Needs the owner: 3 (13, 14, 23). Current Questions page: no answer is wrong for `main` today. Two answers have to change when the owner acts: "When can I get it?" at launch, and "planned at ₹199" once the price is set.

---

## 1. Why is my phone storage still full after moving the images?

- **Hindi:** फोटो हटाने के बाद भी फोन की मेमोरी फुल क्यों है?
- **EN:** Images in the bin still take up space until the bin is emptied, and emptying it deletes them for good. On Android, open "Bin" at the top of the shelves and tap "Free the space now"; your phone asks you once more. On iPhone, open the Photos app, then Recently Deleted under Utilities, tap Select, choose the images and tap Delete.
- **HI:** बिन ख़ाली होने तक उसमें पड़ी तस्वीरें जगह लेती रहती हैं, और बिन ख़ाली करने पर वे हमेशा के लिए मिट जाती हैं। एंड्रॉइड पर शेल्फ़ के ऊपर “बिन” खोलें और “अभी जगह बनाएँ” दबाएँ, आपका फ़ोन एक बार और पूछेगा। आईफ़ोन पर तस्वीर (Photos) ऐप में यूटिलिटी (Utilities) के अंदर ‘हाल ही में डिलीट किए गए’ (Recently Deleted) खोलें, ‘चुनें’ (Select) दबाकर तस्वीरें चुनें और ‘डिलीट करें’ (Delete) दबाएँ।
- **Proof:** `apps/app/lib/l10n/app_en.arb:395` (howBin), `:244` (binEmptyNow), `:262` (binEmptyNote), `:279-282` (iPhone steps); `apps/app/lib/src/screens/shelves_screen.dart:103-112` (Bin at the top); `apps/app/lib/src/widgets/bin_panel.dart:204-215`, `:377-383`; `packages/engine/android/src/main/kotlin/app/shuddhify/engine/Bin.kt:73` (system delete request); `packages/engine/lib/src/iphone/iphone_bin.dart:31-38`.
- **Website: yes.** Already there ("Why is my storage still full after moving images?") and matches `main`.

## 2. Where did my photos go? Did the app delete them?

- **Hindi:** मेरी फोटो कहाँ गईं? क्या ऐप ने डिलीट कर दीं?
- **EN:** They are in your phone's bin, and only the images you ticked and confirmed with "Move to bin" went there; the app moves nothing by itself. On Android, open "Bin" at the top of the shelves; on iPhone, they are in the Photos app under Recently Deleted. You can bring them back for 30 days, unless the bin is emptied.
- **HI:** वे आपके फ़ोन के बिन में हैं, और सिर्फ़ वही तस्वीरें गई हैं जिन्हें आपने चुनकर “बिन में डालें” दबाया था; ऐप अपने आप कुछ नहीं हटाता। एंड्रॉइड पर शेल्फ़ के ऊपर “बिन” खोलें; आईफ़ोन पर वे तस्वीर (Photos) ऐप में ‘हाल ही में डिलीट किए गए’ (Recently Deleted) में हैं। बिन ख़ाली न हुआ हो, तो 30 दिन तक आप इन्हें वापस ला सकते हैं।
- **Proof:** `apps/app/lib/src/screens/review_screen.dart:88-119` (the confirm sheet comes before `moveToBin`); `apps/app/lib/l10n/app_en.arb:95`, `:190`; `packages/contracts/lib/src/models.dart:123-128` (the only rule for ticking in advance); `Bin.kt:60`, `packages/engine/ios/engine/Sources/engine/PhotoLibrary.swift:128` (the phone's own requests); `shelves_screen.dart:103-112`. The 30 days are set by the phone: `packages/engine/lib/src/bin/bin.dart:32`, claims.md C2. Check on a phone.
- **Website: yes.** Already there ("Will it delete anything by itself?") and matches `main`.

## 3. How do I get a photo back that I removed by mistake?

- **Hindi:** गलती से हटाई फोटो वापस कैसे लाएँ?
- **EN:** On Android, open "Bin" at the top of the shelves and tap "Bring all back", or tap only the images you want and then "Bring back … images"; your phone asks you to confirm. On iPhone, open the Photos app, then Recently Deleted under Utilities, tap Select, choose the images and tap Recover. This works for 30 days, until the bin is emptied, and if you erased the app's data or removed the app, look in your phone's own gallery app instead.
- **HI:** एंड्रॉइड पर शेल्फ़ के ऊपर “बिन” खोलें और “सब वापस लाएँ” दबाएँ, या सिर्फ़ अपनी तस्वीरें छूकर चुनें और “… तस्वीरें वापस लाएँ” दबाएँ; आपका फ़ोन एक बार पूछेगा। आईफ़ोन पर तस्वीर (Photos) ऐप में यूटिलिटी (Utilities) के अंदर ‘हाल ही में डिलीट किए गए’ (Recently Deleted) खोलें, ‘चुनें’ (Select) दबाकर तस्वीरें चुनें और ‘रिकवर करें’ (Recover) दबाएँ। यह 30 दिन तक, बिन ख़ाली होने से पहले तक हो सकता है, और अगर आपने ऐप का डेटा मिटा दिया है या ऐप हटा दिया है, तो फ़ोन की अपनी गैलरी ऐप में देखें।
- **Proof:** `bin_panel.dart:179-200`; `app_en.arb:287-288`, `:263`, `:283`, `:410` (eraseBin); `Bin.kt:63` (system restore request); `bin_panel.dart:384-390` (iPhone steps).
- **Website: no.** It belongs on the Support page, whose "Bring an image back" section matches `main`.

## 4. It ticked a photo of my family. What do I do?

- **Hindi:** इसने मेरी फैमिली की फोटो भी चुन ली है, अब क्या करूँ?
- **EN:** Tap it to untick it: nothing moves until you press "Move to bin" and confirm, and if it already went, bring it back from the bin. The app ticks it again the next time you open that shelf. To keep it out for good, hold it to see it larger and tap "Always keep". On "Exact copies" the largest copy stays anyway. To keep another copy as well, mark it as a favourite in your gallery app. (Changed 27 Dec 2026: the button is not on "Exact copies".)
- **HI:** उसे छूकर उसका चुनाव हटा दें: जब तक आप “बिन में डालें” दबाकर हाँ नहीं कहते, कुछ नहीं हटता, और अगर वह चली गई हो, तो बिन से वापस ले आएँ। अगली बार वह शेल्फ़ खोलने पर ऐप उसे फिर चुन लेगा। अगर आप ऐसा नहीं चाहते, तो फ़ोटो को दबाए रखकर बड़ी करें और “हमेशा रखें” दबाएँ। “एक जैसी कॉपी” में सबसे बड़ी कॉपी वैसे भी बनी रहती है। कोई और कॉपी भी रखनी हो, तो उसे अपनी गैलरी ऐप में पसंदीदा (Favourite) बना दें।
- **Proof:** `apps/app/lib/src/state/review_controller.dart:116-121` (tap to untick); `review_screen.dart:91-114`; `review_screen.dart:216` ("Go one by one" is only on "Take a look"), `review_controller.dart` `load` (ticks again on every open); `app_en.arb:103-110`; `packages/engine/lib/src/scan/scan_store.dart:1028-1031` (favourite, own album or folder → Kept safe), `:263-270` (a changed favourite is decided again), `shelves_screen.dart:42` (the app looks again when the shelves open); `packages/engine/lib/src/rules/decision_rules.dart:111-129` (camera and face guards).
- **Website: yes.** Add it.

## 5. Why can't I move the festival images? It opens the Pro page.

- **Hindi:** त्योहार वाली फोटो बिन में क्यों नहीं जा रहीं? प्रो का पेज खुल जाता है।
- **EN:** Everyone can open every shelf and see everything in it, but moving festivals, birthdays and anniversaries, quotes and shayari, devotional images and videos to the bin is part of Pro. Good morning and good night, exact copies and "Take a look" are free to move. Pro is one payment, not a subscription.
- **HI:** हर कोई हर शेल्फ़ खोलकर सब कुछ देख सकता है, पर त्योहार, जन्मदिन और सालगिरह, सुविचार और शायरी, भक्ति वाली तस्वीरें और वीडियो बिन में डालना प्रो में मिलता है। सुप्रभात और शुभ रात्रि, एक जैसी कॉपी और “आप देख लीजिए” वाली तस्वीरें बिन में डालना मुफ़्त है। प्रो के लिए बस एक बार पैसे देने हैं, कोई सब्सक्रिप्शन नहीं।
- **Proof:** `apps/app/lib/src/words.dart:124-129` (Pro shelves); `review_screen.dart:47-48`, `:83-86` (the Pro check happens only on "Move to bin"); `app_en.arb:98`; `apps/app/lib/src/store/pro_counter.dart:10`, `:62` (one non-consumable product).
- **Website: yes.** Covered by "What is free, and what does Pro add?", which matches `main`.

## 6. I paid for Pro but it is not showing / it is gone.

- **Hindi:** प्रो के पैसे दे दिए, फिर भी प्रो नहीं दिख रहा।
- **EN:** The app keeps no record of its own and asks Google Play or the App Store each time, so check that the phone is online and the store is signed in with the account that paid. Then open Settings in the app and tap "Restore purchase"; the Pro page has it too. A UPI payment can take a while to finish, and Pro opens when it does.
- **HI:** ऐप प्रो का अपना कोई रिकॉर्ड नहीं रखता, वह हर बार Google Play या App Store से पूछता है, इसलिए देख लें कि फ़ोन में इंटरनेट चल रहा है और स्टोर में वही खाता है जिससे पैसे दिए थे। फिर ऐप की सेटिंग खोलें और “पहले ख़रीदा प्रो फिर से पाएँ” दबाएँ, यह प्रो वाले पेज पर भी है। UPI से दिया भुगतान पूरा होने में थोड़ा समय लग सकता है, पूरा होते ही प्रो खुल जाएगा।
- **Proof:** `apps/app/lib/src/store/phone_store.dart:12` ("We keep no copy"), `:17-18` (asks again when the app comes back), `:128-140` (no answer means no change); `settings_screen.dart:260-265`; `pro_screen.dart:98`; `app_en.arb:332`, `:336`; `pro_counter.dart:119` (a refunded purchase is not listed). The restore itself is not yet tried in the stores' test shops (claims.md C8).
- **Website: no.** It belongs on the Support page, whose "I bought Pro, but it does not show" matches `main`.

## 7. It didn't find my good morning images. Many forwards are still there.

- **Hindi:** बहुत सारी गुड मॉर्निंग फोटो अभी भी गैलरी में हैं, ऐप ने क्यों नहीं ढूँढीं?
- **EN:** When the app is not sure, it puts an image on "Take a look" without a tick, and anything that looks like a real photo, a favourite or an image in an album or folder of your own goes to "Kept safe", so open those shelves too. It looks only through the photos you let it see, WhatsApp images first, so check the permission and let the search finish. On iPhone it sees only what WhatsApp saved to Photos, and cards with only Hindi words may be missed.
- **HI:** जिस तस्वीर पर ऐप को पक्का भरोसा नहीं होता, उसे वह बिना चुने “आप देख लीजिए” में रखता है, और जो असली फ़ोटो, पसंदीदा या आपके अपने एल्बम या फ़ोल्डर की लगे, वह “सुरक्षित रखी गईं” में जाती है, इसलिए ये शेल्फ़ भी खोलें। ऐप सिर्फ़ वही फ़ोटो देखता है जिन्हें देखने की आपने अनुमति दी है, और WhatsApp की तस्वीरें पहले देखता है, इसलिए अनुमति जाँच लें और खोज पूरी होने दें। आईफ़ोन पर ऐप सिर्फ़ वही देख पाता है जो WhatsApp ने तस्वीर (Photos) ऐप में सेव किया हो, और जिन कार्ड पर सिर्फ़ हिन्दी लिखी है, वे छूट सकते हैं।
- **Proof:** `decision_rules.dart:133-137`, `:155-160` (not sure), `:111-129` (guards); `scan_store.dart:1028-1031`; `packages/engine/lib/src/gallery/media_source.dart:30-51` (own folder or album); `app_en.arb:81`, `:14`, `:20`; `scan_store.dart:460-472` (WhatsApp first, newest first); `packages/engine/lib/src/iphone/iphone_gallery.dart:8-11`; `packages/engine/lib/src/iphone/iphone_words.dart:57` (Hindi lines are used only when the app is sure of them; not yet tried on a real iPhone, claims.md F5).
- **Website: yes.** Add it.

## 8. Does the app send my photos anywhere? Is it safe?

- **Hindi:** क्या यह ऐप मेरी फोटो कहीं भेजता है? सेफ है?
- **EN:** No. Everything happens on your phone, and there is no account, no adverts and no tracking. On Android the app does not even have permission to use the internet, and on iPhone it has no code that sends your data.
- **HI:** नहीं। सारा काम आपके फ़ोन में ही होता है, और इसमें न खाता बनाना है, न विज्ञापन हैं, न आप पर नज़र रखने वाला कोई कोड। एंड्रॉइड पर इस ऐप के पास इंटरनेट चलाने की अनुमति ही नहीं है, और आईफ़ोन पर इसमें आपका डेटा भेजने वाला कोई कोड नहीं है।
- **Proof:** `apps/app/android/app/src/release/AndroidManifest.xml:4` (INTERNET removed from release builds); `app_en.arb:6-7`; `apps/app/assets/privacy/en.txt:1`, `:26-30`; claims.md T1, T2, T5.
- **Website: yes.** Already there ("Do my photos go anywhere?") and matches `main`.

## 9. Why does it want permission for all my photos?

- **Hindi:** इसे मेरी सारी फोटो की परमिशन क्यों चाहिए?
- **EN:** Forwards are mixed in with everything else, so the app has to look through your gallery to find them, and it does that only on your phone. If you prefer, allow only some photos, and it will look through just those. You can change this at any time in your phone's settings.
- **HI:** फ़ॉरवर्ड आपकी बाक़ी तस्वीरों में घुले-मिले रहते हैं, इसलिए उन्हें ढूँढने के लिए ऐप को गैलरी देखनी पड़ती है, और यह सब आपके फ़ोन में ही होता है। आप चाहें तो ऐप को सिर्फ़ कुछ फ़ोटो देखने दें, तब वह बस उन्हीं में ढूँढेगा। यह अनुमति आप फ़ोन की सेटिंग में कभी भी बदल सकते हैं।
- **Proof:** `app_en.arb:6`, `:8`, `:14`; `apps/app/lib/src/screens/permission_screen.dart:77-110`; `packages/engine/android/src/main/AndroidManifest.xml:5` (READ_MEDIA_VISUAL_USER_SELECTED); `packages/engine/ios/engine/Sources/engine/EnginePlugin.swift:42` (limited access); `en.txt:8`.
- **Website: yes.** Already there ("Why does it need to see all my photos?") and matches `main`.

## 10. Will the image also disappear from my WhatsApp chat?

- **Hindi:** फोटो हटाने से WhatsApp चैट से भी गायब हो जाएगी क्या?
- **EN:** Your messages stay. On Android, a chat and the gallery often share one file, so an image in the bin may no longer open in the chat. On iPhone, WhatsApp keeps its own copy, so the chat does not change, and the space that copy uses is not freed.
- **HI:** आपके संदेश वैसे ही रहेंगे। एंड्रॉइड पर चैट और गैलरी में अक्सर एक ही फ़ाइल होती है, इसलिए हो सकता है कि बिन में डाली गई तस्वीर चैट में न खुले। आईफ़ोन पर WhatsApp अपनी अलग कॉपी रखता है, इसलिए चैट नहीं बदलती, पर उस कॉपी की जगह भी ख़ाली नहीं होती।
- **Proof:** The app moves only the gallery's file (`Bin.kt:60`, `PhotoLibrary.swift:128`). What WhatsApp does then is its own behaviour, not our code (claims.md C10). **Check on a phone** at the 2 January real-forward test.
- **Website: yes.** Already there ("What happens in my WhatsApp chats?"), matches `main` and the store texts.

## 11. It is taking very long. Is it stuck?

- **Hindi:** स्कैन में बहुत टाइम लग रहा है, अटक गया क्या?
- **EN:** The app reads every image on your phone itself, so a big gallery takes a while the first time; WhatsApp images come first, newest first. You can open a shelf while it is still looking, and the screen stays on while the shelves page is open, except while the search rests because the phone is warm or the battery is low. If you press Stop, it waits until you tap Continue, and then goes on from where it stopped. (Changed 26 Dec 2026: Stop is remembered, and a resting search lets the screen go dark.)
- **HI:** ऐप हर तस्वीर आपके फ़ोन में ही देखता है, इसलिए बड़ी गैलरी में पहली बार कुछ समय लगता है; WhatsApp की तस्वीरें पहले देखी जाती हैं, सबसे नई से शुरू करके। खोज चलते हुए भी आप कोई शेल्फ़ खोल सकते हैं, और शेल्फ़ वाला पेज खुला रहे तो फ़ोन की स्क्रीन बंद नहीं होती, सिवाय तब जब फ़ोन गर्म होने या बैटरी कम होने से खोज रुकी हो। “रोकें” दबाने पर खोज तब तक रुकी रहती है जब तक आप “जारी रखें” न दबाएँ, फिर वहीं से आगे बढ़ती है।
- **Proof:** `scan_store.dart:460-472`; `app_en.arb:20-21`, `:35`; `shelves_screen.dart:131-132` and `apps/app/lib/src/widgets/screen_on.dart:6-9` (screen kept on while the scan runs and the shelves page is in front); `apps/app/lib/src/state/scan_controller.dart:46-47`. No times are promised, since none has been measured on a ₹15,000 phone.
- **Website: no.**

## 12. Which copy stays in "Exact copies"? Will I lose both?

- **Hindi:** एक जैसी कॉपी में कौन सी फोटो बचेगी? दोनों तो नहीं हट जाएँगी?
- **EN:** The largest copy of each image stays and is never ticked for you; only the extra copies are. Copies the app is less sure about are left unticked. Photos from your camera are never put among the copies.
- **HI:** हर तस्वीर की सबसे बड़ी कॉपी फ़ोन में रहती है और अपने आप कभी नहीं चुनी जाती, सिर्फ़ बाक़ी कॉपी चुनी जाती हैं। जिन कॉपी के बारे में ऐप को पक्का नहीं पता, उन्हें चुना नहीं जाता। कैमरे से ली गई फ़ोटो को कॉपी वाली शेल्फ़ में रखा ही नहीं जाता।
- **Proof:** `packages/engine/lib/src/repeats/find_repeats.dart:176-185` (largest kept), `:37-38` (camera photos left out); `models.dart:117` and `:123-124` (the copy that stays is never ticked); `decision_rules.dart:298` (less sure copies get 70, below 80); `app_en.arb:83`, `:160`.
- **Website: yes.** Add it.

## 13. How much is Pro? Will money be taken every month?

- **Hindi:** प्रो कितने का है? हर महीने पैसे कटेंगे क्या?
- **EN:** Pro is one payment, not a subscription, and the app has no adverts. The Pro page shows the price that Google Play or the App Store gives, in your own currency.
- **HI:** प्रो के लिए बस एक बार पैसे देने हैं, कोई सब्सक्रिप्शन नहीं, और ऐप में कोई विज्ञापन नहीं है। प्रो वाले पेज पर वही क़ीमत दिखती है जो Google Play या App Store बताता है।
- **Proof:** `pro_counter.dart:10`, `:62` (`buyNonConsumable`); `phone_store.dart:56-58` (price from the store); `app_en.arb:323-324`; `brand/brand.json:16-17` (199 / 299).
- **Needs the owner:** the price itself. It is set in Play Console and App Store Connect (reminder on 28 December). Once it is set, the answer can name it: "₹199 at launch".
- **Website: yes.** Covered by "What is free, and what does Pro add?" ("planned at ₹199"), which matches `brand.json`. Update it once the price is set.

## 14. How do I get a refund?

- **Hindi:** पैसे वापस (रिफंड) कैसे मिलेंगे?
- **EN:** Google Play or the App Store took the payment, so ask them first: on Android through Google Play's refund steps, on iPhone at reportaproblem.apple.com. The app itself cannot give money back. After a refund, Pro closes in the app.
- **HI:** भुगतान Google Play या App Store ने लिया है, इसलिए रिफ़ंड पहले वहीं माँगें: एंड्रॉइड पर Google Play के रिफ़ंड वाले तरीक़े से, आईफ़ोन पर reportaproblem.apple.com पर। ऐप ख़ुद पैसे वापस नहीं कर सकता। रिफ़ंड के बाद ऐप में प्रो बंद हो जाता है।
- **Proof:** `pro_counter.dart:62` (the store's own payment sheet), `:119`; `phone_store.dart:17`, `:206` (a refund takes Pro away); `public/support.html`, "Ask for a refund".
- **Needs the owner:** the refund process outside the stores' own steps. Google's and Apple's current rules have to be read at the time; neither is on `main`. The owner has to decide what we do when a request reaches us, for example after Google's own window, and the support address to write to (`brand.json:14` is empty).
- **Website: no.** It belongs on the Support page, which already points to both stores.

## 15. WhatsApp keeps downloading these images again. How do I stop them?

- **Hindi:** WhatsApp से रोज़ नई गुड मॉर्निंग फोटो आ जाती हैं, इन्हें कैसे रोकें?
- **EN:** New forwards keep arriving because WhatsApp saves images by itself, and this app cannot change WhatsApp's settings. In the app, open Settings, then "Stop it at the source", for the steps to download only what you tap, or to keep one noisy group out of your gallery. Images you already have stay where they are.
- **HI:** नए फ़ॉरवर्ड इसलिए आते रहते हैं क्योंकि WhatsApp तस्वीरें अपने आप सेव करता है, और यह ऐप WhatsApp की सेटिंग नहीं बदल सकता। ऐप की सेटिंग में “आने से पहले ही रोकें” खोलें, वहाँ लिखा है कि तस्वीर सिर्फ़ छूने पर डाउनलोड कैसे हो, या किसी एक ग्रुप की तस्वीरें गैलरी से बाहर कैसे रखें। जो तस्वीरें पहले से हैं, वे वहीं रहेंगी।
- **Proof:** `settings_screen.dart:242-248`; `app_en.arb:366-383`; `apps/app/lib/src/screens/source_screen.dart`. WhatsApp's menu names can change (`app_en.arb:383`).
- **Website: yes.** Add it.

## 16. Why are the Devotional images not ticked?

- **Hindi:** भक्ति वाली फोटो अपने आप क्यों नहीं चुनी गईं?
- **EN:** Many people keep images of faith with love, so the app gathers them from every religion on one shelf and never ticks them for you. You can open the shelf and tick the ones you choose; moving them to the bin is part of Pro. A good morning or festival card with a devotional picture can still be on a ticked shelf, so look before you move.
- **HI:** बहुत लोग भक्ति की तस्वीरें प्यार से सँभालकर रखते हैं, इसलिए ऐप हर धर्म की ऐसी तस्वीरें एक शेल्फ़ में इकट्ठी करता है और उन्हें अपने आप कभी नहीं चुनता। आप शेल्फ़ खोलकर अपनी पसंद की तस्वीरें ख़ुद चुन सकते हैं, उन्हें बिन में डालना प्रो में मिलता है। धार्मिक तस्वीर वाला सुप्रभात या त्योहार का कार्ड किसी चुनी हुई शेल्फ़ में भी आ सकता है, इसलिए बिन में डालने से पहले देख लें।
- **Proof:** `models.dart:125-127`; `decision_rules.dart:139-140`; `app_en.arb:80`; `words.dart:128`; `decision_rules.dart:200-260` (the shelf comes from the words, so a picture of faith with only "Good morning" on it goes to good morning).
- **Website: yes.** Already there ("What about devotional images?") and matches `main`.

## 17. I have Aadhaar, bank papers and bills on my phone. Will they be removed?

- **Hindi:** मेरे फोन में आधार, बैंक के पेपर और बिल हैं, ये तो नहीं हट जाएँगे?
- **EN:** The app looks for documents such as Aadhaar, PAN and bank papers, and for bills, tickets and medical papers, by their words and how they look, and puts them on "Kept safe", which is never offered for the bin. No app gets every image right, so please look through a shelf before you move it. The words it reads stay on your phone.
- **HI:** ऐप आधार, पैन और बैंक के काग़ज़ जैसे दस्तावेज़, और बिल, टिकट और इलाज के काग़ज़, उन पर लिखे शब्दों और उनकी बनावट से पहचानकर “सुरक्षित रखी गईं” में रखता है, और इन्हें बिन में डालने का विकल्प ही नहीं आता। कोई भी ऐप हर तस्वीर को सही नहीं पहचान सकता, इसलिए बिन में डालने से पहले शेल्फ़ एक बार ज़रूर देख लें। ऐप जो शब्द पढ़ता है, वे आपके फ़ोन में ही रहते हैं।
- **Proof:** `decision_rules.dart:111-129`; `packages/engine/assets/rules/words.csv:1370`, `:1398`, `:1427`, `:1455` (aadhaar, bank statement, आधार कार्ड, pan card); `review_controller.dart:65` (Kept safe cannot be ticked); `app_en.arb:391`; `en.txt:16`. How often it gets them right can only be measured (exam, claims.md C3).
- **Website: yes.** Already there ("What if someone sent me an important paper on WhatsApp?") and matches `main`.

## 18. How do I delete them for good?

- **Hindi:** फोटो हमेशा के लिए कैसे डिलीट करें?
- **EN:** Empty the bin: on Android, open "Bin" in the app and tap "Free the space now"; on iPhone, tap Delete in the Photos app under Recently Deleted. After that the images cannot be brought back, so look through the bin first. If you do nothing, the phone deletes them itself after their 30 days.
- **HI:** बिन ख़ाली कर दें: एंड्रॉइड पर ऐप में “बिन” खोलकर “अभी जगह बनाएँ” दबाएँ, आईफ़ोन पर तस्वीर (Photos) ऐप के ‘हाल ही में डिलीट किए गए’ (Recently Deleted) में ‘डिलीट करें’ (Delete) दबाएँ। इसके बाद तस्वीरें वापस नहीं आ सकतीं, इसलिए पहले बिन एक बार देख लें। आप कुछ न करें, तो 30 दिन पूरे होने पर फ़ोन ख़ुद उन्हें मिटा देता है।
- **Proof:** `bin_panel.dart:204-215`; `Bin.kt:73`; `app_en.arb:244`, `:262`, `:279-282`, `:410`; `bin.dart:32`. The 30 days are the phone's (claims.md C2). Check on a phone.
- **Website: no.** It belongs on the Support page ("My storage is still full"), which matches `main`.

## 19. What is "Take a look"? Why is nothing ticked there?

- **Hindi:** “आप देख लीजिए” वाली शेल्फ़ क्या है? उसमें कुछ चुना क्यों नहीं है?
- **EN:** These are images the app is not sure about, for example a card with someone's name on it or a message written for a group, so it never ticks them. Look through them and tick only what you want to go. Moving them to the bin is free.
- **HI:** इनके बारे में ऐप को पक्का नहीं पता, जैसे किसी का नाम लिखा कार्ड या किसी ग्रुप के लिए लिखा संदेश, इसलिए ऐप इन्हें अपने आप कभी नहीं चुनता। इन्हें देखकर सिर्फ़ वही चुनें जो आप हटाना चाहते हैं। इन्हें बिन में डालना मुफ़्त है।
- **Proof:** `models.dart:126`; `decision_rules.dart:133-137`, `:155-160`, `:492-502` (written for this person or group), `:552-553` (a card with a name); `app_en.arb:81`, `:161`; `words.dart:124-129` ("Take a look" is not a Pro shelf).
- **Website: yes.** Add it. Today it is only named in the free list.

## 20. I have an iPhone. Why can't I bring images back or free the space inside the app?

- **Hindi:** आईफोन में ऐप के अंदर से फोटो वापस क्यों नहीं आतीं और जगह क्यों नहीं बनती?
- **EN:** Apple lets apps put images into Recently Deleted, but only you can bring them back or empty it, in the Photos app, and the app shows you the steps. Your iPhone also asks you each time images go to the bin. The app knows an image came from WhatsApp only if WhatsApp saved it to Photos.
- **HI:** Apple ऐप को सिर्फ़ तस्वीरें ‘हाल ही में डिलीट किए गए’ (Recently Deleted) में डालने देता है; उन्हें वापस लाना या बिन ख़ाली करना आप ख़ुद तस्वीर (Photos) ऐप में करते हैं, और ऐप इसके क़दम दिखाता है। तस्वीरें बिन में डालते समय आईफ़ोन हर बार आपसे पूछता है। कोई तस्वीर WhatsApp से आई है, यह ऐप तभी जान पाता है जब WhatsApp ने उसे तस्वीर (Photos) ऐप में सेव किया हो।
- **Proof:** `iphone_bin.dart:5-7`, `:31-38`; `bin_panel.dart:377-390`; `app_en.arb:277-283`; `PhotoLibrary.swift:128`; `iphone_gallery.dart:8-11`. "Asks each time" is the phone's own request (claims.md C4). Check on a phone.
- **Website: yes.** Add a short answer that links to "Android and iPhone" on How it works.

## 21. Can I use the app in Hindi? Can the letters be bigger?

- **Hindi:** क्या ऐप हिंदी में चल सकता है? अक्षर बड़े हो सकते हैं?
- **EN:** Yes. Open Settings in the app, tap Language and choose हिन्दी; English and मराठी are there too. Under Text size, choose Large or Largest.
- **HI:** हाँ। ऐप की सेटिंग खोलें और “भाषा” में हिन्दी चुनें, अंग्रेज़ी और मराठी भी हैं। “अक्षरों का आकार” में “बड़ा” या “सबसे बड़ा” चुनें।
- **Proof:** `apps/app/lib/src/state/app_settings.dart:12-16` (en, hi, mr only), `:27-31` (×1.25, ×1.5); `settings_screen.dart:207-237`; `app_en.arb:341`, `:344`, `:346-347`.
- **Website: yes.** Already there ("Which languages does it speak?") and matches `main`. Add the text size line.

## 22. Can it remove videos too? Why is that Pro?

- **Hindi:** वीडियो भी हटा सकते हैं क्या? इसके लिए प्रो क्यों चाहिए?
- **EN:** When the search has finished, a Videos tile appears at the end of the shelves; it shows your videos largest first, and the app looks at them only once you open it. The app does not look at what a video shows, so it ticks only an extra copy of exactly the same video. Looking is free, and moving videos to the bin is part of Pro.
- **HI:** खोज पूरी होने पर शेल्फ़ के आख़िर में “वीडियो” आता है; उसमें आपके वीडियो सबसे बड़े पहले दिखते हैं, और ऐप वीडियो तभी देखता है जब आप उसे खोलते हैं। ऐप यह नहीं देखता कि वीडियो में क्या है, इसलिए सिर्फ़ बिल्कुल एक जैसे वीडियो की दूसरी कॉपी अपने आप चुनी जाती है। देखना मुफ़्त है, वीडियो बिन में डालना प्रो में मिलता है।
- **Proof:** `shelves_screen.dart:204-219`; `packages/engine/lib/src/videos/video_findings.dart:36-39`, `:58`; `app_en.arb:452`, `:504`, `:560`; `review_screen.dart:47-48`; `packages/engine/lib/src/real_engine.dart:74-75` (iPhone videos, A14, not yet tried on a real iPhone).
- **Website: yes.** Covered by "What is free, and what does Pro add?", which matches `main`.

## 23. How do I contact you or complain?

- **Hindi:** शिकायत या सवाल के लिए आपसे कैसे संपर्क करें?
- **EN (draft):** Write to us at [support email] with your phone's model and what you saw. Please do not send photos of documents or anything private.
- **HI (draft):** अपने फ़ोन का मॉडल और आपने क्या देखा, यह लिखकर हमें [support email] पर भेजें। कृपया दस्तावेज़ों की फ़ोटो या कोई निजी चीज़ न भेजें।
- **Proof:** `brand/brand.json:13-14` (`ownerName` and `supportEmail` are empty); `apps/app/lib/src/screens/privacy_screen.dart:65-69` (the app hides the contact line while they are empty); `public/support.html`, "Write to us" (placeholder); claims.md F3.
- **Needs the owner:** today nobody can write to us. This needs the support address, and the name to show.
- **Website: no.** It belongs on the Support page, whose "Write to us" still shows the placeholder.

## 24. A forward is on "Kept safe" and I can't tick it. How do I remove it?

- **Hindi:** एक फॉरवर्ड “सुरक्षित रखी गईं” में है और चुना नहीं जा रहा, इसे कैसे हटाएँ?
- **EN:** The app never offers "Kept safe" images for the bin, because losing an important one hurts more than keeping a greeting; tap one to see why it is there. Images you kept with "Always keep", or with "Keep" in "Go one by one", are there too, and once that view is closed the app cannot undo it. If you are sure, delete the image yourself in your phone's gallery app.
- **HI:** “सुरक्षित रखी गईं” वाली तस्वीरें ऐप कभी बिन में डालने को नहीं देता, क्योंकि कोई ज़रूरी तस्वीर खोना एक शुभकामना रखने से कहीं ज़्यादा दुख देता है; तस्वीर छूकर देखें कि वह वहाँ क्यों है। जिनके लिए आपने “हमेशा रखें” दबाया था, या “एक-एक करके देखें” में “रखें” दबाया था, वे भी यहीं हैं, और वह पेज बंद होने के बाद ऐप इसे पहले जैसा नहीं कर सकता। अगर आप पक्का हैं, तो फ़ोन की गैलरी ऐप में जाकर उसे ख़ुद हटा दें।
- **Proof:** `review_controller.dart:65`, `:144-160` ("The contract has no way back from this"); `review_screen.dart:181` (keeps are saved when the one-by-one view closes); `app_en.arb:82`, `:97`, `:178`; `docs/PRODUCT.md:30`, `:40`.
- **Website: no.**

## 25. How do festival reminders work? Will I get many notifications?

- **Hindi:** त्योहार के बाद याद दिलाने वाले नोटिफिकेशन कैसे आते हैं? बहुत ज़्यादा तो नहीं आएँगे?
- **EN:** Festival reminders are part of Pro, stay off until you turn them on in Settings, and can be turned off there at any time; only then does the phone ask about notices. You get one quiet notice after a festival, two a month at most. On Android the app counts new chat images once a day while charging and stays silent if few came in; on iPhone it plans the notices from a festival calendar.
- **HI:** त्योहार के बाद याद दिलाना प्रो में मिलता है, यह तब तक बंद रहता है जब तक आप सेटिंग में इसे चालू न करें, और वहीं से कभी भी बंद हो सकता है; सूचना की अनुमति फ़ोन तभी माँगता है। त्योहार के बाद एक शांत सूचना आती है, महीने में ज़्यादा से ज़्यादा दो। एंड्रॉइड पर ऐप फ़ोन चार्ज होते समय दिन में एक बार चैट की नई तस्वीरें गिनता है, और कम आई हों तो कुछ नहीं कहता; आईफ़ोन पर सूचनाएँ त्योहारों के कैलेंडर से तय होती हैं।
- **Proof:** `settings_screen.dart:148-170`, `:243`; `apps/app/lib/src/state/reminder_controller.dart:90-101`; `packages/engine/lib/src/reminders/real_reminders.dart:62` (fewer than 20 new images: no notice), `:102` (asks to allow notices when turned on); `packages/engine/lib/src/reminders/notice_calendar.dart:13-18`; `packages/engine/android/src/main/kotlin/app/shuddhify/engine/Reminders.kt:96-97`, `:110` (low importance); `packages/engine/ios/engine/Sources/engine/Reminders.swift:9`; `app_en.arb:352-354`.
- **Website: yes.** Covered by "What is free, and what does Pro add?", which matches `main`.

---

## Changes for the website's Questions page

All 12 questions on `public/questions.html` and `public/hi/questions.html` were compared with `main`. None is wrong today, and the Hindi page says the same as the English one.

**Add** (English and Hindi, the answers above in the page's own voice):

1. "What if it ticks a photo I want to keep?" (entry 4).
2. "Why did it miss some forwards?" (entry 7).
3. "Which copy stays in Exact copies?" (entry 12).
4. "What is 'Take a look'?" (entry 19).
5. "How do I get fewer forwards in future?" (entry 15).
6. "What is different on iPhone?" (entry 20), one short paragraph with a link to "Android and iPhone" on How it works.

**Fix:**

1. "Which languages does it speak?": add one line about Text size, Large or Largest (entry 21).
2. "Why is my storage still full after moving images?": add "After the bin is emptied, its images cannot be brought back." Support already says this, and the question invites someone to empty the bin.
3. "What is free, and what does Pro add?" (**needs the owner**): replace "planned at ₹199" with the price once it is set in both consoles.
4. "When can I get it?" (**at launch**): today's answer ("still being built") is true now and will be wrong on launch day. Replace it with where to get the app. The same goes for the "not out yet" lines on Support and How it works.

**Remove:** nothing.

**Support page, not Questions:** "Write to us" still shows the placeholder (needs the owner, entry 23). "Ask for a refund" names the stores' rules, which the owner should read again before launch (entry 14).
