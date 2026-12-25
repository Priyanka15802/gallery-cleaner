# Four more languages, waiting for a native speaker (B19, Track C)

25 December 2026. Gujarati, Bengali, Tamil and Telugu are in `apps/app/lib/l10n` (`app_gu.arb`, `app_bn.arb`, `app_ta.arb`, `app_te.arb`). They were written by Claude, not by a native speaker. Track C read them again (`gujarati.md`, `bengali.md`, `tamil.md` and `telugu.md` in this folder), and B30 corrected them. The end of each of those files says what was done and what still needs a native speaker, so read it together with the notes here. Until a native speaker has read them, the app never offers them: they wait in `waitingForReader` in `apps/app/lib/src/state/app_settings.dart`, and a phone set to one of them opens in English.

## How a native speaker reads one

1. Look at the pictures `apps/app/test/pictures/*_gu_1x.png` (or `_bn_`, `_ta_`, `_te_`) beside the English ones.
2. Read the language's notes below first: the words chosen and the lines most likely to be wrong.
3. Correct the `.arb` file, and the language's tagline in `brand/brand.json`.

## Switching one on

- Move it from `waitingForReader` to `languages` in `app_settings.dart`.
- Add it to `CFBundleLocalizations` in `apps/app/ios/Runner/Info.plist`.
- Add `apps/app/ios/Runner/<code>.lproj/InfoPlist.strings` with its `permissionWhy`, and its lines in `project.pbxproj` beside the Marathi ones. `test/iphone_words_test.dart` fails until this is done.
- Add its double-size looks to `apps/app/test/every_screen_test.dart` and `apps/app/test/pictures_test.dart`, then draw the pictures again.
- At double text size on a 320-wide phone, many Tamil words are still wider than the screen. In Telugu only `videosSelectedTitle` and `howTitle` are left (B30). Shorter words from the native speaker, or titles that may shrink, must fix this first.
- Decide whether the app carries the script's font (Anek Gujarati, Bangla, Tamil or Telugu, about 0.2 to 0.7 MB each) or uses the phone's own. Today only the tests have them, in `apps/app/test/fonts`.
- Translate the privacy policy into `apps/app/assets/privacy/<code>.txt`, with the same kinds of line as `en.txt`, and have it checked. Until then the privacy screen shows the English policy under translated headings.
- Decide how the app's name is written in the script. Until then these languages show the name in English letters (Tidymento).

## Gujarati (`gu`)


Addressing the person: **આપ** everywhere (આપ, આપની, આપે), with the usual -ો imperatives (કરો, જુઓ). No તમે anywhere.

### Main terms

| English | Gujarati | Note |
| --- | --- | --- |
| image (forward) | તસવીર / તસવીરો (fem.) | |
| photo (their own) | ફોટો / ફોટા (masc.) | |
| bin | બિન | the same as hi/mr. Not કચરાપેટી, because that means the images are કચરો |
| move to the bin | બિનમાં મૂકો | મૂકવું ("place"), gentler than નાખવું ("throw in"); it matters for ભક્તિ |
| empty the bin / free space | બિન ખાલી કરો / જગ્યા મળશે, જગ્યા ખાલી થઈ | space is only mentioned as coming *after* emptying |
| gone for good | કાયમ માટે ભૂંસાઈ જશે, પછી પાછી નહીં આવે | |
| bring back | પાછી લાવો | |
| undo | પહેલાં જેવું કરો | kept apart from પાછી લાવો |
| shelf | ખાનું / ખાનાં | as in a cupboard. Alternative: શેલ્ફ |
| tick / untick | પસંદ કરો / પસંદગી હટાવો | never "ન પસંદ કરો" and never છોડો |
| touch an image / press a button / hold | અડકો / દબાવો / આંગળી દબાવી રાખો | no ટેપ, no સ્વાઇપ |
| Pro | પ્રો | |
| one payment | ફક્ત એક જ વાર પૈસા, કોઈ સબ્સ્ક્રિપ્શન નહીં | |
| restore purchase | પહેલાં ખરીદેલું પ્રો ફરી મેળવો | avoids anything that sounds like a refund |
| erase the app's data | ભૂંસો | |
| favourites | મનપસંદ | |

