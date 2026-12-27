# C7: Hindi, read aloud

25 December 2026

I read every Hindi line in the app, the two stores and the website the way Rakesh Uncle would hear it. Most of it is already warm and plain, and it says "आप" throughout. The one line that breaks PRODUCT.md outright is the Pro text. In the app, both store listings and the Play Pro description it says a shelf "साफ़ होती है", and the list of those shelves includes भक्ति. Because of the name Shuddhify, that reads as "cleansing devotional images", which is the exact reading PRODUCT.md forbids. The website already says "हटाना / बिन में डालना" here, and the app and stores should copy it. The next problem is the select buttons. "एक भी न चुनें", "यह तस्वीर न चुनें" and "हमारी चुनी तस्वीरें चुनें" sound like warnings or riddles, not buttons, and three of the store screenshots show them. The word "छोड़ना" for untick can mean "keep" as well as "untick". "ख़रीदारी वापस लाएँ" sounds like returning the purchase for a refund. Two lines about emptying the bin don't make clear that the images are gone for good. Smaller problems: "कुछ ही फ़ोटो दिखाई हैं" (the person allowed access, they didn't "show" anything), a few gender slips with "लगती है", Sanskrit-style day names (मातृ दिवस), and "स्वाइप" and "टैप". Tap is called three different things across the sources, and Pro is written two ways. The files under `store/ready/` are copies of `store/words/hi/` with the name filled in, so fix `words/hi` and rebuild. The Hindi screenshots show the old app lines, so they need to be made again after the app is fixed. One question for the owner: the tagline "फ़ॉरवर्ड साफ़" itself uses साफ़ about forwards. I have left it alone and flagged only the lines where साफ़ touches a shelf or a list of shelves.

Placeholders are kept exactly as they are. Lines not listed here are fine as they stand.

## 1. App: `apps/app/lib/l10n/app_hi.arb` (28)

