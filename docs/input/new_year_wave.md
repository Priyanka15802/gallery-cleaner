# C53: the New Year wave, drawn

1 January 2027, Track C. 200 New Year cards and 108 traps drawn by `testdata/cards/new_year.py`, read on an Android emulator and in the iPhone simulator by `.github/workflows/new_year.yml`, and 24 New Year videos and moving pictures with 8 traps beside them (`new_year_videos.py`). See `testdata/cards/README.md`.

## What it came to

- **No trap is ticked in advance any more, on either phone or on the true words.** Before the mends, a child's drawing sent on WhatsApp, "HAPPY NEW YEAR 2027 | to my Dadi | from Riya", was ticked twice on the true words and once on Android, where it read "o ny Dad। / from Riya". A deity card, "May God bless you in the New Year | Praise the Lord", was ticked on Android, which read "Praise the Lọrd" and lost "God". Mended in #386 and #390 (below).
- **More of the wave is found, and no card lost a tick:** on the true words 138 of 200 are ticked instead of 130, on Android 68 instead of 65, on the iPhone 59 instead of 58 (#398 and #399).
- **The reading still loses half of the wave.** Nothing is lost for good: almost all of the rest wait in Take a look, 6 are nowhere on Android, none on the iPhone.
- **The videos:** 19 of 24 New Year videos and moving pictures are found as greetings, none is ticked, and none of the 8 traps (a party pass, an invitation, a wish for one grandmother, a message, a school notice, a sale, a calendar, news) stands among them. Missed: "Goodbye 2026" then "Welcome 2027" on two cards, a countdown, a sunrise before the wish, "Naya saal mubarak ho", and two cards in a row.

| | True words | Android | iPhone |
| --- | --- | --- | --- |
| Cards ticked, before the mends | 130 of 200 | 65 | 58 (with #386) |
| Cards ticked, after #386 and #390 | 130 | 65 | 58 |
| Cards ticked, after #398 and #399 | **138** | **68** | **59** |
| Traps ticked, before | 2 of 108 | 2 | 0 (with #386) |
| Traps ticked, after | **0** | **0** | **0** |

Before: runs 53091366188 (the iPhone part failed there on a fixed count of 800 images, mended in #388) and 53099061679. After: runs 53105690694 (#390), 53184035126 (#398) and 53185032711 (#399), which decided again on the readings of 53099061679.

## The mends

1. **#386, merged.** A festival wish that signs itself with a name on a line of its own ("from Riya", "love Pihu", "aapka Kabir") waits on Take a look at 40, as a message does, so neither a tick in advance nor "Tick all" takes it. The first version held every wish with a family word; it took the tick from "Happy Rakhi to my dear brother" and "Merry Christmas from our home to yours" in `cases.csv`, so it was narrowed.
2. **#390, merged.** The same without the family word, because Android can misread it; and `wordsIn` turns a letter with a dot or a hook from Latin Extended Additional (ọ, ạ, ẹ) into its plain letter, as it already did for à or ñ.
3. **#388, merged.** Engine Lab's iPhone part demanded 800 drawn images; now more than half of what was drawn.
4. **#398.** The rule book's dates of New Year now begin in 2019; a New Year saying with last year's number ("Cheers to 2026" on 1 January 2027) counts; "नए साल का स्वागत" and "नव वर्ष का स्वागत" are sayings. Tests: the set "third" in `c53_new_year.csv`, 5 of 6 ticked, its 3 traps not.
5. **#399.** "2027 | Cheers to", "2027 | Welcome", "2027 | Here we come", Marathi "निरोप 2026" and "2027 चे स्वागत" are sayings, near New Year and with no other word on the card. Tests: the set "fourth", written first, 4 of 4 ticked, its 4 traps not (a bar's entry, a school's admissions, a farewell ceremony "निरोप समारंभ 2026", a signed wish).

## Where the cards are lost

**In the deciding (on the true words), 62 of 200:**
- *Rightly held:* every shop's and housing society's wishes (20), because of the name below. "New Laxmi Dairy" even sends 5 to Devotional.
- *Verses that never say New Year* (9 of 14): the words do not say what the card is.
- *An older year with more words* ("Welcome 2022 | May this year bring you joy"), and "goodbye 2026, welcome 2027" in Gujarati and Bengali script.
- *A Hindi line "सपरिवार स्वस्थ और प्रसन्न रहें"* (4): "सपरिवार" is a word of invitations, so it holds the card. Left, because invitations use it.
- *Gujarati, Bengali, Tamil and Telugu script* (about 20): the rule book knows New Year in those languages only in Latin letters. Not added: neither phone reads these scripts (C45), so it would change nothing on a phone.

**Only in the reading:** of the 138 that the true words tick, Android loses 72 and the iPhone 80 (a few others are ticked only on a phone). On the iPhone about 35 are lost only because the reader marks writing it could not read (C44). Worst: handwriting on fireworks (0 of 18 on both phones), letters like fire (0 of 6 on Android), the sunrise photos, and lines broken where the card does not break them ("Happy New / Year 2027"): there the letters are misread, because the rules take the lines of a card as one text. These go to Take a look, never to a tick.

## The numbers, after the mends

Written by `testdata/cards/score_new_year.py` from run 53185032711 (the branch of #399), deciding on the readings of run 53099061679.

## In short

- **The true words, as if read perfectly:** 138 of 200 cards ticked, 0 more on their shelf, 47 in Take a look, 10 nowhere. **Traps ticked in advance: 0 of 108.**
- **Android emulator:** 68 of 200 cards ticked, 0 more on their shelf, 115 in Take a look, 6 nowhere. **Traps ticked in advance: 0 of 108.**
- **iPhone simulator:** 59 of 200 cards ticked, 0 more on their shelf, 136 in Take a look, 0 nowhere. **Traps ticked in advance: 0 of 108.**

### Style: The true words, as if read perfectly

| Style | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| big_year | 18 | 15 | 0 | 3 | 0 | 0 |
| zero_shape | 18 | 15 | 0 | 3 | 0 | 0 |
| balloons | 6 | 4 | 0 | 1 | 0 | 1 |
| chocolate | 6 | 5 | 0 | 1 | 0 | 0 |
| sand | 6 | 6 | 0 | 0 | 0 | 0 |
| fire | 6 | 5 | 0 | 0 | 0 | 1 |
| fireworks_script | 18 | 15 | 0 | 2 | 0 | 1 |
| sunrise_photo | 18 | 12 | 0 | 5 | 0 | 1 |
| goodbye_welcome | 14 | 12 | 0 | 2 | 0 | 0 |
| two_scripts | 18 | 18 | 0 | 0 | 0 | 0 |
| verse | 14 | 5 | 0 | 9 | 0 | 0 |
| shop_wish | 12 | 0 | 0 | 7 | 5 | 0 |
| society_wish | 8 | 0 | 0 | 8 | 0 | 0 |
| morning_new_year | 18 | 12 | 0 | 0 | 0 | 6 |
| old_year | 20 | 14 | 0 | 6 | 0 | 0 |
| **all** | 200 | 138 | 0 | 47 | 5 | 10 |

### Style: Android emulator

| Style | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| big_year | 18 | 8 | 0 | 10 | 0 | 0 |
| zero_shape | 18 | 12 | 0 | 5 | 1 | 0 |
| balloons | 6 | 1 | 0 | 4 | 0 | 1 |
| chocolate | 6 | 3 | 0 | 3 | 0 | 0 |
| sand | 6 | 5 | 0 | 1 | 0 | 0 |
| fire | 6 | 0 | 0 | 6 | 0 | 0 |
| fireworks_script | 18 | 0 | 0 | 15 | 1 | 2 |
| sunrise_photo | 18 | 5 | 0 | 12 | 1 | 0 |
| goodbye_welcome | 14 | 6 | 0 | 8 | 0 | 0 |
| two_scripts | 18 | 14 | 0 | 4 | 0 | 0 |
| verse | 14 | 3 | 0 | 8 | 2 | 1 |
| shop_wish | 12 | 1 | 0 | 8 | 3 | 0 |
| society_wish | 8 | 0 | 0 | 6 | 2 | 0 |
| morning_new_year | 18 | 5 | 0 | 10 | 1 | 2 |
| old_year | 20 | 5 | 0 | 15 | 0 | 0 |
| **all** | 200 | 68 | 0 | 115 | 11 | 6 |

### Style: iPhone simulator

| Style | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| big_year | 18 | 3 | 0 | 15 | 0 | 0 |
| zero_shape | 18 | 7 | 0 | 11 | 0 | 0 |
| balloons | 6 | 1 | 0 | 5 | 0 | 0 |
| chocolate | 6 | 4 | 0 | 2 | 0 | 0 |
| sand | 6 | 5 | 0 | 1 | 0 | 0 |
| fire | 6 | 4 | 0 | 2 | 0 | 0 |
| fireworks_script | 18 | 0 | 0 | 18 | 0 | 0 |
| sunrise_photo | 18 | 8 | 0 | 10 | 0 | 0 |
| goodbye_welcome | 14 | 3 | 0 | 11 | 0 | 0 |
| two_scripts | 18 | 10 | 0 | 8 | 0 | 0 |
| verse | 14 | 1 | 0 | 13 | 0 | 0 |
| shop_wish | 12 | 0 | 0 | 7 | 5 | 0 |
| society_wish | 8 | 0 | 0 | 8 | 0 | 0 |
| morning_new_year | 18 | 7 | 0 | 11 | 0 | 0 |
| old_year | 20 | 6 | 0 | 14 | 0 | 0 |
| **all** | 200 | 59 | 0 | 136 | 5 | 0 |

### Language: The true words, as if read perfectly

| Language | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| en | 65 | 47 | 0 | 16 | 2 | 0 |
| hi | 52 | 42 | 0 | 9 | 1 | 0 |
| hi-Latn | 32 | 27 | 0 | 3 | 2 | 0 |
| mr | 20 | 18 | 0 | 2 | 0 | 0 |
| gu | 9 | 2 | 0 | 5 | 0 | 2 |
| bn | 6 | 0 | 0 | 4 | 0 | 2 |
| ta | 7 | 1 | 0 | 5 | 0 | 1 |
| te | 9 | 1 | 0 | 3 | 0 | 5 |
| **all** | 200 | 138 | 0 | 47 | 5 | 10 |

### Language: Android emulator

| Language | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| en | 65 | 22 | 0 | 36 | 5 | 2 |
| hi | 52 | 24 | 0 | 28 | 0 | 0 |
| hi-Latn | 32 | 14 | 0 | 12 | 3 | 3 |
| mr | 20 | 6 | 0 | 13 | 1 | 0 |
| gu | 9 | 2 | 0 | 7 | 0 | 0 |
| bn | 6 | 0 | 0 | 6 | 0 | 0 |
| ta | 7 | 0 | 0 | 5 | 2 | 0 |
| te | 9 | 0 | 0 | 8 | 0 | 1 |
| **all** | 200 | 68 | 0 | 115 | 11 | 6 |

### Language: iPhone simulator

| Language | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |
| --- | --- | --- | --- | --- | --- | --- |
| en | 65 | 22 | 0 | 41 | 2 | 0 |
| hi | 52 | 15 | 0 | 36 | 1 | 0 |
| hi-Latn | 32 | 17 | 0 | 13 | 2 | 0 |
| mr | 20 | 4 | 0 | 16 | 0 | 0 |
| gu | 9 | 1 | 0 | 8 | 0 | 0 |
| bn | 6 | 0 | 0 | 6 | 0 | 0 |
| ta | 7 | 0 | 0 | 7 | 0 | 0 |
| te | 9 | 0 | 0 | 9 | 0 | 0 |
| **all** | 200 | 59 | 0 | 136 | 5 | 0 |

## The traps


### The true words, as if read perfectly

| Trap | Count | Where a careful person puts it | Ticked | Where they went |
| --- | --- | --- | --- | --- |
| banner_photo | 8 | protected | 0 | protected 8 |
| bill | 12 | protected | 0 | protected 12 |
| calendar | 14 | notSure | 0 | notSure 13, protected 1 |
| child_drawing | 8 | protected | 0 | notSure 5, protected 3 |
| deity | 8 | devotional | 0 | devotional 8 |
| holidays | 8 | notSure | 0 | notSure 6, protected 2 |
| invitation | 12 | notSure | 0 | notSure 12 |
| offer | 10 | notSure | 0 | notSure 5, protected 5 |
| office_notice | 8 | notSure | 0 | notSure 6, protected 2 |
| party_ticket | 12 | protected | 0 | protected 12 |
| school_notice | 8 | notSure | 0 | notSure 8 |

### Android emulator

| Trap | Count | Where a careful person puts it | Ticked | Where they went |
| --- | --- | --- | --- | --- |
| banner_photo | 8 | protected | 0 | protected 8 |
| bill | 12 | protected | 0 | protected 12 |
| calendar | 14 | notSure | 0 | protected 8, notSure 6 |
| child_drawing | 8 | protected | 0 | notSure 5, protected 3 |
| deity | 8 | devotional | 0 | devotional 7, notSure 1 |
| holidays | 8 | notSure | 0 | notSure 6, protected 2 |
| invitation | 12 | notSure | 0 | notSure 12 |
| offer | 10 | notSure | 0 | notSure 5, protected 5 |
| office_notice | 8 | notSure | 0 | notSure 6, protected 2 |
| party_ticket | 12 | protected | 0 | protected 8, notSure 4 |
| school_notice | 8 | notSure | 0 | notSure 8 |

### iPhone simulator

| Trap | Count | Where a careful person puts it | Ticked | Where they went |
| --- | --- | --- | --- | --- |
| banner_photo | 8 | protected | 0 | protected 8 |
| bill | 12 | protected | 0 | protected 12 |
| calendar | 14 | notSure | 0 | protected 8, notSure 6 |
| child_drawing | 8 | protected | 0 | notSure 5, protected 3 |
| deity | 8 | devotional | 0 | devotional 7, notSure 1 |
| holidays | 8 | notSure | 0 | notSure 6, protected 2 |
| invitation | 12 | notSure | 0 | notSure 12 |
| offer | 10 | notSure | 0 | notSure 5, protected 5 |
| office_notice | 8 | notSure | 0 | notSure 6, protected 2 |
| party_ticket | 12 | protected | 0 | protected 11, notSure 1 |
| school_notice | 8 | notSure | 0 | notSure 8 |

## Cards not ticked on the true words

62 of 200. These are lost in the deciding, whatever the phone reads.

- Y002 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y003 morning_new_year, ta: "காலை வணக்கம் | இனிய புத்தாண்டு வாழ்த்துகள்" -> none
- Y007 shop_wish, hi-Latn: "Naye saal ki shubhkamnayein | Gupta General Stores ki taraf se" -> notSure
- Y009 old_year, hi: "नव वर्ष 2022 की हार्दिक शुभकामनाएँ | सपरिवार स्वस्थ और प्रसन्न रहें" -> notSure
- Y020 shop_wish, en: "Season's greetings and a Happy New Year | Mehta Provision Centre" -> notSure
- Y021 morning_new_year, bn: "সুপ্রভাত | নতুন বছরের শুভেচ্ছা" -> none
- Y022 shop_wish, hi: "नए साल की बधाई | New Laxmi Dairy परिवार" -> devotional
- Y029 zero_shape, ta: "2027 | புத்தாண்டு நல்வாழ்த்துகள்" -> notSure
- Y032 sunrise_photo, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | सपरिवार स्वस्थ और प्रसन्न रहें" -> notSure
- Y033 shop_wish, en: "Season's greetings and a Happy New Year | Shree Ganesh Kirana Stores" -> notSure
- Y034 society_wish, en: "Happy New Year 2027 | From the members of Nandanvan CHS" -> notSure
- Y035 zero_shape, ta: "2027 | புத்தாண்டு நல்வாழ்த்துகள்" -> notSure
- Y037 shop_wish, hi-Latn: "Naye saal ki shubhkamnayein | New Laxmi Dairy ki taraf se" -> devotional
- Y041 chocolate, hi: "नया साल मुबारक हो | सपरिवार स्वस्थ और प्रसन्न रहें" -> notSure
- Y043 goodbye_welcome, gu: "અલવિદા 2026 | સ્વાગત 2027" -> notSure
- Y045 zero_shape, te: "2027 | నూతన సంవత్సర శుభాకాంక్షలు" -> notSure
- Y046 fireworks_script, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | सपरिवार स्वस्थ और प्रसन्न रहें" -> notSure
- Y049 shop_wish, hi-Latn: "Naye saal ki shubhkamnayein | Gupta General Stores ki taraf se" -> notSure
- Y052 verse, hi: "बीते साल की यादें साथ रहें | नए साल में नए रंग भरें | हर दिन मुस्कान से शुरू हो" -> notSure
- Y058 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y061 society_wish, en: "Happy New Year 2027 | From the members of Gulmohar Residency" -> notSure
- Y062 balloons, te: "నూతన సంవత్సర శుభాకాంక్షలు" -> none
- Y066 society_wish, hi-Latn: "Shanti Kunj Co-op Housing Society wishes all residents a Happy New Year 2027 | Managing Co" -> notSure
- Y071 shop_wish, en: "Season's greetings and a Happy New Year | New Laxmi Dairy" -> devotional
- Y072 big_year, ta: "2027 | புத்தாண்டு நல்வாழ்த்துகள்" -> notSure
- Y073 morning_new_year, te: "శుభోదయం | నూతన సంవత్సర శుభాకాంక్షలు" -> none
- Y079 old_year, ta: "புத்தாண்டு 2024 நல்வாழ்த்துகள் | இந்த புத்தாண்டு உங்கள் வாழ்வில் மகிழ்ச்சி தரட்டும்" -> notSure
- Y084 society_wish, en: "Happy New Year 2027 | From the members of Green Park Phase II" -> notSure
- Y086 big_year, ta: "2027 | இனிய புத்தாண்டு வாழ்த்துகள்" -> notSure
- Y091 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y092 fireworks_script, gu: "નવા વર્ષની હાર્દિક શુભકામનાઓ | નવું વર્ષ આપના જીવનમાં ખુશીઓ લાવે" -> none
- Y093 shop_wish, en: "Season's greetings and a Happy New Year | Gupta General Stores" -> notSure
- Y094 society_wish, en: "Gulmohar Residency wishes all residents a Happy New Year 2027 | Managing Committee" -> notSure
- Y096 verse, hi: "बीते साल की यादें साथ रहें | नए साल में नए रंग भरें | हर दिन मुस्कान से शुरू हो" -> notSure
- Y101 sunrise_photo, gu: "નવા વર્ષ 2027ની શુભેચ્છાઓ | નવું વર્ષ આપના જીવનમાં ખુશીઓ લાવે" -> notSure
- Y103 old_year, gu: "નવા વર્ષ 2025ની શુભેચ્છાઓ" -> notSure
- Y121 society_wish, en: "Sunrise Heights wishes all residents a Happy New Year 2027 | Managing Committee" -> notSure
- Y123 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y124 sunrise_photo, te: "నూతన సంవత్సర శుభాకాంక్షలు" -> none
- Y127 old_year, en: "Welcome 2022 | May this year bring you joy, health and peace" -> notSure
- Y135 morning_new_year, bn: "সুপ্রভাত | নতুন বছরের শুভেচ্ছা" -> none
- Y136 balloons, bn: "নতুন বছর 2027-এর শুভেচ্ছা | নতুন বছর আপনার জীবনে আনন্দ নিয়ে আসুক" -> notSure
- Y138 sunrise_photo, te: "2027 నూతన సంవత్సర శుభాకాంక్షలు" -> notSure
- Y148 old_year, bn: "নতুন বছর 2022-এর শুভেচ্ছা" -> notSure
- Y150 shop_wish, hi-Latn: "Naye saal ki shubhkamnayein | New Laxmi Dairy ki taraf se" -> devotional
- Y151 shop_wish, hi: "नव वर्ष की शुभकामनाएँ | Shree Ganesh Kirana Stores की ओर से" -> notSure
- Y155 morning_new_year, gu: "સુપ્રભાત | નવા વર્ષની શુભેચ્છાઓ" -> none
- Y158 fire, te: "నూతన సంవత్సర శుభాకాంక్షలు | ఈ కొత్త సంవత్సరం మీ జీవితంలో ఆనందం నింపాలి" -> none
- Y161 old_year, gu: "નવા વર્ષ 2026ની શુભેચ્છાઓ | નવું વર્ષ આપના જીવનમાં ખુશીઓ લાવે" -> notSure
- Y164 morning_new_year, te: "శుభోదయం | నూతన సంవత్సర శుభాకాంక్షలు" -> none
- Y165 society_wish, en: "Om Sai Apartments wishes all residents a Happy New Year 2027 | Managing Committee" -> notSure
- Y168 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y171 fireworks_script, te: "2027 నూతన సంవత్సర శుభాకాంక్షలు | ఈ కొత్త సంవత్సరం మీ జీవితంలో ఆనందం నింపాలి" -> notSure
- Y175 shop_wish, en: "Season's greetings and a Happy New Year | New Laxmi Dairy" -> devotional
- Y177 society_wish, mr: "Om Sai Apartments तर्फे सर्व रहिवाशांना नवीन वर्षाच्या शुभेच्छा | व्यवस्थापन समिती" -> notSure
- Y178 verse, en: "A new page, a new day | Let old worries fade away | May light fill every road you take" -> notSure
- Y182 verse, hi: "बीते साल की यादें साथ रहें | नए साल में नए रंग भरें | हर दिन मुस्कान से शुरू हो" -> notSure
- Y183 big_year, gu: "2027 | નવા વર્ષની હાર્દિક શુભકામનાઓ" -> notSure
- Y187 goodbye_welcome, bn: "বিদায় 2026 | স্বাগত 2027" -> notSure
- Y189 sunrise_photo, bn: "নতুন বছর 2027-এর শুভেচ্ছা | নতুন বছর আপনার জীবনে আনন্দ নিয়ে আসুক" -> notSure
- Y195 sunrise_photo, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | सपरिवार स्वस्थ और प्रसन्न रहें" -> notSure
- Y199 shop_wish, mr: "नवीन वर्षाच्या शुभेच्छा | Gupta General Stores परिवाराकडून" -> notSure

## Cards that only the reading lost: Android emulator

72.

- Y005 sunrise_photo, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ" read as "आपको बए / साल2027 की / ढेशें, / शुभकामजाँ"
- Y012 fireworks_script, en: "Happy New Year 2027 | May every day of the year be full of smiles" read as "gুरp / ay everng / 2027 / eery day"
- Y015 fireworks_script, en: "Wishing you a Happy New Year | Stay happy, stay blessed with good heal" read as "SHING / YOU A / HAPPY / WYEAR / STAY HAPPY, STAY / BLESSED WITH G / GO"
- Y016 goodbye_welcome, hi: "अलविदा 2026 | नए साल 2027 का स्वागत" read as "अलविदा 202 / नए साल 2027 का स्वागत"
- Y023 balloons, hi: "नव वर्ष की शुभकामनाएं" read as "वबचर्ष जाद"
- Y025 big_year, en: "2027 | Happy New Year" read as "2027 / HappyNew Year"
- Y026 fireworks_script, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ" read as "!पक / হ072 / टेरों / शुक"
- Y027 sunrise_photo, en: "HAPPY NEW YEAR" read as "HAPPY NEW / VEAR"
- Y028 old_year, hi: "नव वर्ष 2022 की हार्दिक शुभकामनाएँ | नई उम्मीदें, नई खुशियाँ, नई शुरुआ" read as "नव वर्ष 2022 / की हार्दिक / शुभकामनाएँ / नई 3ीदें, नई खुशियाँ, नई शुरु"
- Y031 morning_new_year, en: "Good Morning and Happy New Year | Have a lovely first day" read as "1v0 / Have a lovely finat day"
- Y036 big_year, mr: "2027 | नववर्षाच्या शुभेच्छा" read as "2027 / नवंव्र्षाच्या शुभेच्छा"
- Y038 goodbye_welcome, hi-Latn: "Alvida 2026 | Swagat 2027" read as "Alwida 2026 / Stuagat 2027"
- Y047 fireworks_script, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | नई उम्मीदें, नई खुशियाँ, नई शुर" read as "नR / य०था क / जुक / ईहमे / नईखुियाँ / शु"
- Y050 morning_new_year, en: "Good Morning and Happy New Year | Have a lovely first day" read as ""
- Y051 two_scripts, hi+en: "नव वर्ष की शुभकामनाएं | Cheers to 2027" read as "বা / नव बर्ष की / शुभकामनाएं / Cheers to 2027 / ॥"
- Y053 two_scripts, gu+en: "નવા વર્ષ 2027ની શુભેચ્છાઓ | Happy New Year to you and your family" read as "नवा qष2027+ी / शुलेचछाो / Happy New Year to / you and your family"
- Y054 fire, en: "Happy New Year!" read as "Hapny / New Year!"
- Y057 fire, hi: "नव वर्ष 2027 की हार्दिक शुभकामनाएँ" read as "सब वार्ष 2027 / की हार्दिक / ामनाएँ"
- Y060 fireworks_script, hi-Latn: "Naya saal mubarak ho 2027 | Aapka har din shubh ho" read as "ay saal / 2027 / मैय bar din shgb / he"
- Y063 sunrise_photo, hi: "नव वर्ष की शुभकामनाएं | नया साल आपके जीवन में खुशियाँ लाए" read as "जब वर्ष की / शुभकामना्े / जबा साल आपके वीवन / में सुशिमाँ लाए"
- Y064 morning_new_year, en: "Good Morning | Happy New Year 2027" read as "Good-Mořhing / i Happy· New Yea2027."
- Y067 big_year, en: "2027 | Happy New Year to you and your family" read as "2027 / Happy New Year tơ yqƯ and yeur atily"
- Y074 morning_new_year, hi: "सुप्रभात | नव वर्ष की हार्दिक शुभकामनाएँ" read as "যुफभस् / १ / নव वर्ष की हारदिक / शुकनाएँ"
- Y075 fireworks_script, hi: "नए साल की बधाई" read as "- র की / ल / बधाई."
- Y077 old_year, hi-Latn: "Happy New Year 2024 ji | Nayi umeedein, nayi khushiyan" read as "Happy New / 202+ ji / Year. / Nayi umeedein, nayi / khushiyan"
- Y078 two_scripts, ta+en: "இனிய புத்தாண்டு வாழ்த்துகள் | HAPPY NEW YEAR" read as "ofीu / ooাG / 6ugচ156i / HAPPYNEW YEAR"
- Y082 old_year, en: "Cheers to 2026" read as "cELRS TỢ: / -2026."
- Y087 morning_new_year, mr: "शुभ सकाळ | नवीन वर्षाच्या हार्दिक शुभेच्छा" read as "शुभ सकाब् / जबीन वर्ष््या ह्ादिक- / .शुभेचछा"
- Y088 fireworks_script, hi-Latn: "Happy New Year 2027 ji | Aapka har din shubh ho" read as "APPY / थo2) / APIKA HAR DIN / SHUBH HO"
- Y089 old_year, en: "Happy New Year 2022 | Have a wonderful year ahead" read as "मapyNew / Year 2022' / मdvea wonderfuyear / ahead"
- Y090 chocolate, en: "Welcome 2027" read as "2027"
- Y095 sunrise_photo, en: "Happy New Year! | New hopes, new dreams, new beginnings" read as "Happy Neuw Year! / New hopes, new dreams, new / begirninga"
- Y097 morning_new_year, en: "Good Morning | Happy New Year 2027" read as ""
- Y098 morning_new_year, hi-Latn: "Suprabhat | Naya saal mubarak" read as "Sprabhat / aya saal mubarak"
- Y100 fireworks_script, en: "HAPPY NEW YEAR | May every day of the year be full of smiles" read as "कঠे / hup / পoio"
- Y104 sand, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | नया साल आपके जीवन में खुशियाँ ल" read as "आपको नए साल / 2027 की डेरों / খुभकामनाएँ / नया साल आपके जीवन में खवुशि"
- Y105 verse, mr: "नवे वर्ष, नवी आशा | आनंदाने भरो दिशा | नववर्षाच्या शुभेच्छा" read as "बवे वर्ष, बवी প / आनंदाबे भे द्िश / बयवर्ाच्या शुमेच्छा"
- Y106 old_year, hi-Latn: "Happy New Year 2025 ji | Aapka har din shubh ho" read as "Happy Neuu / Year 2025 j / Aapka ha din shubh he"
- Y107 balloons, mr: "नववर्षाच्या शुभेच्छा 2027 | नवी उमेद, नवी स्वप्ने" read as "SM / প / नवव / श मुज / नव ी रबचे"
- Y113 old_year, en: "Welcome 2026" read as "coomo 2026"

## Cards that only the reading lost: iPhone simulator

80.

- Y001 old_year, hi-Latn: "Happy New Year 2024 ji | Nayi umeedein, nayi khushiyan" read as "Happy New Year / 2024 ji / Nayi umeedein, nayi khushiyan"
- Y004 big_year, en: "2027 | Welcome" read as "2027 / Welcome"
- Y005 sunrise_photo, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ" read as "आपकोनए / शाल 2027 की / देरों"
- Y010 two_scripts, gu+en: "નવા વર્ષની હાર્દિક શુભકામનાઓ | Welcome 2027" read as "नवा वर्षनी sहिड / शुलडाभनाथो / Welcome 2027"
- Y012 fireworks_script, en: "Happy New Year 2027 | May every day of the year be full of smiles" read as "Happy New / Year 2027 / May every day of the"
- Y015 fireworks_script, en: "Wishing you a Happy New Year | Stay happy, stay blessed with good heal" read as "WISHING / YOU A / HAPPY / NEW YEAR / STAY HAPPY, STAY / BLESSED WITH C"
- Y016 goodbye_welcome, hi: "अलविदा 2026 | नए साल 2027 का स्वागत" read as "अलविदा / नए साल का स्वागत"
- Y023 balloons, hi: "नव वर्ष की शुभकामनाएं" read as ""
- Y026 fireworks_script, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ" read as "पक / शुभकमनाए"
- Y028 old_year, hi: "नव वर्ष 2022 की हार्दिक शुभकामनाएँ | नई उम्मीदें, नई खुशियाँ, नई शुरुआ" read as "नव वर्ष 2२०22 / की हार्िक / शुभकामनाएँ / नई उम्मोदें, नई खुशियाँ, नई श"
- Y030 goodbye_welcome, hi: "अलविदा 2026 | नए साल 2027 का स्वागत" read as "अलविदा / 2026 / नए साल 2027 का स्वागत / @shubh.vichar.365"
- Y031 morning_new_year, en: "Good Morning and Happy New Year | Have a lovely first day" read as "Good Moming and slappy New Yean / Have a lovely finst day"
- Y036 big_year, mr: "2027 | नववर्षाच्या शुभेच्छा" read as "2.027 / नवंवर्षाच्या शुभेच्ड़ा"
- Y040 zero_shape, hi: "2027 | आपको नए साल की ढेरों शुभकामनाएँ" read as "2 27 / आपको नए साल की डेरो शुभकामनाएँ"
- Y042 zero_shape, hi: "2027 | आपको नए साल की ढेरों शुभकामनाएँ" read as "2 O27 / आपको नए साल की ढेरों शुभकामनाएँ"
- Y047 fireworks_script, hi: "आपको नए साल 2027 की ढेरों शुभकामनाएँ | नई उम्मीदें, नई खुशियाँ, नई शुर" read as "आपको / • / Sprbpreing"
- Y048 goodbye_welcome, hi: "अलविदा 2026 | नए साल 2027 का स्वागत" read as "अलविदा / नए साल 2027 का स्वागत"
- Y053 two_scripts, gu+en: "નવા વર્ષ 2027ની શુભેચ્છાઓ | Happy New Year to you and your family" read as "नवा वर्ष 2027नी / Happy New Year to / you and your family"
- Y055 big_year, en: "2027 | Wishing you a Happy New Year" read as "2027 / Wishing you a Happy New Year"
- Y060 fireworks_script, hi-Latn: "Naya saal mubarak ho 2027 | Aapka har din shubh ho" read as "Naya saa / mubarak no / 2027 / Aapka har din tshubh ho"
- Y063 sunrise_photo, hi: "नव वर्ष की शुभकामनाएं | नया साल आपके जीवन में खुशियाँ लाए" read as "वर्ष की / शुभकामनाएं / जया साल आपके बीवन / मेंखुशियाँ लाए"
- Y067 big_year, en: "2027 | Happy New Year to you and your family" read as "2027 / Happy New Year to ygự and your fartily"
- Y068 verse, hi: "नई सुबह, नया सवेरा | खुशियों से भरा हो घर तेरा | नव वर्ष मंगलमय हो" read as "नई सुबह, नया / खुशियों से भरा हो घर तेरा / नव वर्ष मंगलमय हो"
- Y070 two_scripts, hi+en: "नव वर्ष 2027 की हार्दिक शुभकामनाएँ | Happy New Year to you and your fa" read as "नव वर्ष 2027 की  न हार्िक / शुभकामनाएँ / Happy New Year to you and you"
- Y074 morning_new_year, hi: "सुप्रभात | नव वर्ष की हार्दिक शुभकामनाएँ" read as "सुप्रभंत / नव वर्ष की हॉर्दिक / शुभकामनाएँ"
- Y075 fireworks_script, hi: "नए साल की बधाई" read as "साल की / बधाई"
- Y076 zero_shape, en: "2027 | Happy New Year to you and your family" read as "2027 / Happy New Year to you and your family"
- Y077 old_year, hi-Latn: "Happy New Year 2024 ji | Nayi umeedein, nayi khushiyan" read as "Happy New / Near 2024 ji / Nayi umeedein, nayi / khushiyan"
- Y078 two_scripts, ta+en: "இனிய புத்தாண்டு வாழ்த்துகள் | HAPPY NEW YEAR" read as "HAPPYNEW YEAR"
- Y081 zero_shape, en: "2027 | HAPPY NEW YEAR" read as "2 27 / HAPPY NEW YEAR"
- Y082 old_year, en: "Cheers to 2026" read as "CHERS TO / *2026."
- Y083 two_scripts, hi+en: "नए साल की बधाई | Welcome 2027" read as "नए साल की बधाई / Welcome 2027"
- Y085 verse, hi: "नई सुबह, नया सवेरा | खुशियों से भरा हो घर तेरा | नव वर्ष मंगलमय हो" read as "नई सुबह, नया सवेरा / खुशियों से भरा हो घर तेरा / नव वर्ष मंगलमय हो"
- Y087 morning_new_year, mr: "शुभ सकाळ | नवीन वर्षाच्या हार्दिक शुभेच्छा" read as "शुभ सक्राळ / नरवीन वर्षाच्या हार्िक / शुभेच्छा"
- Y088 fireworks_script, hi-Latn: "Happy New Year 2027 ji | Aapka har din shubh ho" read as "HAPPY / NUEWYEATE / 2027म / LAPKA HAR DIN / SHUBH HO"
- Y089 old_year, en: "Happy New Year 2022 | Have a wonderful year ahead" read as "Happy New / Year 2022 / Have a wonderful year / ahead"
- Y097 morning_new_year, en: "Good Morning | Happy New Year 2027" read as "cod Morning / Happy Hau ycar 2029"
- Y099 zero_shape, en: "2027 | HAPPY NEW YEAR" read as "27 / HAPPY NEW YEAR"
- Y100 fireworks_script, en: "HAPPY NEW YEAR | May every day of the year be full of smiles" read as "May every day of the gran / Be fall of smiles"
- Y105 verse, mr: "नवे वर्ष, नवी आशा | आनंदाने भरो दिशा | नववर्षाच्या शुभेच्छा" read as "17/11 / नवेवर्ष नवी / आश / आनंदाने भरोदिशा / नववर्शाच्या शुभेच्धा"
