# C28: The store page in Marathi

26 December 2026. Track C.

**A native speaker of Marathi must read these texts before they are used.** They were written by Claude, not by someone who grew up speaking Marathi. Nothing here goes to Google Play or the App Store until such a person has read every line, decided the words marked below, and the owner has said yes.

The three texts are for the Google Play store listing, in the language **Marathi – mr-IN**. They follow `store/words/en/google/` sentence by sentence, as `store/ready/google_play/hindi/` does, and use the app's own Marathi words from `apps/app/lib/l10n/app_mr.arb` and the rules in `docs/input/marathi.md`. The brand name is written as the app shows it to Marathi readers: `nameHindi` in `brand/brand.json` (टाइडीमेंटो), because `words.dart` uses it for both `hi` and `mr`.

**Track B, 27 December 2026 (B48):** the texts are in `store/words/mr` now; edit them there. New since this page, and also waiting for a native speaker: the line about screenshots, "शुभ सकाळ आणि Good Morning" in the paragraph about families (the engine knows "शुभ सकाळ" since A32), the Pro texts, all of `store/words/mr/apple`, the words on and about the pictures (`pictures.json`), and the words on the pretend cards (`_marathi` in `apps/app/tool/store_cards.dart`).

## The three texts

### Name line (title)

```
टाइडीमेंटो: गॅलरी क्लीनर
```

### Short description

```
स्टोरेज फुल? शुभ सकाळ आणि सणांचे फॉरवर्ड शोधा. जाहिराती नाहीत. निवड तुमची.
```

### Full description