1. **`proWhat`**: "ये शेल्फ़ भी साफ़ करें:" → "प्रो से इन शेल्फ़ की तस्वीरें भी बिन में डाल सकते हैं:". Why: the list that follows includes भक्ति, so this says "clean the devotional shelf". PRODUCT.md bans that.
2. **`doneProBody`**: "प्रो से ये शेल्फ़ भी साफ़ होती हैं: {shelves}। एक बार भुगतान, कोई सब्सक्रिप्शन नहीं।" → "प्रो लेकर आप इन शेल्फ़ की तस्वीरें भी बिन में डाल सकते हैं: {shelves}। बस एक बार पैसे देने हैं, कोई सब्सक्रिप्शन नहीं।" Why: same साफ़ + भक्ति problem. "एक बार पैसे देने हैं" is how people say it.
3. **`proRestore`**: "ख़रीदारी वापस लाएँ" → "पहले ख़रीदा प्रो फिर से पाएँ". Why: the current line sounds like "return the purchase" or "get a refund".
4. **`reviewUntickAll`**: "एक भी न चुनें" → "सबका चुनाव हटाएँ". Why: it reads as an order ("don't pick any"), not a button. It is visible in store screenshots 2 and 4.
5. **`reviewUntickOne`**: "यह तस्वीर न चुनें" → "इसका चुनाव हटाएँ". Why: it sounds like a warning. It is the big button in store screenshot 3.
6. **`reviewTickPicks`**: "हमारी चुनी तस्वीरें चुनें" → "हमारी सुझाई तस्वीरें चुनें". Why: "चुनी … चुनें" twice is a tongue-twister and unclear.
7. **`reviewHint`**: "तस्वीर को चुनने या छोड़ने के लिए उसे छुएँ। बड़ा देखने के लिए दबाकर रखें।" → "तस्वीर छूकर चुनें, फिर से छूकर चुनाव हटाएँ। बड़ा देखने के लिए उस पर उँगली दबाकर रखें।" Why: "छोड़ना" can mean "keep" or "leave alone", which is the opposite risk.
8. **`howChoose`**: "तस्वीर को चुनने या छोड़ने के लिए उस पर टैप करें। …" → "तस्वीर छूकर चुनें, फिर से छूकर चुनाव हटाएँ। बड़ा देखने और वजह पढ़ने के लिए उँगली दबाकर रखें। आपके कहे बिना कुछ नहीं हटेगा।" Why: "टैप" here but "छुएँ" in the hint, and the same छोड़ना problem.
9. **`binEmptyNote`**: "जगह बनाने के बाद ये तस्वीरें वापस नहीं लाई जा सकतीं।" → "बिन ख़ाली करने पर ये तस्वीरें हमेशा के लिए मिट जाएँगी, फिर वापस नहीं आएँगी।" Why: "जगह बनाना" sounds harmless and hides that the images are deleted for good.
10. **`scanLooking`**: "आपकी फ़ोटो देखी जा रही हैं" → "आपकी फ़ोटो में फ़ॉरवर्ड ढूँढ रहे हैं…". Why: the passive "being looked at" sounds like someone is watching his photos.
11. **`permissionSelectedTitle`**: "आपने कुछ ही फ़ोटो दिखाई हैं" → "आपने ऐप को कुछ ही फ़ोटो देखने दी हैं". Why: he didn't "show" anything. He gave access.
12. **`scanSelectedNote`**: "आपने कुछ ही फ़ोटो दिखाई हैं, इसलिए ऐप सिर्फ़ उन्हीं को देखता है।" → "आपने ऐप को कुछ ही फ़ोटो देखने दी हैं, इसलिए ऐप सिर्फ़ उन्हीं में ढूँढता है।" Why: same as 11.
13. **`nothingFoundSelected`**: "आपकी दिखाई फ़ोटो में कोई फ़ॉरवर्ड नहीं है।" → "जो फ़ोटो आपने ऐप को देखने दीं, उनमें कोई फ़ॉरवर्ड नहीं है।" Why: "आपकी दिखाई फ़ोटो" is clumsy and unclear.
14. **`permissionUseSelected`**: "यही फ़ोटो देखें" → "इन्हीं फ़ोटो में ढूँढें". Why: it reads as telling him to look at the photos himself.
15. **`guardDocument`**: "यह कोई दस्तावेज़ लगती है।" → "यह कोई दस्तावेज़ लगता है।" Why: दस्तावेज़ is masculine, so लगती sounds wrong aloud.
16. **`guardMedical`**: "यह इलाज से जुड़ा काग़ज़ लगती है।" → "यह डॉक्टर या इलाज का काग़ज़ लगता है।" Why: the gender doesn't match (काग़ज़ … लगती), and the new line is simpler.
17. **`reasonDesignedCard`**: "यह फ़ोटो नहीं, बनाया हुआ कार्ड लगती है।" → "यह कैमरे की फ़ोटो नहीं, बनाया हुआ कार्ड लगता है।" Why: the gender doesn't match (कार्ड … लगती).
18. **`guardFavourite`**: "यह आपकी पसंदीदा में है।" → "आपने इसे पसंदीदा (Favourite) में रखा है।" Why: "पसंदीदा में" is missing a noun and sounds broken.
19. **`guardFaceInPhoto`**: "यह किसी चेहरे वाली असली फ़ोटो है।" → "यह असली फ़ोटो है, इसमें किसी का चेहरा है।" Why: "किसी चेहरे वाली" is a translated word order.
20. **`eraseWhat`**: "ऐप ने जो कुछ ढूँढा, और आपकी चुनी हुई भाषा और अक्षरों का आकार, सब भूल जाएगा। …" → "ऐप वह सब भूल जाएगा जो उसने ढूँढा था, और आपकी चुनी भाषा और अक्षरों का आकार भी। आपकी फ़ोटो वैसी ही रहेंगी।" Why: the subject is broken ("ऐप ने … भूल जाएगा").
21. **`binStepOpen`**: "तस्वीर (Photos) ऐप खोलें।" → "तस्वीरें (Photos) ऐप खोलें।" Why: on a Hindi iPhone the app is called "तस्वीरें". Check `binStepFind`, `binStepSelect`, `binStepDelete` and `binStepRecover` against a real Hindi iPhone too. I could not confirm Apple's Hindi names for Utilities, Recently Deleted and Recover.
22. **`festivalName`**: "मातृ दिवस", "पितृ दिवस", "मित्रता दिवस" → "मदर्स डे", "फ़ादर्स डे", "फ़्रेंडशिप डे". Also "ईद उल फ़ित्र" → "ईद-उल-फ़ित्र" and "ईद उल अज़हा" → "ईद-उल-अज़हा (बकरीद)". Why: the first three sound like a textbook, and the cards themselves say "Happy Mother's Day". बकरीद is the everyday north Indian name.
23. **`swipeHow`**: "बिन के लिए बाईं ओर स्वाइप करें, रखने के लिए दाईं ओर।" → "बिन में डालने के लिए तस्वीर को उँगली से बाईं ओर सरकाएँ, रखने के लिए दाईं ओर।" Why: "स्वाइप" is jargon to him.
24. **`swipeUndo`**: "वापस लें" → "पहले जैसा करें". Why: it is too close to "वापस लाएँ" (bring back from the bin). Android in Hindi uses "पहले जैसा करें" for undo.
25. **`whyBestCopy`**: "यह सबसे अच्छी कॉपी है। आप इसे न चुनें, तो यह बनी रहेगी।" → "यह सबसे अच्छी कॉपी है। जब तक आप इसे नहीं चुनते, यह फ़ोन में रहेगी।" Why: the "न चुनें, तो" condition is awkward.
26. **`reasonNoCameraDetails`**: "इसमें कैमरे की जानकारी नहीं है।" → "इसमें यह जानकारी नहीं है कि यह किस कैमरे से ली गई।" Why: "कैमरे की जानकारी" means nothing to him.
27. **`binImage`** (screen reader): "बिन की {total} में से तस्वीर {place}" → "बिन की तस्वीर, {total} में से {place}". Why: the word order is garbled when read aloud.
28. **`shelfProtected`**: "सुरक्षित रखी गईं" → "सुरक्षित रखी तस्वीरें". Why: as a title it has no noun and sounds cut off. This wording comes from the PRODUCT.md table, so the owner has to change it there first.

