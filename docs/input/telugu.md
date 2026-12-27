# C18: Telugu, read aloud

25 December 2026

## How I read it

I read all 237 lines of `apps/app/lib/l10n/app_te.arb`, and the Telugu tagline in `brand/brand.json`, the way a 55-year-old in a town in Andhra Pradesh or Telangana would hear them read aloud. I compared each line with `app_en.arb` and its descriptions, and checked it against the "Never" list in `CLAUDE.md` and the words in `docs/PRODUCT.md`. I am not a native speaker, so everything below still needs one.

I also measured the screen length instead of guessing. On a scratch copy outside the repository, I ran the app's own screen check (`everyScreenHolds` from `apps/app/test/support/holds.dart`) for Telugu at double text size on a 320 by 568 phone, on a phone on its side (740 by 360 and 568 by 320), and at normal size. Today Telugu fails on 17 screens. With every proposed line in this file put in at once, all four checks pass. The repository itself is unchanged.

Most of the Telugu is warm and plain. It says మీరు throughout and uses everyday phone words (సెట్టింగ్స్, డౌన్‌లోడ్, నోటిఫికేషన్). It never uses చెత్త, ట్రాష్, శుద్ధి or పవిత్రం. శుభ్రం appears only once, about the gallery. Reminders (గుర్తుచేయడం) and memories (జ్ఞాపకాలు) are different words, so the Marathi problem ("the app will forget your memories") does not happen here. The worst problems:

- **"Free the space now"** (`binEmptyNow`) became "స్థలం ఖాళీ చేయండి". A Telugu speaker says that when telling someone to vacate a house or a plot. It also hides that the images are deleted for good.
- **Three lines put the wrong person, or the wrong time, on the action.** "How it works" says the images "picked themselves". Videos say "we are watching your videos". "వెతకలేదు / చూపించలేదు / తేలేదు" sound like "did not" when they should mean "cannot".
- **Several titles are too long.** One verb such as చూడనివ్వండి, పూర్తయింది or పనిచేస్తుంది is wider than a small phone at double size, so the word breaks in the middle.

Placeholders and ICU plural syntax in every proposed line are exactly as in the current file. A script checked this.

## 1. Flagged lines, worst first