```
जाहिराती नाहीत. शुभ सकाळची कार्डे आणि एकसारख्या कॉपी बिनमध्ये टाकणे मोफत आहे. प्रोसाठी पैसे फक्त एकदाच.

शुभ सकाळचे मेसेज रोज येतात. हळूहळू त्यांनी, सणांच्या शुभेच्छांनी आणि सुविचारांनी तुमची गॅलरी भरून जाते.

टाइडीमेंटो हे फॉरवर्ड शोधते, प्रत्येक इमेज का निवडली ते सांगते, आणि तुम्ही बटण दाबल्यावरच त्या फोनच्या बिनमध्ये टाकते. तुम्ही बिन रिकामे करत नाही तोपर्यंत, 30 दिवसांपर्यंत त्या परत आणता येतात. तुमच्या फोनच्या कॅमेऱ्याने काढलेला फोटो ॲप स्वतःहून कधीच निवडणार नाही, असे ते बनवले आहे.

तुमच्या फोनमधून काहीही बाहेर जात नाही. ॲपला इंटरनेट वापरण्याची परवानगीच नाही.

हे ॲप भारतीय कुटुंबांसाठी बनवले आहे, मग ती भारतात असोत किंवा परदेशात. ते Good Morning आणि सुप्रभात, दिवाळी आणि ईद, होळी आणि ख्रिसमस, सुविचार आणि शायरी ओळखते. सापडलेल्या इमेज ते शेल्फमध्ये लावते, म्हणजे तुम्ही त्या एकत्र पाहू शकता आणि तुम्हाला जे महत्त्वाचे वाटते ते ठेवू शकता.

ॲप कसे काम करते
• ॲपला तुमचे फोटो पाहू द्या. हवे असल्यास ॲपला फक्त काही फोटो पाहू देता येतात.
• ॲप ते फोटो तुमच्या फोनमध्येच पाहते. इमेज कुठून आली, तिच्यावर काय लिहिले आहे आणि कोणत्या इमेज एकसारख्या आहेत, हे ते तपासते.
• ॲप अजून शोधत असतानाही कोणतेही शेल्फ उघडा. इमेजला स्पर्श करून निवडा, पुन्हा स्पर्श करून निवड काढा. मोठी करून पाहण्यासाठी, ती तिथे का आहे हे वाचण्यासाठी किंवा ती नेहमी ठेवण्यासाठी तिच्यावर बोट दाबून ठेवा.
• निवडलेल्या इमेज बिनमध्ये टाका. तुमचा फोन तुम्हाला पुन्हा एकदा विचारेल.
• तुम्हाला हवे तेव्हा बिन रिकामे करा. तोपर्यंत बिनमधील इमेज जागा घेतच राहतात.

शेल्फ
• शुभ सकाळ आणि शुभ रात्री
• एकसारख्या कॉपी. प्रत्येक इमेजची सर्वात मोठी कॉपी राहते. ज्या कॉपीबद्दल ॲपला कमी खात्री असते, ती निवडलेली नसते.
• सण, सणाचे नाव आणि वर्षानुसार
• वाढदिवस आणि लग्नाचे वाढदिवस
• सुविचार आणि शायरी
• भक्ती. अनेक लोक या इमेज प्रेमाने जपून ठेवतात, म्हणून आम्ही त्या स्वतःहून कधीच निवडत नाही.
• तुम्हीच पाहा. यांच्याबद्दल ॲपला खात्री नसते, उदाहरणार्थ मित्रांचा फोटो ज्यावर शुभेच्छा लिहिल्या आहेत. म्हणून यातले काहीही निवडलेले नसते.
• सुरक्षित ठेवलेल्या
• व्हिडिओ, सर्वात मोठे आधी. फक्त अगदी एकसारख्या व्हिडिओची जास्तीची कॉपी आपोआप निवडली जाते.

महत्त्वाच्या इमेज बाजूला ठेवल्या जातात
कॅमेऱ्याने काढलेले फोटो, आवडते फोटो, चेहरा असलेले खरे फोटो, कागदपत्रे, बिले, तिकिटे आणि दवाखान्याचे कागद “सुरक्षित ठेवलेल्या” या शेल्फमध्ये जातात. कोणतेही ॲप प्रत्येक इमेज अचूक ओळखू शकत नाही, म्हणून काहीही बिनमध्ये टाकण्याआधी एकदा नक्की पाहा.

गोपनीयता
• सगळे काम तुमच्या फोनमध्येच होते.
• खाते उघडावे लागत नाही, आणि तुमच्यावर नजर ठेवणारा कोणताही कोड नाही.

मोफत आणि प्रो
प्रत्येकाला प्रत्येक शेल्फ उघडून त्यातले सगळे पाहता येते. शुभ सकाळ आणि शुभ रात्रीची कार्डे, एकसारख्या कॉपी आणि “तुम्हीच पाहा” मधील इमेज बिनमध्ये टाकणे मोफत आहे. प्रो घेतल्यावर सण, वाढदिवस आणि लग्नाचे वाढदिवस, सुविचार आणि शायरी, भक्तीच्या इमेज आणि तुमचे व्हिडिओही बिनमध्ये टाकता येतात. प्रोमध्ये सणानंतर आठवण करून देण्याची सोयही मिळते: सणानंतर एक शांत सूचना, महिन्यातून जास्तीत जास्त दोन. पैसे फक्त एकदाच, सबस्क्रिप्शन नाही.

हे जाणून घ्या
• चॅट आणि गॅलरीत अनेकदा एकच फाइल असते. एखादी इमेज बिनमध्ये टाकली, तर ती चॅटमध्ये, उदाहरणार्थ WhatsApp मध्ये, कदाचित उघडणार नाही. तुमचे मेसेज आहेत तसेच राहतात.
• ॲप इमेजवरचे इंग्रजी आणि देवनागरी लिपीतले शब्द वाचते.
• ॲप मराठी, हिंदी आणि इंग्रजीत आहे, आणि त्यातली अक्षरे मोठी करता येतात.
• यासाठी Android 11 किंवा त्यापुढील फोन लागतो.
```

## Character counts

| Text | Play's limit | Characters | Room left |
|---|---|---|---|
| Name line | 30 | 24 | 6 |
| Short description | 80 | 74 | 6 |
| Full description | 4,000 | 3178 | 822 |

**How these were counted.** Google's help page gives the limits (app name 30, short description 80, full description 4,000) and says only that "character limits apply to both full-width and half-width characters" and that the numbers "are the maximum limits regardless of character type": https://support.google.com/googleplay/android-developer/answer/9859152?hl=en. It does not say how a Devanagari letter with a vowel sign or a joined consonant is counted. So the counts above are Unicode code points, the strictest likely way: every vowel sign, virama (्) and candra (ॅ, ॉ) counts as one, so क्ली is four. All Marathi letters are in the Basic Multilingual Plane, so this is also what a UTF-16 counter (the Play Console form) would show. Counted by what the eye sees as letters, every text would be shorter. It is the same count as `apps/app/tool/store_texts.dart` makes (`runes.length`). The full text has no trailing newline in the count.