## 2. Stores: `store/words/hi/` (rebuild `store/ready/…/hindi` after) (13)

1. **`google/full_description.txt` line 33, `apple/description.txt` line 32**: "…और "आप देख लीजिए" को साफ़ करना मुफ़्त है। प्रो से …, और भक्ति की शेल्फ़ भी साफ़ होती हैं। …" → "हर कोई हर शेल्फ़ खोलकर सब कुछ देख सकता है। सुप्रभात और शुभ रात्रि, एक जैसी कॉपी, और “आप देख लीजिए” वाली तस्वीरें बिन में डालना मुफ़्त है। त्योहार, जन्मदिन और सालगिरह, सुविचार और शायरी, और भक्ति वाली तस्वीरें बिन में डालने के लिए प्रो चाहिए। इसके लिए बस एक बार पैसे देने होते हैं, कोई सब्सक्रिप्शन नहीं।" Why: साफ़ is used about the devotional shelf. "आप देख लीजिए को साफ़ करना" also makes no sense.
2. **`google/pro_description.txt`**: "…, और भक्ति की शेल्फ़ भी साफ़ करें। एक बार भुगतान, कोई सब्सक्रिप्शन नहीं।" → "त्योहार, जन्मदिन और सालगिरह, सुविचार और शायरी, और भक्ति वाली तस्वीरें भी बिन में डालें। बस एक बार पैसे, कोई सब्सक्रिप्शन नहीं।" Why: same साफ़ + भक्ति problem.
3. **Screenshots `2_review.png`, `4_confirm.png`, `3_why.png`** (Play and both iPhone sizes): they show "एक भी न चुनें", "यह तस्वीर न चुनें" and "चुनने या छोड़ने". Why: make them again once app items 4, 5 and 7 are fixed.
4. **`google/short_description.txt`**: "सुप्रभात, त्योहार और बाक़ी फ़ॉरवर्ड साफ़ करें। क्या हटाना है, आप चुनें।" → "सुप्रभात, त्योहार और दूसरे फ़ॉरवर्ड ढूँढें और हटाएँ। क्या हटाना है, आप चुनें।" Why: it uses साफ़ about a group of images. Owner's call, since the tagline does the same.
5. **Line 8 in both descriptions**: "आप चाहें तो सिर्फ़ कुछ फ़ोटो भी दिखा सकते हैं।" → "आप चाहें तो ऐप को सिर्फ़ कुछ फ़ोटो देखने दे सकते हैं।" Why: he gives access, he doesn't "show".
6. **Line 10 in both descriptions**: "तस्वीर को चुनने या छोड़ने के लिए उसे छुएँ। …" → "तस्वीर छूकर चुनें, फिर से छूकर चुनाव हटाएँ। बड़ा देखने और वजह पढ़ने के लिए उँगली दबाकर रखें।" Why: छोड़ना is ambiguous, and this should match the app.
7. **`google/full_description.txt` line 36**: "बिन में डाली गई तस्वीर हो सकता है चैट में न खुले, जैसे WhatsApp में।" → "हो सकता है कि बिन में डाली गई तस्वीर चैट में भी न खुले, जैसे WhatsApp में।" Why: broken word order.
8. **`apple/description.txt` line 37**: "जिन कार्ड पर सिर्फ़ हिन्दी लिखी है, वे हो सकता है न मिलें।" → "जिन कार्ड पर सिर्फ़ हिन्दी लिखी है, हो सकता है कि ऐप उन्हें न ढूँढ पाए।" Why: broken word order.
9. **Line 5 in both descriptions and `apple/promotional_text.txt`**: "भारतीय और देसी परिवारों के लिए" → "भारतीय परिवारों के लिए, चाहे वे भारत में हों या विदेश में". Why: "Indian and desi" is the same thing said twice. It is a translation of the English.
10. **Line 25 in both descriptions**: "…और इलाज के काग़ज़ "सुरक्षित रखी गईं" में जाते हैं।" → "…और इलाज के काग़ज़ अलग शेल्फ़ “सुरक्षित रखी गईं” में रहते हैं। ऐप इन्हें कभी नहीं चुनता।" Why: "go into 'kept safe'" is unclear.
11. **`apple/description.txt` line 36**: "एक डिवाइस पर मिटाई गई तस्वीर बाक़ी डिवाइस से भी हट जाती है।" → "एक डिवाइस पर बिन में डाली गई तस्वीर बाक़ी डिवाइस से भी हट जाती है।" Why: मिटाई sounds permanent. Moving to the bin is what syncs.
12. **`apple/description.txt` lines 3 and 12**: "Recently Deleted" in English only → use the same Hindi-plus-English form as the app, e.g. "Photos ऐप के ‘हाल ही में डिलीट किए गए’ (Recently Deleted)". Why: it doesn't match the app's steps. Check the Hindi label on a real iPhone.
13. **Line 30 (Google) / 29 (Apple)**: "न अकाउंट, न विज्ञापन, न ट्रैकर।" → "न खाता बनाना है, न विज्ञापन, न ही आप पर नज़र रखने वाला कोई कोड।" Why: "ट्रैकर" is jargon to him, and the website says खाता.