1. **`binEmptyNow`**: "ఇప్పుడే స్థలం ఖాళీ చేయండి" → "బిన్ ఇప్పుడే ఖాళీ చేయండి" (24 characters, was 25). Why: "స్థలం ఖాళీ చేయండి" is what you say to someone who must vacate a house or a plot. The button empties the bin for good, so it should say so, as the Bengali, Gujarati and Tamil files do.
2. **`binStepsEmptyTitle`**: "ఇప్పుడే స్థలం ఖాళీ చేయాలంటే" → "బిన్ ఇప్పుడే ఖాళీ చేయాలంటే" (26, was 27). Why: the same "vacate the place" reading, and it should match the button.
3. **`howShelves`**: "కొన్ని షెల్ఫ్‌లలో చిత్రాలు ముందే ఎంచుకుని ఉంటాయి. భక్తి చిత్రాలను, యాప్‌కు ఖచ్చితంగా తెలియని చిత్రాలను మేము సొంతంగా ఎప్పుడూ ఎంచుకోము." → "కొన్ని షెల్ఫ్‌లలో చిత్రాలను మేము ముందే ఎంచుకుంటాం. భక్తి చిత్రాలను, మాకు ఖచ్చితంగా తెలియని చిత్రాలను మేము సొంతంగా ఎప్పుడూ ఎంచుకోము." Why: "చిత్రాలు ఎంచుకుని ఉంటాయి" means the images have done the choosing. This is the line that explains what is ticked in advance, so the agent must be clear.
4. **`videosLooking`**: "మీ వీడియోలు చూస్తున్నాం" → "వీడియోల్లో కాపీలు వెతుకుతున్నాం". Why: with videos, చూడటం means "watch", so this says "we are watching your videos". That sounds like spying, and it contradicts `whyVideoNotSure` ("the app does not look at what a video shows"). It is the Hindi `scanLooking` problem again.
5. **`videosAskTitle`**: "యాప్‌ను మీ వీడియోలు చూడనివ్వండి" → "వీడియోలు చూసే అనుమతి ఇవ్వండి" (28, was 31). Why: "let the app watch your videos", as in 4. The phrase "… చూసే అనుమతి" is the usual way to name a permission. The current line also breaks చూడనివ్వండి at double size on a small phone (section 2).
6. **`permissionDenied`**: "మీ అనుమతి లేకుండా యాప్ ఫార్వర్డ్‌లు వెతకలేదు. మీరు ఇప్పుడైనా అనుమతి ఇవ్వవచ్చు." → "మీ అనుమతి లేకుండా యాప్ ఫార్వర్డ్‌లు వెతకడం కుదరదు. అనుమతి ఇప్పుడు కూడా ఇవ్వవచ్చు." Why: "వెతకలేదు" is first heard as "did not search", not "cannot search". "ఇప్పుడైనా" means "at least now" and sounds like a scolding.
7. **`videosDenied`**: "మీ అనుమతి లేకుండా యాప్ మీ వీడియోలు చూపించలేదు. మీరు ఇప్పుడైనా అనుమతి ఇవ్వవచ్చు." → "మీ అనుమతి లేకుండా యాప్ మీ వీడియోలు చూపించడం కుదరదు. అనుమతి ఇప్పుడు కూడా ఇవ్వవచ్చు." Why: the same two problems as 6.
8. **`binHoldsMixed`**: "{number} చిత్రాలు, వీడియోలు బిన్‌లో ఉన్నాయి. …" → "చిత్రాలు, వీడియోలు కలిపి {number} బిన్‌లో ఉన్నాయి. బిన్ ఖాళీ చేస్తే {size} స్థలం దొరుకుతుంది." Why: read aloud, the number goes with the images only ("214 images, and videos"). That is a wrong count, and PRODUCT.md asks for honest numbers.
9. **`videosUseSelected`**: "ఈ వీడియోలనే చూడండి" → "ఈ వీడియోలు చాలు" (15, was 18). Why: it tells the person to watch these videos. The button means "go on with only these".
10. **`permissionUseSelected`**: "ఈ ఫోటోల్లోనే వెతకండి" → "ఈ ఫోటోలు చాలు" (13, was 20). Why: it tells the person to search the photos themselves (Hindi item 14). "ఇవి చాలు" ("these are enough") is how people say it. The other choice I tried, "ఈ ఫోటోలతోనే కొనసాగించండి", breaks a word at double size.
11. **`sourceIntro`**: "WhatsApp మిమ్మల్ని అడగకుండానే వచ్చిన చిత్రాలను సేవ్ చేయగలదు. … ఈ యాప్ మీ బదులు ఆ పని చేయలేదు." → "WhatsApp తనకు వచ్చిన చిత్రాలను మిమ్మల్ని అడగకుండానే ఫోన్‌లో సేవ్ చేయగలదు. దీన్ని మీరు WhatsAppలోనే మార్చవచ్చు. ఈ యాప్‌కు ఆ పని చేసే వీలు లేదు." Why: as written it is heard as "images that came without asking you". "చేయలేదు" again sounds like "did not do it".
12. **`eraseWhat`**: "యాప్ తను కనిపెట్టినవన్నీ, ఇక్కడ మీరు ఎంచుకున్న భాష, అక్షరాల సైజు, గుర్తుచేయడం అన్నీ మర్చిపోతుంది. …" → "యాప్ ఇప్పటివరకు వెతికి కనుక్కున్నవన్నీ మర్చిపోతుంది. ఇక్కడ మీరు ఎంచుకున్న భాష, అక్షరాల సైజు, పండుగ గుర్తుచేయడం కూడా మొదటిలా అవుతాయి. మీ ఫోటోలు అలాగే ఉంటాయి." Why: కనిపెట్టు also means "invent". "గుర్తుచేయడం అన్నీ మర్చిపోతుంది" ("forgets all reminding") is unclear in a dialog that erases.
13. **`eraseBin`**: "… కానీ ఈ యాప్ దాన్ని ఇక తిరిగి తేలేదు." → "{count, plural, =1{1 చిత్రం బిన్‌లో ఉంది. 30 రోజులు పూర్తయ్యే వరకు అది అక్కడే ఉంటుంది, కానీ ఈ యాప్ ద్వారా దాన్ని ఇక తిరిగి తేవడం కుదరదు.} other{{number} చిత్రాలు బిన్‌లో ఉన్నాయి. 30 రోజులు పూర్తయ్యే వరకు అవి అక్కడే ఉంటాయి, కానీ ఈ యాప్ ద్వారా వాటిని ఇక తిరిగి తేవడం కుదరదు.}}" Why: "తేలేదు" can mean "did not bring back" as well as "cannot". The person must understand they can't undo this from the app.
14. **`howSafe`**: "… పక్కన పెడుతుంది. ఏ యాప్ కూడా ప్రతి చిత్రాన్నీ సరిగ్గా గుర్తించలేదు, …" → "మీ కెమెరాతో తీసిన ఫోటోలు, ఇష్టమైనవి, ముఖాలు ఉన్న నిజమైన ఫోటోలు, డాక్యుమెంట్లు, బిల్లులు, టికెట్లు, వైద్య కాగితాలను యాప్ ముట్టుకోకుండా భద్రంగా ఉంచుతుంది. ప్రతి చిత్రాన్నీ సరిగ్గా గుర్తించగల యాప్ ఏదీ లేదు, కాబట్టి ఏదైనా తీసేసే ముందు ఒకసారి చూసుకోండి." Why: "పక్కన పెట్టడం" also means "to ignore or shelve". "ఏ యాప్ కూడా … గుర్తించలేదు" is heard as "no app recognised it", in the past.
15. **`videosNote`**: "ఒకే వీడియో అదనపు కాపీ మాత్రమే ఎంపికైంది. మిగతావి మీరే నిర్ణయించండి." → "ఒకే వీడియోకి ఉన్న అదనపు కాపీలను మాత్రమే మేము ఎంచుకున్నాం. మిగతావి మీరే చూసి ఎంచుకోండి." Why: "ఒకే వీడియో అదనపు కాపీ" is broken grammar, and the singular says that only one copy was ticked.
16. **Tagline, `taglineTe` in `brand/brand.json`**: "ఫార్వర్డ్‌లు బయటకు, జ్ఞాపకాలు దగ్గరే." → "ఫార్వర్డ్‌లు పక్కకు, జ్ఞాపకాలు పదిలం." (37 characters, the same). Why: "బయటకు" sounds like "get out!", and the app promises that nothing goes "బయటకు" from the phone (`permissionWhy`, `howLook`, `videosWhy`). "పదిలం" ("kept safe and dear") is everyday Telugu and sounds like a slogan. **Native speaker to decide.**
17. **`shelfNotSure`**: "మీరే చూడండి" → "ఒకసారి చూడండి" (13, was 11). Why: "మీరే చూడండి" can sound like "see to it yourself", a little curt for a shelf name. "ఒకసారి చూడండి" means "please have a look". **Native speaker to decide.**
18. **`protectedNote`**: "ఇవి ముఖ్యమైనవిలా ఉన్నాయి, …" → "ఇవి ముఖ్యమైనవిగా అనిపిస్తున్నాయి, అందుకే వీటిని మేము ముట్టుకోము." Why: "ముఖ్యమైనవిలా" is not grammatical. "-గా అనిపిస్తున్నాయి" is the natural form.
19. **`copiesNote`**: "ప్రతి చిత్రానికి, అన్నిటికంటే పెద్ద కాపీ అలాగే ఉంటుంది." → "ఒకే చిత్రానికి ఎన్ని కాపీలున్నా, అన్నిటికంటే పెద్దది ఫోన్‌లోనే ఉంటుంది." Why: it is a word-for-word translation, and "ప్రతి చిత్రానికి" ("for every image") is unclear aloud.
20. **`guardMedical`**: "ఇది డాక్టర్ లేదా వైద్య కాగితంలా ఉంది." → "ఇది డాక్టర్ చీటీ లేదా ఆసుపత్రి కాగితంలా ఉంది." Why: "డాక్టర్ … కాగితం" doesn't hold together. డాక్టర్ చీటీ (prescription) and ఆసుపత్రి కాగితం are what people say.
21. **`remindersDetail`**: "పండుగ తర్వాత నిశ్శబ్దంగా ఒక్క నోటిఫికేషన్, నెలకు రెండుకు మించకుండా." → "పండుగ తర్వాత ఒక చిన్న నోటిఫికేషన్ మాత్రమే, నెలకు రెండు కంటే ఎక్కువ రావు." Why: "నిశ్శబ్దంగా" means "without sound", not "gentle", and it may be untrue on a phone set to ring. "రెండుకు" is wrong grammar (రెండింటికి).
22. **`guardFaceInPhoto`**: "ఇది నిజమైన ఫోటో, ఇందులో ఎవరిదో ముఖం ఉంది." → "ఇది నిజమైన ఫోటో, ఇందులో ఒక మనిషి ముఖం ఉంది." Why: "ఎవరిదో" means "some stranger's". The face is often the person's own family.
23. **`reasonSameImageAgain`**: "ఇదే చిత్రం మీ ఫోన్‌లో ఒకటి కంటే ఎక్కువసార్లు ఉంది." → "ఇదే చిత్రం మీ ఫోన్‌లో మరోచోట కూడా ఉంది." Why: "ఒకటి కంటే ఎక్కువసార్లు" is a word-for-word "more than once". "It is somewhere else on your phone too" is how people say it.
24. **`reasonSameVideoAgain`**: "ఇదే వీడియో మీ ఫోన్‌లో ఒకటి కంటే ఎక్కువసార్లు ఉంది." → "ఇదే వీడియో మీ ఫోన్‌లో మరోచోట కూడా ఉంది." Why: the same as 23.
25. **`videosWhy`**: "పెద్ద వీడియోలు, ఒకటి కంటే ఎక్కువసార్లు ఉన్న వీడియోలు చూపించడానికి ఈ యాప్ మీ వీడియోలు చూడాలి. …" → "పెద్ద వీడియోలను, ఫోన్‌లో రెండుసార్లు ఉన్న వీడియోలను చూపించడానికి ఈ యాప్‌కు మీ వీడియోల అనుమతి కావాలి. ఏదీ మీ ఫోన్ దాటి బయటకు వెళ్లదు." Why: the same literal "more than once", and "the app has to watch your videos" (see 4).
26. **`proPending`**: "… పూర్తవగానే ప్రో తెరుచుకుంటుంది." → "మీ చెల్లింపు ఇంకా పూర్తి కాలేదు. పూర్తవగానే ప్రో మొదలవుతుంది." Why: "తెరుచుకుంటుంది" is a word-for-word "opens", the way a door opens.
27. **`binUnconfirmed`**: "వీటిలో కొన్ని బిన్‌లోకి వెళ్లినట్లు ఫోన్ చెప్పి ఉండకపోవచ్చు." → "వీటిలో కొన్ని బిన్‌లోకి వెళ్లాయని ఫోన్ ఖచ్చితంగా చెప్పలేదు." Why: "the phone may not have said" is a double hedge and hard to follow aloud.
28. **`scanOrder`**: "చాట్‌ల నుంచి వచ్చిన చిత్రాలను ముందుగా చూస్తాం, కొత్తవాటితో మొదలుపెట్టి. …" → "ముందుగా చాట్‌ల నుంచి వచ్చిన చిత్రాలను, అందులోనూ కొత్తవాటిని చూస్తాం. వేల ఫోటోలు ఉంటే కొంత సమయం పడుతుంది." Why: the trailing "కొత్తవాటితో మొదలుపెట్టి" keeps the English word order.
29. **`scanOpenNow`**: "వెతకడం జరుగుతుండగానే మీరు ఏ షెల్ఫ్ అయినా తెరవవచ్చు." → "యాప్ వెతుకుతూ ఉండగానే మీరు ఏ షెల్ఫ్ అయినా తెరవవచ్చు." Why: "వెతకడం జరుగుతుండగానే" ("while searching is happening") is translated and stiff.
30. **`sourceAll`**: "ఇది మీ అన్ని చాట్‌లకు, గ్రూప్‌లకు వర్తిస్తుంది. దీనివల్ల స్థలం మిగులుతుంది, ఎందుకంటే …" → "ఇది మీ అన్ని చాట్‌లకు, గ్రూప్‌లకు పనిచేస్తుంది. మీరు తాకినప్పుడే చిత్రం డౌన్‌లోడ్ అవుతుంది, కాబట్టి స్థలం మిగులుతుంది." Why: "వర్తిస్తుంది" is office language, and "…, ఎందుకంటే …" follows the English sentence order.
31. **`reviewProNote`**: "… వాటిని బిన్‌లో వేయడం ప్రోలో ఉంటుంది." → "ఇక్కడ అన్నీ ఉచితంగా చూడవచ్చు. వాటిని బిన్‌లో వేయడానికి ప్రో కావాలి." Why: "ప్రోలో ఉంటుంది" ("is inside Pro") is vague. This is one of the B17 lines that never had a second look.
32. **`whyNotSure`**: "దీని గురించి మాకు ఖచ్చితంగా తెలియదు, మీరే నిర్ణయించండి." → "దీని గురించి మాకు ఖచ్చితంగా తెలియదు, దయచేసి మీరే చూసి నిర్ణయించండి." Why: without "దయచేసి" it sounds like "decide it yourself", a little curt for Rakesh Uncle. The English has "please".
33. **`whyVideoNotSure`**: "వీడియోలో ఏముందో యాప్ చూడదు, మీరే నిర్ణయించండి." → "వీడియోలో ఏముందో యాప్ చూడదు, అందుకే దయచేసి మీరే చూసి నిర్ణయించండి." Why: the same as 32, and the "so" (అందుకే) is missing.
34. **`settingsPhoneLanguage`**: "ఫోన్ భాషే" → "ఫోన్‌లో ఉన్న భాషే". Why: it is terse and doesn't match `settingsPhoneSize` ("ఫోన్‌లో ఉన్నట్టే"), which sits on the same screen.

