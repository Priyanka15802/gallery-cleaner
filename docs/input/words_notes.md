# C1 Words: notes

25 December 2026. Files: `words.csv` (1,368 new rows, same columns as `packages/engine/assets/rules/words.csv`) and `festival_words.csv` (271 new spellings for 38 festivals, columns `festival,new_words`, pipe-separated). Both hold only new entries. To use `festival_words.csv`, add each `new_words` cell to the end of that festival's `words` cell in `festivals.csv`, with a `|` between them.

## How matching works, as I read it in the code

From `lib/src/rules/normalise.dart`, `rule_book.dart` and `decision_rules.dart`:

- **Same steps for lists and image text.** Text goes to lower case. Accents are dropped (é→e). Apostrophes, zero-width joiners and the nukta are removed, so ज़ = ज, and women's = womens. Words are runs of Latin letters/digits, or Devanagari without the danda. Hyphens and slashes split words, so `e-ticket` = `e ticket` and `mg/dl` = `mg dl`.
- **Latin OCR fixes in every word that is not all digits:** a run of 3 or more of the same letter becomes 2 (gooood→good), 0→o, 1/l/|→i, 5→s, 8→b, 9→g, rn→m. Some side effects: `gr8`→`grb`, `n8`→`nb`, `25th`→`2sth`, and `turn`→`tum`, which is the Hinglish word "tum".
- **Devanagari:** Devanagari digits become 0–9. Chandrabindu becomes anusvara (माँ = मां). A nasal letter plus halant before a consonant becomes anusvara (हिन्दी = हिंदी, संक्रान्ति = संक्रांति). ी and ि are **not** merged, so शुभ रात्री and शुभ रात्रि are different words.
- **"G O O D":** 4 or more single Latin letters in a row are joined into one word. 3 are not, so `R.I.P.` reads as `r i p`.
- **Whole words only.** A phrase matches only as a full run of words: `om` never matches inside "home". The longest phrase wins at each place, from left to right. A phrase whose words joined together are 7 or more letters long also matches when OCR loses the spaces (`goodmorning`).
- **Repair.** An image word of 6 or more letters that is not in any list becomes the one list word that is a single letter away. If two list words are a letter away, it stays as it is. Doubled letters are tried first. Words that appear only inside phrases also count as list words here. Every new word changes what ordinary words get repaired into, so I checked this (see below).
- **Two separate lists.** Safety headings (document, bill, ticket, medical, notice and memorial, with their `_maybe` forms) are searched on their own, so a greeting can never hide them.
- **Guards:** one "sure" phrase, or **two different** `_maybe` phrases of the same kind, protects the image. Money (₹/Rs) together with one `bill_maybe` also protects it. Aadhaar-style digit groups, PAN, IFSC and passport lines protect it too. Each `_maybe` phrase also takes 15 off a greeting's score.
- **Topic order:** devotional (or `jai`/`lord`/`devi` followed by a word not in any list), then festival (only if near its date and a `wish` word is on the image), then birthday, then good morning/night, then a festival on the wrong day, then quote, then `god`, then `other_day`. Festival words have no heading of their own. Without a `wish` word they add `happy <word>` as a wish.
- **Common words** only make other words "known". That matters in three places. A birthday card with an unknown word is taken to name someone and is never ticked. An English greeting where 30 in 100 words are unknown loses 35 points. And `jai` followed by an unknown word reads as a holy name.
- `notice`/`memorial` and clocks, phone numbers, money or % make an image personal: it goes to "Take a look".

## How I checked

There is no Flutter where I worked, so I rewrote the matching and decision code in Python. My copy gives the same answers as the Dart tests: all 443 rows of `test/rules/cases.csv` right, and in the test gallery 0 bad ticks with 81.5 in 100 ticked, which is the "81 in 100" written in `gallery_test.dart`. With the new rows added:

- `cases.csv`: still 0 wrong, 206 ticked, 0 wrong ticks.
- Test gallery (`testdata/labels.csv`): 0 bad ticks, every one of the 139 papers protected, and the share of tickable images that are ticked goes from 81.5 to 83.5 in 100.
- Track C's exam (`exam.csv`, text only): 44 of the 90 non-camera protected rows were protected by their words alone, and now 52 are. Right shelves go from 252 to 262. No new wrong ticks. The 11 wrong ticks it shows, before and after, are favourites, faces or Keep albums, which words cannot see.
- 32 made-up paper texts (bills, tickets, lab reports, marksheets, Hindi receipts): 26 were not protected before. All 32 are now.
- Repair check: I ran the 60,000 most frequent English and 40,000 most frequent Hindi words through repair before and after the change. Then I removed or moved any new word that pulled ordinary words into a greeting, quote or festival (details below).

