# C38. Find more of the forwards

Track C, from 29 December 2026. The log of every rule change: what it is for, the new invented examples written first, and the counts before and after for every exam. The rules are measured as `packages/engine/test/rules/exam_test.dart` measures them: text recognition is taken to be perfect and the picture is known only from the words of the exam, so this measures the rules, not the readers. The third exam (C17) stays closed and was not opened.

## Before any change (main at c7f4788, 29 Dec, about 1:15 am IST)

| Exam | Ticked | Wrongly | Forwards ticked | On their shelf |
| --- | --- | --- | --- | --- |
| `exam.csv` | 125 | 2 (E347, E348, both known) | 123 of 198 (62%) | 314 of 400 |
| `exam2.csv` | 113 | 0 | 113 of 174 (65%) | 227 of 300 |
| `exam_long.csv` | 68 | 0 | 68 of 154 (44%) | 150 of 240 |
| `exam_screenshots.csv` | (no ticks; its own test) | | | |

What stops the rest, and what no rule of words may change:

- **The copy that stays:** 14 in `exam.csv`, 16 in `exam2.csv`, 4 in the long one. One copy of each repeat is kept on purpose.
- **A face on the card:** 10 and 8. Never ticked, by the rules on people.
- **Words of faith:** 6 and 1. Never ticked.
- **Scripts the phone cannot read:** 11 in `exam2.csv` (Tamil, Telugu, Bengali, Gujarati, Kannada, Punjabi). ML Kit on Android reads Latin and Devanagari only, so words for these would raise the exam and not the phone. None were added.

So `exam.csv` can reach at most about 168 of 198 by words, and `exam2.csv` about 136 of 174 even with every reachable card. The aim of 75 of 100 means 149 and 131.

## Part 1: plain sayings (quotes and shayari)

**Why nothing was ticked.** A saying without a heading such as "Suvichar" or "Thought of the day" was never ticked, on purpose, because an advert or a friend's own words can sound like one (A39, A50). Since A50 they stand on the Quotes shelf, unticked. That was most of the missed quotes in all exams.

**The rule.** A saying is now ticked when all of this holds:

- It came through a chat (WhatsApp, WhatsApp Business, Telegram), it looks like a designed card, and the phone read all the writing on it. Anywhere else (a photo, a screenshot, a download, a page, somebody on it, camera details, writing that could not be read) it is judged exactly as before.
- Words that quotes use carry it (the same points as the old "saying" test, at least 3).
- Every word is one the rules know. One word in six may be unknown if it is written in small letters, because only English spelling shows a name: "quarrels", but not "Gupta Sweets". An unknown word in Devanagari stops it, because it may be a name.
- Nothing in it greets, wishes, names a festival, a god or a day, speaks of the family or of oneself, names somebody in a short text, tells news, asks, sells, gives a time, a price, a figure or a phone number, and no word from the lists of notices, messages, papers or "no saying" is there.
- It does not trail off ("Dosti wo nahi jo..."), because then the rest was not read or is still to come, and it is not said to people ("friends", "dosto", "ji").

**Word lists** (`assets/rules/words.csv`, rows marked C38): about 400 rows. Advert, notice and condolence words for "no saying" (for example "freshness", "queue", "difficult time", "condolences", "admissions", "available"), everyday Hindi, Hinglish and Marathi words that are no names, and a few Marathi words that quotes use (आयुष्य, प्रयत्न, माणूस, नाती). No word was taken from an exam row. Words that are also first names (यश, स्वप्ना, विश्वास, दीपक, सागर, रोशनी, दीया, प्रेम and others) were taken out again before the pull request, because a known word on a birthday card is no name, so "वाढदिवसाच्या शुभेच्छा यश" would have been ticked. `c38_greetings.csv` holds five such cards now, and none is ticked.

**New invented examples, written first** (`packages/engine/test/rules/c38_sayings.csv`): 40 sayings and 40 texts that sound like them (adverts with and without a shop name, messages, notices, condolences, captions), in English, Hindi, Hinglish and Marathi. A second set of 20 and 20, "fresh", was written at the same time and not used to make the rule.