## 2. Too long for the screen (measured)

`languages_b19.md` names పూర్తయింది and says "many words" are wider than a 320-wide phone at double size. I ran the check, and these are all the lines that fail today. "Characters" counts Unicode characters, so the conjunct ్ counts as one. What matters on screen is the widest single word, because the check fails when one word can't fit on a line.

| Key | Now | Chars | Word that breaks | Proposed | Chars |
| --- | --- | --- | --- | --- | --- |
| `permissionTitle` | యాప్‌ను మీ ఫోటోలు చూడనివ్వండి | 29 | చూడనివ్వండి | ఫోటోలు చూసే అనుమతి ఇవ్వండి | 26 |
| `videosAskTitle` | యాప్‌ను మీ వీడియోలు చూడనివ్వండి | 31 | చూడనివ్వండి | వీడియోలు చూసే అనుమతి ఇవ్వండి (also item 5) | 28 |
| `permissionSelectedTitle` | మీరు యాప్‌ను కొన్ని ఫోటోలే చూడనిచ్చారు | 38 | చూడనిచ్చారు | మీరు కొన్ని ఫోటోలకే అనుమతి ఇచ్చారు | 34 |
| `videosSelectedTitle` | మీరు యాప్‌ను కొన్ని వీడియోలే చూడనిచ్చారు | 40 | చూడనిచ్చారు | మీరు కొన్ని వీడియోలు మాత్రమే ఇచ్చారు | 36 |
| `scanFailed` | యాప్ మీ ఫోటోలను చూడలేకపోయింది. | 30 | చూడలేకపోయింది | యాప్‌కు మీ ఫోటోలు చూడటం కుదరలేదు. | 33, but the longest word is 7 |
| `binUnknown` | యాప్ బిన్‌లోకి చూడలేకపోయింది. | 29 | చూడలేకపోయింది | యాప్‌కు బిన్ లోపల చూడటం కుదరలేదు. | 33, longest word 7 |
| `doneTitle` (also on the share card) | పూర్తయింది | 10 | పూర్తయింది | పూర్తి అయింది (a normal spelling, which can wrap) or అయింది (6) | 13 or 6 |
| `proRestore` (a button) | ఇంతకుముందు కొన్న ప్రో మళ్లీ పొందండి | 35 | ఇంతకుముందు | ముందు కొన్న ప్రో మళ్లీ పొందండి | 30 |
| `howTitle` (cut off and broken) | ఇది ఎలా పనిచేస్తుంది | 20 | పనిచేస్తుంది | పని తీరు | 8 |
| `remindersBlocked` | మీ ఫోన్ ఈ యాప్‌ను నోటిఫికేషన్లు చూపించనివ్వడం లేదు. … | 87 | చూపించనివ్వడం | మీ ఫోన్ ఈ యాప్ నోటిఫికేషన్లను ఆపుతోంది. ఫోన్ సెట్టింగ్స్‌లో అనుమతి ఇవ్వండి. | 75 |