## 3. Website: `gallery-cleaner-site/public/hi/` (18)

1. **`support.html`, "फ़ोन अब भी भरा हुआ है"**: "ख़ाली किया हुआ बिन वापस नहीं आता।" → "बिन ख़ाली करने के बाद उसकी तस्वीरें वापस नहीं आ सकतीं।" Why: it literally says "the emptied bin doesn't come back".
2. **`support.html`, "Pro ख़रीदा, पर दिख नहीं रहा"**: "“ख़रीदारी वापस लाएँ” पर टैप करें" → use the new button name from app item 3, e.g. "“पहले ख़रीदा प्रो फिर से पाएँ” दबाएँ". Why: it sounds like a refund, and it should match the app.
3. **`support.html`, Android restore**: "ऐप खोलें, बिन में जाएँ, तस्वीरें चुनें और वापस लाने के लिए टैप करें।" → "ऐप में बिन खोलें। सब वापस चाहिए तो “सब वापस लाएँ” दबाएँ, कुछ ही चाहिए तो उन्हें छूकर चुनें और वापस लाने वाला बटन दबाएँ। आपका फ़ोन एक बार पूछेगा।" Why: "tap" what? It doesn't name the button.
4. **`support.html`, Android free space**: "ऐप में बिन खोलें और जगह बनाने वाला बटन चुनें।" → "ऐप में बिन खोलें और “अभी जगह बनाएँ” दबाएँ।" Why: it should name the real button.
5. **`how-it-works.html`, "शेल्फ़" intro**: "आपको बस वही छोड़नी हैं जो रखनी हों।" → "आपको बस उन तस्वीरों का चुनाव हटाना है जिन्हें आप रखना चाहते हैं।" Why: "छोड़नी" here means untick, which is the opposite of how he hears it.
6. **`questions.html`, "क्या यह अपने आप कुछ मिटाता है?"**: "नहीं। तस्वीरें आप चुनते हैं, हाँ आप कहते हैं, और आपका फ़ोन भी पूछता है।" → "नहीं। पहले आप तस्वीरें चुनते हैं, फिर “बिन में डालें” दबाते हैं, और आपका फ़ोन भी एक बार पूछता है।" Why: "हाँ आप कहते हैं" is broken word order.
7. **`index.html`, "भारतीय परिवारों के लिए…"**: "प्यार सच्चा है, और भरी हुई गैलरी भी।" → "प्यार अपनी जगह है, पर गैलरी भी तो भर जाती है।" Why: the English joke doesn't survive translation.
8. **Pro written as Latin "Pro"** (`questions.html`, `terms.html`, `support.html`, `privacy.html`) → "प्रो". Why: the app and stores say प्रो, so the same thing has two names.
9. **`index.html`, "फ़ैसला आपका"**: "आपके टैप किए बिना कुछ नहीं हटता।" → "आपके कहे बिना कुछ नहीं हटता।" Why: "टैप" is jargon, and the app already says "आपके कहे बिना".
10. **`how-it-works.html`, step 4**: "तस्वीर को चुनने या छोड़ने के लिए उस पर टैप करें। बड़ा देखने के लिए दबाकर रखें।" → "तस्वीर छूकर चुनें, फिर से छूकर चुनाव हटाएँ। बड़ा देखने के लिए उँगली दबाकर रखें।" Why: टैप and छोड़ना, and it should match the app.
11. **"दिखाएँ / दिखाते हैं / दिखाई हैं" for limited access** (`how-it-works.html` step 1, `questions.html` "इसे मेरी सारी फ़ोटो…", `privacy.html` "ऐप क्या देखता है", `support.html` "ऐप को मेरी फ़ोटो नहीं दिख रहीं") → "आप चाहें तो ऐप को सिर्फ़ कुछ फ़ोटो देखने दें, ऐप बस उन्हीं को देखेगा।" Why: he gives access, he doesn't show.
12. **`questions.html`, "मेरी WhatsApp चैट का क्या होगा?"**: "बिन में डाली गई तस्वीर हो सकता है चैट में न खुले।" → "हो सकता है कि बिन में डाली गई तस्वीर चैट में न खुले।" Why: broken word order.
13. **`questions.html`, "इसे मेरी सारी फ़ोटो क्यों देखनी हैं?"**: "फ़ॉरवर्ड बाक़ी सब तस्वीरों में मिले होते हैं" → "फ़ॉरवर्ड आपकी बाक़ी तस्वीरों में घुले-मिले रहते हैं". Why: "मिले होते हैं" can mean "are found".
14. **`index.html` meta description and `questions.html` "यह ऐप किसके लिए है?"**: "भारतीय और देसी परिवारों" → "भारतीय परिवारों, वे भारत में हों या विदेश में". Why: the same thing said twice.
15. **`terms.html`, "मुफ़्त और Pro"**: "ख़रीदने के बाद आप उसी तरह के दूसरे फ़ोन पर, एंड्रॉइड या आईफ़ोन, उसी स्टोर खाते से Pro वापस पा सकते हैं।" → "नया फ़ोन लें, तो उसी स्टोर खाते से प्रो फिर से पा सकते हैं: एंड्रॉइड से एंड्रॉइड पर, आईफ़ोन से आईफ़ोन पर।" Why: the current sentence is hard to follow.
16. **`privacy.html`, "ऐप क्या नहीं करता"**: "आईफ़ोन में ऐसी कोई अनुमति दिखाई नहीं देती" → "आईफ़ोन में इंटरनेट की ऐसी कोई अलग अनुमति होती ही नहीं". Why: "isn't visible" sounds like something is hidden.
17. **`index.html`, "सारा काम आपके फ़ोन में"**: "आपकी फ़ोटो आपके फ़ोन में ही देखी जाती हैं और हमारे पास कभी नहीं आतीं।" → "ऐप आपकी फ़ोटो आपके फ़ोन में ही देखता है। वे हमारे पास कभी नहीं आतीं।" Why: the passive "are looked at" sounds like someone is watching.
18. **`index.html`, under the sample cards**: "यह बस एक चित्र है:" → "यह सिर्फ़ समझाने के लिए है:". Why: "चित्र" is bookish and unclear here.

