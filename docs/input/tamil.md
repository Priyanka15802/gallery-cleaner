# C18: Tamil, read aloud

25 December 2026

## How I read it

The reader is not a native speaker. Every suggested line still needs a native speaker before the language is shown to people.


I read all 237 lines of `apps/app/lib/l10n/app_ta.arb` and the Tamil tagline in `brand/brand.json`. I compared each line with `app_en.arb`, and I imagined a 55-year-old in a Tamil Nadu town hearing it read aloud. I checked each line against the Never list in `CLAUDE.md` and the word rules in `docs/PRODUCT.md`, and against the Tamil notes and screen-length findings in `docs/input/languages_b19.md`. I also looked at the 1x Tamil pictures in `apps/app/test/pictures/` (shelves, review, festivals). Lengths below are Unicode code points, as Python's `len()` counts them. They are a rough guide only, because width on screen depends on the glyphs.

Overall, the Tamil is polite and plain. It says நீங்கள் throughout, uses ஆப், போட்டோ, டிக், செட்டிங்ஸ் and டவுன்லோட் the way people really speak, and keeps படம் (forwards) apart from போட்டோ (their own photos). It never uses குப்பை, never uses சுத்தம் about a shelf or near பக்தி (only the gallery and the welcome line use it), and the Pro lines already say "send to the bin" (தொட்டிக்கு அனுப்பலாம்), not "clean". `binEmptyNow` and `binEmptyNote` make it clear that emptying the bin deletes for good. The tagline "ஃபார்வர்டுகள் போகட்டும், நினைவுகள் இருக்கட்டும்." sounds like a real slogan and needs no change.

The worst problems are about meaning. One WhatsApp step can be heard as "mobile data **tax**" (வரி). "பார்க்கிறோம்" for videos means "we are **watching** your videos". "டிக்கை எடுக்கவும்" can be heard as "take/pick the ticks", the opposite of untick. Other problems: the copies shelf says "similar" where the app means "exact", and the line under it says "in each image". "நீக்கப்படாது" (will not be deleted) and "நகர்த்து" (shift) are used where the app means "go to the bin". The bin word தொட்டி on its own is the biggest open question. All placeholders and ICU syntax in the lines below are kept exactly as they are.

Answers to the questions in `languages_b19.md`: `shareLine` reads naturally under the number ("214 படங்களை என் கேலரியிலிருந்து நீக்கினேன்"). `permissionUseSelected` "இவற்றில் மட்டும் தேடலாம்" works as a polite button. `binEmptyNow` and `binEmptyNote` read as "empty the bin" and "gone for good", as intended. The other questions (தொட்டி, ப்ரோ, செயல்தவிர், iPhone and WhatsApp labels, பொன்மொழிகள், festival names) are in the lists below.

## Flagged lines, worst first

1. **`sourceUntick`**: "…மொபைல் டேட்டா வரியை (When using mobile data) தட்டவும். போட்டோக்கள் (Photos) டிக்கை எடுத்து, சரி (OK) என்பதைத் தட்டவும்." → "மீடியா ஆட்டோ டவுன்லோட் (Media auto-download) பகுதியில், மொபைல் டேட்டா பயன்படுத்தும்போது (When using mobile data) என்பதைத் தட்டவும். போட்டோக்கள் (Photos) டிக்கை எடுத்துவிட்டு, சரி (OK) என்பதைத் தட்டவும்." Why: வரி means "row", but to most people it means "tax", so "மொபைல் டேட்டா வரி" sounds like a mobile data tax.
2. **`videosLooking`**: "உங்கள் வீடியோக்களைப் பார்க்கிறோம்" → "உங்கள் வீடியோக்களில் தேடுகிறோம்" (31, was 33). Why: with videos, பார்க்கிறோம் means "we are watching your videos", which sounds like someone is watching them. `whyVideoNotSure` even says the app does not look at what a video shows.
   **`videosFailed`**: "ஆப்பால் உங்கள் வீடியோக்களைப் பார்க்க முடியவில்லை." → "ஆப்பால் உங்கள் வீடியோக்களில் தேட முடியவில்லை." Why: the same problem, and this matches `scanFailed`.