Shelves: goodMorning **સુપ્રભાત અને શુભ રાત્રિ**, copies **એકસરખી કોપી**, festivals **તહેવારો**, birthdays **જન્મદિવસ અને લગ્નતિથિ**, quotes **સુવિચાર અને શાયરી**, devotional **ભક્તિ**, notSure **આપ જોઈ લો**, protected **સલામત રાખેલી તસવીરો**. A noun is added so the name doesn't sound cut off, as the Hindi review asked.

Never used: સાફ about a shelf or near ભક્તિ (only "ગેલેરી સાફ છે", the welcome line and the tagline use it), શુદ્ધ/શુદ્ધિ, કચરો, નકામું.

### A native speaker should check these first

1. **બિન next to બિલ.** On its own, બિન is also the prefix "non-/without" (as in બિનજરૂરી), and it looks very like બિલ ("bill", in `guardBill` and `howSafe`). Does "બિનમાં મૂકો" read clearly as "put in the bin"?
2. **ખાનું or શેલ્ફ.** I chose ખાનું because it is everyday Gujarati. If the store screenshots or the website use "શેલ્ફ", switch for consistency.
3. **`new_year` = "ન્યૂ યર".** In Gujarat, "નવું વર્ષ" means the Gujarati New Year (Bestu Varas, the day after Diwali), so I avoided it for 1 January. The festival list has no Bestu Varas. "નૂતન વર્ષાભિનંદન" cards are very common in Gujarati galleries, so the product owner should look at that gap.
4. **`makar_sankranti` = "ઉત્તરાયણ".** This is what Gujaratis call it. Check whether "મકરસંક્રાંતિ" should be added for people outside Gujarat.
5. **`christmas` = "નાતાલ"** (the word older people use) or ક્રિસમસ. **`eid_al_adha`** = "ઈદ-ઉલ-અઝહા (બકરી ઈદ)", which is long for a group title.
6. **Gender of એપ.** I treated it as feminine (એપ શોધી શકતી નથી, જોઈ શકી નહીં). Check that this sounds right and doesn't need the neuter (શકતું).
7. **The iPhone steps** (`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`). I couldn't confirm Apple's Gujarati labels for Photos, Utilities, Recently Deleted, Select, Delete and Recover. Check them on a real Gujarati iPhone. The same goes for the WhatsApp menu names in the `source*` lines.
8. **`binEmptyNow` "હમણાં જગ્યા ખાલી કરો".** This button deletes for good. The note under it says so, but check that the button itself doesn't sound harmless. "બિન ખાલી કરો" is the plainer alternative.
9. **`shareLine` "…મારી ગેલેરીમાંથી હટાવી".** This is shared publicly after a number. Check that it reads naturally ("214 તસવીરો મારી ગેલેરીમાંથી હટાવી") and doesn't claim a permanent delete.
10. **`scanPicked` "આપના જોવા માટે પસંદ કરી છે".** It follows a number on screen. Check that "આપના જોવા માટે" ("for you to look at") is natural and not stiff.

## Bengali (`bn`)


Written for West Bengal, with আপনি throughout. It follows the fixes in the Hindi review (hindi.md), not the older Hindi file.

### Main terms

| English | Bengali | Why |
| --- | --- | --- |
| Bin | বিন | Kept as in Hindi. Never ট্র্যাশ or ডাস্টবিন, because "trash" is banned. "Move to bin" is বিনে পাঠান (send), not ফেলে দিন (throw away). |
| Empty the bin / free space | বিন খালি করা, জায়গা খালি হওয়া | binEmptyNote says the images are deleted for good (চিরদিনের মতো মুছে যাবে). |
| Delete for good | মুছে ফেলা | Used only for emptying the bin, iPhone's Delete step and erasing the app's data. |
| Shelf | তাক | The everyday word for a shelf at home. Hindi uses শেল্ফ. |
| Tick / untick | টিক দিন / টিক তুলে দিন | Familiar from forms. It avoids the "don't pick" problem in Hindi. Nothing ticked: টিক নেই. |
| Tap an image / press a button / hold | ছুঁয়ে / চাপুন / আঙুল চেপে রাখুন | No "ট্যাপ" or "সোয়াইপ". |
| Undo | আগের মতো করুন | Kept apart from ফিরিয়ে আনুন (bring back from the bin). |
| Restore purchase | আগে কেনা প্রো আবার চালু করুন | This should not sound like a refund. |
| Images (forwards) / photos (own) | ছবি / ফটো | |
| Pro | প্রো | |
| Clean (পরিষ্কার, সাফ) | Only about the gallery and the tagline | Pro lines say the images can be "sent to the bin" (বিনে পাঠাতে পারবেন), never that a shelf is cleaned. shareLine uses সরালাম (removed). |
| Counts | 1টি, {number}টি | Bengali has no plural, so =1 and other match. |

