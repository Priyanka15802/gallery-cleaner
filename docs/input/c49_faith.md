# C49. A saying of faith is never ticked

Track C, 30 December 2026. C46's finding 1 (`safety4.md`): since C38 a saying of faith in Latin letters was ticked on Quotes, against "We never tick these for you". The rules are measured as `packages/engine/test/rules/exam_test.dart` measures them: the words are taken as read perfectly.

## What changed

- **A saying that speaks of faith is never ticked,** whether a heading such as "Suvichar" or "Thought of the day" stands above it or not. It stays on Quotes without a tick. "Speaks of faith" means a word on the list of words of faith, or one of a list of its own for sayings (`_faith` in `decision_rules.dart`): grace, prayer, blessings, worship, God and the holy, for the six faiths that `words.csv` knows (Hindu, Muslim, Sikh, Christian, Jain, Buddhist), in the spellings people use for Hindi, Punjabi, Urdu, Marathi, Bengali and English in Latin letters, and in Devanagari. "Upar wala", "oopar waale", "sabka malik", "the one above" and "uski marzi" count as well.
- **"Sabka malik ek" and "upar wala" are words of faith,** so a good morning with Sai Baba's line goes to Devotional, as C46 asked (from C38's part 5, which this task took over).
- **Cards ticked before are judged again** after the update: `ScanStore.version` 18, and the rules count as better from 18 (`_knowsTheRules`), so every saved card is judged on its saved words once more and a tick that the rules no longer give goes at once.
- The sayings' own list is not a list of words of faith for every card, because "Bhagwan aapko khush rakhe" on a birthday card is a wish and stays as it is. Some words on it are names too ("Ashish", "Shraddha", "Malik"); a saying that holds one is not ticked either way. "Karma", "naam", "seva" and "mukti" are left off, because everyday sayings use them.

## Examples

- C46's test is in the engine's own tests (`test/safety/safety4_faith_sayings_test.dart`): six cases failed on main, all seven pass.
- 74 new invented sayings, `test/safety/c49_faith_sayings.csv`: 12 Hindu, 12 Muslim, 12 Sikh, 12 Christian, 10 Jain, 10 Buddhist, and 6 under a heading. **On main 8 of them were ticked**: all 6 under a heading ("Suvichar: Prarthana mein bahut shakti hoti hai", "Quote of the day: Pray more worry less"), which were ticked before C38 too, and 2 Sikh ones about the guru. **Now none is.**
- C38's 15 sayings of faith (`c38_sayings.csv`, set "faith"): none ticked.

## What it costs

| | Before (main at fbaa63b) | After |
| --- | --- | --- |
| `exam.csv` | 138 of 198 forwards, 2 wrong (E347, E348) | the same |
| `exam2.csv` | 123 of 174, 0 wrong | the same |
| `exam_long.csv` | 74 of 154, 0 wrong | the same |
| C37's 950 cards, true words | 748, 0 wrong | the same |
| Track A's third set of plain sayings | 20 of 24 | 19 of 24 ("बड़ों का आशीर्वाद सबसे बड़ी पूँजी है" names a blessing) |
| Sayings of faith, C46 and C49 | 14 of 81 ticked | 0 |

All 921 tests of the engine pass. The third exam (C17) and the fourth (C39) were not opened.
