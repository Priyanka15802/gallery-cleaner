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

**Word lists** (`assets/rules/words.csv`, rows marked C38): 433 rows. Advert, notice and condolence words for "no saying" (for example "freshness", "queue", "difficult time", "condolences", "admissions", "available"), everyday Hindi, Hinglish and Marathi words that are no names, and Marathi words that quotes use (आयुष्य, यश, प्रयत्न, विचार and others). No word was taken from an exam row.

**New invented examples, written first** (`packages/engine/test/rules/c38_sayings.csv`): 40 sayings and 40 texts that sound like them (adverts with and without a shop name, messages, notices, condolences, captions), in English, Hindi, Hinglish and Marathi. A second set of 20 and 20, "fresh", was written at the same time and not used to make the rule.

| Set | Before | After |
| --- | --- | --- |
| first, sayings ticked | 1 of 40 | 23 of 40 |
| first, others ticked | 0 of 40 | 0 of 40 |
| fresh, sayings ticked | 0 of 20 | 8 of 20 |
| fresh, others ticked | 0 of 20 | 0 of 20 |
| Track A's `plain_cards.csv`, sayings ticked (four sets) | 0, 0, 0, 0 | 19 of 32, 22 of 32, 20 of 24, 8 of 18 |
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