3. **The bin, தொட்டி** (`binTitle`, `swipeBin`, `reviewMove` and every bin line). **Native speaker to decide.** Why: on its own, தொட்டி means a tub, a water tank or a flower pot (பூந்தொட்டி), so "தொட்டிக்கு அனுப்பவும்" can sound like "send it to the tank". Tamil phones say குப்பை or குப்பைத்தொட்டி, which the Never list rules out because it means garbage. "மறுசுழற்சித் தொட்டி" (recycle bin, 19) is what I believe some phone makers' Tamil galleries use, but I could not confirm it. A choice to test: use "மறுசுழற்சித் தொட்டி" as the bin screen's title (`binTitle`) and in `howBinTitle`, and keep தொட்டி in buttons and the swipe label, where width matters. Check what Samsung, Redmi, Realme and Google Photos call the bin on a Tamil phone. Never use குப்பை.
4. **`reviewUntickAll`**: "எல்லா டிக்கையும் எடுக்கவும்" → "எல்லா டிக்கையும் எடுத்துவிடவும்" (31, was 27). **`reviewUntickOne`** and **`videosUntickOne`**: "இதன் டிக்கை எடுக்கவும்" → "இதன் டிக்கை எடுத்துவிடவும்" (26, was 22). Why: எடுக்கவும் alone also means "take/pick". "எல்லாவற்றையும் எடுக்கவும்" means "take everything", so the button can be heard as "tick all", the opposite. The -விடு ending makes it "take off". **Native speaker to decide** whether "டிக் அனைத்தையும் அகற்றவும்" is clearer. The review button already wraps onto three lines in `review_festivals_ta_1x.png`, so check the width.
5. **`copiesNote`**: "ஒவ்வொரு படத்திலும் மிகப் பெரிய நகல் அப்படியே இருக்கும்." → "ஒவ்வொரு படத்தின் நகல்களிலும், மிகப் பெரியது அப்படியே இருக்கும்." Why: படத்திலும் means "in each image", so it says "in each image the largest copy stays", which makes no sense. It sits under the copies shelf on the main screen.
6. **`shelfCopies`**: "ஒரே மாதிரி நகல்கள்" → "ஒரே படத்தின் நகல்கள்" (20, was 18). **`howLook`**: "…ஒரே மாதிரி நகல்களைக் கண்டுபிடிக்கிறது…" → "…ஒரே படத்தின் நகல்களைக் கண்டுபிடிக்கிறது…". Why: ஒரே மாதிரி means "alike" or "similar", but this shelf is ticked in advance and holds only exact copies. A person may think similar photos of their own will be ticked.
7. **`scanNothingMoves`**: "நீங்கள் சொல்லாமல் எதுவும் நீக்கப்படாது." → "நீங்கள் சொல்லாமல் எதுவும் தொட்டிக்குப் போகாது." (46, was 39). The same change goes in the last sentence of **`howChoose`**. Why: நீக்கப்படாது means "will not be deleted". The term table keeps நீக்கு for deleting, and the promise is about going to the bin. This line is on the main screen, under the number.
   **`moveCancelled`**: "எதுவும் நகர்த்தப்படவில்லை." → "எதுவும் தொட்டிக்குப் போகவில்லை." Why: நகர்த்து is a literal "move", like shifting furniture. Say where the images did not go.
   **`howSafe`**: "…எதையும் நகர்த்தும் முன் ஒருமுறை பாருங்கள்." → "…எதையும் தொட்டிக்கு அனுப்பும் முன் ஒருமுறை பாருங்கள்." Why: the same.