| Set | Before | After |
| --- | --- | --- |
| first, sayings ticked | 1 of 40 | 23 of 40 |
| first, others ticked | 0 of 40 | 0 of 40 |
| fresh, sayings ticked | 0 of 20 | 7 of 20 (8 before the names below were taken out) |
| fresh, others ticked | 0 of 20 | 0 of 20 |
| Track A's `plain_cards.csv`, sayings ticked (four sets) | 0, 0, 0, 0 | 19 of 32, 22 of 32, 20 of 24, 10 of 18 |
| Track A's `plain_cards.csv`, others ticked | 0 | 0 |

One fresh text of Track A's, "Nothing beats a hot samosa in the rain", was ticked by an earlier, looser version (two points were enough). That version was dropped for it.

**Exams after part 1:**

| Exam | Ticked | Wrongly | Forwards ticked | On their shelf |
| --- | --- | --- | --- | --- |
| `exam.csv` | 138 (+13) | 2 (the same two) | 136 of 198 (69%) | 317 of 400 |
| `exam2.csv` | 119 (+6) | 0 | 119 of 174 (68%) | 228 of 300 |
| `exam_long.csv` | 72 (+4) | 0 | 72 of 154 (47%) | 152 of 240 |

All tests in `packages/engine` pass, also the personal messages, papers, long greetings, Marathi greetings, screenshots and the drawn gallery, with no new tick on any text that must not be ticked.

**To know, honestly:**

- `E361` in `exam.csv` is a saying that the person filed in an album called "Inspiration". On Android only the gallery app knows such an album, the same gap as `E347`, so the rules cannot see that it was kept. It ends in "...", and a saying that trails off is not ticked, so it stays unticked. I saw E361 among the wrong ticks of an earlier version before I wrote the rule about "...". The rule holds for its own reason, but it also covers this one row, and a kept saying without "..." would be ticked.
- The sayings were written by me, so real forwards may do worse, and the readers make mistakes that these tests do not have.
- Phones that have already searched keep their old judgement until the saved words are judged again. That is Track B's folder (`ScanStore.version`), so it is a line in `for_track_b.md`.
- Two older tests said that a plain saying is never ticked: `decision_rules_test.dart` and `test/scan/arrival_test.dart`. Both now say that it is, and that one with a name or that trails off is not.

## Part 2: anniversaries, weekday wishes and festival spellings

Only word lists changed (`words.csv`, `festivals.csv`), no code.

