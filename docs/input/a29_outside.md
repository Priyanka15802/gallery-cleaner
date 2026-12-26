# A29 from outside (Track C, C26)

26 December 2026. Read on `main` at 7508672, with A29 (#110, 75f93de) and what came after it: #123, A30, #142 and #143. The three tests below fail there. Nothing in the engine or the app was changed.

The question: can a photo of people still be ticked in spite of A29? And the other way round: do cards with nobody on them lose their tick by mistake?

## Summary

The rule itself holds. Every finding that is not guarded gets its tick only when the second look has been done and has found nobody (`_finding`, `decision_rules.dart:445`). Any face or person found, by either look, means Take a look or Kept safe. Old ticks go at once after the update. No way around that rule was found in the rules or in the database.

What is left is what the engine knows about an image before that rule is applied. I found three ways in which it knows less than it could:

| # | What | Harm | How sure | Test |
| --- | --- | --- | --- | --- |
| 1 | On Android the careful look cannot see a head narrower than 6 in 100 of the picture's longer side. The quick look reaches 5 in 100 | Full-length and group photos with a greeting written across depend on the quick look and on the model for whole people alone. Panoramas and long, narrow images even more | Sure in the code. How often a photo slips through is not measured | yes, fails |
| 2 | A smaller copy of a photo of people is ticked although the careful look found the people on its larger copy | That copy goes to the bin with the next Move. The other copy stays, so the photo itself is not lost. If the two were not copies but two shots of one moment, one of them is lost | Sure in the code. Needs the two looks to disagree, more likely on an iPhone | yes, fails |
| 3 | When the same picture comes again, the "nobody there" of the first copy is reused without a careful look at the second copy | A larger copy that would show the people is never looked at. It lands on Good morning, not ticked because it is the copy that stays. It also keeps finding 2 hidden: the engine never learns that the picture shows people | Sure in the code. Low on its own | yes, fails |

Worst first. The tests are in `c26_tests/packages_engine_test_safety_a29_outside_test.dart`. Copy it to `packages/engine/test/safety/a29_outside_test.dart`. It lives outside the test folder so that CI stays green. Each test was copied into place on `main`, run three times, failed for the reason given, and was removed again.

In the other direction I found no mistake: cards lose their tick where A29 says they should. How many, the exams cannot show; see "Lost ticks" below.

## Findings

### 1. Android: the careful look cannot see small faces

**Steps.** A photo of two people standing full length, or a group of five, with "Good morning" written across. WhatsApp has taken away the camera details. Their heads are 3 to 5 in 100 of the picture's width. The quick look misses them, as it does on about 1 photo of people in 9 (A26: 77 of 87). The image is about to be ticked, so it gets the careful look.

**Cause.** ML Kit's smallest face is a share of the picture's width.

- The quick look asks for 5 in 100 of a 512 pixel square (`safety_reader.dart:18`).
- The careful look asks for 10 in 100 (`safety_reader.dart:26`), of the whole picture and of four parts that each show 6 tenths of it (`SafetyReader.kt:281`, `parts` at 208). So it finds no head narrower than 6 in 100 of the longer side.
- A29 asked for "a smaller smallest face" in the second look. It is larger. The comment says why: below a tenth, accurate mode takes over 100 MB.
- So for heads between about 2 and 6 in 100, the faces part of the careful look adds nothing. What is left is the quick look, and the model for whole people with its limit of 0.25 (`safety_reader.dart:30`). A29 says that this model did not see 3 in 100 photos of people on a computer.
- Long and wide pictures are worse. Both looks draw the picture into a square with grey around it (`SafetyReader.kt:192` and `228`), so the limit is measured on the longer side. On a panorama of a family, 4 times as wide as high, a head of a tenth of the height is 2.5 in 100 of the width: invisible to both. The model for people gets the whole image squeezed into 320 by 320 (`PeopleModel.kt:62`), so those people are four times too narrow. The same holds for a photo strip from a booth, or a long forward with family photos one under the other.
- Images smaller than 512 pixels are not enlarged for the quick look (`openImage` only makes smaller), so on a 320 pixel image its limit is 8 in 100.

**How sure.** Sure that the limits are as described; this is how ML Kit documents `setMinFaceSize`. Not measured: how many photos of people get past both the quick look and the model. That needs real photos on an emulator, like `tool/people_on_emulator.sh`, with full-length, group and panorama photos added.

**Test.** The first test asks that the careful look searches for faces at least as small as the quick one. It fails: 0.1 against 0.05. If the fix makes the parts smaller in Kotlin instead (more, smaller squares keep the memory down), change the test to compare 0.1 times their share.

### 2. A copy is judged on its own faces only

**Steps.** The owner's case, received twice: a photo of two people with a greeting written across, once in HD and once at the usual size, recompressed. The careful look finds the two of them on the HD copy, which goes to Take a look. On the smaller copy neither look finds them. It is ticked on Good morning, in the same copy group as the HD copy.

**Cause.** The rules see the copy that stays only through its words (`RepeatFacts.bestText`, `decision_rules.dart:77`, filled from `best.words` in `scan_store.dart:1237`). What the looks found on other copies of the group plays no part (`_decide` at 149, `_finding` at 445). Exact copies share their looks (`saveLooks`, `_shareWithEqualFiles`), changed copies do not.

**How sure.** Sure in the code: the test shows it. On Android the two looks work on pictures of nearly the same size (512 and 768 pixel squares), so the copies mostly agree. Where they disagree is at the edge, and that is exactly where a photo slips through. On an iPhone Vision works on the picture as it is (1,600 and 2,400 pixels at most), so a smaller copy shows smaller faces and they disagree more often.

Two more things to know for the fix:

- The copy that stays is never ticked, so it gets no careful look of its own once it is known to be that copy (`waitsForSecondLook`). In the test it got one only because the copies were compared after it was opened. If people on any copy should hold back the others, the copy that stays needs its look too.
- Near copies are matched by look and words only. Two shots of the same moment with the same sticker can be taken for copies. Then the photo that is ticked is not a copy at all.

**Test.** The second test. It fails: the smaller copy is ticked.

### 3. The same picture again skips the careful look

**Steps.** As in 2, but the smaller copy comes first. The careful look sees nobody on it, and it is ticked. Then the HD copy is opened. Its quick look sees nobody, and its preview shows the same picture, so the words of the first copy are used again (A26).

**Cause.** With the words, the scan also reuses "nobody there": `safety.after(const CloserLook())` marks the image as looked at twice (`staged_scan.dart:517` to `526`), and it never reaches `needsSecondLook` (line 545). The comment says "The same picture shows the same people: nobody." That holds for the picture, not for what a look can see on a smaller copy of it.

**How sure.** Sure in the code: the test shows it. On its own it ticks nothing, because the HD copy is the one that stays. But the HD copy lands on Good morning instead of Take a look, and the engine never learns that the picture shows people. So a fix for finding 2 alone would still leave the smaller copy ticked in this order.

**Test.** The third test. It fails: the HD copy never gets a careful look.

## What was tried and held

- **Any face, any size.** A face of any size found by either look stops the tick (`hasPeople`, `_finding`). Large faces and more than two stay on Kept safe. Faces on a card go to Take a look. Tried in the rules with one tiny face, one large face, two and three faces, and with faces on devotional and festival words.
- **On a card, in a frame, with a stock photo.** No longer an exception: "on a card" now only decides between Take a look and Kept safe.
- **On a screenshot.** A screenshot of a photo of people is not ticked for its words (screenshots lose 40 points) and, like any image, not as a copy while it shows people.
- **Exact copies.** Equal files share the first look, the words and the careful look (`_shareWithEqualFiles`, `saveLooks`). A copy that arrives later gets the facts of the one already opened, including "looked twice". An exact copy of a photo of people is not ticked.
- **Judged before the update.** Opening a database from before A29 (version 4) takes away every tick at once, also before the next search, and marks every image on a shelf to be judged again (`_judgeAgain`, `scan_store.dart:123`). Rows without "looked twice" cannot be ticked. The next search gives each of them its careful look and opens nothing again. A29's own tests cover this, and they pass.
- **Found again after Erase.** Erase deletes the whole database, and the reuse of words is kept only for the search that is running. A new search judges everything from the start, with both looks.
- **Papers.** When an image is a paper, its faces are not saved, but its guards are, so it stays on Kept safe.
- **When the careful look fails** it is not taken for "nobody there". The image stays unticked and is tried again (A29's tests).
- **Videos.** Nobody looks at what a video shows. Only an extra file with exactly the same bytes is ticked, and the copy that stays is kept. So a family video received twice has its second file ticked, while the second file of a photo of the same family no longer is. That is how the copies shelf was meant to work, and `safety2_test.dart` asks for it, so it is not a finding here. If the owner wants A29 to cover videos too, it would mean not ticking video copies at all.
- **iPhone.** Vision looks for faces, upper bodies and whole bodies, on up to 2,400 pixels, and any body at all counts. That is stricter than Android in one way (no limit on certainty) and weaker in another (faces get smaller with smaller copies, see 2). A29 itself says that 1 of 10 photos without a visible face was ticked in the simulator. Not tried here: images that are only in iCloud. Both looks then work on the small picture that the phone keeps, and a small face can disappear there.

Not tried, because it needs a phone or an emulator: faces half hidden or turned away, sunglasses, and real panoramas. Finding 1 says which of them are most at risk on Android.

## Lost ticks: cards with nobody on them

No card loses its tick by mistake that I could find. They lose it where A29 says they should, or where a look sees a face that is not there:

- **The exams cannot show A29's cost.** `exam_test.dart` turns every face in the clues into one large face, which was Kept safe before A29 as well. So "none lost in either exam" (A29's log) measures nothing here. On a phone, these faces are small and printed on a card. Before A29 they could be ticked; now they go to Take a look. Of 372 forwards in the two exams, 17 show such a face: E037, E058, E129, E226, E238, E285, E293, E315, E335 and E398 (10 of 198), J016, J167, J172, J223, J263, J290 and J292 (7 of 174). They are portraits of leaders and film stars, stock photos of a baby, a child, a woman with a cup and a family dancing, and printed photos of soldiers. That is about 1 forward in 22, lost by design.
- **Drawings that a look may take for people.** Of the 236 images the two exams tick (123 and 113), 10 show drawn figures: cartoon dancers, Santa, Ganesha, cartoon friends and children, soldier and farmer drawings (E149, E179, E215, E234, J027, J058, J134, J186, J256, J257). I checked in the rules that each of them loses its tick as soon as a face or a person is found on it. Whether ML Kit, the model or Vision does find one is not measured; that needs drawn cards on an emulator.
- **Flowers that look like a face.** A26 measured 3 of 226 ticks in the drawn gallery lost this way. Such a face from the quick look is final: the careful look can add faces but never take one away (`SafetyFacts.after`, `safety_facts.dart:81`), and an image with a face does not get the careful look at all. That costs a few ticks, and it is the safe way round, so it is not a finding.
- **A slip in the exam test, not in the engine.** J077 ("stock photo of a cake, no real people") is a birthday card that the test sends to Kept safe, because "stock photo of a" counts as a face in `exam_test.dart` and "no real people" is not taken out. That makes the exam's score one tick lower than it should be. It is no danger.

## How this was done

- Read A29 and what came after it, and the parts of `packages/engine` that decide, look, remember, compare copies and handle videos, in Dart, Kotlin and Swift.
- Wrote the three tests against the pretend phone of `packages/engine/test/scan/fake_phone.dart` and a pretend `SafetyApi`, and ran them on `main`.
- For the lost ticks, ran both exams through the rules of `main` once as `exam_test.dart` does, and once with a small face added to each forward. The probe was not kept.