8. **`sourceIntro`**: "WhatsApp உங்களைக் கேட்காமலே வரும் படங்களைச் சேமிக்கலாம். …" → "WhatsApp, வரும் படங்களை உங்களைக் கேட்காமலேயே சேமித்துவிடலாம். இதை WhatsApp-க்குள் சென்று மாற்றலாம். இந்த ஆப்பால் அதை உங்களுக்காகச் செய்ய முடியாது." Why: as written, "உங்களைக் கேட்காமலே" attaches to வரும் ("images that arrive without asking you"), not to "saves".
9. **`guardFavourite`**: "இது உங்களுக்குப் பிடித்தவைகளில் ஒன்று." → "இதை நீங்கள் ‘பிடித்தவை’ (Favourites) பட்டியலில் சேர்த்துள்ளீர்கள்." Why: பிடித்தவைகளில் is a double plural (correct: பிடித்தவற்றில்). It also says "you like it" rather than "you marked it as a favourite", which is the fact behind the guard.
10. **`guardMedical`**: "இது மருத்துவக் காகிதம் போலத் தெரிகிறது." → "இது மருந்துச் சீட்டு அல்லது டாக்டர் ரிப்போர்ட் போலத் தெரிகிறது." Why: "மருத்துவக் காகிதம்" is a literal "medical paper". People say மருந்துச் சீட்டு (prescription) and ரிப்போர்ட். In **`howSafe`**, change "மருத்துவக் காகிதங்கள்" to "மருந்துச் சீட்டுகள், டாக்டர் ரிப்போர்ட்கள்" in the same way.
11. **`binUnconfirmed`**: "இவற்றில் சில தொட்டிக்குச் சென்றதைப் போன் சொல்லாமல் இருந்திருக்கலாம்." → "இவற்றில் சில, போன் உறுதி செய்யாமல் தொட்டிக்கு வந்தவையாக இருக்கலாம்." Why: the current line is hard to follow when heard ("some of these, the phone may not have said that they went").
12. **`eraseWhat`**: "ஆப் கண்டுபிடித்த அனைத்தையும், இங்கே நீங்கள் தேர்ந்தெடுத்த மொழி, எழுத்தின் அளவு, நினைவூட்டல்களையும் ஆப் மறந்துவிடும். …" → "ஆப் தான் கண்டுபிடித்த அனைத்தையும் மறந்துவிடும். இங்கே நீங்கள் தேர்ந்தெடுத்த மொழி, எழுத்தின் அளவு, நினைவூட்டல் அமைப்பையும் மறந்துவிடும். உங்கள் போட்டோக்கள் அப்படியே இருக்கும்." Why: ஆப் appears twice in one long sentence, and "forgets the reminders" next to நினைவு (memory) sits uneasily on an "erase" screen. "நினைவூட்டல் அமைப்பு" makes clear that it is a setting.
13. **`proOnce`**: "ஒரே ஒரு முறை பணம். சந்தா இல்லை, விளம்பரம் இல்லை." → "ஒருமுறை பணம் கட்டினால் போதும். சந்தா இல்லை, விளம்பரம் இல்லை." (60, was 48). **`doneProBody`** and **`doneProBodyVideos`**: "…ஒரே ஒரு முறை பணம், சந்தா இல்லை." → "…ஒருமுறை கட்டினால் போதும், சந்தா இல்லை." Why: "ஒரே ஒரு முறை பணம்" ("only one time money") is telegraphic. "கட்டினால் போதும்" is how people talk about paying a bill once. **Native speaker to decide:** கட்டு or செலுத்து for paying.
14. **`swipeUndo`**: "செயல்தவிர்" → "பழையபடி" (7, was 10). **Native speaker to decide.** Why: செயல்தவிர் is Android's word, but it is bookish, and it is a bare command. பழையபடி ("as it was") is everyday speech and stays apart from திரும்பக் கொண்டுவர (bring back from the bin).
15. **`swipeKeep`**: "வை" → "வைக்கவும்" (9, was 2). **Native speaker to decide.** Why: a single bare syllable sounds curt and can also mean "put it down". This label was shortened for the screen, so check the swipe screen at double size. If it does not fit, "வேண்டும்" (8, "I want it") is another option.
16. **`shelfNotSure`**: "நீங்களே பாருங்கள்" → "ஒருமுறை பாருங்கள்" (17, the same length). Why: as a shelf name, "நீங்களே பாருங்கள்" can sound like "see to it yourself", which is curt. "ஒருமுறை பாருங்கள்" ("please have a look") is warm, like the Hindi "आप देख लीजिए".
17. **`reviewPicked`** and **`videosPicked`**: the =0 form "எதுவும் டிக் செய்யவில்லை" has no subject ("[someone] did not tick anything"), and the other forms are long. See "Too long for the screen" below for the shorter line, which fixes both.
18. **`scanOrder`**: "சாட்களில் வந்த படங்கள் முதலில் பார்க்கப்படும், புதியவற்றிலிருந்து தொடங்கி. …" → "முதலில் சாட்களில் வந்த படங்களை, புதியவற்றிலிருந்து பார்க்கிறோம். ஆயிரக்கணக்கான போட்டோக்கள் இருந்தால் சிறிது நேரம் ஆகும்." Why: the passive "will be looked at" and the trailing "starting from the newest" follow English word order.
19. **`howShelvesTitle`**: "ஃபார்வர்டுகளைப் பிரிவுகளாகப் பிரிக்கிறது" → "ஃபார்வர்டுகளை வகை வாரியாகப் பிரிக்கிறது" (39, was 40). Why: "பிரிவுகளாகப் பிரிக்கிறது" ("divides into divisions") repeats itself.
20. **`howChooseTitle`**: "எது போகலாம் என்பதை நீங்களே தேர்வு செய்கிறீர்கள்" → "எது போகும் என்பது உங்கள் முடிவு" (31, was 47). Why: the current line is a long, literal translation for a title. "It is your decision" is how people would say it.
21. **`remindersDetail`**: "பண்டிகைக்குப் பிறகு ஒரு அமைதியான அறிவிப்பு, மாதத்துக்கு அதிகபட்சம் இரண்டு." → "பண்டிகை முடிந்ததும் ஒரு சிறிய அறிவிப்பு, மாதத்துக்கு இரண்டுக்கு மேல் வராது." Why: "அமைதியான அறிவிப்பு" can be heard as "a silent notice" (no sound), and அதிகபட்சம் is formal.
22. **`binFailed`**: "அது நடக்கவில்லை. உங்கள் படங்கள் இருந்த இடத்திலேயே உள்ளன." → "அதைச் செய்ய முடியவில்லை. உங்கள் படங்கள் இருந்த இடத்திலேயே உள்ளன." **`remindersFailed`**: "அது நடக்கவில்லை. மீண்டும் முயலவும்." → "அதைச் செய்ய முடியவில்லை. மீண்டும் முயலவும்." Why: "அது நடக்கவில்லை" ("that did not happen") is a literal "That did not work".
23. **`proAsking`**: "ஸ்டோரிடம் விலை கேட்கிறோம்" → "ஸ்டோரில் விலையைப் பார்க்கிறோம்". **`proUnavailable`**: "இப்போது ஸ்டோரை அணுக முடியவில்லை." → "இப்போது ஸ்டோர் கிடைக்கவில்லை." Why: "asking the store", as if the store were a person, is translated, and அணுக ("access") is formal.
24. **`welcomeLine`**: "உங்கள் கேலரி நிறைய ஃபார்வர்டு. வாங்க, சுத்தம் செய்யலாம்." → "கேலரி முழுக்க ஃபார்வர்டுகள். வாங்க, சுத்தம் செய்யலாம்." (55, was 56). **Native speaker to decide.** Why: the first sentence has no verb and a singular ஃபார்வர்டு, so it sounds clipped ("your gallery, lots of forward"). "முழுக்க" says "full of". The line was shortened after the screen check, so the new one is not longer. சுத்தம் here is about the gallery, which PRODUCT.md allows.
25. **Sandhi**, small and for consistency: `permissionAllowAll`, `permissionNext` and `permissionSelected` say "எல்லா போட்டோக்களுக்கும்", but `howSafe` says "எல்லாப் படங்களையும்" → use "எல்லாப் போட்டோக்களுக்கும்". `sourceGroupTitle` "படங்களை கேலரிக்கு" → "படங்களைக் கேலரிக்கு". `sourceGroup` and `sourceGroupOpen` "அந்த குரூப்பின்/குரூப்பை" → "அந்தக் குரூப்பின்/குரூப்பை". Why: a careful older reader notices the missing doubled consonant, and the file does both.
26. **`erasePro`**: "…, ஏனெனில் ஸ்டோர் அதை நினைவில் வைத்திருக்கும்." → "ஸ்டோரில் பதிவாகியிருப்பதால், ப்ரோ உங்களிடமே இருக்கும்." **`sourceAll`**: "…இதனால் இடம் மிச்சமாகும், ஏனெனில் நீங்கள் தட்டும்போது மட்டுமே படம் டவுன்லோட் ஆகும்." → "…நீங்கள் தட்டும்போது மட்டுமே படம் டவுன்லோட் ஆவதால், இடம் மிச்சமாகும்." Why: ஏனெனில் ("because") is written, bookish Tamil. Spoken Tamil puts the reason first with -ஆல்.