### The eight shelves

| Shelf | Bengali |
| --- | --- |
| goodMorning | শুভ সকাল ও শুভ রাত্রি |
| copies | হুবহু কপি |
| festivals | উৎসব |
| birthdays | জন্মদিন ও বিবাহবার্ষিকী |
| quotes | বাণী আর শায়েরি |
| devotional | ভক্তি |
| notSure | আপনি দেখে নিন |
| protected | নিরাপদে রাখা ছবি (a noun was added, as the Hindi review asks) |

### Check these first

1. **shelfQuotes "বাণী"**: বাণী can sound like a saint's teaching, which is close to ভক্তি. Another option is ভালো কথা আর শায়েরি.
2. **shelfProtected and protectedNote**: does নিরাপদে রাখা ছবি read well when the shelf also holds documents and bills?
3. **binEmptyNow "এখনই বিন খালি করুন"**: the English says "Free the space now". I named the real action, emptying the bin, so it can't hide that the images are deleted. Is that right, or should it be এখনই জায়গা খালি করুন?
4. **festivalName, Bengal names**: holi is দোল ও হোলি, dussehra is দশেরা ও বিজয়া দশমী, diwali is দীপাবলি, bhai_dooj is ভাইফোঁটা, christmas is বড়দিন and eid_al_adha is ঈদ-উল-আজহা (বকরি ঈদ). Are these right, and short enough for a group title like "দোল ও হোলি 2027"?
5. **new_year "নতুন বছর"**: in Bengal নববর্ষ means Poila Baishakh. Is নতুন বছর clear enough for 1 January? The other option is ইংরেজি নববর্ষ. Note that the festival list has no Poila Baishakh, Kali Puja, Saraswati Puja or Lakshmi Puja, so those cards will fall into "অন্য উৎসব". That is the owner's call.
6. **iPhone steps (binStepOpen, Find, Select, Delete, Recover)**: ফটো, ইউটিলিটি, সম্প্রতি মুছে ফেলা, বাছুন, মুছে ফেলুন and ফিরিয়ে আনুন are my guesses. Check them against a real iPhone set to Bengali.
7. **WhatsApp steps (source…)**: the Bengali names are descriptive, with the English in brackets as in Hindi. Check them against WhatsApp in Bengali.
8. **shareLine "ছবি আমার গ্যালারি থেকে সরালাম"**: does it read naturally after a big number on the card, without টি? Is সরালাম too casual?
9. **swipeKept "আর বিনে পাঠানোর জন্য বাছব না"**: this stands for "won't suggest again". Is it clear?
10. **cancel "থাক"**: short and natural, but is it polite enough as a button? The other option is বাতিল করুন.

## Tamil (`ta`)


Register: polite நீங்கள் throughout; buttons use the short polite -வும் form (தொடரவும், திறக்கவும்), common in Tamil phone menus.

### Main terms

| English | Tamil | Why |
| --- | --- | --- |
| bin | தொட்டி | Tamil Android/Photos often say குப்பை / குப்பைத்தொட்டி ("garbage"), which the Never list forbids about images. "பின்" clashes with பின் ("after/back"). |
| shelf | பிரிவு | "section"; அலமாரி means a whole cupboard, ஷெல்ஃப் is not everyday speech for older users. |
| tick / untick | டிக் செய்யவும் / டிக்கை எடுக்கவும் | Everyday spoken loan. Untick uses எடு ("take off"), not நீக்கு, because நீக்கு also means delete. |
| tap | தட்டவும் | Android's own Tamil word; avoids தொட்டால் ("if touched"), which sounds close to தொட்டி (bin). |
| images (forwards) / photos (own) | படம், படங்கள் / போட்டோ, போட்டோக்கள் | Keeps PRODUCT.md's split. |
| Pro | ப்ரோ | Tamil script cannot tell "Pro" from "bro". |
| bring back | திரும்பக் கொண்டுவர | Plain; not மீட்டெடு (bookish) except where it names the iPhone button. |
| settings | செட்டிங்ஸ் (phone) / அமைப்புகள் (Settings) (WhatsApp steps) | People say செட்டிங்ஸ்; menu steps quote the on-screen label. |