`terms.html` heading "मिटाने से पहले देख लें" is covered by the terms list below: it should be "बिन में डालने से पहले देख लें".

## Use these the same way everywhere

- **Move to the bin:** "बिन में डालना" (short form "हटाना"). Never "मिटाना" or "डिलीट" for this.
- **Delete for good:** "मिटाना" only for emptying the bin and erasing the app's data.
- **Empty the bin / free space:** "बिन ख़ाली करना", then "जगह बनना". Always say that the images can't come back.
- **Clean, साफ़:** only for the गैलरी (and the tagline, if the owner keeps it). Never for a shelf, and never anywhere near भक्ति.
- **Tick:** "चुनना". **Untick:** "चुनाव हटाना". Never "छोड़ना" or "न चुनें".
- **Tap an image:** "छूना". **Press a button:** "दबाना". **Hold:** "उँगली दबाकर रखना". No "टैप" or "स्वाइप".
- **Bring back from the bin:** "वापस लाना". **Undo:** "पहले जैसा करें".
- **Limited photo access:** "ऐप को कुछ ही फ़ोटो देखने देना". Not "दिखाना".
- **Forwards:** "तस्वीर". **His own photos:** "फ़ोटो". Both feminine. **शेल्फ़:** feminine. **बिन:** masculine. **कॉपी:** feminine.
- **Pro:** "प्रो" in all Hindi text.
- **Account:** "खाता". **Payment:** "एक बार पैसे", plus "कोई सब्सक्रिप्शन नहीं".
- **iPhone menu names:** the Hindi label with the English in brackets, the same in the app, the stores and the website.
- **Audience:** "भारतीय परिवार", not "भारतीय और देसी".
- **Spelling:** "बाक़ी" with the nukta (`permissionSelected` has "बाकी"), and "हिन्दी" as now.

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Hindi, and every change below should be read by one before it ships.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines, `binUnconfirmed`, and the new sentence in `apps/app/assets/privacy/hi.txt`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. No Hindi word is wider than its space. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. Placeholders are unchanged.