Notes on the table:

- `videosSelectedTitle`: "కొన్ని వీడియోలకే అనుమతి", "అనుమతి కొన్ని వీడియోలకు మాత్రమే" and "మీరు కొన్ని వీడియోలే అనుమతించారు" all still break (వీడియోలకే, వీడియోలకు and అనుమతించారు are too wide). The line in the table is the one that fits. **Native speaker to decide** whether "…మాత్రమే ఇచ్చారు" is clear enough without the word అనుమతి. The note under it explains.
- `howTitle`: even "ఇది ఎలా పని చేస్తుంది", with a space, is cut off, because the title has one line. "పని తీరు" ("how it works") fits. **Native speaker to decide.**
- `videosFailed` ("యాప్ మీ వీడియోలను చూడలేకపోయింది.") didn't fail in the check, but it has the same long word. For the same pattern, use "యాప్‌కు మీ వీడియోలు చూడటం కుదరలేదు." (35).

**On a phone on its side (new, not in `languages_b19.md`).** At double size, 740 by 360 passes. But 568 by 320 fails today on the review, confirm and video screens ("only 78 are left to scroll in"), and on the swipe screen. The count and the Move button don't fit side by side, so the bar stacks and eats the page. The swipe labels break.

| Key | Now | Chars | Proposed | Chars |
| --- | --- | --- | --- | --- |
| `reviewPicked` | {count, plural, =0{ఏదీ ఎంచుకోలేదు} =1{1 చిత్రం ఎంపికైంది} other{{number} చిత్రాలు ఎంపికయ్యాయి}} | 95 ("214 చిత్రాలు ఎంపికయ్యాయి" is 24 on screen) | {count, plural, =0{ఎంపిక: 0} =1{ఎంపిక: 1} other{ఎంపిక: {number}}} | 65 ("ఎంపిక: 214" is 10 on screen) |
| `videosPicked` | the same pattern with వీడియో | 95 | the same as `reviewPicked` | 65 |
| `swipeUndo` | మునుపటిలా చేయండి | 16 | వెనక్కి (**Native speaker to decide**: "వెనక్కి తీసుకోండి", 17, is clearer but does not fit) | 7 |
| `swipeBin` | బిన్‌లోకి | 9 | బిన్ | 4 |
| `swipeKeep` | ఉంచండి | 6 | ఉంచు (ఉండనీ also breaks) | 4 |