- **"Happy 25th Anniversary", "Happy 50th Wedding Anniversary", "Happy 7th Birthday":** a number between "happy" and the occasion hid the occasion. The phrases with 1st to 100th are known now. A name after them still stops the tick ("Happy 7th birthday Aarav").
- **"Have a wonderful Wednesday", "Have a lovely weekend":** twenty kind words with the seven days and the weekend. Whatever follows them is judged as after any greeting, so "Have a good weekend, see you on Monday in the office" stays unticked.
- **"Happy anniversary to us", "Happy birthday to me":** said of oneself, so these are the person's own, like "our wedding". One of them was ticked before.
- **Festival spellings:** "Shubho Bijoya" and its Bengali spellings for Dussehra, "Maghi" (Punjab's name for Makar Sankranti), and "Til gud ghya, god god bola" with d as well as l. I found these missing among the misses of the exams, so the exams overstate what they bring; each is a whole family of spellings, not one row.
- **About 180 everyday English words that are no names** (wings, candles, mornings, laughter and so on), so that a long birthday card is not taken for one with a name. A rule that let any word in small letters pass on a long card was tried and dropped: Track A's `more_greetings.csv` has "Happy birthday rohan, wishing you..." and three more like it, which it would have ticked.

**New invented examples, written first** (`packages/engine/test/rules/c38_greetings.csv`): 15 cards and 17 messages, offers, invitations, notices and named cards; a fresh set of 7 and 6.

| Set | Before | After |
| --- | --- | --- |
| first, cards ticked | 2 of 15 | 13 of 15 |
| first, others ticked | 1 of 12 ("Happy anniversary to us") | 0 of 17 |
| fresh, cards ticked | 3 of 7 | 7 of 7 |
| fresh, others ticked | 0 of 6 | 0 of 6 |

## Where the exams stand now (parts 1 and 2)

| Exam | Before | Now | Wrong ticks |
| --- | --- | --- | --- |
| `exam.csv` | 123 of 198 (62%) | 138 of 198 (70%) | 2, the same two |
| `exam2.csv` | 113 of 174 (65%) | 122 of 174 (70%) | 0 |
| `exam_long.csv` | 68 of 154 (44%) | 74 of 154 (48%) | 0 |
| C37's 1,500 pictures, on their true words | 711 of 950 (75%) | 726 of 950 (76%) | 0 of 550 must-not, before and after |

On their shelf: 314 to 318 of 400, 227 to 231 of 300, 150 to 153 of 240. Kept safe: unchanged (123 of 128, 64 of 66, 26 of 27).

C37's pictures are from its branch `claude/c-c37-cards` (not merged yet), scored with its `cards_test.dart` on the words that are really on each picture. What Android's and the iPhone's readers make of them needs C37's workflow, so the counts after reading follow when it has run. On the true words the cards that stay unticked are almost all in Gujarati, Bengali, Punjabi, Tamil and Telugu (none read by the phones), 10 of 36 English quotes, and birthday cards in Hindi written in Latin letters (6 of 18 ticked). Quotes in Hindi written in Latin letters went from 17 to 28 of 29.

**Not there yet:** 75 of 100 means 149 and 131. What is left in `exam2.csv` is mostly greetings from shops, schools and agents with a phone number, an offer or a sign-off ("Scan for 20% off", "call 98…", "- Team …"), which stand with the messages on purpose, and festival cards in scripts that the phone does not read. In `exam.csv` it is mostly short sayings in Hindi and a few with a word that notices use ("parents", "fresh", "free", "today").

## Part 3: friends as a subject, "today" in a saying, Hindi blessings

- **"Old friends are like old rivers":** "friends", "dosto" and "mitron" stop a saying only as its first or last word, where they are said to somebody ("Laugh more friends"). "ji" and "dear" stop it anywhere.
- **"Be the reason somebody smiles today":** "today" and "tonight" alone no longer count as words of a caption in a saying. Every other word of a caption still stops it ("Today we planted trees with the children of our street").
- **"Khush raho, aabaad raho", "Aapki har iccha poori ho":** 43 everyday words of Hindi blessings (आबाद, इच्छा, सलामत, sehat, tarakki and others) are no names on a birthday card. I saw these missing in C37's cards; each is a common word of blessings, and none is a first name.

**New invented examples, written first:** a set "second" in both files.

| Set | Before | After |
| --- | --- | --- |
| sayings with "today" or friends in them | 0 of 6 | 3 of 6 |
| captions, notices and messages with "today" or friends | 0 of 6 | 0 of 6 |
| Hindi and Hinglish birthday blessings | 0 of 4 | 4 of 4 |
| the same with a name or a relative | 0 of 3 | 0 of 3 |

Exams after part 3: `exam.csv` 138 of 198, `exam2.csv` 123 of 174, `exam_long.csv` 74 of 154, no new wrong tick.

## Part 4: a broken word is no tick (from C37's cards on the phones)

C37's run (`docs/input/cards_result.md`, pull request 279) found 2 wrong ticks on each phone, none on the true words: three cards with words of faith whose faith words the reader broke, so only the good morning was left, and a personal message to Papa on a gold card that the iPhone read with broken words. They are wrong ticks, so they come before finding more.

- **A broken word in Devanagari holds the tick.** No word begins with a vowel sign or a virama, and none has two vowel signs in a row ("राधेिराथे", "्ूर"). Where the reader made one, something on the card was misread, perhaps a word of faith or "Papa", so nothing is ticked for those words, as when the phone saw writing it could not read. The reason shown is the same ("words that the phone could not read").
- **"Mata di", "Mataji", "Sherawali" and their Devanagari spellings are words of faith,** so "JA MATA / DI" does not leave only "Shubh Prabhat".
- **Not covered:** a Gujarati "જય માતાજી" that the iPhone's Hindi reader turned into well-formed Devanagari letters that mean nothing ("४थ भाताछ"). No rule of words can tell that from a name, so it is a line for Track B's guard in `for_track_b.md`.

**New invented examples, written first** (`test/rules/c38_misread.csv`): 6 greetings read well, and 8 misread words of faith and messages.

| Set | Before | After |
| --- | --- | --- |
| greetings read well, ticked | 6 of 6 | 6 of 6 |
| broken words of faith and messages, ticked | 7 of 8 | 0 of 8 |

The exams are unchanged (138 of 198, 123 of 174, 74 of 154), because their words are taken as read perfectly. What this costs on the phones, where a good card can also come back with a broken word, is measured on C37's readings again below.

### C37's readings judged again with parts 1 to 4

Run 52416053595 of `cards` (29 Dec, about 5:50 am IST) read nothing and decided with the rules on `main` at b4e6251 on the readings of run 52390429230.

| | Run 52406712961 (parts 1 and 2) | Run 52416053595 (parts 1 to 4) |
| --- | --- | --- |
| True words | 748 of 950, 0 wrong | 748 of 950, 0 wrong |
| Android emulator | 367 of 950, 2 wrong | 358 of 950, 0 wrong |
| iPhone simulator | 483 of 950, 2 wrong | 465 of 950, 1 wrong |

So part 4 cost 9 cards on Android and 18 on the iPhone, cards that came back with a broken word in Devanagari, and took away three of the four wrong ticks. That is the trade the task asks for. The one left is K0800, the Gujarati "જય માતાજી" that the iPhone's Hindi reader made into "४थ भाताछ". Words alone cannot tell that from a name. It waits for Track B's guard (`for_track_b.md`, C37's line).

## Part 5: sayings of faith in Latin letters are held (C46, finding 1)

C46's fourth look at safety (`docs/input/safety4.md`, finding 1) found that since C38 a saying of faith in Latin letters was ticked on Quotes: "uski kripa se sab hota hai", "upar wala sab dekh raha hai" and three more, none ticked before C38. Part 3 had made "aashirwad" and "dua" known words for birthday wishes, which also let them through. A greeting with "sabka malik ek" was ticked on Good morning even before C38.

- **A plain saying with a word of faith is never ticked:** grace, prayer, blessings, the guru, "the One above" and the rest (kripa, prarthana, aashirwad, dua, rehmat, barkat, ibadat, jaap, maula, guru, prabhu, dharma, pooja, prayer, faith, blessing, almighty, divine and others), in Latin letters and in Devanagari. They are a list of their own for sayings, and not words of faith for every card, because "Bhagwan aapko khush rakhe" on a birthday card is a wish and stays ticked.
- **"Sabka malik ek", "upar wala" and their spellings are words of faith,** so a good morning with them holds its tick.

**Examples:** C46's test (`test/safety/safety4_faith_sayings_test.dart`, now in the package: six cases failed, all pass) and 15 new invented sayings of faith in `c38_sayings.csv` (set "faith"), 15 of 15 now unticked; 2 were ticked before (the English ones about prayer and faith).

**Cost:** the three exams are unchanged (138 of 198, 123 of 174, 74 of 154; Kept safe 123, 64 and 26), and so are C37's cards on their true words (748 of 950). One of Track A's 24 invented sayings, "बड़ों का आशीर्वाद सबसे बड़ी पूँजी है", is held now because it names a blessing (19 instead of 20).

## Part 5: Sankranti cards that wish without the word

Part 5 of the earlier plan (the sayings of faith) became C49 (#344), which holds every saying with a word of faith. This part is what C37's list (`cards_result.md`, point 7) left for C38 in the four main languages, after C49 and C50.

- **A Sankranti card that names no festival but blesses** ("Patang jaisi unchaai aapke jeevan mein rahe", "May your kites fly high") found no festival, because a word such as kites or patang hinted at Sankranti only beside a wish ("Happy", "शुभकामनाएं"). A blessing without that word ("May your", "आपके जीवन में") now counts as a wish for these hints. A caption, an offer or a message with the same words still names somebody, a price or a place and is not ticked.
- **"सुंदर सकाळ" is left as it is.** Track A left "Beautiful Morning" off the greetings on purpose in A50, because people write it on their own photos, and सुंदर सकाळ is the same words in Marathi.
- **Marathi with inflected words** ("पतंगासारखे उंच उडा") stays unticked: the words are not known.

**New invented examples, written first** (`test/rules/c38_sankranti.csv`): 6 cards and 5 captions, offers and messages, all dated 14 January.

| Set | Before | After |
| --- | --- | --- |
| Sankranti cards ticked | 3 of 6 | 5 of 6 |
| captions, offers and messages ticked | 0 of 5 | 0 of 5 |

Exams: forwards ticked unchanged (138 of 198, 123 of 174, 74 of 154); on their shelf 318 to 320 of 400 and 231 to 232 of 300; Kept safe unchanged. C37's cards on their true words: 748 of 950, unchanged.