The worst problem is the count under the heading. The heading says "आपकी फ़ोटो में फ़ॉरवर्ड ढूँढ रहे हैं", so "कुल 12,000 तस्वीरें" right under it sounds like 12,000 forwards were found, which would frighten anyone. The number is everything in the gallery. Second, "आपको रुकने की ज़रूरत नहीं" can be heard as "no need to stop", with the Stop button just below.

1. **`scanCharging`**: fine.
2. **`scanStill`**: "खोज जारी है, चैट से आई तस्वीरें पहले। आपको रुकने की ज़रूरत नहीं।" → "खोज जारी है, पहले चैट से आई तस्वीरों में। आपको इंतज़ार करने की ज़रूरत नहीं।" Why: "रुकना" means stop as well as stay, so next to the "रोकें" button it can sound like "you don't need to stop"; "इंतज़ार" is wait, and the first half gets a place to search in instead of a loose list.
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "आपकी पहली {number} तस्वीरें तैयार हैं" → "पहली {number} तस्वीरें मिल गईं". Why: "आपकी पहली तस्वीरें" sounds like his earliest photos, and "तस्वीरें तैयार हैं" sounds like prints that were made; "मिल गईं" says the app found them. One line shorter at double size. **Native speaker to decide:** "मिल गईं" or "देखने के लिए तैयार हैं".
5. **`firstSee`**: fine.
6. **`firstInAll`**: "कुल {number} तस्वीरें।" → "फ़ोन में कुल {number} तस्वीरें हैं।" Why: under a heading about finding forwards, the bare count sounds like forwards found; "फ़ोन में" makes it the whole gallery. Same length on screen.
7. **`firstFromChats`**: "कुल {number} तस्वीरें, इनमें से {chats} चैट से।" → "फ़ोन में कुल {number} तस्वीरें, इनमें से {chats} चैट से आईं।" Why: the same as 6, and "चैट से" needs its verb to be heard as "came from chats". One line longer (4 at double size), which can make the first-win card one line taller. **Native speaker to decide:** when a person let the app see only some photos, "फ़ोन में" says too much; "ऐप को कुल {number} तस्वीरें देखनी हैं" is exact in both cases but one more line again (5).
8. **`doneGoesOn`**: fine. Read together with `scanCharging`, as the Done screen shows them, it is fine too.
9. **`someFailed`**: fine.
10. **`videosNotMoved`**: fine.
11. **`binUnconfirmed`**: fine.
12. **Privacy, the new sentence** (`assets/privacy/hi.txt`, line 9): "अगर आप खोज शुरू करके उसके पूरी होने से पहले ऐप बंद कर दें, तो ऐप फ़ोन चार्ज होते समय उस खोज को अपने आप पूरा कर सकता है। … वह अपने आप कभी कुछ बिन में नहीं डालता और न मिटाता है। …" → "अगर आप खोज शुरू करके उसके पूरा होने से पहले ऐप बंद कर दें, तो फ़ोन चार्ज होते समय ऐप उस खोज को अपने आप पूरा कर सकता है। वह सिर्फ़ तस्वीरें देखता और छाँटता है, और यह आपके फ़ोन में ही होता है। वह अपने आप कभी कुछ न बिन में डालता है, न मिटाता है। “रोकें” दबाने के बाद खोज आगे नहीं चलती।" Why: "पूरा होने" is the standard form, and "नहीं डालता और न मिटाता है" mixes two patterns where "न … न" reads cleanly aloud. The meaning matches the English.