## Too long for the screen

`languages_b19.md` names these as too wide, or as the cause of the sideways problem in B28. Lengths are code points.

1. **`shelfFestivals`**: "பண்டிகைகள்" (10) → "பண்டிகை" (7). The singular works as a shelf name and inside the `{shelves}` list on the Pro lines. It is the word b19 names as wider than a 320-wide screen at double size.
2. **`festivalName`, `other`**: "மற்ற பண்டிகைகள்" (15) → "மற்ற பண்டிகை" (12), for the same reason. It becomes a group title with a year after it.
3. **`reviewPicked`** (B28, sideways at double size): "{count, plural, =0{எதுவும் டிக் செய்யவில்லை} =1{1 படம் டிக் செய்யப்பட்டது} other{{number} படங்கள் டிக் செய்யப்பட்டன}}" → "{count, plural, =0{டிக் இல்லை} =1{1 படம் டிக்} other{{number} படங்கள் டிக்}}". What shows on screen goes from 28 to 15 for "33 படங்கள் டிக்", and from 24 to 10 for nothing ticked. A status bar saying "33 படங்கள் டிக்" is how it would be said aloud, and it also fixes the missing subject in item 17. If the native speaker finds it too clipped, a longer option is "{count, plural, =0{டிக் எதுவும் இல்லை} =1{1 படம் டிக் ஆனது} other{{number} படங்கள் டிக் ஆனது}}" (on screen about 20).
   **`videosPicked`**: the same change: "{count, plural, =0{டிக் இல்லை} =1{1 வீடியோ டிக்} other{{number} வீடியோக்கள் டிக்}}".
4. **`reviewMove`**: "தொட்டிக்கு அனுப்பவும்" (21). I would keep it and shorten `reviewPicked` instead. The short form "தொட்டிக்கு அனுப்பு" (18) is a bare command, which sounds rude to an older person. If the bin word changes (item 3 above), this button must stay short, so do not use the long "மறுசுழற்சித் தொட்டி" here.

These were not in b19, but their single words are 17 to 19 code points long in a title or button. They are my guess from word length. Check them in the double-size, 320-wide test before switching Tamil on:

5. **`swipeOver`** (title): "எல்லாவற்றையும் பார்த்துவிட்டீர்கள்" (34, longest word 19) → "எல்லாவற்றையும் பார்த்தீர்கள்" (28, longest word 14).
6. **`backToShelves`** (button): "உங்கள் ஃபார்வர்டுகளுக்குத் திரும்பவும்" (38, longest word 19) → "ஃபார்வர்டு பட்டியலுக்குத் திரும்பவும்" (36, longest word 14).
7. **`howChooseTitle`** (title): the change in item 20 (47 → 31) also shortens it.

## Native speaker to decide

- **The bin** (item 3): தொட்டி alone, or "மறுசுழற்சித் தொட்டி" for titles. What do Tamil Samsung, Redmi, Realme and Google Photos show? Never குப்பை.
- **Pro** (`proBadge`, `proTitle` and every line with ப்ரோ): ப்ரோ also reads as "bro". Keep it, use the Latin "Pro" (shorter, and common in Tamil app menus), or use "ப்ரோ வசதி" in running text?
- **Money words** (`proOnce`, `doneProBody`, `doneProBodyVideos`, `proPending`, `proFailed`, `proBuy`): பணம் கட்டு (everyday, as for a bill) or பணம் செலுத்து (more formal)? And is சந்தா (subscription, as for a newspaper) clear for an app?
- **Devotional** (`shelfDevotional` பக்தி, `reasonDevotionalText` "பக்தி வரிகள்", `howShelves` "பக்திப் படங்கள்"): I think பக்தி is right and respectful for every faith. A native speaker should confirm that it does not sound only Hindu to a Christian or Muslim reader. The alternative is "இறை வழிபாடு".
- **`festivalName`**:
  - `new_year` புத்தாண்டு: in Tamil Nadu, "புத்தாண்டு" also means Tamil New Year (Puthandu, mid-April), and the festival list has no Tamil New Year. So Puthandu cards, which are very common, will be grouped as "புத்தாண்டு 2027" in April. Owner's call: add `tamil_new_year`, or name 1 January "ஆங்கிலப் புத்தாண்டு".
  - `makar_sankranti` and `pongal`: in Tamil Nadu these are the same day, and the cards say பொங்கல். Two groups for one day may confuse people. Bhogi, Mattu Pongal and Kaanum Pongal are not in the list.
  - `dussehra` விஜயதசமி: Tamil cards are mostly ஆயுத பூஜை / சரஸ்வதி பூஜை (the day before). Which name should the group carry?
  - `janmashtami` கிருஷ்ண ஜெயந்தி (also கோகுலாஷ்டமி). `ugadi` யுகாதி. `buddha_purnima` புத்த பூர்ணிமா.
  - North Indian names written in Tamil letters: லோஹ்ரி, குடி பட்வா, கர்வா சௌத், தன்தேரஸ், பாய் தூஜ், சத் பூஜை, பைசாகி, பிஹு. Check the spellings.
  - Owner's gap: கார்த்திகை தீபம் is a major Tamil festival and is not in the list, so its cards fall into "மற்ற பண்டிகை(கள்)".
