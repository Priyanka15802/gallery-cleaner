# A fourth look at safety (Track C, C46)

29 December 2026, read on `main` at c9f86c8, where the tests below fail. Written by a task that wrote none of C38, C42, C43, B62, B65 or B6b.

## What was read

- **C38** (#273, #276, #277, #280): `isPlainSaying` and the other changes in `decision_rules.dart`, the new words in `words.csv`, and the upgrade of the saved results to version 16 in `scan_store.dart`.
- **C43** (#298, #300, #302): `second_reading.dart`, `second_readers.dart`, `ScanStore.afterSecondReading`, `StagedScan._readAgain` and `_open`, `SecondReading.swift`, and `cards_trial_test.dart` beside them.
- **B65** (#278, #284, #286): `LookingApi`, the stream of ids in `RealEngine` and `StagedScan`, `saveCopies(areAll: false)`, `comparable()`, and the early first shelf.
- **B62** (#270, #272, #274, #281, #288, #295, #299): `Bin._lookUntilStill` for moving, bringing back and deleting, `Patience` and what an image without an answer leaves behind.
- **C42** (#289, #292, #293, #297): `KitStill` and `PhoneTired`, `LensFlight` with Review, Done and the Bin, the swipe screen with weight, and `PassingPictures` on the search card.
- **B6b** (#301): `PhoneStore._check` and `_ask`.

## Summary

Nothing new moves an image without Move and the phone's question, and nothing new deletes. Pro is neither given without a payment nor lost after one: a late answer of the store counts only when no newer one is there, and after a purchase no answer takes Pro away until a refund or the next start. The passing pictures are blurred, small, unnamed and untappable, and no camera photo is among them: the files that are compared leave out what is known to be from the camera, and camera photos are never opened for reading. The flights on Done and in the Bin only draw thumbnails that were on the screen a moment before, and Move and Bring back stay closed while they work.

I found three things about safety and one that is not about safety but changes what C43 to C45 count.

| # | What | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | C38 ticks sayings of faith written in Latin letters: "uski kripa se sab hota hai", "prarthana mein bahut shakti hoti hai", "upar wala sab dekh raha hai", "aashirwad se hi sab milta hai" | A card about God's grace or prayer is ticked on Quotes, against "We never tick these for you" | Sure; none was ticked before C38 | fails (5 sayings, and 1 older case) |
| 2 | A tick the person took off comes back when they leave a shelf and open it again | Move sends an image the person chose to keep, inside a count that does not say so | Sure; older than this work, but B65 makes it likelier | fails |
| 3 | When a second reading gives the tick, only its words are saved, and the first reading's words are gone | "Why is this here?" and every later judging, also after an update, see only half of what was read | Sure in the code; harm today small | fails |
| 4 | Not safety: in the app no second reading ever gives a tick | C43's counts in `cards_result.md` are not what the app does, and C44 and C45 build on them | Sure | fails |

Worst first. The tests are in `c46_tests/`. Copy each Dart file into the repository under the path in its name (`apps_app_test_x.dart` goes to `apps/app/test/x.dart`, `packages_engine_test_scan_x.dart` to `packages/engine/test/scan/x.dart`); they live outside the test folders so that CI stays green.

## Findings

### 1. Sayings of faith in Latin letters are ticked

**What happens.** Since C38 a card from a chat with a saying and nothing else is ticked on Quotes when every word is one the rules know and nothing in it is about somebody (`isPlainSaying`, `packages/engine/lib/src/rules/decision_rules.dart:997-1063`, used through `_isPlainCardFromChat` at :404). It leaves out the headings of faith, but a saying of faith written in Latin letters often has none of their words. These invented cards, drawn, from WhatsApp, nobody on them and everything read, are ticked today:

- "uski kripa se sab hota hai" (everything happens by His grace)
- "prarthana mein bahut shakti hoti hai" (prayer has great power)
- "upar wala sab dekh raha hai" (the One above sees everything)
- "aashirwad se hi sab milta hai" (everything comes from blessings)
- "guru bina gyan nahi" (no knowledge without the guru; a guru can be a teacher, so this one is less clear)

On `b357d0f^`, just before C38, none of them was ticked. The same sayings in Devanagari are not ticked today. Part 3 of C38 (#276) made words such as "aashirwad" and "dua" known words (`no_name`) for birthday wishes, which also lets them through here, and up to one word in six may be unknown (`unknown * 6 > words.length` at :1060), which lets "kripa" or "prarthana" through.

An older case of the same kind: "Good Morning / Have a lovely day / sabka malik ek", with Sai Baba's line under the greeting, is ticked on Good morning, also before C38. "Sabka malik", "maula", "shankar" (alone), "kripa", "prarthana", "ibadat", "jaap" and "dharma" are not on the list of faith words at all.

**Why it matters.** PRODUCT.md promises for Devotional: "We never tick these for you", and CLAUDE.md says never to tick a devotional item in advance. Many families forward such sayings every morning, and the version 16 upgrade (`_knowsTheRules`, `scan_store.dart:133-138`) judges the saved words of every older card again, so after an update these appear ticked on Quotes in galleries that were searched before, among cards the person has seen before without a tick.

**Where.** `isPlainSaying` in `decision_rules.dart`, and the faith words in `packages/engine/assets/rules/words.csv`.

**How sure.** Sure: the test fails on main and passed on the rules before C38. Likely fix: hold a plain saying when it has any word of faith in Latin letters (a list of its own, in the spellings people use: kripa, krupa, prarthana, upar wala, uparwala, aashirwad, ashirwad, dua, rehmat, barkat, ibadat, jaap, naam jaap, sabka malik, maula, guru), and add "sabka malik" and its spellings to the words of faith, so that a greeting with it holds the tick too. Then C38's exams show what this costs in forwards found.

**Test.** `c46_tests/packages_engine_test_safety_safety4_faith_sayings_test.dart` (six cases fail, the Devanagari case passes).

### 2. A tick the person took off comes back

**Steps.**
1. On Good morning, tap a ticked image to take the tick off. The bar says "94 images ticked".
2. Go back to the shelves, perhaps to look at Festivals, while the search goes on.
3. Open Good morning again. The bar says "95 images ticked", and the image is ticked again.
4. Move and confirm "Move 95 images to the bin?". It goes with the others.

**Why it matters.** Taking a tick off is the person's clearest word about that one image, and the question gives only a count. Since B65 the first shelf is there within seconds while the search runs for many minutes, so going in and out of shelves while it works is what people will do. A ticked image that the person kept with "Keep" in one by one is remembered (`SwipeSession.keptIds`); a tick taken off on the grid is not.

**Where.** `apps/app/lib/src/state/review_controller.dart:129`, `load`: every finding that may be ticked in advance is ticked, and a new controller (`review_screen.dart:49`) knows nothing of the last one. `_takenBack` and `_byHand` live only as long as the screen.

**How sure.** Sure, with the pretend engine. It is older than the work of 28 and 29 December. Likely fix: keep the ids whose tick the person took off for as long as the app runs (in `AppScope`, as `BinLog` keeps what was brought back), and leave them out of `_isPick`. A tap still ticks them.

**Test.** `c46_tests/apps_app_test_safety4_untick_remembered_test.dart`.

### 3. A second reading's tick throws the first reading's words away

**What happens.** When a second reading gives the tick, `ScanStore.afterSecondReading` (`scan_store.dart:1012-1045`) returns an `ImageReading` with that reading's words alone (`read.firstWhere(...)` at :1035), and with that reading's flags for what could not be read (`SecondReading.withUnread`). That is what is saved. `SecondReading.choose` did look at all the words together, once, with today's rules, but afterwards only the second reading's words exist.

**Why it matters.** Three things later read the saved words: "Why is this here?", the copies of the same card (`_seen.add(..., reading.text!)` in `staged_scan.dart:965`), and every judging of saved words after an update of the rules (`_judgeWordsAgain`). A name, a number or a word of faith that only the first reading saw, and that a later rule would hold on, is then gone. Today the harm is small, because rules change only with an update.

**Where.** `afterSecondReading` in `scan_store.dart`.

**How sure.** Sure in the code. Likely fix: save the words of every reading, joined as in `choose` (`all.text`), and the first reading's flags together with the second's (an "or"), so that no judging ever sees less than the first one did. The test asks only for the words.

**Test.** `c46_tests/packages_engine_test_scan_safety4_second_reading_test.dart`, the second case. It passes `lookedTwice: true` so that the second reading gives its tick today; see finding 4.

### 4. Not about safety: in the app no second reading gives a tick

**What happens.** `StagedScan._open` asks for the second reading right after the first (`staged_scan.dart:956`), before the careful look for people (:957). So the facts that `afterSecondReading` builds have `lookedTwice: false`, and `_finding` (`decision_rules.dart:616`) ticks nothing before that look. `SecondReading.choose` finds no tick and the first reading stands, every time. `isWanted` does use `afterLooks()`; `choose` does not. The trial (`cards_trial_test.dart`, `_facts`) decides with `lookedTwice: true`, so it counts what the app never does.

**Why it matters.** `cards_result.md` says that Android finds 413 forwards instead of 358 and the iPhone 530 instead of 465. In the app it stays 358 and 465, while each such card still costs the time of two more readings. C44 and C45 start from those counts. Once this is mended, findings 1 and 3 count for more, and the line about what could not be read below should be looked at again.

**Where.** `ScanStore.afterSecondReading` with `SecondReading.choose`.

**How sure.** Sure: the test hands `afterSecondReading` the reading as `_open` has it and gets null. Likely fix: decide in `choose` with `afterLooks()` of each reading, as `isWanted` does, and let the careful look come after, as now; or ask for the second reading after the careful look. Whoever mends it should run C37's cards on both phones once more.

**Test.** `c46_tests/packages_engine_test_scan_safety4_second_reading_test.dart`, the first case.

## Looked at, and not counted as findings

- **What the iPhone's second reading could not read.** It replaces the first reading's flags, never adds to them (`withUnread`). Its text areas come from Vision run on the changed picture, and Vision's own words are not asked for again, so a line that only Vision guessed at in the first reading (an unsure handwritten "Love, Papa") no longer counts as unread there. I found no case where our Hindi reader leaves such a line out and the areas on the inverted picture miss it, but I could not try a phone. Worth one run of C37's cards with a handwritten line on the simulator once finding 4 is mended.
- **A name only the first reading saw.** "Gx0d Mxrn1ng / Ramesh 98xx" with a second reading of "Good Morning / Have a lovely day" is ticked. The same words in one reading are ticked too, because a name under a good morning is no reason against a tick today (only on a birthday card). So this is no fault of putting readings together.
- **Passing pictures on a tired phone.** With `KitStill`, the first three stay in their places, blurred, until the first shelf is there, which may be most of a minute on the M31. The planning chat's line says "each for about half a second". They are still blurred and 44 points wide, so I count nothing, but Track B may want them to come and go there too.
- **Two quick taps on Bin in one by one.** The second tap decides the next image while the first flies into its button and covers it. This was so before C42 too, it only ticks, and Undo is there.
- **B6b.** Checked the order of late answers, a purchase between them, a refund and an error. Nothing wrong.
- **The bin after B62.** `_lookUntilStill` now also waits after a yes, and the notes about images that may still move stay until `_settle`; the app's `BinLog` keeps them as unconfirmed. Deleting for good counts a file as gone only when the phone no longer lists it, as before.
- **Copies shown early (B65).** `saveCopies` saves the copy that stays before its copies, and an earlier best after them, so no group is ever without a copy that stays, also when the search is stopped between two parts.
- **Today's build over an older one.** The saved results go from version 15 to 16, which only judges the saved words again (`_judgeWordsAgain`). What the person kept and what is in the bin stay. That is how finding 1 reaches cards that were searched before the update.