Shelves: காலை வணக்கம், இரவு வணக்கம் · ஒரே படத்தின் நகல்கள் · பண்டிகை · பிறந்தநாள், திருமண நாள் · பொன்மொழிகள், கவிதைகள் · பக்தி · ஒருமுறை பாருங்கள் · பத்திரமாக வைத்தவை

### Look at these first

1. `proBadge` / all Pro lines: ப்ரோ reads as "bro" too. Is that a problem, or should it be ப்ரோ வசதி, or the Latin "Pro"?
2. `binTitle` and every bin line: is தொட்டி on its own clear to an older user as the phone's bin? Fallback: மறுசுழற்சித் தொட்டி (longer).
3. `binEmptyNow`: I wrote "empty the bin" (தொட்டியைக் காலி செய்யவும்), not "free the space now", so the button cannot sound harmless. `binEmptyNote` says the images are gone for good (நிரந்தரமாக அழிந்துவிடும்). Confirm both read that way.
4. `swipeUndo` செயல்தவிர்: Android's word, but bookish. Is there an everyday word that does not sound like "bring back"?
5. `binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`: Tamil names of the iPhone Photos app, Utilities, Recently Deleted, Select, Delete and Recover are my guesses. Check them on a real Tamil iPhone. English labels stay in brackets as in Hindi.
6. WhatsApp steps (`sourceOpenAndroid` to `sourceGroupIphone`): the Tamil words describe the menu items, with the English label in brackets. Check against Tamil WhatsApp on both phones.
7. `shelfQuotes` பொன்மொழிகள், கவிதைகள்: "shayari" has no Tamil equivalent, so "sayings and poems". Is that how such cards are thought of?
8. `festivalName`: I used Tamil Nadu names: ரம்ஜான் (Eid al-Fitr), பக்ரீத் (Eid al-Adha), கிருஷ்ண ஜெயந்தி (Janmashtami), விஜயதசமி (Dussehra), அன்னையர் / தந்தையர் / நண்பர்கள் தினம். Check the North Indian ones (லோஹ்ரி, குடி பட்வா, கர்வா சௌத், தன்தேரஸ், பாய் தூஜ், சத் பூஜை).
9. `shareLine`: I avoided "cleaned/cleared" about images: "I removed (the) images from my gallery" (…நீக்கினேன்). It needs to read naturally under the number on the card.
10. `permissionUseSelected` இவற்றில் மட்டும் தேடலாம் ("we can search just these") and `swipeKeep` இருக்கட்டும் ("let it stay"): are these natural as buttons?

## Telugu (`te`)


Written for a 55-year-old in a town in Andhra Pradesh or Telangana. Respectful "మీరు" throughout. Not yet read by a native speaker.

### Terms used everywhere

- **Images (forwards):** చిత్రం / చిత్రాలు. **Photos (their own):** ఫోటో / ఫోటోలు. Kept apart as PRODUCT.md asks.
- **Bin:** బిన్ (as in Hindi and Marathi). Move to the bin: "బిన్‌లో వేయడం". Never ట్రాష్ or "చెత్త".
- **Empty the bin / free space:** "బిన్ ఖాళీ చేయడం", then "{size} స్థలం దొరుకుతుంది". Space is only ever "found" after emptying. The note says the images "శాశ్వతంగా పోతాయి, ఇక తిరిగి రావు".
- **Delete for good:** తొలగించు only for emptying the bin (iPhone step) and erasing the app's data.
- **Clean, శుభ్రం:** only for the gallery (`calmGalleryClean`). Never for a shelf, never near భక్తి. No "శుద్ధి/పవిత్రం".
- **Shelf:** షెల్ఫ్ / షెల్ఫ్‌లు.
- **Tick:** ఎంచుకోండి. **Untick:** "ఎంపిక తీసేయండి". Never "వదిలేయండి" (could mean "keep"). Only the WhatsApp checkbox step says "టిక్ తీసేసి".
- **Tap an image:** తాకండి. **Press a button:** నొక్కండి. **Hold:** "వేలితో నొక్కి పట్టుకోండి". No "ట్యాప్", "స్వైప్".
- **Bring back:** "తిరిగి తీసుకురండి / తెచ్చుకోవచ్చు". **Undo:** "మునుపటిలా చేయండి" (kept apart from bring back).
- **Pro:** ప్రో. **Payment:** "ఒక్కసారి కడితే చాలు, సబ్‌స్క్రిప్షన్ లేదు". **Restore purchase:** "ముందు కొన్న ప్రో మళ్లీ పొందండి" (does not sound like a refund).
- **Limited access:** "కొన్ని ఫోటోలకే అనుమతి ఇచ్చారు" (they gave permission, they did not "show").