With "ఎంపిక: {number}", the bar fits beside either "బిన్‌లో వేయండి" or "బిన్‌కు పంపండి". `random_use_message_sideways_test.dart` will check this as soon as Telugu is in `languages`.

## 3. Native speaker to decide

These lines are not clearly wrong, but the choice of word needs someone who speaks Telugu every day:

1. **Images = చిత్రాలు (every line about forwards).** It is correct, but it is also the word for films and paintings, and it sounds bookish next to ఫోటోలు. The other choices are ఇమేజ్‌లు (the phone word) or బొమ్మలు (homely, but also means toys).
2. **`binTitle` and every bin line, "బిన్".** Check what the phone itself says in Telugu: Google Photos, Files and Samsung Gallery may say ట్రాష్, బిన్ or రీసైకిల్ బిన్. If the phone says ట్రాష్, keep బిన్ anyway, because "trash" is on the Never list.
3. **`reviewMove` and every "బిన్‌లో వేయండి / వేయవచ్చు".** "వేయడం" carries "throw in", which jars next to భక్తి images. "బిన్‌కు పంపండి" (14 characters, the same) is gentler, like the Bengali "send". The change runs through about 15 lines.
4. **Shelf = షెల్ఫ్.** People also say "అర" (a shelf of an almirah). Keep షెల్ఫ్ if the store pictures and website use it.
5. **`festivalName`.** `new_year` "కొత్త సంవత్సరం" could be confused with ఉగాది. People also say "న్యూ ఇయర్". In Andhra Pradesh and Telangana, `teachers_day` cards often say "గురుపూజోత్సవం". Other names to check: `navratri` (or దేవీ నవరాత్రులు), `dhanteras` (or ధనత్రయోదశి), `bhai_dooj`, `chhath`, and `pongal` beside సంక్రాంతి. For the owner: the list has no భోగి, కనుమ, బతుకమ్మ, బోనాలు or వరలక్ష్మీ వ్రతం, and all of these fill Telugu galleries. Their cards will land in "ఇతర పండుగలు".
6. **`shelfQuotes`** "మంచి మాటలు, కవితలు": or సూక్తులు or కొటేషన్లు. Pick what people really forward.
7. **`reasonDevotionalText`** "దీనిపై భక్తి మాటలు ఉన్నాయి.": "భక్తి మాటలు" is unusual. Other choices are "భక్తి వాక్యాలు" or "ప్రార్థన". It must stay right for every faith.
8. **`proBadge`, Pro everywhere: "ప్రో".** It is clear in Telugu, with no "bro" problem as in Tamil. Confirm.
9. **Money words: `proOnce`, `doneProBody`, `doneProBodyVideos`** "ఒక్కసారి కడితే చాలు". కట్టడం is everyday ("pay a fee") and చెల్లింపు (in `proPending` and `proFailed`) is the UPI-app word. Check that both are fine, and that "{price}కి" in `proBuy` reads well with ₹.
10. **`cancel`** "వద్దు": natural. Confirm that it reads as Cancel and not as a curt "No" in the erase dialog. The other choice is "రద్దు చేయండి".
11. **`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`**: Apple's Telugu labels were guessed. "Recently Deleted" may be "ఇటీవల తొలగించబడినవి" on a real iPhone. Check on a real Telugu iPhone.
12. **`sourceStorage`, `sourceUntick`, `sourceRepeat`, `sourceNever`, `sourceGroupAndroid`, `sourceGroupIphone`**: check them against WhatsApp in Telugu. "మొబైల్ డేటా లైన్" in `sourceUntick` reads oddly. "మొబైల్ డేటా వాడుతున్నప్పుడు" is closer to the menu item.
13. **`guardDocument`** "ఇది ఏదో డాక్యుమెంట్‌లా ఉంది.": డాక్యుమెంట్ or పత్రం. "ఏదో" also sounds slightly dismissive. "ఇది ఒక డాక్యుమెంట్‌లా ఉంది" is neutral.
14. **Spelling ఖచ్చితంగా** (in `notSureNote`, `whyNotSure`, `howShelves`, and the proposed `binUnconfirmed`): the standard spelling is కచ్చితంగా. ఖచ్చితంగా is very common. Pick one and use it everywhere.
15. Also marked above: the tagline (1.16), `shelfNotSure` (1.17), `videosSelectedTitle`, `howTitle` and `swipeUndo` (section 2).