- **`shelfQuotes`** "பொன்மொழிகள், கவிதைகள்": is that what Tamil quote cards are called? பொன்மொழி is a little literary. "தத்துவங்கள்" and "நல்ல வார்த்தைகள்" are also what people forward.
- **The word for shelf**, பிரிவு (`scanOpenNow`, `scanOpenShelf`, `scanNothingPicked`, `reviewEmpty`, `doneProTitle`, `doneProBody`, `proWhat`, `howShelvesTitle`, `howShelves`): it is clear, but it can also mean "separation" or "department". Keep it, or use "வகை" (kind)?
- **Untick** (item 4): "டிக்கை எடுத்துவிடவும்" or "டிக்கை அகற்றவும்".
- **`swipeUndo`** (item 14) and **`swipeKeep`** (item 15): check them with the swipe screen at double size.
- **`welcomeLine`** (item 24).
- **iPhone steps** (`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`): படங்கள் (Photos), பயன்பாடுகள் (Utilities), சமீபத்தில் நீக்கியவை (Recently Deleted), தேர்வுசெய் (Select), நீக்கு (Delete) and மீட்டெடு (Recover) are guesses. I believe Apple's Tamil may be "சமீபத்தில் நீக்கப்பட்டவை", but I could not confirm it. Check on a real Tamil iPhone.
- **WhatsApp steps** (`sourceOpenAndroid`, `sourceOpenIphone`, `sourceStorage`, `sourceUntick`, `sourceRepeat`, `sourceNever`, `sourceGroupAndroid`, `sourceGroupIphone`): the Tamil words describe the menu items, with the English label in brackets. WhatsApp's own Tamil menu may use different words (for example தரவு for data). Check against WhatsApp in Tamil on both phones.
- **Forms of ஆப்** (`ஆப்பால்`, `ஆப்புக்கு` in `scanFailed`, `permissionBlocked`, `binUnknown` and others): these are the usual written forms, but ஆப்பு is also slang for "getting into trouble". Does any line make an older reader smile for the wrong reason?

## Count

Lines read: 237 app lines and 1 tagline (238).
Lines listed: 71 keys.

- 47 keys get a new line in the two lists above.
- 1 key, `reviewMove`, is listed with no change.
- 23 keys are listed only for a native speaker to decide: `binTitle`, `swipeBin`, `proBadge`, `proTitle`, `proBuy`, `proPending`, `proFailed`, `shelfDevotional`, `reasonDevotionalText`, `howShelves`, `shelfQuotes`, the five iPhone steps (`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`) and seven WhatsApp steps (`sourceOpenAndroid`, `sourceOpenIphone`, `sourceStorage`, `sourceRepeat`, `sourceNever`, `sourceGroupAndroid`, `sourceGroupIphone`).

The questions about பிரிவு and the forms of ஆப் are about single words across many lines, and those lines are not counted. Every other line is fine as it stands.

## What Track B did (B30, 25 December 2026)

Checked against the app after B29.

- **Changed as suggested:** 1, 2, 5 to 12, 16, 17, 19 to 23, 25 and 26, and under "Too long for the screen" 1, 2, 3, 5, 6 and 7. For 3, the shorter form.
- **No longer in the app:** 18. B29 took `scanOrder` out.
- **Waiting for a native speaker:** 3, 4, 13, 14, 15, 24, `reviewMove` (it depends on the word for the bin), and everything under "Native speaker to decide".
- **Not read by Track C:** the lines that came with B22b and B29: `scanCharging`, `scanStill`, `firstWaiting`, `firstReady`, `firstSee` and `doneGoesOn`.
- **Screen check:** passes at normal size. At double text size many words are still wider than a phone 320 wide, `swipeOver` and `backToShelves` among them even in their new form. On a phone on its side (740 by 360) the count now fits, but the message after an unconfirmed move is still partly off the screen (`languages_b19.md`).

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Tamil, and every change below should be read by one before Tamil is offered.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines and `binUnconfirmed`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. There is no Tamil privacy policy yet (`apps/app/assets/privacy/` has only en, hi and mr), so the privacy screen shows the English sentence and there is nothing to read there either. Placeholders are unchanged.

The worst problem is width. Three of these lines have a word wider than a 320-wide phone at double text size, so the phone breaks the word in the middle: "சொல்லவில்லை." (313 of 280 points) and "சென்றிருந்தால்," (296) in `someFailed` and `videosNotMoved`, which tell a person that some images may not have moved, "வேண்டியதில்லை." (296 of 280) in `scanStill`, and "படங்களைப்" (231 of 200) on the `firstSee` button. Next comes the count under the heading: the heading says "உங்கள் போட்டோக்களில் ஃபார்வர்டுகளைத் தேடுகிறோம்", so "மொத்தம் 12,000 படங்கள்" right under it sounds like 12,000 forwards were found. Even after these changes, `firstFromChats` takes 7 lines at double size, so the first-win card leaves little room for its pictures. A native speaker's shorter words would help most there.

