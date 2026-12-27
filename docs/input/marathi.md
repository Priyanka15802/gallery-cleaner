# C11: Marathi, read aloud

25 December 2026

I read every line of `apps/app/lib/l10n/app_mr.arb` the way a 55-year-old Marathi speaker from a town in Maharashtra would hear it, comparing it with `app_en.arb` and `app_hi.arb`. The Marathi is mostly plain, uses तुम्ही throughout, writes ॲप, गॅलरी and फॉरवर्ड correctly without nuktas, and has good Marathi festival names (गुढीपाडवा, भाऊबीज, दिवाळी, दसरा). It also copies the Hindi file's mistakes. The Pro lines say ही शेल्फ "साफ करा", and those shelves include भक्ती, which is the reading PRODUCT.md forbids. The select buttons "एकही निवडू नका" and "ही इमेज निवडू नका" sound like warnings, and "सोडणे" for untick can mean "keep". "आधीची खरेदी परत मिळवा" sounds like getting your money back. Two problems are new to Marathi. First, `scanPicked` puts the agent in the ergative, so under the big number it reads "214 images *you* picked to check". Second, "आठवण/आठवणी" is used for festival reminders, but the tagline uses आठवणी for memories. In the erase dialog, "हे सगळे ॲप विसरेल … व आठवणी" can be heard as "the app will forget your memories", which is frightening next to the word "erase". Other problems: the share card says the images themselves "साफ झाल्या" (became clean); "हलवणे/हलणार" is a literal "move" that sounds like shaking; the shelf name "तुम्हीच पाहा" can sound like "see to it yourself"; "काहीच फोटो" can be heard as "no photos at all"; and a few lines use Hindi-style "…ू शकले नाही" where Marathi says "…ता आले नाही" or "जमले नाही". All {placeholders} and ICU syntax in the lines below are unchanged.

## Flagged lines, worst first