## Use these the same way everywhere

- **Cannot:** "…డం కుదరదు / కుదరలేదు", never a bare "-లేదు" that can mean "did not".
- **Empty the bin:** "బిన్ ఖాళీ చేయండి". Never "స్థలం ఖాళీ చేయండి". Space is "దొరుకుతుంది" only after emptying, as now.
- **Videos:** never "చూడటం" with the app as the subject (it means "watch"). Use "వెతకడం" or "అనుమతి".
- **Permission titles:** "… చూసే అనుమతి ఇవ్వండి", short words, so they fit at double size.
- **Please:** keep "దయచేసి" where the English says please, for Rakesh Uncle.

## Count

Lines read: 237 in `app_te.arb`, plus the tagline, 238 in all. Lines listed: 72 keys plus the tagline, 73 in all. That is 34 in section 1 (33 keys and the tagline), 15 more in section 2, and 24 more in section 3: `binTitle`, `reviewMove`, `festivalName`, `shelfQuotes`, `reasonDevotionalText`, `proBadge`, `proOnce`, `doneProBody`, `doneProBodyVideos`, `proBuy`, `cancel`, the 5 iPhone steps, the 6 WhatsApp steps, `guardDocument` and `notSureNote`. Every other line reads well as it is.

## What Track B did (B30, 25 December 2026)