1. **`scanCharging`**: fine.
2. **`scanStill`**: "… நீங்கள் காத்திருக்க வேண்டியதில்லை." → "தேடல் தொடர்கிறது, சாட்களில் வந்த படங்கள் முதலில். நீங்கள் காத்திருக்கத் தேவையில்லை." Why: "வேண்டியதில்லை." is wider than the screen at double size; "காத்திருக்கத் தேவையில்லை" says the same and its widest word fits (264 of 280).
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "உங்கள் முதல் {number} படங்கள் தயார்" → "முதல் {number} படங்கள் கிடைத்தன". Why: "உங்கள் முதல் படங்கள்" sounds like his earliest photos, and "படங்கள் தயார்" sounds like pictures were made; "கிடைத்தன" says they were found. One line shorter at double size (3). **Native speaker to decide:** "கிடைத்தன" or "கிடைத்துவிட்டன".
5. **`firstSee`**: "படங்களைப் பார்க்கவும்" → "பாருங்கள்". Why: "படங்களைப்" is wider than the button at double size and the label takes three lines; "பாருங்கள்" fits on one (195 of 200, only just) and is warmer than "பார்க்கவும்".
6. **`firstInAll`**: "மொத்தம் {number} படங்கள்." → "போனில் மொத்தம் {number} படங்கள்." Why: under a heading about finding forwards, the bare count sounds like forwards found; "போனில்" makes it the whole gallery. One line longer, but the card's height is set by `firstFromChats`, so nothing moves.
7. **`firstFromChats`**: "மொத்தம் {number} படங்கள், அவற்றில் {chats} சாட்களில் வந்தவை." → "போனில் {number} படங்கள், அவற்றில் {chats} சாட்களில் வந்தவை." Why: the same as 6; "மொத்தம்" is dropped so the line stays at 7 lines and the card does not grow. **Native speaker to decide:** when a person let the app see only some photos, "போனில்" says too much; "ஆப் மொத்தம் {number} படங்களைப் பார்க்க வேண்டும்" is exact in both cases, but it takes 10 lines.
8. **`doneGoesOn`**: fine. Read together with `scanCharging`, as the Done screen shows them, it is fine too.
9. **`someFailed`**: "{count, plural, =1{… போன் சொல்லவில்லை. சென்றிருந்தால், அது தொட்டியில் இருக்கும்.} other{… போன் சொல்லவில்லை. …}}" → "{count, plural, =1{1 படம் தொட்டிக்குச் சென்றதா என்று போன் கூறவில்லை. சென்றது என்றால், அது தொட்டியில் இருக்கும்.} other{{number} படங்கள் தொட்டிக்குச் சென்றதா என்று போன் கூறவில்லை. சென்றவை தொட்டியில் இருக்கும்.}}". Why: "சொல்லவில்லை." and "சென்றிருந்தால்," are both wider than the screen at double size, on the line that warns about images that may not have moved; "கூறவில்லை" and "சென்றது என்றால்" mean the same and fit (239 of 280). **Native speaker to decide:** "சென்றது என்றால்" is plainer speech than "சென்றிருந்தால்"; a shorter natural word is welcome.
10. **`videosNotMoved`**: the same two words → "{count, plural, =1{1 வீடியோ தொட்டிக்குச் சென்றதா என்று போன் கூறவில்லை. சென்றது என்றால், அது தொட்டியில் இருக்கும்.} other{{number} வீடியோக்கள் தொட்டிக்குச் சென்றதா என்று போன் கூறவில்லை. சென்றவை தொட்டியில் இருக்கும்.}}". Why: the same as 9 (widest word now "வீடியோக்கள்", 240 of 280).
11. **`binUnconfirmed`**: fine.

Count: 7 of 11 changed (`scanStill`, `firstReady`, `firstSee`, `firstInAll`, `firstFromChats`, `someFailed`, `videosNotMoved`).