### Shelf names

| Shelf | Telugu |
| --- | --- |
| goodMorning | శుభోదయం, శుభరాత్రి |
| copies | ఒకేలాంటి కాపీలు |
| festivals | పండుగలు |
| birthdays | పుట్టినరోజులు, పెళ్లిరోజులు |
| quotes | మంచి మాటలు, కవితలు |
| devotional | భక్తి |
| notSure | మీరే చూడండి |
| protected | భద్రంగా ఉంచినవి |

### Look at these first

1. **`shelfQuotes`** "మంచి మాటలు, కవితలు": shayari has no Telugu word. Telugu quote cards are called మంచి మాటలు, సూక్తులు or కొటేషన్లు. Pick what people really forward.
2. **Images = చిత్రాలు**: natural, but a bit formal next to ఫోటోలు. బొమ్మలు is more homely but also means toys. Check that చిత్రాలు does not sound bookish or like "movies".
3. **`festivalName`**: Telugu everyday names used, not translations: సంక్రాంతి (not మకర సంక్రాంతి), రంజాన్ for Eid al-Fitr, బక్రీద్, శ్రీరామనవమి, కృష్ణాష్టమి, వినాయక చవితి, రాఖీ పండుగ, నవరాత్రులు. Mother's/Father's/Friendship Day kept as మదర్స్ డే etc. as in the Hindi review. Check గణతంత్ర / స్వాతంత్ర్య / ఉపాధ్యాయ దినోత్సవం against what local cards say.
4. **iPhone steps (`binStepOpen` to `binStepRecover`)**: Apple's Telugu labels for Photos, Utilities, Recently Deleted, Select, Delete and Recover were guessed (ఫోటోలు, యుటిలిటీలు, ఇటీవల తొలగించినవి, ఎంచుకోండి, తొలగించు, తిరిగి పొందు). Check on a real Telugu iPhone; English stays in brackets.
5. **WhatsApp steps (`sourceStorage`, `sourceUntick`, `sourceGroupAndroid`, `sourceGroupIphone`)**: Telugu labels follow the Hindi pattern (a plain description plus the English label in brackets), not WhatsApp's own Telugu menu. Check against WhatsApp in Telugu.
6. **`swipeUndo`** "మునుపటిలా చేయండి": long for a button. Check it fits, and whether Android's Telugu undo label is better known.
7. **`cancel`** "వద్దు": short and natural, but confirm it doesn't read as "No" to the bin question rather than "Cancel".
8. **`shareLine`** "…చిత్రాలను నా గ్యాలరీ నుంచి తీసేశాను": follows the number on the card ("214 చిత్రాలను…"). Check the case ending reads well after a number.
9. **`guardDocument`** uses డాక్యుమెంట్ (what people say) rather than పత్రం. Check which is clearer.
10. **`remindersDetail`** "ఒక చిన్న నోటిఫికేషన్ మాత్రమే": "a small notice", because "నిశ్శబ్దంగా" was heard as "without sound" (B30).

Tagline (`tagline_te.txt`): "ఫార్వర్డ్‌లు బయటకు, జ్ఞాపకాలు దగ్గరే." ("forwards out, memories close"), on the model of the Marathi line. It avoids శుభ్రం. Check it sounds like a slogan, not a sentence cut short.

The Tamil lines for the swipe labels, the title of "How it works", the title of the shelves and the welcome line were shortened after the screen checks. The Gujarati "How it works" title, the Bengali shelves title and the Telugu Start button were shortened too.

Three lines that came with B17 (`permissionNext`, `scanOpenShelf`, `reviewProNote`) were added in all four languages after the rest and have had no second look: read them first.

Tamil, found in B28: on a phone on its side (740 by 360) with text at twice its size, the count and the Move button do not fit side by side, so the message after an unconfirmed move is partly off the screen. The shorter `reviewPicked` from B30 is not enough, so `reviewMove` has to become shorter too. `random_use_message_sideways_test.dart` checks each language as soon as it is in `languages`.