**Track A should still run `flutter test` in `packages/engine` after merging**, because my Python copy is not the real code.

## New rows per heading and language

| heading | en | hi | hinglish | total |
| --- | --- | --- | --- | --- |
| bill | 126 | 28 | 5 | 159 |
| bill_maybe | 5 | 4 | 1 | 10 |
| birthday | 16 | 14 | 16 | 46 |
| common | 33 | 44 | 53 | 130 |
| devotional | 23 | 54 | 83 | 160 |
| document | 86 | 51 | 9 | 146 |
| document_maybe | 11 | 13 | 0 | 24 |
| god | 0 | 2 | 5 | 7 |
| good_morning | 64 | 22 | 50 | 136 |
| good_night | 18 | 8 | 8 | 34 |
| medical | 111 | 21 | 3 | 135 |
| medical_maybe | 15 | 11 | 11 | 37 |
| memorial | 1 | 11 | 11 | 23 |
| other_day | 51 | 23 | 3 | 77 |
| quote | 15 | 13 | 17 | 45 |
| quote_word | 22 | 25 | 26 | 73 |
| ticket | 55 | 15 | 0 | 70 |
| ticket_maybe | 8 | 6 | 2 | 16 |
| wish | 2 | 8 | 30 | 40 |
| **total** | **662** | **373** | **333** | **1,368** |

Some `hinglish` rows are other Indian languages typed in English letters: Tamil "vazhthukkal", Telugu "subhakankshalu", Kannada "shubhashayagalu", Assamese "xubhessa" and Marathi "shubhechha". Their notes say so. The language column only changes the Hinglish count used in the "mostly unfamiliar" check.

Festival spellings (271): New Year 9, Makar Sankranti 11, Pongal 6, Lohri 3, Republic Day 6, Maha Shivaratri 9, Holi 15, Women's Day 5, Ugadi 2, Gudi Padwa 5, Ram Navami 4, Eid al-Fitr 15, Eid al-Adha 15, Baisakhi 3, Vishu 3, Bihu 3, Easter 2, Buddha Purnima 8, Mahavir Jayanti 6, Mother's Day 3, Father's Day 4, Friendship Day 4, Independence Day 11, Raksha Bandhan 5, Janmashtami 14, Teachers' Day 1, Ganesh Chaturthi 10, Onam 3, Navratri 6, Durga Puja 12, Dussehra 12, Karwa Chauth 4, Dhanteras 3, Diwali 13, Bhai Dooj 11, Chhath 14, Guru Nanak Jayanti 7, Christmas 4. "Magh Bihu" and "Bhogali Bihu" are in January, so they go under Makar Sankranti, which falls on the same day, and not under Bihu, whose dates are in April.

What stands out: day-of-week greetings in every spelling (subh/shubh, somvar/somvaar), Urdu greetings (subah bakhair, shab ba khair, शब्बा खैर), ी misspellings (शुभ रात्री, नवरात्री, शिवरात्री, दिपावली), "good noon", "gud n8 / gn sd tc", "happy wala birthday", "shaadi ki saalgirah", Bakreid, Ramzan Eid, Chhathi Maiya and Bhai Tika. Among papers: HSN/IGST/GSTN, receipt misspellings (reciept), "thank you visit again", UPI and order screens, IRCTC words (tatkal, GNWL, chart prepared, date of journey), lab report words (UHID, ref by, biological reference interval, mg/dl), common medicine names, marksheet words, insurance and payslip words, land records (जमाबंदी, खतौनी, दाखिल खारिज) and Hindi receipts (पर्ची, बीजक, भुगतान रसीद).

Some new rows exist only to stop a wrong repair. `कीर्ति` (fame, common on greetings) was being repaired into `कीर्तन`, which is devotional. `radhakrishnan` / `राधाकृष्णन`, named on Teachers' Day cards, would be repaired into a devotional name. `parcel` would be repaired into `parchi`.

## Left out on purpose (risky)

- **Greeting words that could tick something they shouldn't:**
  - bare `gm`/`gn`: they also mean grams, and stay `common` only.
  - "suprabhatam": the Venkateswara hymn is devotional.
  - "सुबह की राम राम" / "subah ki ram ram": a real morning greeting, but making it good-morning would beat the devotional "राम राम". That is a decision for the owner.
  - bare "good day" and "blessed".
  - "saal mubarak" / "nutan varshabhinandan": these mean the Gujarati new year after Diwali as well as 1 January.
  - bare "padwa", "maghi", "khichdi".
  - "lakshmi puja", "laxmi pujan", "kali puja", "govardhan puja" as Diwali words: they would move devotional cards onto a ticked festival shelf.
  - "rakhee" and "raakhi": they are names, see below.