Count: 5 of 12 changed (`scanStill`, `firstReady`, `firstInAll`, `firstFromChats`, the privacy sentence).

**Track B, 26 December 2026:** every change above is in the app. When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`, and two sentences of the privacy policy (the small copy of each image, and reminders on iPhone).

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Hindi, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), and the new sentences of `apps/app/assets/privacy/hi.txt`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged.

Nothing is wider than its space. The worst problem is the year's title, "फ़ॉरवर्ड में आपका 2026", which keeps English word order; on the shared card "मेरा" can also be heard as forwards I sent. Next, "ऐप इन्हें कभी नहीं छूता" under the camera's photos is untrue since the app shows one of them after a clean (finding 6 in `safety3.md`). In the policy, "आप इसे रोक सकते हैं" can be heard as stopping the search.

1. **`scanStill`**: fine.
2. **`scanCharging`**: fine.
3. **`noticeOffer`**: fine.
4. **`noticeOn`**: fine.
5. **`noticeTakeBack`**: fine.
6. **`noticeBlocked`**: fine.
7. **`noticeAllow`**: "सूचना की अनुमति दें" → "सूचनाएँ चालू करें". Why: the button opens the phone's settings, where the person switches notices on; "अनुमति दें" sounds as if the tap itself grants something. "चालू करें" is the word Indian phones use there. 102 of 240 at double size, one line. **Native speaker to decide.**
8. **`noticeChannel`**: fine.
9. **`noticeTitle`**: fine.
10. **`noticeBody`**: fine.
11. **`noticeBodyNone`**: fine.
12. **`howNotice`**: fine.
13. **`yearTitle`**: "फ़ॉरवर्ड में आपका {year}" → "{year} में आपको आए फ़ॉरवर्ड". Why: "फ़ॉरवर्ड में आपका 2026" is English word order and sounds translated; the new title says plainly what is counted. Widest word 144 of 280 at the title's 1.7×. **Native speaker to decide.**
14. **`yearTitleSoFar`**: "फ़ॉरवर्ड में आपका {year}, अब तक" → "{year} में अब तक आपको आए फ़ॉरवर्ड". The same.
15. **`yearMine`**: "फ़ॉरवर्ड में मेरा {year}" → "{year} में मुझे आए फ़ॉरवर्ड". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "फ़ॉरवर्ड में मेरा {year}, अब तक" → "{year} में अब तक मुझे आए फ़ॉरवर्ड". The same.
17. **`yearMornings`**: fine.
18. **`yearMorningsMine`**: fine.
19. **`yearAll`**: fine.
20. **`yearAllMine`**: fine.
21. **`yearMorningCards`**: fine.
22. **`yearFestivals`**: fine.
23. **`yearBirthdays`**: fine.
24. **`yearQuotes`**: fine.
25. **`yearBusiestDay`**: fine.
26. **`yearTopFestival`**: fine.
27. **`yearCounted`**: fine.
28. **`yearShareWhat`**: fine.
29. **`proScreenshots`**: fine.
30. **`screenshotsTitle`**: fine.
31. **`screenshotsFound`**: fine.
32. **`screenshotsNote`**: fine.
33. **`screenshotsTickYear`**: fine.
34. **`whyScreenshot`**: fine.
35. **`firstFromChatsSize`**: fine.
36. **`spaceTitle`**: fine.
37. **`spaceIntro`**: fine.
38. **`spaceChats`**: fine.
39. **`spaceChatVideos`**: fine.
40. **`spaceScreenshots`**: fine.
41. **`spaceDownloads`**: fine.
42. **`spaceCamera`**: fine.
43. **`spaceCameraNote`**: "ऐप इन्हें कभी नहीं छूता।" → "ऐप इन्हें कभी न चुनता है, न हटाता है।". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them. "छूना" is vague as well.
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: fine.
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "यह फ़ोटो आपने रखी" → "यह फ़ोटो आपने सँभालकर रखी". Why: "यह फ़ोटो आपने रखी" reads as a plain fact; "सँभालकर" (with care) carries the warmth of "You kept this one". 131 of 256, two lines at double size, as now. **Native speaker to decide.**
50. **`keptWeek`**: fine.
51. **`keptNotThis`**: fine.
52. **`keptOff`**: fine.
53. **`keptNoMore`**: fine.
54. **`keptOffNow`**: fine.
55. **`settingsKept`**: fine.
56. **`settingsKeptDetail`**: fine.
57. **`ratingAsk`**: fine.
58. **`ratingYes`**: fine.
59. **`ratingNo`**: fine.

Privacy, `apps/app/assets/privacy/hi.txt`, lines 17 and 24 to 35:

1. **what stays, the new part "कितनी बार तस्वीरें बिन में डालीं, ऐप ने रेटिंग के लिए कब पूछा"**: fine.
2. **heading “पूरी होने पर मुझे बताएँ”**: fine.
3. **notice, first paragraph**: fine.
4. **notice, second paragraph**: → "…जब तक खोज चल रही है, आप यह सूचना रद्द कर सकते हैं। …" Why: "आप इसे रोक सकते हैं" can be heard as "you can stop the search"; the English says that the notice can be taken back, and the Marathi says "रद्द".
5. **heading "सफ़ाई के बाद आपकी एक फ़ोटो"**: fine.
6. **own photo, first paragraph**: fine.
7. **own photo, second paragraph**: fine.
8. **card, the new sentence about the year card**: fine.
9. **heading "अगर आप ऐप को रेटिंग देते हैं"**: fine.
10. **rating, Android**: fine.
11. **rating, iPhone**: fine.
12. **rating, the review goes to the store**: fine.

Count: 7 of 59 app lines changed, and 1 of 12 sentences of the privacy policy.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Hindi, and every change below should be read by one before it ships.

New since 638f528 in this language: `screenshotsNote` at the top of the Screenshots page (#188), and two changes in `apps/app/assets/privacy/hi.txt` under the notes the app keeps: a sentence about screenshots and a paragraph about the year's notes (A36, #183). Read aloud against `app_en.arb` and `privacy/en.txt`. Widths were not measured: the note wraps freely, and the policy is running text. No placeholders.

1. **`screenshotsNote`**: fine. "जिनके बारे में हमें पक्का नहीं पता" is everyday speech, and "हमसे कोई छूट सकता है" says plainly that one may be missed.
2. **Privacy, the sentence about screenshots** ("हर स्क्रीनशॉट के लिए वह यह भी लिख लेता है कि उसे “स्क्रीनशॉट” में दिखाना है या नहीं।"): fine. "वह" is the app, as in the sentence before, and the quoted name is the page's own title.
3. **Privacy, the year's notes**: "साल की गिनती के लिए ऐप यह भी लिखकर रखता है कि बिन में डाली गई हर शुभकामना या सुविचार किस तरह का था …" → "फ़ॉरवर्ड में आपके साल के लिए ऐप यह भी लिखकर रखता है कि उसने जो भी शुभकामना या सुविचार बिन में डाला, वह किस तरह का था और किस दिन आया था, जैसे 8 नवंबर को आई दिवाली की शुभकामना।" Why: the screen is called "फ़ॉरवर्ड में आपका {year}", so the policy should name it the same way; and "बिन में डाली गई" does not say who moved it, while the English says the app keeps this only for what it moved itself. The rest of the paragraph is fine. **Native speaker to decide:** "उसने जो भी … डाला" or "ऐप ने बिन में जो … डाला".

Count: 1 of 3 changed (the year's notes).