For comparison: the English full description is 2,963 and the Hindi 3,063. The Marathi is longer because Marathi joins words (बिनमध्ये, फोनमध्येच) and every ॲ, ॅ and ् counts.

## Words a native speaker must decide

These are open in the app too (`docs/input/marathi.md`, "Waiting for a native speaker"). The store text uses what the app shows **today**, so that the store page and the app say the same thing. If the native speaker changes a word in the app, change it here in the same way.

1. **The name line: "गॅलरी क्लीनर".** It matches the English and Hindi titles and the search "gallery cleaner app" (C12). A Marathi alternative is "गॅलरी स्वच्छ करा", which is warmer but loses the search word. Also: does a Marathi reader write the name टाइडीमेंटो or टायडीमेंटो? The app uses टाइडीमेंटो, from `brand.json`; changing it is the owner's choice, and both places change together.
2. **"स्टोरेज फुल?"** (short description). Hindi searches use "स्टोरेज फुल" and "मेमोरी" (C12). In Marathi, "मेमरी फुल?" may be what people say. I found no Marathi search data (see below).
3. **"निवड तुमची."** for "You choose." Alternatives: "तुम्ही ठरवा." The app avoids "तुम्हीच ठरवा", which can sound like passing the job back (marathi.md item 51).
4. **The word for a tap: "स्पर्श करा".** The app still says "इमेजला स्पर्श करून निवडा" (`howChoose`, `reviewHint`), because item 10 of marathi.md is open: "टॅप करा" or "दाबा". In the first paragraph I avoided the question with "तुम्ही बटण दाबल्यावरच", as the Hindi does.
5. **Shelf names, as the app shows them today:** "तुम्हीच पाहा" (item 12: "एकदा पाहून घ्या"?) and "सुरक्षित ठेवलेल्या" (item 50: "जपून ठेवलेल्या इमेज" or "सुरक्षित ठेवलेले फोटो"). Both stand in the shelf list, in "महत्त्वाच्या इमेज बाजूला ठेवल्या जातात" and in "मोफत आणि प्रो".
6. **"शेल्फ"** or "कप्पा"; **"इमेज"** or "चित्र"; **"पाहा"** or "बघा" (the last list in marathi.md).
7. **"सणानंतर आठवण करून देण्याची सोय"** for festival reminders, from `proReminders`. The bare "आठवण" clashes with "आठवणी" (memories) in the tagline (item 26). And "एक शांत सूचना" is the app's `remindersDetail`; C11 suggested "आवाज न करता एक सूचना" (item 55), which Track B left for now.
8. **"शुभ सकाळची कार्डे"** and **"शुभ सकाळचे मेसेज"**: the app's shelf is "शुभ सकाळ आणि शुभ रात्री". Is "कार्डे" what people call these images, or "फोटो" / "इमेज"?
9. **"भारतीय कुटुंबांसाठी … मग ती भारतात असोत किंवा परदेशात".** The English says "Indian and desi families"; I left "देसी" out, as the Hindi does.
10. **"चेहरा असलेले खरे फोटो"** is the app's `howSafe`. C11 item 34 found the word order translated; it is kept so that store and app agree.

## Only true promises

Every sentence says what the English description says, and the English was checked against `main` in `docs/input/claims.md` (C16). I added nothing. Three places needed care:

- **"Good Morning आणि सुप्रभात … ओळखते"**: I kept the English pair and did not write that the app knows "शुभ सकाळ". `packages/engine/assets/rules/words.csv` on `main` (`7508672`) has no "शुभ सकाळ" and no "shubh sakal" in any spelling; it has "शुभ रात्री" once, as a Hindi spelling. Marathi good-morning cards that say only "शुभ सकाळ" are found only through other signs (where the image came from, how it looks). I have written this into `docs/input/for_track_a.md`. Until Track A adds the words, the Marathi page should not promise more. The shelf name "शुभ सकाळ आणि शुभ रात्री" is the app's own and is fine.
- **"इंग्रजी आणि देवनागरी लिपीतले शब्द वाचते"**: the English says "Devanagari, the script of Hindi". Writing "the script of Marathi" would be true of the script but could be read as "it understands Marathi cards", which is the point above. So the sentence names the script only.
- **"ॲप मराठी, हिंदी आणि इंग्रजीत आहे"**: true (T21 in claims.md). Gujarati, Bengali, Tamil and Telugu are written but not offered.

No word from the CLAUDE.md "Never" list: no junk, trash, spam or useless (no कचरा), no best, boost or speed up, no measured time or size. "साफ" does not appear: images go "बिनमध्ये", never "साफ", and nothing is "साफ" next to भक्ती (marathi.md, "Use these the same way everywhere"). Payment is "पैसे फक्त एकदाच", never an order to pay.

Google's metadata policy also forbids emojis, ALL CAPS, ranking words ("#1", "Popular") and price or promotion text in the title: https://support.google.com/googleplay/android-developer/answer/9898842?hl=en. The name line has none.

## Google Play: Marathi is offered

Yes. Play Console's page "Translate and localize your app" lists **Marathi – mr-IN** among the languages in which you can add your own translations of the store listing: https://support.google.com/googleplay/android-developer/answer/9844778?hl=en. Marathi is **not** in Google's free machine-translation list (ten languages, none Indian), so the text has to be added by hand. Read on 26 December 2026 (Google's stored copy of 21 December).

Do not confuse it with https://support.google.com/googleplay/android-developer/table/4419860?hl=en: that list is the languages of the Play Console screens themselves, and Marathi is not on it. That says nothing about store listings.

The help page "Create and set up your app" says that translations of the app details, with screenshots in that language, are added on the Store listings page (Grow users > Store presence > Store listings): https://support.google.com/googleplay/android-developer/answer/9859152?hl=en. If no Marathi screenshots are added, Play shows the default ones.

## Apple's App Store: Marathi is offered today

Yes. Apple's "App Store localizations" reference lists **Marathi** among the 50 languages for an app's metadata, and the row for India (IND) reads: default language English (U.K.), additional languages Bangla, Gujarati, Hindi, Kannada, Malayalam, **Marathi**, Odia, Punjabi, Tamil, Telugu, Urdu: https://developer.apple.com/help/app-store-connect/reference/app-store-localizations/. Read on 26 December 2026 (stored copy of 25 December). The page does not give the locale code; it links to Apple's page on locale shortcodes, which I did not open.

This file has no Apple texts. Apple needs its own name (30), subtitle (30), keywords (100), promotional text (170) and description (4,000), as in `store/words/hi/apple/`. The full description above can serve as the start of the Apple description, but the Apple English one differs in places (iPhone, videos, Hindi words on iPhone), so it has to be written from `store/words/en/apple/description.txt`, not copied.

## Marathi search words

I could not find evidence. Google's autocomplete service, which C12 used, is not reachable from where I work today, and two web searches in Marathi ("मोबाईल स्टोरेज फुल झाले तर काय करावे", "मोबाईलची मेमरी फुल झाली") returned Hindi and English pages, not Marathi ones. C12 found that Hindi users type फोटो, फुल, डिलीट and मेमोरी without the dot, and the text above already writes फोटो and फुल that way. Words worth testing in Marathi later, as guesses only: "मोबाईल मेमरी फुल", "फोटो डिलीट", "गॅलरी क्लीनर", "शुभ सकाळ फोटो" (which, like "good morning" in C12, is probably a search for images to send, not to remove).

## Not done here

- The Pro title and Pro description, and the six picture descriptions (`picture_descriptions.txt`), are not written in Marathi.
- There are no Marathi screenshots. `apps/app/tool/store_pictures.dart` draws English and Hindi only.
- `store/make.sh` and `apps/app/tool/store_texts.dart` know `en` and `hi` only. To ship these texts, Track B would add `store/words/mr/google/` and teach the script a third language; that folder is Track B's, so I did not touch it.