- **Birthdays and anniversaries with a number** ("Happy 25th Anniversary", "Happy 60th Birthday"): the ordinal is unknown, so the card counts as naming someone and is not ticked. I did not add them because a number points to one person. Owner's choice.
- **Author names** (Vivekananda, Chanakya) are `quote_word` only, not `quote`, so a notice that quotes them is not ticked as a quote. "Chanakya niti" is `quote`.
- **Chatty common words** (sorry, late, send, sending, regards): they would hide "a greeting around a message of its own".
- **Removed because repair would pull ordinary words into them:**
  - `sayari` ← safari, which would tick as a quote
  - `heartiest` ← heartless
  - `good mng` (joined `goodmng`) ← gooding
  - `cashless` ← cashiers
  - `injection` ← infection
  - `investigations` ← investigation
  - `findings` ← finding
  - `report` ← reports, resort
  - `policy` ← police
  - `charges` ← charged
  - `parking` ← packing
  - `wallet` ← ballet
  - `zomato` ← tomato
  - `rrn`, which normalises to `rm`
- **Too ordinary for a `_maybe`:**
  - pan/पैन (also "Pan India")
  - due, board, seal, units, economy, audi, quota, toll
  - weight, height, drops, advice
  - खाता (also "eats")
  - हिसाब, rashi (also a zodiac sign)
  - खून, इलाज, निदान (all common in shayari)
  - "mutation" (news)
- **Moved from sure to `_maybe`** because they are common in health tips and ads: serum, lpg, लेन देन, before/after food, empty stomach, खाने के बाद/से पहले.
- **Not added:**
  - memorial "om shanti": it is also a devotional greeting, and both go unticked anyway.
  - "स्व" (Late): OCR splits of स्वागत/स्वच्छ could produce it.
  - masked digits "xxxx": they normalise to `xx`, which is also a kiss on greeting cards.

## Problems in the existing files

1. **`patient` is a sure `medical` word.** Quote cards that say "Be patient…" are always protected and never ticked. Suggest `medical_maybe`, keeping `patient name` and `patient id` as sure.
2. **Hinglish `tab` ("then") is `common`, but `tab` is also `medical_maybe` (tablet).** Any "jab … tab …" line counts as a medical word. With one more of `age`, `test`, `daily` or `result`, which are ordinary words in English quotes, the card is protected as medical. Safe, but it costs ticks. `daily` also catches "daily quote".
3. **Repair turns ordinary English words into `easter`:** master, eastern, easier, faster, caster. `दीवानी` (civil court) becomes `दीवाली`. Near Easter, a card with both "happy" and "master" (or "faster") on it would tick as an Easter card. Suggest repair only words of 7 or more letters into festival names, or add these words as `common`.
4. **`rakhi` / `राखी` is also a common girl's name, and festivals are checked before birthdays.** In the Raksha Bandhan window, "Happy Birthday Rakhi" is ticked as a festival card, which skips the rule that a birthday card naming someone is never ticked. `vishu` is also a name. Suggest checking `birthday` before festival, or not ticking when a birthday word is present.
5. **Devotional single words that are common first names** (krishna, ganesh, lakshmi, laxmi, shiva, radhe, shyam, narayan, durga): a birthday card for someone with that name goes to Devotional. That is safe, because Devotional is never ticked, but it is the wrong shelf.
6. **`emi` and `loan` are `notice`, not `bill`.** A loan or EMI statement goes to "Take a look" rather than Kept safe, unless another paper word is present. I added `emi amount`, `emi due`, `loan account` and `loan account number` as `bill`.
7. **`राशि` (`bill_maybe`) is also a zodiac sign.** Horoscope forwards ("मेष राशि") count it as a bill word. `bill` (`bill_maybe`) also catches quote cards signed "Bill Gates". Minor.
8. **The Christmas words `बड़ा दिन` / `बड़े दिन` also mean "a big day"** in ordinary Hindi.
9. **Duplicates after normalisation** (harmless):
   - in `words.csv`: शुभकामनाएँ/शुभकामनाएं (wish), ज़िन्दगी/जिंदगी and खुशियाँ/खुशियां (quote_word), जय माँ/जय मां (devotional), and `turn` (en common) = `tum` (hinglish common).
   - in `festivals.csv`: मकर संक्रान्ति, गणतन्त्र दिवस, स्वतन्त्रता दिवस, ईद उल अज़हा, women's day, mother's day, father's day, friendship's day and teacher's day each repeat another spelling in their row.
10. **Teachers' Day cards naming "राधाकृष्णन" were already repaired into the devotional `राधे कृष्ण`.** That is fixed by the new `common` rows.