1. **`proWhat`**: "ही शेल्फही साफ करा:" → "प्रोमध्ये या शेल्फमधील इमेजही बिनमध्ये टाकता येतील:". Why: the list that follows includes भक्ती, so this says "clean the devotional shelf". PRODUCT.md bans that.
2. **`doneProBody`**: "प्रोमुळे ही शेल्फही साफ करता येतात: {shelves}. एकदाच पैसे भरा, सबस्क्रिप्शन नाही." → "प्रो घेतल्यावर या शेल्फमधील इमेजही बिनमध्ये टाकता येतील: {shelves}. पैसे फक्त एकदाच, सबस्क्रिप्शन नाही." Why: the same साफ + भक्ती problem, and "एकदाच पैसे भरा" is an order to pay, which reads as nagging.
3. **`scanPicked`**: "{count, plural, =1{इमेज तुम्ही तपासण्यासाठी निवडली, {size}} other{इमेज तुम्ही तपासण्यासाठी निवडल्या, {size}}}" → "{count, plural, =1{इमेज तुम्ही एकदा पाहावी म्हणून निवडली आहे, {size}} other{इमेज तुम्ही एकदा पाहाव्यात म्हणून निवडल्या आहेत, {size}}}". Why: "तुम्ही … निवडल्या" means "you picked them". It is the wrong agent, and it sits under the big number on the main screen.
4. **`eraseWhat`**: "ॲपने जे काही शोधले ते, आणि तुम्ही इथे निवडलेली भाषा, अक्षरांचा आकार व आठवणी, हे सगळे ॲप विसरेल. …" → "ॲप त्याने शोधलेले सगळे विसरेल. इथे तुम्ही निवडलेली भाषा, अक्षरांचा आकार आणि सणानंतर आठवण करून देण्याची सेटिंगही विसरेल. तुमचे फोटो आहेत तसेच राहतील." Why: "आठवणी" means memories (as in the tagline), so it sounds as if erasing wipes his memories. The sentence also says ॲप twice.
5. **`proRestore`**: "आधीची खरेदी परत मिळवा" → "आधी घेतलेले प्रो पुन्हा सुरू करा". Why: "खरेदी परत मिळवा" sounds like a return or a refund.
6. **`shareLine`**: "{count, plural, =1{इमेज माझ्या गॅलरीतून साफ झाली} other{इमेज माझ्या गॅलरीतून साफ झाल्या}}" → "{count, plural, =1{इमेज माझ्या गॅलरीतून काढली} other{इमेज माझ्या गॅलरीतून काढल्या}}". Why: "इमेज साफ झाली" says the image became clean. It is also साफ about images, on a card that goes to the relatives who sent them.
7. **`binEmptyNote`**: "जागा मोकळी केल्यावर या इमेज परत आणता येणार नाहीत." → "बिन रिकामे केल्यावर या इमेज कायमच्या पुसल्या जातील. त्या परत आणता येणार नाहीत." Why: "जागा मोकळी करणे" sounds harmless and hides that the images are deleted for good.
8. **`reviewUntickAll`**: "एकही निवडू नका" → "सगळ्यांची निवड रद्द करा". Why: it sounds like an order or a warning ("don't pick any"), not a button. **Native speaker decides:** "सगळ्यांची निवड रद्द करा" or "सगळ्यांवरची खूण काढा". The second matches "खूण काढा" in `sourceUntick`.
9. **`reviewUntickOne`**: "ही इमेज निवडू नका" → "या इमेजची निवड रद्द करा" (or "हिच्यावरची खूण काढा", matching item 8). Why: it sounds like a warning, not an action.
10. **`reviewHint`**: "इमेज निवडण्यासाठी किंवा सोडण्यासाठी तिला स्पर्श करा. मोठी पाहण्यासाठी दाबून ठेवा." → "इमेज निवडण्यासाठी तिच्यावर टॅप करा, पुन्हा टॅप केल्यास निवड रद्द होईल. मोठी करून पाहण्यासाठी बोट दाबून ठेवा." Why: "सोडणे" can mean "let go / keep", the opposite risk. "तिला स्पर्श करा" is bookish and sounds as if the image is a person. **Native speaker decides:** the word for tapping an image, "टॅप करा" (already used in all the WhatsApp steps) or "दाबा" (more everyday; then hold is "बोट दाबून ठेवा").
11. **`howChoose`**: "इमेज निवडण्यासाठी किंवा सोडण्यासाठी तिला स्पर्श करा. मोठी पाहण्यासाठी आणि कारण वाचण्यासाठी दाबून ठेवा. तुम्ही सांगितल्याशिवाय काहीही हलणार नाही." → "इमेज निवडण्यासाठी तिच्यावर टॅप करा, पुन्हा टॅप केल्यास निवड रद्द होईल. मोठी करून पाहण्यासाठी आणि कारण वाचण्यासाठी बोट दाबून ठेवा. तुम्ही सांगितल्याशिवाय एकही इमेज बिनमध्ये जाणार नाही." Why: the same सोडणे and स्पर्श problems, plus "हलणार" (see 21).
12. **`shelfNotSure`**: "तुम्हीच पाहा" → "एकदा पाहून घ्या". Why: as a shelf name, "तुम्हीच पाहा" can sound like "see to it yourself", which is curt and dismissive. **Native speaker decides:** "एकदा पाहून घ्या" or "तुम्ही पाहून ठरवा".
13. **`scanLooking`**: "तुमचे फोटो पाहत आहोत" → "ॲप तुमच्या फोटोंमध्ये फॉरवर्ड शोधत आहे". Why: "we are looking at your photos" sounds like people watching his photos.
14. **`permissionSelectedTitle`**: "तुम्ही काहीच फोटो दाखवले आहेत" → "तुम्ही ॲपला फक्त काही फोटो पाहू दिले आहेत". Why: "काहीच" can be heard as "none at all", and he gave access. He didn't "show" anything.
15. **`scanSelectedNote`**: "तुम्ही काहीच फोटो दाखवले आहेत, म्हणून ॲप फक्त तेच पाहते." → "तुम्ही ॲपला फक्त काही फोटो पाहू दिले आहेत, म्हणून ॲप फक्त त्यांच्यातच शोधते." Why: same as 14.
16. **`nothingFoundSelected`**: "तुम्ही दाखवलेल्या फोटोंमध्ये एकही फॉरवर्ड नाही." → "तुम्ही ॲपला पाहू दिलेल्या फोटोंमध्ये एकही फॉरवर्ड नाही." Why: same "दाखवणे" problem.
17. **`permissionUseSelected`**: "हेच फोटो पाहा" → "याच फोटोंमध्ये शोधा". Why: it tells him to look at the photos himself.
18. **`permissionSelected`**: "… बाकीचे फोटोही घेण्यासाठी फोनच्या सेटिंग्जमध्ये सर्व फोटोंना परवानगी द्या." → "ॲप फक्त तेच फोटो पाहू शकते. बाकीच्या फोटोंमध्येही शोधायचे असेल, तर फोनच्या सेटिंग्जमध्ये सर्व फोटोंना परवानगी द्या." Why: "फोटो घेणे" sounds like the app takes the photos.
19. **`binHintPick`**: "फक्त काहीच परत आणण्यासाठी त्यांना स्पर्श करा." → "फक्त काही इमेज परत आणायच्या असतील, तर त्यांच्यावर टॅप करा." Why: the same "काहीच" ambiguity, a bookish स्पर्श, and no noun.
20. **`proOnce`**: "एकदाच पैसे भरा. सबस्क्रिप्शन नाही, जाहिराती नाहीत." → "पैसे फक्त एकदाच. सबस्क्रिप्शन नाही, जाहिराती नाहीत." Why: it is an order to pay, and PRODUCT.md says never nag.
21. **`scanNothingMoves`**: "तुम्ही सांगितल्याशिवाय काहीही हलणार नाही." → "तुम्ही सांगितल्याशिवाय एकही इमेज बिनमध्ये जाणार नाही." Why: "हलणे" is a literal "move" from English. In Marathi it sounds like shaking or shifting.
22. **`someFailed`**: "{count, plural, =1{1 इमेज हलवता आली नाही.} other{{number} इमेज हलवता आल्या नाहीत.}}" → "{count, plural, =1{1 इमेज बिनमध्ये टाकता आली नाही.} other{{number} इमेज बिनमध्ये टाकता आल्या नाहीत.}}". Why: the same हलवणे problem. Say where they didn't go.
23. **`moveCancelled`**: "काहीही हलवले नाही." → "एकही इमेज बिनमध्ये टाकली नाही." Why: the same हलवणे problem.
24. **`howChooseTitle`**: "काय हलवायचे हे तुम्ही ठरवता" → "बिनमध्ये काय टाकायचे, ते तुम्ही ठरवता". Why: the same हलवणे problem.
25. **`howSafe`**: "… उपचाराचे कागद बाजूला ठेवले जातात. … म्हणून काहीही हलवण्याआधी एकदा नक्की पाहा." → "कॅमेऱ्याने काढलेले फोटो, आवडते फोटो, चेहरा असलेले खरे फोटो, कागदपत्रे, बिले, तिकिटे आणि दवाखान्याचे कागद बाजूला ठेवले जातात. कोणतेही ॲप प्रत्येक इमेज अचूक ओळखू शकत नाही, म्हणून काहीही बिनमध्ये टाकण्याआधी एकदा नक्की पाहा." Why: "दवाखान्याचे कागद" is how people say it, and this fixes हलवणे.
26. **`remindersTitle`**: "सणानंतर आठवण" → "सणानंतर आठवण करून देणे". Why: the bare noun "आठवण" clashes with "आठवणी" (memories) in the tagline. **Native speaker decides:** "सणानंतर आठवण करून देणे" or "सणानंतरची सूचना".
27. **`proReminders`**: "यात सणानंतरची आठवणही मिळते." → "यात सणानंतर आठवण करून देण्याची सोयही मिळते." Why: as it stands it reads "you also get the after-festival memory".
28. **`guardKeptByUser`**: "तुम्ही ही ठेवायचे ठरवले आहे." → "ही ठेवायची, असे तुम्ही ठरवले आहे." Why: agreement slip (feminine ही with neuter ठेवायचे).
29. **`reasonDesignedCard`**: "हा फोटो नसून तयार केलेले कार्ड वाटते." → "हे कॅमेऱ्याने काढलेले नाही, बनवलेले कार्ड वाटते." Why: masculine हा, then a neuter verb. It starts by calling it a "photo". "तयार केलेले" can also mean "ready-made".
30. **`sourceTitle`**: "आधीच थांबवा" → "गॅलरीत येण्याआधीच थांबवा". Why: "आधीच" also means "already", so the title is unclear.
31. **`devotionalNote`**: "या आम्ही स्वतःहून कधीच निवडत नाही." → "या इमेज आम्ही स्वतःहून कधीच निवडत नाही." Why: a bare "या" at the start is heard as "come".
32. **`guardFavourite`**: "ही तुमच्या आवडत्यांपैकी आहे." → "ही तुमच्या आवडत्या (Favourites) फोटोंमध्ये आहे." Why: "आवडत्यांपैकी" sounds like "one of your favourite people". It doesn't point to the phone's Favourites.
33. **`guardMedical`**: "हा उपचाराशी संबंधित कागद वाटतो." → "हा डॉक्टरचा किंवा दवाखान्याचा कागद वाटतो." Why: "उपचाराशी संबंधित" is bookish.
34. **`guardFaceInPhoto`**: "हा चेहरा असलेला खरा फोटो आहे." → "हा खरा फोटो आहे, यात कोणाचा तरी चेहरा आहे." Why: "with a face" is translated word order.
35. **`reasonNoCameraDetails`**: "हिच्यात कॅमेऱ्याची माहिती नाही." → "ही कोणत्या कॅमेऱ्याने काढली, याची माहिती हिच्यात नाही." Why: "कॅमेऱ्याची माहिती" means nothing to him.
36. **`binImage`** (screen reader): "बिनमधील {total} पैकी इमेज {place}" → "बिनमधील इमेज, {total} पैकी {place}". Why: the word order is garbled when read aloud.
37. **`swipeHow`**: "बिनसाठी डावीकडे स्वाइप करा, ठेवण्यासाठी उजवीकडे." → "बिनमध्ये टाकण्यासाठी इमेज बोटाने डावीकडे सरकवा, ठेवण्यासाठी उजवीकडे." Why: "स्वाइप" is jargon to him, and "बिनसाठी" is vague.
38. **`swipeUndo`**: "मागे घ्या" → "पूर्ववत करा". Why: "मागे घ्या" means "withdraw / take back" and is close to "परत आणा" (bring back from the bin). **Native speaker decides:** "पूर्ववत करा" (Android's Marathi word, a bit formal) or "आधीसारखे करा".
39. **`scanFailed`**: "ॲप तुमचे फोटो पाहू शकले नाही." → "ॲपला तुमचे फोटो पाहता आले नाहीत." Why: "…ू शकले नाही" copies Hindi "नहीं देख सका". Marathi says "…ता आले नाही".
40. **`binUnknown`**: "ॲप बिन पाहू शकले नाही." → "ॲपला बिनमध्ये पाहता आले नाही." Why: the same Hindi calque.
41. **`eraseFailed`**: "ॲप सगळे पुसू शकले नाही. कृपया पुन्हा प्रयत्न करा." → "ॲपला सगळे पुसता आले नाही. कृपया पुन्हा प्रयत्न करा." Why: the same Hindi calque.
42. **`binFailed`**: "हे होऊ शकले नाही. तुमच्या इमेज जिथे होत्या तिथेच आहेत." → "हे जमले नाही. तुमच्या इमेज जिथे होत्या तिथेच आहेत." Why: "होऊ शकले नाही" is translated. "जमले नाही" is everyday Marathi.
43. **`remindersFailed`**: "हे होऊ शकले नाही. कृपया पुन्हा प्रयत्न करा." → "हे जमले नाही. कृपया पुन्हा प्रयत्न करा." Why: same as 42.
44. **`proFailed`**: "पेमेंट होऊ शकले नाही." → "पेमेंट झाले नाही." Why: same as 42, and shorter.
45. **`eraseDone`**: "या ॲपचा डेटा पुसला गेला." → "या ॲपचा डेटा पुसून टाकला आहे." Why: the passive "पुसला गेला" sounds translated.
46. **`binStepOpen`**: "छायाचित्र (Photos) ॲप उघडा." → "फोटो (Photos) ॲप उघडा." Why: "छायाचित्र" is Sanskritised, and on a Marathi iPhone I believe the app is called "फोटो". **Native speaker decides:** check the name on a real iPhone set to Marathi. The same goes for "युटिलिटीज" and "अलीकडे हटवलेले" in `binStepFind`, and for "हटवा" in `binStepDelete`.
47. **`binStepSelect`**: "‘सिलेक्ट करा’ (Select) दाबा आणि इमेज निवडा." → "‘निवडा’ (Select) दाबा आणि इमेज निवडा." Why: the rest of the app says निवडा for select. **Native speaker decides:** copy the exact button label from a Marathi iPhone.
48. **`binStepRecover`**: "‘पुनर्प्राप्त करा’ (Recover) दाबा." → keep it only if a Marathi iPhone shows exactly this, otherwise copy the label it does show. Why: "पुनर्प्राप्त" is very Sanskritised and hard to say. **Native speaker decides:** confirm it on a device.
49. **`festivalName`**: "eid_al_fitr{ईद उल फित्र} eid_al_adha{ईद उल अजहा}" → "eid_al_fitr{रमजान ईद} eid_al_adha{बकरी ईद}". Why: those are the everyday names in Maharashtra. **Native speaker decides:** "mothers_day{मातृदिन} fathers_day{पितृदिन} friendship_day{मैत्री दिन}" (Marathi newspapers use these) or "mothers_day{मदर्स डे} fathers_day{फादर्स डे} friendship_day{फ्रेंडशिप डे}" (what the cards themselves say).
50. **`shelfProtected`**: "सुरक्षित ठेवलेल्या" → "जपून ठेवलेल्या इमेज". Why: as a title it has no noun and sounds cut off. "जपून ठेवणे" is the warm Marathi phrase. **Native speaker decides:** "जपून ठेवलेल्या इमेज" or "सुरक्षित ठेवलेले फोटो". The second fits better because this shelf is mostly his own photos and papers. Marathi is not in the PRODUCT.md table, so no owner change is needed.
51. **`whyNotSure`**: "हिच्याबद्दल आम्हाला खात्री नाही, म्हणून तुम्हीच ठरवा." → "हिच्याबद्दल आम्हाला खात्री नाही, म्हणून कृपया तुम्ही ठरवा." Why: "तुम्हीच ठरवा" can sound like passing the job back to him.
52. **`scanNothingPicked`**: "… खालची शेल्फ पाहा." → "आम्ही स्वतःहून काहीही निवडलेले नाही. खालची शेल्फ एकदा पाहून घ्या." Why: a bare "पाहा" is cold here. The Hindi says "देख लीजिए".
53. **`reminderNotice`**: "… तुम्हाला त्या पाहायच्या आहेत का?" → "चॅट ॲपवर {count} नवीन इमेज आल्या आहेत. एकदा पाहून घ्याल का?" Why: "Would you like" is gentler as "पाहून घ्याल का?". The current line sounds like a survey question.
54. **`reminderNoticePlain`**: "… तुम्हाला ते पाहायचे आहेत का?" → "कदाचित नवीन फॉरवर्ड आले असतील. एकदा पाहून घ्याल का?" Why: same as 53.
55. **`remindersDetail`**: "सणानंतर एक शांत सूचना, महिन्यात जास्तीत जास्त दोन." → "सणानंतर आवाज न करता एक सूचना, महिन्यातून जास्तीत जास्त दोन." Why: "शांत सूचना" is a literal "quiet notice". "महिन्यातून दोन" is the idiom.
56. **`reviewEnlarge`**: "मोठी पाहा" → "मोठी करून पाहा". Why: "मोठी पाहा" sounds like "look at the big one".
57. **`reviewTickPicks`**: "आम्ही सुचवलेल्या निवडा" → "आम्ही सुचवलेल्या इमेज निवडा". Why: there is no noun, so the line feels cut off.
58. **`reviewHintProtected`**: "आम्ही इमेज सुरक्षित का ठेवतो, हे पाहण्यासाठी तिला स्पर्श करा." → "एखादी इमेज आम्ही सुरक्षित का ठेवली, ते पाहण्यासाठी तिच्यावर टॅप करा." Why: "तिला" comes before it is clear what it refers to, and स्पर्श is bookish (see 10).
59. **`sourceNote`**: "… WhatsApp अधूनमधून आपला मेनू बदलते, …" → "आधीपासून असलेल्या इमेज आहेत तिथेच राहतील. WhatsApp अधूनमधून मेनू बदलत असते, त्यामुळे तुमच्या फोनमध्ये एखादे नाव थोडे वेगळे दिसू शकते." Why: the reflexive "आपला" can be heard as the respectful "your". Everywhere else the app says तुम्ही.
60. **Tagline, `brand/brand.json` `taglineMr`**: "फॉरवर्ड साफ, आठवणी जवळ." Why: it is clear and short, but "आठवणी जवळ" is a word-for-word copy of the Hindi "यादें पास". "आठवणी जपणे" is the natural Marathi pairing. **Native speaker decides:** "फॉरवर्ड साफ, आठवणी जवळ." or "फॉरवर्ड साफ, आठवणी जपून.". The owner question from C7 applies here too: the tagline uses साफ about forwards. I have left that as it is.

## Use these the same way everywhere

- **Move to the bin:** "बिनमध्ये टाकणे". Never "हलवणे/हलणे" or "साफ करणे" for this.
- **Delete for good:** "पुसणे / पुसून टाकणे", only for emptying the bin and erasing the app's data. When the bin is emptied, always say the images can't come back.
- **Empty the bin / free space:** "बिन रिकामे करणे", then "जागा मोकळी होणे". Never say space is free before the bin is emptied (the current lines get this right).
- **Bin:** "बिन" (neuter: बिन रिकामे). Never "कचरापेटी", which calls the images rubbish.
- **Clean, साफ:** only for the गॅलरी (and the tagline, if the owner keeps it). Never for a shelf or an image, and never near भक्ती.
- **Tick:** "निवडणे". **Untick:** "निवड रद्द करणे" (or "खूण काढणे"; see item 8). Never "सोडणे" or "निवडू नका".
- **Tap:** one word everywhere, "टॅप करा" or "दाबा" (item 10). **Hold:** "बोट दाबून ठेवा". No "स्पर्श करा" and no "स्वाइप".
- **Bring back from the bin:** "परत आणणे". **Undo:** "पूर्ववत करा" or "आधीसारखे करा" (item 38). **Restore purchase:** "आधी घेतलेले प्रो पुन्हा सुरू करा". Never "परत मिळवा" with खरेदी.
- **Limited photo access:** "ॲपला फक्त काही फोटो पाहू देणे". Not "दाखवणे", and never "काहीच फोटो".
- **Couldn't:** "…ता आले नाही" or "जमले नाही", not "…ू शकले नाही".
- **Reminders:** "सणानंतर आठवण करून देणे". Keep "आठवणी" only for memories (the tagline).
- **Forwards:** "इमेज" (feminine: ही इमेज, निवडली). **His own photos:** "फोटो" (masculine). **Native speaker decides:** keep "इमेज", which is clear on phones but English, or use "चित्र", which is Marathi and warmer but less exact.
- **शेल्फ:** neuter (एखादे शेल्फ, ही शेल्फ for the plural), as now. **Native speaker decides:** keep शेल्फ like the Hindi, or use "कप्पा", which is more everyday.
- **Look:** "पाहा", softened to "एकदा पाहून घ्या" where we ask him to check something. **Native speaker decides:** whether to use the more spoken "बघा" throughout.
- **Medical papers:** "दवाखान्याचे कागद". **Pro:** "प्रो" (neuter). **Payment:** "पैसे फक्त एकदाच", plus "सबस्क्रिप्शन नाही". Never an order to pay.
- **Address:** "तुम्ही" throughout. "आम्ही" for the app's team, and "ॲप" as the subject when the app does something.
- **iPhone menu names:** the Marathi label exactly as a Marathi iPhone shows it, with the English in brackets.

## What Track B did (B20, 25 December 2026)

Checked against the app after B16 and B17.

- **Changed as suggested:** 3, 4, 18, 20, 22 to 25, 27, 28, 31 to 34, 36, 39 to 45, 51 to 54, 56, 57, 59, and the two Eid names in 49.
- **Changed, but not the word for tapping:** 11, 19 and 58 still say "स्पर्श करा", because the word for a tap is open (10).
- **Changed differently:** 2 (B16 had already changed its first half), 21 (same words as in 11), 29 ("हे बनवलेले कार्ड वाटते, फोटो नाही", as short as the English), 30 ("गॅलरीत येण्याआधी थांबवा", because "येण्याआधीच" is wider than a small phone at double text size), 55 (only "महिन्यातून", because "आवाज न करता" is not checked on iPhone).
- **Already changed by B16 or B17:** 1, 5, 6, 7, 9, 13 to 17, 35 and 37, some in other words.
- **Waiting for a native speaker:** 8, 10, 12, 26, 38, 46, 47, 48, the last part of 49 (Mother's, Father's and Friendship Day), 50 and 60, and in the last list "इमेज" or "चित्र", "शेल्फ" or "कप्पा", "पाहा" or "बघा". For 46 to 48: the names in the app are from Apple's Marathi iPhone guide.

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Marathi, and every change below should be read by one before it ships.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines, `binUnconfirmed`, and the new sentence in `apps/app/assets/privacy/mr.txt`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. No Marathi word is wider than its space. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. Placeholders are unchanged.

The worst problem is the count under the heading. The heading says "तुमच्या फोटोंमध्ये फॉरवर्ड शोधत आहोत", so "एकूण 12,000 इमेज" right under it sounds like 12,000 forwards were found. The number is everything in the gallery. Second, "थांबण्याची गरज नाही" can be heard as "no need to stop", with the "थांबवा" button just below. In the privacy sentence, "शोध पुढे चालत नाही" can be heard as "the search doesn't work".

1. **`scanCharging`**: fine.
2. **`scanStill`**: "शोध सुरू आहे, चॅटमधून आलेल्या इमेज आधी. तुम्हाला थांबण्याची गरज नाही." → "शोध सुरू आहे, आधी चॅटमधून आलेल्या इमेजमध्ये. तुम्हाला वाट पाहायची गरज नाही." Why: थांबणे is also "stop", and the Stop button "थांबवा" stands just below; "वाट पाहणे" can only mean wait, and the first half now says where the search is.
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "तुमच्या पहिल्या {number} इमेज तयार आहेत" → "पहिल्या {number} इमेज सापडल्या". Why: "तुमच्या पहिल्या इमेज" sounds like his earliest pictures, and "तयार" sounds like something was made; "सापडल्या" says the app found them. One line shorter at double size. **Native speaker to decide:** "सापडल्या" or "पाहण्यासाठी तयार आहेत".
5. **`firstSee`**: fine.
6. **`firstInAll`**: "एकूण {number} इमेज." → "फोनमध्ये एकूण {number} इमेज आहेत." Why: under a heading about finding forwards, the bare count sounds like forwards found; "फोनमध्ये" makes it the whole gallery. One line longer, but the card's height is set by `firstFromChats`, so nothing moves.
7. **`firstFromChats`**: "एकूण {number} इमेज, त्यांपैकी {chats} चॅटमधून." → "फोनमध्ये एकूण {number} इमेज, त्यांपैकी {chats} चॅटमधून आलेल्या." Why: the same as 6, and "चॅटमधून" alone needs "आलेल्या" to be heard as "came from chats". One line longer (4 at double size), which can make the first-win card one line taller. **Native speaker to decide:** when a person let the app see only some photos, "फोनमध्ये" says too much; "ॲपला एकूण {number} इमेज पाहायच्या आहेत" is exact in both cases but one more line again (5).
8. **`doneGoesOn`**: fine. Read together with `scanCharging`, as the Done screen shows them, it is fine too.
9. **`someFailed`**: fine.
10. **`videosNotMoved`**: fine.
11. **`binUnconfirmed`**: fine.
12. **Privacy, the new sentence** (`assets/privacy/mr.txt`, line 9): "… ते फक्त इमेज पाहते आणि त्यांची विभागणी करते, … “थांबवा” दाबल्यानंतर शोध पुढे चालत नाही." → "तुम्ही शोध सुरू करून तो पूर्ण होण्याआधी ॲप बंद केले, तर फोन चार्ज होत असताना ॲप तो शोध आपोआप पूर्ण करू शकते. ते फक्त इमेज पाहते आणि त्यांची वर्गवारी करते, आणि हे तुमच्या फोनमध्येच होते. ते आपोआप कधीही काही बिनमध्ये टाकत नाही किंवा पुसत नाही. “थांबवा” दाबल्यानंतर शोध पुढे चालू राहत नाही." Why: "चालत नाही" is everyday Marathi for "doesn't work", so the last sentence can be heard as "after Stop the search doesn't work"; "चालू राहत नाही" says it doesn't go on, like `scanCharging`. "विभागणी" sounds like dividing up property. **Native speaker to decide:** "वर्गवारी करते" or "शेल्फमध्ये लावते" for "sorts".

Count: 5 of 12 changed (`scanStill`, `firstReady`, `firstInAll`, `firstFromChats`, the privacy sentence).

**Track B, 26 December 2026:** every change above is in the app. Except two, so that the first shelf stays in sight on a small phone (B31): `scanStill` keeps its first half and drops "तुम्हाला", and `firstFromChats` is "फोनमध्ये {number} इमेज, {chats} चॅटमधून." When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`, and two sentences of the privacy policy (the small copy of each image, and reminders on iPhone).

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Marathi, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), and the new sentences of `apps/app/assets/privacy/mr.txt`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged.

Nothing is wider than its space ("साफसफाईनंतर" in `settingsKept` comes closest, 211 of 220). The worst problem is the year's title, "फॉरवर्डमधले तुमचे 2026", which keeps English word order and is the reason the code has to shrink it. Next, `yearBirthdays` leaves out anniversaries, which the count includes, and "ॲप यांना कधीही हात लावत नाही" under the camera's photos is untrue since the app shows one of them after a clean (finding 6 in `safety3.md`).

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
13. **`yearTitle`**: "फॉरवर्डमधले तुमचे {year}" → "{year} मध्ये तुम्हाला आलेले फॉरवर्ड". Why: "फॉरवर्डमधले तुमचे 2026" is English word order, and "फॉरवर्डमधले" is the word the code has to shrink the title for (`year_screen.dart`). The new widest word, "आतापर्यंत", is 198 of 280 at 1.7×. The "so far" title takes 5 lines at double size where it took 3. **Native speaker to decide.**
14. **`yearTitleSoFar`**: "फॉरवर्डमधले तुमचे {year}, आतापर्यंत" → "{year} मध्ये आतापर्यंत तुम्हाला आलेले फॉरवर्ड". The same.
15. **`yearMine`**: "फॉरवर्डमधले माझे {year}" → "{year} मध्ये मला आलेले फॉरवर्ड". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "फॉरवर्डमधले माझे {year}, आतापर्यंत" → "{year} मध्ये आतापर्यंत मला आलेले फॉरवर्ड". The same.
17. **`yearMornings`**: fine.
18. **`yearMorningsMine`**: fine.
19. **`yearAll`**: fine.
20. **`yearAllMine`**: fine.
21. **`yearMorningCards`**: fine.
22. **`yearFestivals`**: fine.
23. **`yearBirthdays`**: "{count, plural, =1{वाढदिवसाची शुभेच्छा} other{वाढदिवसांच्या शुभेच्छा}}" → "{count, plural, =1{वाढदिवसाची किंवा लग्नाच्या वाढदिवसाची शुभेच्छा} other{वाढदिवस आणि लग्नाच्या वाढदिवसांच्या शुभेच्छा}}". Why: the line drops anniversaries, but the count has them and the shelf is called "वाढदिवस आणि लग्नाचे वाढदिवस". Widest word 163 of 248, 4 lines at double size in its card. **Native speaker to decide.**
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
34. **`whyScreenshot`**: "हा स्क्रीनशॉट आहे. हे आम्ही कधीही आपोआप निवडत नाही, कारण कोणता अजून लागणार आहे हे तुम्हालाच माहीत असते." → "हा स्क्रीनशॉट आहे. स्क्रीनशॉट आम्ही कधीही आपोआप निवडत नाही, कारण कोणता अजून लागणार आहे हे तुम्हालाच माहीत असते.". Why: "हे" right after "हा स्क्रीनशॉट" is heard as "this one", as if only this screenshot is never picked; the rule is for all of them.
35. **`firstFromChatsSize`**: fine.
36. **`spaceTitle`**: fine.
37. **`spaceIntro`**: fine.
38. **`spaceChats`**: fine.
39. **`spaceChatVideos`**: fine.
40. **`spaceScreenshots`**: fine.
41. **`spaceDownloads`**: fine.
42. **`spaceCamera`**: fine.
43. **`spaceCameraNote`**: "ॲप यांना कधीही हात लावत नाही." → "ॲप हे कधीही निवडत नाही आणि हलवत नाही.". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them.
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: fine.
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "हा फोटो तुम्ही ठेवला" → "हा फोटो तुम्ही जपून ठेवला". Why: "हा फोटो तुम्ही ठेवला" reads as a plain fact; "जपून" (with care) carries the warmth of "You kept this one". Two lines at double size, as now. **Native speaker to decide.**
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

Privacy, `apps/app/assets/privacy/mr.txt`, lines 17 and 24 to 35:

1. **what stays, the new part "किती वेळा इमेज बिनमध्ये टाकल्या, ॲपने रेटिंगसाठी कधी विचारले"**: fine.
2. **heading “पूर्ण झाल्यावर मला सांगा”**: fine.
3. **notice, first paragraph**: fine.
4. **notice, second paragraph**: fine.
5. **heading "साफसफाईनंतर तुमचा एक फोटो"**: fine.
6. **own photo, first paragraph**: fine.
7. **own photo, second paragraph**: fine.
8. **card, the new sentence about the year card**: fine.
9. **heading "तुम्ही ॲपला रेटिंग दिले तर"**: fine.
10. **rating, Android**: fine.
11. **rating, iPhone**: fine.
12. **rating, the review goes to the store**: fine.

Count: 8 of 59 app lines changed, and 0 of 12 sentences of the privacy policy.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Marathi, and every change below should be read by one before it ships.

New since 638f528 in this language: `screenshotsNote` at the top of the Screenshots page (#188), and two changes in `apps/app/assets/privacy/mr.txt` under the notes the app keeps: a sentence about screenshots and a paragraph about the year's notes (A36, #183). Read aloud against `app_en.arb` and `privacy/en.txt`. Widths were not measured: the note wraps freely, and the policy is running text. No placeholders.

1. **`screenshotsNote`**: "ज्यांबद्दल आम्हाला खात्री नाही" → "ज्यांच्याबद्दल आम्हाला खात्री नाही". Why: "ज्यांच्याबद्दल" is the usual written and spoken form. "एखादा सुटू शकतो" is right: the large view already says "हा स्क्रीनशॉट".
2. **Privacy, the sentence about screenshots**: "प्रत्येक स्क्रीनशॉट “स्क्रीनशॉट” मध्ये दाखवायचा की नाही, हेही ते नोंदवून ठेवते." → "प्रत्येक स्क्रीनशॉट “स्क्रीनशॉट” या भागात दाखवायचा की नाही, हेही ते नोंदवून ठेवते." Why: "मध्ये" standing apart after a quoted name reads oddly aloud; "या भागात" says that it is a place in the app.
3. **Privacy, the year's notes**: "… उदाहरणार्थ 8 नोव्हेंबरला आलेली दिवाळीची शुभेच्छा. बिन रिकामे केल्यावरही ही नोंद राहते, म्हणजे वर्षाची मोजणी बरोबर राहते. तिच्यात इमेज, तिच्यावरचे शब्द किंवा कोणाचे नाव राहत नाही." → "… उदाहरणार्थ 8 नोव्हेंबरला आलेल्या दिवाळीच्या शुभेच्छा. बिन रिकामे केल्यावरही ही नोंद राहते, जेणेकरून वर्षाची मोजणी बरोबर राहील. या नोंदीत इमेज, इमेजवरचे शब्द किंवा कोणाचे नाव राहत नाही." Why: "दिवाळीच्या शुभेच्छा" is how a Diwali greeting is said; "म्हणजे" here sounds like "that is", where the English means "so that"; and "तिच्यात … तिच्यावरचे" points twice to the same word, so "the words on it" can be heard as words on the note instead of on the image. **Native speaker to decide:** "आलेल्या दिवाळीच्या शुभेच्छा" or "आलेले दिवाळीचे शुभेच्छापत्र".

Count: 3 of 3 changed.