**Track B, 26 December 2026:** every change above is in the app. When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`.

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Tamil, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged. There is no Tamil privacy policy (`apps/app/assets/privacy/` has only en, hi and mr), so there is nothing to read there.

The worst problem is width again: at double size on a 320-wide phone, 20 of the 59 lines have a word wider than its space, so the phone breaks it in the middle. Most have a shorter word below; five do not (`yearMornings`, `yearAll`, `screenshotsTitle`, `spaceScreenshots`, and `yearQuotes` unless `shelfQuotes` changes too), and Track B would have to let those shrink. Next, the year's title, and "ஆப் இவற்றை ஒருபோதும் தொடாது" under the camera's photos, which is untrue since the app shows one of them after a clean (finding 6 in `safety3.md`).

1. **`scanStill`**: fine.
2. **`scanCharging`**: fine.
3. **`noticeOffer`**: fine.
4. **`noticeOn`**: fine.
5. **`noticeTakeBack`**: fine.
6. **`noticeBlocked`**: fine.
7. **`noticeAllow`**: "அறிவிப்பை அனுமதிக்கவும்" → "அறிவிப்பை இயக்கவும்". Why: "அனுமதிக்கவும்" (286 of 240) breaks mid-word on the button at double size; "இயக்கவும்" (turn on) fits (229 of 240) and is what the person does in the settings it opens. **Native speaker to decide.**
8. **`noticeChannel`**: fine.
9. **`noticeTitle`**: fine.
10. **`noticeBody`**: fine.
11. **`noticeBodyNone`**: fine.
12. **`howNotice`**: "“முடிந்ததும் சொல்லவும்” என்பதைத் தொட்ட பிறகு, ஆப் மூடியிருக்கும்போது அந்தத் தேடல் முடிந்தால், உங்கள் போன் ஒரு அறிவிப்பைக் காட்டும்." → "“முடிந்ததும் சொல்லவும்” என்பதைத் தொட்ட பிறகு, ஆப் மூடியிருக்கும் நேரத்தில் அந்தத் தேடல் முடிந்தால், உங்கள் போன் ஒரு அறிவிப்பைக் காட்டும்.". Why: "மூடியிருக்கும்போது" is 365 of 280 and breaks mid-word; "மூடியிருக்கும் நேரத்தில்" says the same and its widest word fits (257 of 280).
13. **`yearTitle`**: "ஃபார்வர்டுகளில் உங்கள் {year}" → "{year}-இல் உங்கள் ஃபார்வர்டு". Why: "ஃபார்வர்டுகளில்" is 434 of 280 at the title's 1.7× and breaks mid-word; "ஃபார்வர்டு" (270) fits, and the word order is natural. "உங்களுக்கு வந்த" (came to you) would be clearer, but "உங்களுக்கு" is 326 of 280 there. **Native speaker to decide.**
14. **`yearTitleSoFar`**: "ஃபார்வர்டுகளில் உங்கள் {year}, இதுவரை" → "{year}-இல் இதுவரை உங்கள் ஃபார்வர்டு". The same.
15. **`yearMine`**: "ஃபார்வர்டுகளில் என் {year}" → "{year}-இல் எனக்கு வந்த ஃபார்வர்டு". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "ஃபார்வர்டுகளில் என் {year}, இதுவரை" → "{year}-இல் இதுவரை எனக்கு வந்த ஃபார்வர்டு". The same.
17. **`yearMornings`**: fine as words. "உங்களுக்கு" (227) and "சொன்னது" (209) are wider than the 184 points the sentence has on the year page, beside the drawing. There is no shorter word. On the shared picture the sentence shrinks to fit; Track B could let it shrink on the page too.
18. **`yearMorningsMine`**: fine.
19. **`yearAll`**: fine as words. "பொன்மொழிகளும்" (368 of 184) on the year page; the same as `yearMornings`, and the word changes with `yearQuotes`.
20. **`yearAllMine`**: fine.
21. **`yearMorningCards`**: fine.
22. **`yearFestivals`**: fine.
23. **`yearBirthdays`**: fine.
24. **`yearQuotes`**: "{count, plural, =1{பொன்மொழி அல்லது கவிதை} other{பொன்மொழிகள், கவிதைகள்}}" → "{count, plural, =1{வாசகம் அல்லது கவிதை} other{வாசகங்கள், கவிதைகள்}}". Why: "பொன்மொழிகள்," is 279 of 248 in its card and breaks mid-word; "வாசகங்கள்," fits (195). Only together with the shelf's name, `shelfQuotes`, which also says "பொன்மொழிகள்", or the two will not match. **Native speaker to decide.**
25. **`yearBusiestDay`**: fine.
26. **`yearTopFestival`**: fine.
27. **`yearCounted`**: "இந்த போனிலேயே எண்ணியது, ஆப் கண்டுபிடித்த வாழ்த்துகளும் பொன்மொழிகளும் மட்டும். பக்திப் படங்கள் இதில் இல்லை." → "இந்த போனிலேயே எண்ணியது, ஆப் கண்டுபிடித்த வாழ்த்துகளும் வாசகங்களும் மட்டும். பக்திப் படங்கள் இதில் இல்லை.". Why: "பொன்மொழிகளும்" (316 of 280) breaks mid-word; "வாசகங்களும்" fits (232). The same condition as `yearQuotes`. **Native speaker to decide.**
28. **`yearShareWhat`**: "இதில் இங்கே தெரிபவை மட்டுமே உள்ளன, போட்டோவோ யாருடைய பெயரோ இல்லை. இதை உங்கள் கேலரியில் சேமிப்பதில்லை." → "இதில் இங்கே தெரிபவை மட்டுமே உள்ளன, போட்டோவோ யாருடைய பெயரோ இல்லை. இதை உங்கள் கேலரியில் சேமிக்க மாட்டோம்.". Why: "சேமிப்பதில்லை." (290 of 280) breaks mid-word; "சேமிக்க மாட்டோம்" (we will not save it) fits (246) and is a promise, which is what the sheet means.
29. **`proScreenshots`**: "ஸ்கிரீன்ஷாட்களையும் தொட்டிக்கு அனுப்பலாம்." → "ஸ்கிரீன்ஷாட் கூட தொட்டிக்கு அனுப்பலாம்.". Why: "ஸ்கிரீன்ஷாட்களையும்" is 406 of 280; "ஸ்கிரீன்ஷாட் கூட" fits (239), as spoken Tamil says it. **Native speaker to decide.**
30. **`screenshotsTitle`**: fine as words. "ஸ்கிரீன்ஷாட்" is 296 of 280 as the page's heading at double size. There is no shorter word; the heading could shrink.
31. **`screenshotsFound`**: fine.
32. **`screenshotsNote`**: "பணம் செலுத்தியவை, டிக்கெட், ஆவணங்கள் ஆகியவற்றைப் பாதுகாப்பாக வைக்கிறோம், அவை இங்கே இல்லை. ஒன்றிரண்டு தவறலாம், அதனால் டிக் செய்யும் முன் பாருங்கள்." → "பேமெண்ட், டிக்கெட், ஆவணங்கள்: இவற்றைப் பாதுகாப்பாக வைக்கிறோம், அவை இங்கே இல்லை. ஒன்றிரண்டு தவறலாம், அதனால் டிக் செய்யும் முன் பாருங்கள்.". Why: "செலுத்தியவை," (289 of 280) breaks mid-word, and "பணம் செலுத்தியவை" (things paid) is roundabout for payment screenshots; "பேமெண்ட்" is the word people use. Widest word now 263 of 280. **Native speaker to decide.**
33. **`screenshotsTickYear`**: fine.
34. **`whyScreenshot`**: "இது ஒரு ஸ்கிரீன்ஷாட். இவற்றை நாங்கள் ஒருபோதும் டிக் செய்வதில்லை, எது இன்னும் தேவை என்பது உங்களுக்குத்தான் தெரியும்." → "இது ஒரு ஸ்கிரீன்ஷாட். இவற்றை நாங்கள் ஒருபோதும் டிக் செய்வதில்லை, எது இன்னும் தேவை என்பது உங்களுக்கே தெரியும்.". Why: "உங்களுக்குத்தான்" (342 of 280) breaks mid-word; "உங்களுக்கே" says the same and the widest word fits (276).
35. **`firstFromChatsSize`**: fine.
36. **`spaceTitle`**: "இடம் எங்கே நிறைந்துள்ளது" → "இடம் எங்கே போனது". Why: "நிறைந்துள்ளது" is 492 of 280 at title size and breaks mid-word; "இடம் எங்கே போனது" (where did the space go) is how people ask it, and fits (267). **Native speaker to decide.**
37. **`spaceIntro`**: fine.
38. **`spaceChats`**: fine.
39. **`spaceChatVideos`**: "சாட்களில் வந்த வீடியோக்கள்" → "சாட்களில் வந்த வீடியோ". Why: "வீடியோக்கள்" (250 of 224) breaks mid-word in the row; the singular is usual after "வந்த" and fits (187).
40. **`spaceScreenshots`**: fine as words. "ஸ்கிரீன்ஷாட்" is 239 of 224 in its row; the same.
41. **`spaceDownloads`**: fine.
42. **`spaceCamera`**: fine.
43. **`spaceCameraNote`**: "ஆப் இவற்றை ஒருபோதும் தொடாது." → "ஆப் இவற்றை ஒருபோதும் டிக் செய்யாது, நகர்த்தாது.". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them. Fits (187 of 224).
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: "{count, plural, =1{1 போட்டோ} other{{number} போட்டோக்கள்}}" → "{count, plural, =1{1 போட்டோ} other{{number} போட்டோ}}". Why: "போட்டோக்கள்" (233 of 224) breaks mid-word; with a number the singular is usual ("1,706 போட்டோ") and fits (149).
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "நீங்கள் வைத்திருக்கும் போட்டோ" → "நீங்கள் பாதுகாத்த போட்டோ". Why: "வைத்திருக்கும்" (282 of 256) breaks mid-word; "பாதுகாத்த" (kept safe, cherished) fits (197) and is warmer. **Native speaker to decide.**
50. **`keptWeek`**: fine.
51. **`keptNotThis`**: fine.
52. **`keptOff`**: "என் போட்டோக்களை இங்கே காட்ட வேண்டாம்" → "என் போட்டோ இங்கே வேண்டாம்". Why: "போட்டோக்களை" (314 of 224) breaks mid-word on the button; the short form fits (203) and is still polite. **Native speaker to decide.**
53. **`keptNoMore`**: fine.
54. **`keptOffNow`**: "இனி உங்கள் போட்டோக்கள் இங்கே வராது. செட்டிங்ஸில் இதை மீண்டும் ஆன் செய்யலாம்." → "இனி உங்கள் போட்டோ இங்கே வராது. செட்டிங்ஸில் இதை மீண்டும் ஆன் செய்யலாம்.". Why: "போட்டோக்கள்" (262 of 248) breaks mid-word in the card; the singular fits (widest word 239).
55. **`settingsKept`**: "சுத்தம் செய்த பிறகு என் போட்டோ ஒன்றைக் காட்டு" → "சுத்தம் செய்த பிறகு என் போட்டோ ஒன்றைக் காட்டவும்". Why: "காட்டு" is the plain imperative, which sounds curt to an elder; "காட்டவும்" is how the other lines ask.
56. **`settingsKeptDetail`**: fine.
57. **`ratingAsk`**: fine.
58. **`ratingYes`**: fine.
59. **`ratingNo`**: fine.

Count: 20 of 59 app lines changed.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Tamil, and every change below should be read by one before it ships.

New since 638f528 in this language: one line, `screenshotsNote`, at the top of the Screenshots page (B43, changed in #188 so that it says what the engine leaves out). Read aloud against `app_en.arb` ("We leave out payments, tickets, papers, chats and anything we are not sure about. We can still miss one, so please look before you choose."). Widths were not measured this time: the line wraps freely on its page and has no word longer than those already there. No placeholders.

1. **`screenshotsNote`**: fine. The new words "சாட்" and "எங்களுக்கு உறுதியாகத் தெரியாதவை" are plain, and "இருந்தும் ஒன்றிரண்டு தவறலாம்" says that one may still be missed.

Count: 0 of 1 changed.