Checked against the app after B29.

- **Changed as suggested:** in section 1, 1 to 15, 18 to 27 and 30 to 34. In section 2, every line except the four below. `doneTitle` is "పూర్తి అయింది".
- **No longer in the app:** 28 and 29. B29 took `scanOrder` and `scanOpenNow` out.
- **Not changed:** `swipeKeep` stays "ఉంచండి". "ఉంచు" is a bare command, while the rest of the app speaks politely, and the swipe screen does not fit until `swipeUndo` is decided anyway.
- **Waiting for a native speaker:** 16, 17, `videosSelectedTitle`, `howTitle`, `swipeUndo`, and everything in section 3.
- **Not read by Track C:** the lines that came with B22b and B29: `scanCharging`, `scanStill`, `firstWaiting`, `firstReady`, `firstSee` and `doneGoesOn`.
- **Screen check:** passes at normal size, and at double text size on a phone of 740 by 360. At 320 wide only `videosSelectedTitle` and `howTitle` still break, and at 568 by 320 only the swipe labels `swipeKeep` and `swipeUndo`. All of them are listed above.

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Telugu, and every change below should be read by one before Telugu is offered.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines and `binUnconfirmed`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. There is no Telugu privacy policy yet (`apps/app/assets/privacy/` has only en, hi and mr), so the privacy screen shows the English sentence and there is nothing to read there either. Placeholders are unchanged.
No Telugu word is wider than its space, but `firstSee` breaks onto two lines on its button.

The worst problem is the count under the heading. The heading says "మీ ఫోటోల్లో ఫార్వర్డ్‌లు వెతుకుతున్నాం", so "మొత్తం 12,000 చిత్రాలు" right under it sounds like 12,000 forwards were found. The number is everything in the gallery.

1. **`scanCharging`**: fine.
2. **`scanStill`**: fine.
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "మీ మొదటి {number} చిత్రాలు సిద్ధం" → "మొదటి {number} చిత్రాలు దొరికాయి". Why: "మీ మొదటి చిత్రాలు" sounds like his earliest photos, and "చిత్రాలు సిద్ధం" sounds like pictures were made; "దొరికాయి" says the app found them. Same length on screen. **Native speaker to decide:** "దొరికాయి" or "చూడటానికి సిద్ధం".
5. **`firstSee`**: "చిత్రాలు చూడండి" → "చూడండి". Why: at double size the button takes two lines; the heading above already says they are pictures.
6. **`firstInAll`**: "మొత్తం {number} చిత్రాలు." → "ఫోన్‌లో మొత్తం {number} చిత్రాలు ఉన్నాయి." Why: under a heading about finding forwards, the bare count sounds like forwards found; "ఫోన్‌లో" makes it the whole gallery. One line longer, but the card's height is set by `firstFromChats`, so nothing moves.
7. **`firstFromChats`**: "మొత్తం {number} చిత్రాలు, వాటిలో {chats} చాట్‌ల నుంచి వచ్చినవి." → "ఫోన్‌లో మొత్తం {number} చిత్రాలు, వాటిలో {chats} చాట్‌ల నుంచి వచ్చినవి." Why: the same as 6. One line longer (5 at double size), which can make the first-win card one line taller. **Native speaker to decide:** when a person let the app see only some photos, "ఫోన్‌లో" says too much; "యాప్ మొత్తం {number} చిత్రాలు చూడాలి" is exact in both cases.
8. **`doneGoesOn`**: fine. Read together with `scanCharging`, as the Done screen shows them, it is fine too.
9. **`someFailed`**: fine.
10. **`videosNotMoved`**: fine.
11. **`binUnconfirmed`**: fine. The spelling ఖచ్చితంగా is already open in "Native speaker to decide", item 14.

Count: 4 of 11 changed (`firstReady`, `firstSee`, `firstInAll`, `firstFromChats`).

**Track B, 26 December 2026:** every change above is in the app. When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`.

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Telugu, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged. There is no Telugu privacy policy (`apps/app/assets/privacy/` has only en, hi and mr), so there is nothing to read there.

Three lines have a word wider than its space at double size: `screenshotsNote`, `ratingAsk` (both with a better line below) and `yearAll` on the year page (no shorter word). Next, the year's title, which keeps English word order, and "యాప్ వీటిని ఎప్పుడూ ముట్టుకోదు" under the camera's photos, untrue since the app shows one of them after a clean (finding 6 in `safety3.md`).

1. **`scanStill`**: fine.
2. **`scanCharging`**: fine.
3. **`noticeOffer`**: fine.
4. **`noticeOn`**: fine.
5. **`noticeTakeBack`**: fine.
6. **`noticeBlocked`**: fine.
7. **`noticeAllow`**: fine.
8. **`noticeChannel`**: fine.
9. **`noticeTitle`**: fine.
10. **`noticeBody`**: fine.
11. **`noticeBodyNone`**: fine.
12. **`howNotice`**: fine.
13. **`yearTitle`**: "ఫార్వర్డ్‌లలో మీ {year}" → "{year}లో మీకు వచ్చిన ఫార్వర్డ్‌లు". Why: "ఫార్వర్డ్‌లలో మీ 2026" is English word order and sounds translated; the new title says what is counted. Widest word 196 of 280 at 1.7× (251 for the "so far" title). **Native speaker to decide.**
14. **`yearTitleSoFar`**: "ఫార్వర్డ్‌లలో మీ {year}, ఇప్పటివరకు" → "{year}లో ఇప్పటివరకు మీకు వచ్చిన ఫార్వర్డ్‌లు". The same.
15. **`yearMine`**: "ఫార్వర్డ్‌లలో నా {year}" → "{year}లో నాకు వచ్చిన ఫార్వర్డ్‌లు". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "ఫార్వర్డ్‌లలో నా {year}, ఇప్పటివరకు" → "{year}లో ఇప్పటివరకు నాకు వచ్చిన ఫార్వర్డ్‌లు". The same.
17. **`yearMornings`**: fine.
18. **`yearMorningsMine`**: fine.
19. **`yearAll`**: fine as words. "శుభాకాంక్షలు," is 209 of 184 on the year page, beside the drawing. It is the standard word and there is no shorter one but "విషెస్"; on the shared picture the sentence shrinks to fit, and Track B could let it shrink on the page too.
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
32. **`screenshotsNote`**: "పేమెంట్లు, టికెట్లు, పత్రాలను మేము భద్రంగా ఉంచుతాము, అవి ఇక్కడ లేవు. మేము ఏదైనా గమనించకపోవచ్చు, అందుకే ఎంచుకునే ముందు చూడండి." → "పేమెంట్లు, టికెట్లు, పత్రాలను మేము భద్రంగా ఉంచుతాము, అవి ఇక్కడ లేవు. మా నుంచి ఏదైనా తప్పిపోవచ్చు, అందుకే ఎంచుకునే ముందు చూడండి.". Why: "గమనించకపోవచ్చు," (288 of 280) breaks mid-word; "తప్పిపోవచ్చు" (one may slip past us) fits (widest word 199).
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
43. **`spaceCameraNote`**: "యాప్ వీటిని ఎప్పుడూ ముట్టుకోదు." → "యాప్ వీటిని ఎప్పుడూ ఎంచుకోదు, కదిలించదు.". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them.
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: fine.
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "మీరు ఉంచుకున్న ఫోటో" → "మీరు దాచుకున్న ఫోటో". Why: "ఉంచుకున్న" is plain "kept"; "దాచుకున్న" is kept safe, treasured, the warmth of "You kept this one". **Native speaker to decide.**
50. **`keptWeek`**: fine.
51. **`keptNotThis`**: fine.
52. **`keptOff`**: fine.
53. **`keptNoMore`**: fine.
54. **`keptOffNow`**: fine.
55. **`settingsKept`**: "క్లీన్ చేసిన తర్వాత నా ఫోటో ఒకటి చూపించు" → "క్లీన్ చేసిన తర్వాత నా ఫోటో ఒకటి చూపించండి". Why: "చూపించు" is the plain imperative, which sounds curt to an elder; the other lines say "చూపండి"/"చూపించండి".
56. **`settingsKeptDetail`**: fine.
57. **`ratingAsk`**: "మీ రేటింగ్ ఇతర కుటుంబాలు {app} యాప్‌ను కనుగొనడానికి సహాయపడుతుంది." → "మీ రేటింగ్ వల్ల ఇతర కుటుంబాలకు {app} సులభంగా దొరుకుతుంది.". Why: "సహాయపడుతుంది." (277 of 248) breaks mid-word in the card; the new line ("thanks to your rating, other families find {app} easily") fits (206) and says the same.
58. **`ratingYes`**: fine.
59. **`ratingNo`**: fine.

Count: 9 of 59 app lines changed.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Telugu, and every change below should be read by one before it ships.

New since 638f528 in this language: one line, `screenshotsNote`, at the top of the Screenshots page (B43, changed in #188 so that it says what the engine leaves out). Read aloud against `app_en.arb` ("We leave out payments, tickets, papers, chats and anything we are not sure about. We can still miss one, so please look before you choose."). Widths were not measured this time: the line wraps freely on its page and has no word longer than those already there. No placeholders.

1. **`screenshotsNote`**: fine. "మాకు ఖచ్చితంగా తెలియనివి" is everyday speech ("కచ్చితంగా" is the other common spelling; either is fine), and "అయినా మేము ఏదైనా గమనించకపోవచ్చు" keeps the warning.

Count: 0 of 1 changed.
