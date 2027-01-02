# The launch, counted from the day Google says yes (Track C, tasks C20 and C32)

First written on 25 December 2026 (C20) for fixed days from 5 January. Rewritten on 27 December 2026 (C32), because the owner decided on 26 December to start Google's 14-day test as soon as his Google account is approved, and nobody knows that day yet. Destination in the repository: `docs/input/launch/calendar.md`.

One small step a day for one person, the owner. Each step takes about 20 minutes or less; day A is the one longer day, and says so. **The owner sends, posts, uploads and replies. Claude sends nothing, posts nothing and replies to no one, in this plan or anywhere else.** Every text below is a draft for the owner to copy.

This repository is public. Testers appear here only as roles ("Android testers 1–18", "iPhone testers 1–5", "family group"). Keep names, numbers and Gmail addresses in Play Console, TestFlight or a private sheet, and only counts in `docs/input/`.

Placeholders, as in the other launch files: `[opt-in link]`, `[Play link]`, `[App Store link]`, `[TestFlight link]`, `[date]` / `[तारीख़]`, `[your name]` / `[आपका नाम]`. **₹199** is the launch price in `brand/brand.json`. The owner confirmed it on 26 December.

Hindi follows the word list in `docs/input/hindi.md` ("Use these the same way everywhere"): आप, "बिन में डालना", "चुनाव हटाना", "छूना / दबाना" instead of "टैप", "प्रो", "खाता". It avoids first-person verbs that show gender, so it works as written whoever sends it. Where a text is taken from `docs/input/launch/`, the entry says which, and says what was changed.

---

> **Added on 27 December (Track B, B52): an internal test for yourself comes first.** As soon as the app exists in Play Console (step 36), upload the bundle there: part 6b of [`stores_step_by_step.md`](stores_step_by_step.md). It needs no store page, no forms and no days of its own in the tables. On **U** you then do not upload the file again: click **Add from library** in the closed test and choose the same version. The internal test does not count towards the 14 days.

## How to read this calendar

Every step is counted from one of these days. You only ever look up a date in a table; you never have to add days yourself.

| Day | What it is | How you know it has come |
| --- | --- | --- |
| **A** | Google approves your developer account. | Google's email, and Play Console lets you publish. |
| **U** | Upload day: the signed bundle goes to the closed test and is sent to Google. Planned for A + 1. | You clicked "Send changes for review". |
| **P** | The closed test is **Published**, so the opt-in link exists. Planned for U + 2. | Play Console shows the track as Published. |
| **D** | The **12th Android tester has opted in**. Planned for P + 1. | Your private tally reaches 12 "done". |
| **D + 14** | The first day you may apply for production. | Table B. |
| **X** | Google gives production access. Planned for D + 21. | Google's email, and Production opens in Play Console. |
| **L** | The app is live on Google Play. Planned for X + 2. | The Play link opens for anyone. |
| **I** | Apple approves your membership. | Apple's confirmation email. |
| **T**, **S**, **R** | TestFlight review passed, iPhone version sent to App Review, iPhone version released. | Table C. |

**When a day comes later than planned, move only the steps counted from that day.** Example: if the track shows Published two days late, P and everything after it (D, D + 14, X, L) move two days; A and U stay. Then use table B, which starts from the real D.

**One step a day.** On a day with no step of its own, do the next open step of "Before A", or reply to reviews and feedback (the words are in the steps below). On a fixed day (the festivals, 3 and 4 January) do the fixed day's step first; if a counted step falls on it too, do both, they are short.

---

## Table A: every date, for an approval on each day from 29 December to 8 January

Planned with: you upload the day after A; Google's review of the closed test takes two days; the 12th tester opts in the day after the link; Google answers the application in seven days, the upper end of its "usually seven days or less"; the production release takes two days. The last column is the same plan if each of Google's three reviews takes seven days, which Google's pages allow for new accounts ("up to seven days or longer in exceptional cases").

| A (approval) | U (upload) | P (link) | D (12th tester) | D + 3 (questions) | D + 7 (reminder) | D + 14 (apply) | D + 15 (thank-you) | X (access) | L (live, planned) | L if Google takes 7 days each time |
|---|---|---|---|---|---|---|---|---|---|---|
| Tue 29 Dec | Wed 30 Dec | Fri 1 Jan | Sat 2 Jan | Tue 5 Jan | Sat 9 Jan | Sat 16 Jan | Sun 17 Jan | Sat 23 Jan | **Mon 25 Jan** | Thu 4 Feb |
| Wed 30 Dec | Thu 31 Dec | Sat 2 Jan | Sun 3 Jan | Wed 6 Jan | Sun 10 Jan | Sun 17 Jan | Mon 18 Jan | Sun 24 Jan | **Tue 26 Jan** | Fri 5 Feb |
| Thu 31 Dec | Fri 1 Jan | Sun 3 Jan | Mon 4 Jan | Thu 7 Jan | Mon 11 Jan | Mon 18 Jan | Tue 19 Jan | Mon 25 Jan | **Wed 27 Jan** | Sat 6 Feb |
| Fri 1 Jan | Sat 2 Jan | Mon 4 Jan | Tue 5 Jan | Fri 8 Jan | Tue 12 Jan | Tue 19 Jan | Wed 20 Jan | Tue 26 Jan | **Thu 28 Jan** | Sun 7 Feb |
| Sat 2 Jan | Sun 3 Jan | Tue 5 Jan | Wed 6 Jan | Sat 9 Jan | Wed 13 Jan | Wed 20 Jan | Thu 21 Jan | Wed 27 Jan | **Fri 29 Jan** | Mon 8 Feb |
| Sun 3 Jan | Mon 4 Jan | Wed 6 Jan | Thu 7 Jan | Sun 10 Jan | Thu 14 Jan | Thu 21 Jan | Fri 22 Jan | Thu 28 Jan | **Sat 30 Jan** | Tue 9 Feb |
| Mon 4 Jan | Tue 5 Jan | Thu 7 Jan | Fri 8 Jan | Mon 11 Jan | Fri 15 Jan | Fri 22 Jan | Sat 23 Jan | Fri 29 Jan | **Sun 31 Jan** | Wed 10 Feb |
| Tue 5 Jan | Wed 6 Jan | Fri 8 Jan | Sat 9 Jan | Tue 12 Jan | Sat 16 Jan | Sat 23 Jan | Sun 24 Jan | Sat 30 Jan | **Mon 1 Feb** | Thu 11 Feb |
| Wed 6 Jan | Thu 7 Jan | Sat 9 Jan | Sun 10 Jan | Wed 13 Jan | Sun 17 Jan | Sun 24 Jan | Mon 25 Jan | Sun 31 Jan | **Tue 2 Feb** | Fri 12 Feb |
| Thu 7 Jan | Fri 8 Jan | Sun 10 Jan | Mon 11 Jan | Thu 14 Jan | Mon 18 Jan | Mon 25 Jan | Tue 26 Jan | Mon 1 Feb | **Wed 3 Feb** | Sat 13 Feb |
| Fri 8 Jan | Sat 9 Jan | Mon 11 Jan | Tue 12 Jan | Fri 15 Jan | Tue 19 Jan | Tue 26 Jan | Wed 27 Jan | Tue 2 Feb | **Thu 4 Feb** | Sun 14 Feb |

**Approval later than 8 January:** every column moves by one day for each day later. An approval on Thu 14 Jan or later puts the application in February (D + 14 after 31 January).

**Three things this table assumes, each a choice of yours:**

1. **The key is made on upload day, not on 4 January.** `first_upload.md` makes the release key the first time you sign, and the same key must sign every later bundle. If U falls before 4 January, that is when the key is made. If you would rather keep the key for 4 January, then for an approval from 29 December to 2 January use the row of **A = Sun 3 Jan** (upload on Mon 4 Jan).
2. **A bundle from before the freeze may start the test.** If U is before Sun 3 Jan, 9 pm, the testers start on the build of that day, and the frozen build follows on Tue 5 Jan (fixed days, below). Google counts testers, not builds: the 14 days do not start again with a new build of the same app.
3. **The name is final.** The app id `app.tidymento.gallery` can never change after the first upload (`first_upload.md`, "Before you start"; `store/README.md`, "Check first").

---

## Table B: once you know D

Look up the day your 12th tester opted in. This table is right whatever happened before D.

| D (12th tester) | D + 3 (questions) | D + 7 (reminder) | On Thu 14 Jan, days done | D + 13 (last check) | D + 14 (apply) | D + 15 (thank-you) | X (access, planned) | L (live, planned) |
|---|---|---|---|---|---|---|---|---|
| Sat 2 Jan | Tue 5 Jan | Sat 9 Jan | 12 | Fri 15 Jan | Sat 16 Jan | Sun 17 Jan | Sat 23 Jan | Mon 25 Jan |
| Sun 3 Jan | Wed 6 Jan | Sun 10 Jan | 11 | Sat 16 Jan | Sun 17 Jan | Mon 18 Jan | Sun 24 Jan | Tue 26 Jan |
| Mon 4 Jan | Thu 7 Jan | Mon 11 Jan | 10 | Sun 17 Jan | Mon 18 Jan | Tue 19 Jan | Mon 25 Jan | Wed 27 Jan |
| Tue 5 Jan | Fri 8 Jan | Tue 12 Jan | 9 | Mon 18 Jan | Tue 19 Jan | Wed 20 Jan | Tue 26 Jan | Thu 28 Jan |
| Wed 6 Jan | Sat 9 Jan | Wed 13 Jan | 8 | Tue 19 Jan | Wed 20 Jan | Thu 21 Jan | Wed 27 Jan | Fri 29 Jan |
| Thu 7 Jan | Sun 10 Jan | Thu 14 Jan | 7 | Wed 20 Jan | Thu 21 Jan | Fri 22 Jan | Thu 28 Jan | Sat 30 Jan |
| Fri 8 Jan | Mon 11 Jan | Fri 15 Jan | 6 | Thu 21 Jan | Fri 22 Jan | Sat 23 Jan | Fri 29 Jan | Sun 31 Jan |
| Sat 9 Jan | Tue 12 Jan | Sat 16 Jan | 5 | Fri 22 Jan | Sat 23 Jan | Sun 24 Jan | Sat 30 Jan | Mon 1 Feb |
| Sun 10 Jan | Wed 13 Jan | Sun 17 Jan | 4 | Sat 23 Jan | Sun 24 Jan | Mon 25 Jan | Sun 31 Jan | Tue 2 Feb |
| Mon 11 Jan | Thu 14 Jan | Mon 18 Jan | 3 | Sun 24 Jan | Mon 25 Jan | Tue 26 Jan | Mon 1 Feb | Wed 3 Feb |
| Tue 12 Jan | Fri 15 Jan | Tue 19 Jan | 2 | Mon 25 Jan | Tue 26 Jan | Wed 27 Jan | Tue 2 Feb | Thu 4 Feb |
| Wed 13 Jan | Sat 16 Jan | Wed 20 Jan | 1 | Tue 26 Jan | Wed 27 Jan | Thu 28 Jan | Wed 3 Feb | Fri 5 Feb |
| Thu 14 Jan | Sun 17 Jan | Thu 21 Jan | – | Wed 27 Jan | Thu 28 Jan | Fri 29 Jan | Thu 4 Feb | Sat 6 Feb |
| Fri 15 Jan | Mon 18 Jan | Fri 22 Jan | – | Thu 28 Jan | Fri 29 Jan | Sat 30 Jan | Fri 5 Feb | Sun 7 Feb |
| Sat 16 Jan | Tue 19 Jan | Sat 23 Jan | – | Fri 29 Jan | Sat 30 Jan | Sun 31 Jan | Sat 6 Feb | Mon 8 Feb |
| Sun 17 Jan | Wed 20 Jan | Sun 24 Jan | – | Sat 30 Jan | Sun 31 Jan | Mon 1 Feb | Sun 7 Feb | Tue 9 Feb |

If D falls after Sun 17 Jan, the application falls in February. Once X is known, L is planned two days later; once L is known, the last three Android steps follow on L, L + 1 and L + 2.

Each tester has their own 14 days. If one of the first 12 leaves on day 10, the clock does not start again for everyone: the 13th tester takes their place, and the day to apply is the day that the 13th tester has 14 days. That is why the plan invites 18, not 12.

---

## Table C: the iPhone, counted from the day Apple approves (I)

Apple's pages give no processing time for an individual's membership; they say only to contact Apple if the confirmation has not come within 24 hours of the purchase. Planned with: TestFlight's first review takes two days (Apple gives no figure; "The first build you submit requires a full review"); App Review takes two days (Apple's newest figure is "90% of submissions are reviewed in less than 24 hours"); you release three days after sending.

| I (Apple approves) | I + 3 (build uploaded) | I + 4 (TestFlight review) | T = I + 6 (invite testers) | T + 2 (questions) | S = I + 10 (App Review) | R = I + 13 (release, planned) | R + 1 (first posts) |
|---|---|---|---|---|---|---|---|
| Tue 29 Dec | Fri 1 Jan | Sat 2 Jan | Mon 4 Jan | Wed 6 Jan | Fri 8 Jan | Mon 11 Jan | Tue 12 Jan |
| Wed 30 Dec | Sat 2 Jan | Sun 3 Jan | Tue 5 Jan | Thu 7 Jan | Sat 9 Jan | Tue 12 Jan | Wed 13 Jan |
| Thu 31 Dec | Sun 3 Jan | Mon 4 Jan | Wed 6 Jan | Fri 8 Jan | Sun 10 Jan | Wed 13 Jan | Thu 14 Jan |
| Fri 1 Jan | Mon 4 Jan | Tue 5 Jan | Thu 7 Jan | Sat 9 Jan | Mon 11 Jan | Thu 14 Jan | Fri 15 Jan |
| Sat 2 Jan | Tue 5 Jan | Wed 6 Jan | Fri 8 Jan | Sun 10 Jan | Tue 12 Jan | Fri 15 Jan | Sat 16 Jan |
| Sun 3 Jan | Wed 6 Jan | Thu 7 Jan | Sat 9 Jan | Mon 11 Jan | Wed 13 Jan | Sat 16 Jan | Sun 17 Jan |
| Mon 4 Jan | Thu 7 Jan | Fri 8 Jan | Sun 10 Jan | Tue 12 Jan | Thu 14 Jan | Sun 17 Jan | Mon 18 Jan |
| Tue 5 Jan | Fri 8 Jan | Sat 9 Jan | Mon 11 Jan | Wed 13 Jan | Fri 15 Jan | Mon 18 Jan | Tue 19 Jan |
| Wed 6 Jan | Sat 9 Jan | Sun 10 Jan | Tue 12 Jan | Thu 14 Jan | Sat 16 Jan | Tue 19 Jan | Wed 20 Jan |
| Thu 7 Jan | Sun 10 Jan | Mon 11 Jan | Wed 13 Jan | Fri 15 Jan | Sun 17 Jan | Wed 20 Jan | Thu 21 Jan |
| Fri 8 Jan | Mon 11 Jan | Tue 12 Jan | Thu 14 Jan | Sat 16 Jan | Mon 18 Jan | Thu 21 Jan | Fri 22 Jan |

When TestFlight's review takes longer, T and everything after it move; when App Review takes longer, R moves. **The iPhone file for the App Store (step I + 3) is made on GitHub's Mac** and waits on [its page](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/app-store). You sign it with Xcode alone ([`iphone_upload.md`](iphone_upload.md)), on any later day. See "What changes on 4 January".

**Release the iPhone first, or wait?** Play cannot come before late January, and Sankranti and Republic Day forwards fall in between, so this plan releases the iPhone version on R. If you would rather launch both together, leave the approved iPhone version waiting ("Pending Developer Release"; Apple emails a reminder after 30 days) and move the posts of R + 1 and of 27 January to L + 1.

---

## The fixed days, whatever happens

| Day | What it is | Your step |
| --- | --- | --- |
| **Sun 3 Jan, 9 pm** | The code is frozen. | The owner's name is in since 29 December (step B4). After 9 pm: start the last free test build by hand (see 4 January). |
| **Mon 4 Jan** | The code becomes private. GitHub's free test builds end. | The four steps under "What changes on 4 January", before you switch. |
| **Tue 5 Jan** | Only if U was before the freeze. | Send the frozen bundle to the same closed test (step "Tue 5 Jan" below). |
| **Wed 13 or Thu 14 Jan** | **Lohri.** The sources split: astrosage and our festival file say Thu 14 Jan; officeholidays (Chandigarh) says Wed 13 Jan. | Thu 14 Jan step. |
| **Thu 14 or Fri 15 Jan** | **Makar Sankranti.** The central government's 2027 list and timeanddate say 14 Jan; our festival file, Drik Panchang and astrosage (New Delhi) say 15 Jan. | Thu 14 Jan step. |
| **Fri 15 to Sun 17 Jan** | **Pongal** (all sources: Thai Pongal on 15 Jan). | Nothing to send on the festival itself. |
| **Sat 16 Jan** | After the festivals. | Ask how the festival forwards looked. |
| **Mon 25 Jan** | The day before Republic Day. | Draft the post for 27 January. |
| **Tue 26 Jan** | **Republic Day.** | No post about the app. |
| **Wed 27 Jan** | After Republic Day. | One post, if the app is out on at least one phone. |

The fixed-day steps go to testers only once they have the app. In every row of table A, P is on or before Mon 11 Jan, so testers have it before Lohri.

---

## What changes on 4 January, and what to do before

On 4 January the code becomes private. Four things change.

1. **GitHub's test builds stop being free.** "GitHub Actions usage is free for standard GitHub-hosted runners in public repositories." For a private repository, a free personal account gets **$12 of compute a month** and 500 MB of storage. At GitHub's prices, $0.006 a minute on Linux and **$0.062 a minute on a Mac**, that is about 2,000 Linux minutes or about 190 Mac minutes a month (our arithmetic), and "GitHub rounds the minutes and partial minutes each job uses up to the nearest whole minute". **Without a payment method, "usage is blocked once you consume the included compute usage"**, until the next billing cycle.
2. **Our own workflows would use the month up within days.** `pulse` starts four times an hour and after every `ci` run: about 96 jobs a day, at least a minute each, so by itself about 2,900 Linux minutes a month. `nightly` is started by `pulse` whenever the app has changed and the last build is two hours old, and it runs several Mac jobs, each with a limit of 30 to 130 minutes, so one run can cost more than the month's $12. The bundle for Google Play (`first-upload`) and the iPhone trial (`iphone-trial.zip`) come only from these runs.
3. **Downloads need you signed in.** The links in `first_upload.md` and `iphone_trial.md` point at this repository's Releases, which only you can open once it is private.
4. **The signing script asks for a token.** Before it signs, `first_upload.md` asks GitHub which run built the bundle. Once the code is private, GitHub answers only you, so the script shows a link and three steps for a token that can only look and ends after a day. You paste it into the Terminal window, and it is saved nowhere. **A bundle that you sign before you switch needs none**, and GitHub knows a bundle for 90 days only.

The website lives in its own repository. Keep that one public: GitHub Pages is "available in public repositories with GitHub Free", and both stores need its privacy page.

**Before you switch (Mon 4 Jan, about 20 minutes):**

1. **The last free builds come from the frozen code.** After 9 pm on 3 January, open **Actions > nightly > Run workflow** on `main`. If a build is still running, yours waits until that one has ended. Its page should name the last commit before the freeze. Then the same with **Actions > app-store > Run workflow**: the iPhone file for the App Store. Nothing else makes that one.
2. **Download, sign and keep:** download `first-upload.zip` (Releases, "For Google Play"), `iphone-trial.zip` (Releases, `nightly`) and `app-store.zip` (Releases, "For the App Store", to be signed once Apple has approved you). **Sign the frozen bundle now** with `first_upload.md` Parts 2 to 4, whether U has come or not; the key is made then if it does not exist yet. Keep the signed `.aab`, the `finished` folder and `iphone-trial.zip` on the Mac, and a second copy on a drive.
3. **Stop the timer:** **Actions**, click `pulse` in the left list, click the three-dot button "Show workflow options", **Disable workflow**. `nightly` has no timer of its own any more: only `pulse` and you start it. You can switch `pulse` on again in the same place.
4. **Then make the code private.** Do not touch the website's repository.

After 4 January, a new bundle or a new iPhone build needs either a Mac with Flutter (`tool/RELEASE.md`) or a paid GitHub month, and signing a bundle from GitHub with `first_upload.md` needs a token (point 4 above). Plan so that the frozen files are the ones you upload. The iPhone file for the App Store (table C, I + 3) is one of them: signing it later costs no GitHub minutes.

---

## Before A: one step a day, in this order

Start today, 27 December. None of these needs Google's approval. Stop when A comes; the rest fit on days without a step.

### B1 — Ask 18 people for their Gmail

**Step (20 min):** Send the message below to 18 people with Android phones, one at a time, not in a group, so nobody sees anyone else's address. Skip anyone who already sent theirs in December.
**To:** Android testers 1–18 (family and friends, separately).
**Words** (a shorter version of the invitation in `invite_whatsapp.md` §1; the full one works too, but its Hindi uses "टैप"). **Changed on 27 December:** the last sentence said "The link comes in a day or two." That date is wrong now that you ask before Google's approval.
- EN:
  > Hi! 🙏 I have made an app called Tidymento. It finds good morning, festival and quote forwards in your gallery, and moves them to the bin only when you tap. Nothing leaves your phone.
  > Google needs 12 people to try it for 14 days before it can go on the Play Store. Could you be one? You need an Android phone with Android 11 or later, and you don't have to buy anything.
  > If yes, please send me the Gmail address you use in Play Store on your phone. The link comes as soon as Google has checked the app.
- HI:
  > नमस्ते! 🙏 मैंने टाइडीमेंटो नाम का एक ऐप बनाया है। यह आपकी गैलरी में सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड ढूँढता है, और आपके कहने पर ही उन्हें बिन में डालता है। कुछ भी फ़ोन से बाहर नहीं जाता।
  > Play Store पर आने से पहले Google चाहता है कि 12 लोग इसे 14 दिन तक चलाकर देखें। क्या आप उनमें से एक बनेंगे? इसके लिए Android 11 या उसके बाद वाला फ़ोन चाहिए, और कुछ भी ख़रीदना नहीं है।
  > अगर हाँ, तो आपके फ़ोन के Play Store में जो Gmail चलता है, वह मुझे भेज दीजिए। Google की जाँच पूरी होते ही लिंक आ जाएगा।

**Check today:** Note privately who answered. Their addresses stay out of this repository.

### B2 — Thank those who answered; start the private tally

**Step (10 min):** Reply to each person who sent a Gmail address. Make a private sheet with three columns: address sent, "done" with its date, left. Ask more people with the B1 message until 18 have answered.
**To:** each person who sent a Gmail address.
**Words** (from the old 7 January step; **changed on 27 December** for the same reason as B1, it said "The link comes in a day or two."):
- EN: Got it, thank you! 🙏 The link comes as soon as Google has checked the app.
- HI: मिल गया, धन्यवाद! 🙏 Google की जाँच पूरी होते ही लिंक आ जाएगा।

### B3 — The Play Console app on your Android phone

**Step (10 min):** Install Google's Play Console app on an Android phone with Android 10 or later and sign in with the developer account. A new personal account must "verify that they have access to a real Android mobile device" with it before the app can be published; Google says the check "should take less than a minute". Do the check as soon as Play Console offers it.
**To:** nobody.

### B4 — The name on the privacy page (before 3 January, 9 pm)

**Done on 29 December:** the app and the website name Nitin Vijay Pandit as the maker. Nothing to do.

### B5 — Java on the Mac

**Step (10 min):** `first_upload.md` Part 1, "Install Java (once)". Nothing else today.
**To:** nobody.

### B6 — Xcode on the Mac (start in the evening)

**Step (10 min, then waiting):** `iphone_trial.md` Part 1. It is large and can take an hour or more.
**To:** nobody.

### B7 — The app on your own iPhone (before 4 January)

**Step (20 min):** `iphone_trial.md` from Part 2. Its file comes from GitHub's Mac, which stops being free on 4 January. On your own iPhone, take the picture of the Pro page that the App Store's Pro product needs (`stores_step_by_step.md`, Part 2).
**To:** nobody.

### B8 — Apple, if not started

**Step (20 min):** `stores_step_by_step.md`, Part 2, steps 1–15, in the Apple Developer app on your iPhone. The day Apple confirms is **I** (table C).
**To:** Apple.

### B9 — iPhone testers in mind

**Step (5 min):** Write down privately 3–5 people with iPhones who already know you. Ask them only on day T.

### B10 — Read what you will paste on day A

**Step (15 min):** Read the Play listing texts in `store/ready` once, and `stores_step_by_step.md`, Part 1, steps 27–62, so that day A goes quickly. Check that the price, ₹199, is the one you will set.

### Before A, from `stores_step_by_step.md` (not daily steps)

- Play: account sent and verified (Part 1, steps 1–17) and payments profile (18–26). Identity checks give no time limit and can take days; A is the day they end.
- The boxes under "Check first" in `store/README.md`: the first one (the name) must be ticked before U.
- 15–20 Android testers and 3–5 iPhone testers in mind, all people who already know you. For Android, nobody whose Play Store is set to the United Kingdom or the European Economic Area: the account is "Non-trader" (`stores_step_by_step.md`, step 75).

---

## The Android steps, counted from A

### Day A — Create the app in Play Console (the one long day, about 1½ hours)

**Step:** Do the device check from B3 if Play Console asks for it. Then `stores_step_by_step.md`, Part 1: create the app (steps 27–36). Then the internal test for yourself, in the order of [`yes_day.md`](yes_day.md), about an hour with creating the app. After that, today or tomorrow: store settings and listing (37–51), App content (52–62). Every text comes from `store/ready`. If you have only 20 minutes today, do steps 27–36 and the rest tomorrow; then U and every later date move one day (the next row of table A).
**To:** Google (Play Console). No message to people today.
**Check today:** Look up your row in table A and write its dates in your phone's calendar.

### Day U (A + 1) — Send the Android test to Google

**Step (20–30 min):** The file is in Play Console already, from the internal test. Only if you skipped that, sign it now with `first_upload.md` (Part 2 and 3). In Play Console, open the closed test, add the Gmail addresses you received to the email list (Part 1, steps 68–74), click **Add from library** and choose the version from the internal test, paste the release notes, check that there are no errors, and send the changes for review (steps 75–86).
**To:** Google (Play Console).
**Words (release notes):** the text in `store/ready/google_play/english/release_notes.txt` and `hindi/release_notes.txt` (step 80 of the guide).

**Check today:** "Publishing overview" shows the changes as sent. Open https://tidymento.app/privacy.html and https://tidymento.app/hi/privacy.html on a phone. Also check https://tidymento.app/samples.html, which the notes for Apple's reviewers use.

### Days between U and P — Wait for Google

**Step (5 min):** Look once a day whether the closed test has become "Published". The opt-in link appears only then. Use the rest of the day for an open step of "Before A", or for the iPhone steps.

### Day P — Send the testers the link (target: D the next day)

**Step (20 min):** The track shows **Published**. Check that every Gmail address received since U is in the email list (Part 1, steps 68–74), copy the opt-in link (step 95), and send the message below to each tester, one at a time.
**To:** Android testers who sent a Gmail address.
**Words (step 2–4 of `invite_whatsapp.md` §1, shortened):**
- EN:
  > You're added! 🙏 Please open this link on your phone, with the same Gmail, and press the button to become a tester: [opt-in link]
  > Then install Tidymento from here: [Play link]
  > Please keep it for 14 days and don't leave the test. Reply "done" once it's installed.
- HI:
  > आप जुड़ गए हैं! 🙏 यह लिंक अपने फ़ोन पर उसी Gmail से खोलिए और टेस्टर बनने वाला बटन दबाइए: [opt-in link]
  > फिर यहाँ से टाइडीमेंटो इंस्टॉल कीजिए: [Play link]
  > कृपया 14 दिन तक ऐप फ़ोन में रहने दीजिए और टेस्ट न छोड़िए। इंस्टॉल हो जाए तो "हो गया" लिख भेजिए।

**Check today:** Keep a private tally of each "done" with its date. Google's help pages do not say whether Play Console shows how many testers have opted in, so the tally is yours. When the 12th "done" arrives, write down that date: it is **D**. From then on, take your dates from table B.

### Day P + 1 — Count the "done"s

**Step (5 min):** Your tally. Is it at 12? If yes, D = the date of the 12th "done"; look it up in table B.

### Day P + 2 — Follow up, and plan B if needed

**Step (20 min):** Write to each tester who got the link but has not said "done". If your tally is below 12, send the B1 message to 5 more people today.
**To:** Android testers without "done"; then up to 5 more people (plan B).
**Words (new on 25 December):**
- EN: Hi! Did the link open? 🙏 If it says something is wrong, please check that Play Store on your phone uses the same Gmail you sent me. And if you'd rather not test, that's completely fine, just tell me.
- HI: नमस्ते! क्या लिंक खुल गया? 🙏 अगर कोई गड़बड़ दिखे, तो देख लीजिए कि आपके फ़ोन के Play Store में वही Gmail चल रहा है जो आपने भेजा था। और अगर टेस्ट न करना चाहें, तो कोई बात नहीं, बस बता दीजिए।

**Check today:** Tally. **Plan B, if fewer than 12 by tonight:**
1. Every day without the 12th moves the application one day (table B).
2. Ask people who already know you, one by one: family on the other side, old school or office friends with Android phones. Do not post the opt-in link in a public group or on social media to collect strangers.
3. Someone who left can opt in again, but their 14 days start again from that day.
4. If the 12th has not opted in by Sun 17 Jan, the application falls in February. Keep the test running, and launch the iPhone on its own as planned.

New people who send their Gmail after P: add them to the list in Play Console and send them the day-P message the same day.

### Day D + 3 — Send the questions

**Step (15 min):** Send the seven questions to every tester who has had the app for about three days.
**To:** Android testers with "done" (iPhone testers get them on T + 2).
**Words:** `tester_questions.md`, the English or the Hindi block, as is.

**Check today:** Google's application asks whether testers used the app's features, so answers matter more than the count alone.

### Day D + 4 — Read the answers and the private feedback

**Step (20 min):** Read the WhatsApp answers, Play's private feedback (Ratings and reviews > Testing feedback) and TestFlight's feedback. Testers cannot leave public reviews on Play for a test version, so this is the only feedback for now. Count the answers to question 3 ("Was anything picked that you would have wanted to keep?"). Put only counts and kinds of picture, no names, into a private note.
**To:** each tester who answered (WhatsApp, or a reply on Play's Testing feedback page).
**Words (new on 25 December):**
- Thanks — EN: Thank you so much for the answers! 🙏 They help a lot. Please keep the app until I say Google has said yes.
- Thanks — HI: जवाबों के लिए बहुत-बहुत धन्यवाद! 🙏 इनसे बहुत मदद मिलेगी। जब तक मैं न बताऊँ कि Google ने हाँ कह दी है, कृपया ऐप फ़ोन में रहने दीजिए।
- "Yes" to question 3 — EN: Thank you for telling me, this matters most. What kind of picture was it, in a few words? Please don't send the picture. If it went to the bin, you can bring it back: on Android from the app's Bin, on iPhone from Photos > Recently Deleted, within 30 days.
- "Yes" to question 3 — HI: बताने के लिए धन्यवाद, यही सबसे ज़रूरी बात है। वह किस तरह की तस्वीर थी, दो-चार शब्दों में बताइए। तस्वीर मत भेजिए। अगर वह बिन में चली गई हो, तो 30 दिन के अंदर वापस ला सकते हैं: Android पर ऐप के बिन से, iPhone पर Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) से।

**Check today:** If anyone answered "yes" to question 3, do not send the iPhone version to App Review (day S) until you know what kind of picture it was. Tell Track A or B with the kind only.

### Day D + 7 — The day-7 reminder

**Step (5 min):** Send `invite_whatsapp.md` §2, as is, with `[date]` / `[तारीख़]` = D + 14 from table B. In its Hindi, replace "आपके टैप के बिना" with "आपके कहे बिना", as `hindi.md` asks. **If D + 7 falls between Tue 12 and Sat 16 Jan, skip this step:** the festival message of Thu 14 Jan does it.
**To:** Android testers with "done".

### Day D + 13 — The last day before applying

**Step (10 min):** Check your tally: has every one of the 12 stayed in? The 12th tester reaches 14 full days today. Apply tomorrow, not today.
**To:** nobody, or a tester who said they left (ask them kindly whether they would opt in again; their 14 days start again).

### Day D + 14 — Apply for Play production

**Step (20 min):** In Play Console, open Dashboard and click **Apply for production**. Fill in the three parts ("About your closed test", "About your app/game", "About your production readiness") and save each with Next or Apply, because leaving the page loses the answers (Part 1, step 100). Answer only what is true; use the counts from your private note. Every question, with a draft answer and the gaps to fill, is in [`production_questions.md`](production_questions.md).
**To:** Google.
**Words (EN only; it goes to Google. Building blocks, to fit the questions on the day):**
> We recruited [number] testers among family and friends, invited one by one on WhatsApp. [Number] stayed opted in for 14 days or more.
> We collected feedback with seven short questions on WhatsApp and through Play's private feedback. [Number] testers answered. They asked about [one or two themes from your note].
> Testers used the main features: the shelves, "Why is this here?", Move to bin, and bringing images back from the bin.
> [What changed, or: The test version is the version we plan to publish. Feedback that needs a code change is planned for the next update.]

### Day D + 15 — Thank the Android testers

**Step (10 min):** Send the day-14 thank-you.
**To:** Android testers with "done".
**Words** (`invite_whatsapp.md` §3, as is; its Hindi needs no change):
- EN: The 14 days are done. Thank you so much for testing Tidymento! 🙏 Please keep the app a little longer, until I tell you that Google has said yes. If you have not answered the questions yet, a short reply would help a lot. Images you moved to the bin stay there for 30 days from the day you moved them. [your name]
- HI: 14 दिन पूरे हो गए। टाइडीमेंटो को टेस्ट करने के लिए दिल से धन्यवाद! 🙏 कृपया ऐप को थोड़े दिन और रहने दीजिए, जब तक मैं न बताऊँ कि Google ने हाँ कह दी है। अगर सवालों के जवाब अभी नहीं भेजे हैं, तो छोटा-सा जवाब भी बहुत काम आएगा। जो तस्वीरें आपने बिन में डालीं, वे डालने के दिन से 30 दिन तक वहीं रहती हैं। [आपका नाम]

**Check today:** Play Console: the application shows as sent. Google may ask for more testing "if you have fewer than 12 opted-in testers or insufficient tester engagement".

### Days between D + 15 and X — While Google checks the application

**Step (5 min):** Look at Play Console and your email for Google's answer. Reply to new App Store reviews if the iPhone is out (the words are in the iPhone steps).
**To:** anyone who asks "Is it on Play yet?"
**Words (new on 25 December):**
- EN: Not yet. Google is checking it now, and says this usually takes a week or less. I'll tell you the day it's there. 🙏
- HI: अभी नहीं। Google अभी इसे जाँच रहा है, और उसके हिसाब से इसमें आम तौर पर एक हफ़्ता या उससे कम लगता है। जिस दिन आएगा, उसी दिन आपको बता दिया जाएगा। 🙏

**Check today:** If seven days have passed since D + 14 and Google has not answered, it is still within "can occasionally take longer". Read any email from Google and answer only what it asks; the testers keep the app.

### Day X — Google said yes: send the production release

**Step (20 min):** Play Console shows production access. Open Production, create a release from the same bundle as the closed test, paste the notes below, and send it for review.
**To:** Google.
**Words (release notes, each under 500 characters):**
- EN: First version on Google Play. Tidymento finds good morning, festival and quote forwards and copies, shows why each one was picked, and moves them to the bin only when you tap.
- HI: Google Play पर पहला वर्ज़न। टाइडीमेंटो सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड और एक जैसी कॉपी ढूँढता है, हर तस्वीर क्यों चुनी यह बताता है, और आपके कहने पर ही उन्हें बिन में डालता है।

**Check today:** Pro (`pro_lifetime`) is active with the decided price.

### Day L — Play is live: tell the Android testers

**Step (10 min):** Open the app's Play page from Play Console's link. If it is live, tell the testers. If not yet, look again tomorrow and reply to App Store reviews instead.
**To:** Android testers.
**Words (new on 25 December):**
- EN: Google said yes, and Tidymento is now on the Play Store for everyone: [Play link] Thank you for staying in the test all these days! 🙏 You can keep the app as it is.
- HI: Google ने हाँ कह दी, और टाइडीमेंटो अब सबके लिए Play Store पर है: [Play link] इतने दिन टेस्ट में साथ रहने के लिए दिल से धन्यवाद! 🙏 ऐप जैसा है, वैसा ही रहने दीजिए।

Do not offer anything for a review, and do not ask testers to post five stars: Play's reply rules say "Don't solicit or promote".

**Check today:** The Play listing in English and Hindi, and that the price shown for Pro is the decided one.

### Day L + 1 — Launch posts with both links

**Step (15 min):** Send the family message of `launch_posts.md` §2 with both links to the groups you did not use on R + 1, and post the LinkedIn text (§5) if you want to.
**To:** family and office groups; LinkedIn (public, only if you choose to).
**Words:** `launch_posts.md` §2 and §5, as is, with `[Play link]` and `[App Store link]` filled in. In the Hindi of §2 and §5 replace "आपके टैप के बिना" with "आपके कहे बिना".

**Check today:** Every post says "only when you tap" and nothing about space freed or numbers found.

### Day L + 2 — First Play reviews, and close the month

**Step (20 min):** Reply to the first Play reviews with `review_replies.md`, in the review's language. Play allows at most 350 characters, and every reply there fits; count again after filling a placeholder. Then write a private note: testers who stayed, answers to question 3, reviews and their kinds, and what waits for the next month.
**To:** Play and App Store reviewers.
**Words — "devotional image was ticked"** (#11; in the Hindi, "उस पर टैप कीजिए" becomes "उसे छूइए"):
- EN: We are sorry. The Devotional shelf is never ticked for you, but a good morning or festival card with a devotional picture can land on a ticked shelf. Tap it to untick it. If it was moved, bring it back from the Bin within 30 days. Please tell us at support@tidymento.app so we can fix it.
- HI: माफ़ कीजिए। भक्ति वाली शेल्फ़ में कुछ भी अपने आप नहीं चुना जाता, पर धार्मिक तस्वीर वाला सुप्रभात या त्योहार का कार्ड किसी चुनी हुई शेल्फ़ में आ सकता है। उसे छूइए, चुनाव हट जाएगा। अगर बिन में चला गया हो, तो 30 दिन के अंदर वापस लाइए। कृपया support@tidymento.app पर बताइए, ताकि हम इसे ठीक करें।

On iPhone, change "bring it back from the Bin" to "bring it back from Photos > Recently Deleted" / "Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) से वापस लाइए".

**Words — "no subscription?"** (#5; "Google अकाउंट" becomes "खाता", and the button has its new Hindi name):
- EN, Android: Pro is one payment, not a subscription. You pay once and keep it, and there are no adverts. If you change phones, tap "Restore purchase" with the same Google account.
- EN, iPhone: the same, ending "with the same Apple Account".
- HI, Android: प्रो एक बार का भुगतान है, सब्सक्रिप्शन नहीं। एक बार देकर यह आपका रहता है, और इसमें कोई विज्ञापन नहीं है। फ़ोन बदलें, तो उसी Google खाते से "पहले ख़रीदा प्रो फिर से पाएँ" दबाइए।
- HI, iPhone: the same, ending "उसी Apple खाते से …".

**Check today:** If Play took longer than planned, write down which of these was the cause: the application, Google's questions, or the production review.

---

## The iPhone steps, counted from I

### Day I — Agreement, tax and bank

**Step (20 min):** `stores_step_by_step.md`, Part 2, steps 16–24 (App Store Connect > Business). The Paid Apps agreement has to be active before Pro can be sold.
**To:** Apple.

### Day I + 1 — Bundle id and the app record

**Step (20 min):** Part 2, the bundle id and the app in App Store Connect (from step 25 on, up to Age rating).
**To:** Apple.

### Day I + 2 — Age rating, App Privacy and the Pro product

**Step (20 min):** Part 2, Age rating and App Privacy, then the Pro product (up to step 61), with the Pro-page picture from B7.
**To:** Apple.

### Day I + 3 — Build and upload the iPhone app

**Step (20 min, with Xcode installed):** [`iphone_upload.md`](iphone_upload.md), then Part 2, steps 67 and 68. Nobody has walked the part after the Team ID yet, so leave some time.
**To:** Apple.

### Day I + 4 — Send the iPhone version to TestFlight review

**Step (20 min):** In App Store Connect, fill in Test Information, make the internal group "Owner" and the external group "Family testers", add the build, paste "What to Test", and click Submit Review (`stores_step_by_step.md`, Part 2, steps 69–82). The first build needs a full review by Apple.
**To:** Apple (TestFlight App Review).
**Words ("What to Test", EN from step 80 of the guide; HI added for Hindi-speaking testers):**
- EN: Please try one shelf, "Why is this here?", Move to bin, and the bin. Tell us if anything you wanted to keep was ticked.
- HI: कृपया कोई एक शेल्फ़, "यह यहाँ क्यों है?", "बिन में डालें" और बिन चलाकर देखिए। अगर कोई ऐसी तस्वीर चुनी गई जिसे आप रखना चाहते थे, तो हमें ज़रूर बताइए।

### Day T (planned I + 6) — Invite the iPhone testers

**Step (15 min):** Apple has approved the TestFlight build (it emails the account holder). Click Create Public Link for "Family testers", set a limit of 10, and send the link to each iPhone tester (Part 2, step 84). If not approved yet, wait and do this the day it is.
**To:** iPhone testers 1–5 (family and friends with iPhones, separately).
**Words (new on 25 December):**
- EN:
  > Hi! 🙏 Could you try my app Tidymento on your iPhone before it goes on the App Store? 1. Install Apple's free TestFlight app. 2. Open this link on your iPhone: [TestFlight link] 3. Try one shelf. Nothing moves until you tap, and moved images stay in Photos, under Recently Deleted, for 30 days. Thank you!
- HI:
  > नमस्ते! 🙏 App Store पर आने से पहले क्या आप मेरा ऐप टाइडीमेंटो अपने iPhone पर चलाकर देखेंगे? 1. Apple का मुफ़्त TestFlight ऐप इंस्टॉल कीजिए। 2. यह लिंक अपने iPhone पर खोलिए: [TestFlight link] 3. कोई एक शेल्फ़ देखिए। आपके कहे बिना कुछ नहीं हटता, और बिन में डाली तस्वीरें 30 दिन तक Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) में रहती हैं। धन्यवाद!

### Day T + 2 — Questions for the iPhone testers

**Step (10 min):** The same as day D + 3, to iPhone testers who installed it. If both fall on one day, it is one step.
**Words:** `tester_questions.md`, as is, but change the optional last line to: "Optional: your iPhone model and iOS version, if you know them." / "चाहें तो: आपके iPhone का मॉडल और iOS वर्ज़न, अगर पता हो।"

### Day T + 3 — Read the iPhone answers

**Step (10 min):** As day D + 4, with TestFlight's feedback (App Store Connect > TestFlight > Feedback). Use the same thank-you words.

### Day S (planned T + 4) — Send the iPhone version to App Review

**Step (20 min):** In App Store Connect, on the version page: check the screenshots, the description, the privacy policy address, and that Pro (`pro_lifetime`) is added to this version, because the first in-app purchase must go with a new app version. Choose **"Manually release this version"**, click Add for Review, then Submit for Review. Only after TestFlight testers have used it on real iPhones and nobody reported a photo they wanted to keep being ticked.
**To:** Apple (App Review).
**Words:** the Review Notes are `store/ready/forms/notes_for_apple.txt`, as is. Apple's reviewers read English, so no Hindi is needed here.

**Check today:** The version shows "Waiting for Review".

### Day S + 2 — Apple's answer

**Step (10 min):** Look at App Review. If approved, the version waits as "Pending Developer Release" until day R. If Apple asks a question or rejects it, open App Review in the sidebar, read the reason, and answer only what was asked.
**To:** Apple, only if it asked something.
**Words (EN only; it goes to Apple's reviewers):**
> Thank you for the review. [One or two sentences that answer exactly what was asked, taken from notes_for_apple.txt.] The app needs no account. Made-up greeting cards for trying it are at https://tidymento.app/samples.html.

If the reason is about something only the code can change, the code is frozen: write it down for after launch, and tell Track A or B in one line.

### Day R − 1 — Get the iPhone posts ready

**Step (15 min):** Fill in the WhatsApp status and family group texts of `launch_posts.md` for the iPhone only (texts on R + 1), and keep them as drafts.
**To:** nobody today (drafts only).
**Words (the line that replaces the Android link in every post until Play is live):**
- EN: Android: coming to Play Store after Google's test.
- HI: Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

### Day R — Release on the App Store

**Step (10 min):** On the version page, click **Release This Version**, then Confirm. Apple says it may take up to 24 hours to appear on the App Store. Then tell the iPhone testers.
**To:** iPhone testers 1–5.
**Words (new on 25 December):**
- EN: Tidymento is now on the App Store: [App Store link] Thank you for testing it! 🙏 You can install it from there. The TestFlight version will stop working later.
- HI: टाइडीमेंटो अब App Store पर है: [App Store link] इसे टेस्ट करने के लिए दिल से धन्यवाद! 🙏 आप वहाँ से इंस्टॉल कर लीजिए। TestFlight वाला वर्ज़न कुछ समय बाद बंद हो जाएगा।

**Check today:** Search for the app on the App Store in the evening. Open the listing in English and Hindi.

### Day R + 1 — First posts, iPhone only

**Step (10 min):** Post your WhatsApp status, and send the family message to one family group.
**To:** WhatsApp status; one family group.
**Words** (`launch_posts.md` §1 and §2, with the App Store link and the Android line from R − 1; the family message is the full §2 text with "Android: [Play link]" replaced by that line):
- Status, EN:
  > My app Tidymento is out on iPhone! 🎉 It finds good morning, festival and quote forwards in your gallery and moves them to the bin only when you tap. Nothing leaves your phone.
  > [App Store link]
  > Android: coming to Play Store after Google's test.
- Status, HI:
  > मेरा ऐप टाइडीमेंटो iPhone पर आ गया! 🎉 यह गैलरी में सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड ढूँढता है, और आपके कहने पर ही उन्हें बिन में डालता है। कुछ भी फ़ोन से बाहर नहीं जाता।
  > [App Store link]
  > Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

In the Hindi family text of §2, replace "आपके टैप के बिना" with "आपके कहे बिना", as `hindi.md` asks.

**Check today:** App Store Connect > Ratings and Reviews. The first public reviews can only come from today on.

### Day R + 2 — Reply to the first App Store reviews

**Step (15 min):** Reply to every new review, in its language. Change a word or two so each reply fits the person. Apple asks for replies that are "concise", "respectful" and without "marketing language"; a reply may take up to 24 hours to appear.
**To:** reviewers on the App Store (public).
**Words — five stars** (`review_replies.md` #10, as is):
- EN: Thank you so much! 🙏 We are glad your gallery feels lighter. If your family groups keep sending good mornings, you know where to find us.
- HI: बहुत-बहुत धन्यवाद! 🙏 ख़ुशी है कि आपकी गैलरी अब हल्की लग रही है। फ़ैमिली ग्रुप में सुप्रभात आते रहें, तो हम यहीं हैं।

**Words — privacy worry** (#6, changed for iPhone: an iPhone has no internet permission to point to):
- EN: Fair question. Everything happens on your iPhone and nothing leaves it. There is no account, no adverts and no trackers, and the app's privacy label on the App Store says that no data is collected.
- HI: सही सवाल है। सब कुछ आपके iPhone पर ही होता है, कुछ भी बाहर नहीं जाता। न कोई खाता, न विज्ञापन, न ट्रैकर। App Store पर ऐप के प्राइवेसी लेबल में भी लिखा है कि कोई डेटा इकट्ठा नहीं होता।

**Check today:** Is the App Privacy answer still "Data Not Collected" on the listing?

### Day R + 3 — Reviews about the bin

**Step (15 min):** Reply to new App Store reviews.
**To:** App Store reviewers.
**Words — "it deleted something"** (#2, iPhone part only, with the app's own Hindi menu names):
- EN: We are sorry this worried you. The app moves images only after you tap "Move to bin", and your iPhone asks once more. They stay for 30 days: open Photos, go to Utilities > Recently Deleted, tap Select, choose them and tap Recover.
- HI: माफ़ कीजिए, आपको परेशानी हुई। ऐप तस्वीरें तभी हटाता है जब आप "बिन में डालें" दबाते हैं, और iPhone एक बार फिर पूछता है। वे 30 दिन तक रहती हैं: Photos खोलिए, यूटिलिटी (Utilities) में 'हाल ही में डिलीट किए गए' (Recently Deleted) खोलिए, 'चुनें' (Select) दबाकर तस्वीरें चुनिए और 'रिकवर करें' (Recover) दबाइए।

**Words — "space is not freed"** (#4, as is in English; Hindi with the app's menu names):
- EN: On iPhone, Apple does not let any app empty Recently Deleted, so images still take up space until it is emptied. To free the space now: open Photos, go to Albums > Utilities > Recently Deleted, tap Select, choose the images and tap Delete. Sorry for the extra step.
- HI: iPhone पर Apple किसी भी ऐप को 'हाल ही में डिलीट किए गए' (Recently Deleted) ख़ाली करने नहीं देता, इसलिए ख़ाली होने तक तस्वीरें जगह लेती रहती हैं। अभी जगह बनाने के लिए: Photos खोलिए, यूटिलिटी (Utilities) में 'हाल ही में डिलीट किए गए' खोलिए, 'चुनें' (Select) दबाकर तस्वीरें चुनिए और 'डिलीट करें' (Delete) दबाइए। इस एक और क़दम के लिए माफ़ कीजिए।

### Day R + 4 — Reviews about missed forwards and Hindi

**Step (15 min):** Reply to new App Store reviews.
**To:** App Store reviewers.
**Words — "it missed many forwards"** (#3, with one iPhone sentence added; fits iPhone, where cards with only Hindi words may be missed):
- EN: Thank you for telling us. When the app is not sure, it leaves an image alone rather than risk a photo you want to keep. Please look at the "Take a look" shelf too. On iPhone, cards with only Hindi words may be missed. If you write to support@tidymento.app and say what kind of images were missed (no pictures needed), it helps us improve.
- HI: बताने के लिए धन्यवाद। जिस तस्वीर पर ऐप को भरोसा नहीं होता, उसे वह छोड़ देता है, ताकि आपकी कोई ज़रूरी फ़ोटो न चुनी जाए। कृपया "आप देख लीजिए" शेल्फ़ भी देखिए। iPhone पर सिर्फ़ हिंदी शब्दों वाले कार्ड कभी-कभी छूट सकते हैं। किस तरह की तस्वीरें छूटीं, यह support@tidymento.app पर लिख दें (तस्वीर भेजने की ज़रूरत नहीं), इससे हमें सुधार में मदद मिलेगी।

**Words — "please add Hindi"** (#7; Hindi changed from "टैप कीजिए" to "दबाइए"):
- EN: Good news: the app is already in Hindi. Open Settings in the app, tap Language and choose हिन्दी. You can also make the text larger under Text size.
- HI: अच्छी ख़बर: ऐप हिंदी में भी है। ऐप में सेटिंग खोलिए, "भाषा" दबाइए और हिन्दी चुनिए। वहीं "अक्षरों का आकार" से अक्षर बड़े भी कर सकते हैं।

**Check today:** Send a mail to `support@tidymento.app` from another address and see that it arrives, before you give it to anyone.

### Day R + 5 — Reviews about refunds and crashes

**Step (15 min):** Reply to new App Store reviews.
**To:** App Store reviewers.
**Words — refund** (#1, changed for iPhone: Apple handles the payment):
- EN: Sorry the app did not work out for you. On iPhone, Apple handles payments, so please ask Apple for a refund through its Report a Problem page. If that does not work, write to us at support@tidymento.app and we will look into it.
- HI: माफ़ कीजिए, ऐप आपके काम नहीं आया। iPhone पर भुगतान Apple संभालता है, इसलिए कृपया Apple के Report a Problem पेज से रिफ़ंड माँगिए। अगर वहाँ से न हो, तो हमें support@tidymento.app पर लिखिए, हम देखेंगे।

**Words — crash** (#8, "Android version" changed to the iPhone's):
- EN: Sorry the app closed on you. Nothing is moved unless you tap, so your images are safe. Please write to support@tidymento.app with your iPhone model, iOS version and what you were doing when it closed. That helps us find the problem.
- HI: माफ़ कीजिए, ऐप बंद हो गया। आपके कहे बिना कुछ नहीं हटता, इसलिए आपकी तस्वीरें सुरक्षित हैं। कृपया support@tidymento.app पर अपने iPhone का मॉडल, iOS वर्ज़न और ऐप बंद होते समय आप क्या कर रहे थे, यह लिखिए। इससे हमें गड़बड़ी ढूँढने में मदद मिलेगी।

**Words — "why does it need my photos"** (#12, as is; for any later day):
- EN: To find forwards, the app has to see your photos. It looks at them only on your phone, and nothing leaves it. If you prefer, you can share only some photos, and the app will look only through those.
- HI: फ़ॉरवर्ड ढूँढने के लिए ऐप को आपकी फ़ोटो देखनी होती हैं। वह उन्हें सिर्फ़ आपके फ़ोन पर देखता है, कुछ भी बाहर नहीं जाता। आप चाहें तो ऐप को कुछ ही फ़ोटो देखने दे सकते हैं, तब ऐप सिर्फ़ उन्हीं में ढूँढेगा।

(Hindi of #12 changed from "कुछ ही फ़ोटो दिखा सकते हैं" to the wording in `hindi.md`.)

---

## The fixed-day steps

### Sun 3 Jan, after 9 pm — The last free build

**Step (5 min):** Open **Actions > nightly > Run workflow** on `main`, so the last free test build is made from the frozen code.
**To:** nobody.

### Mon 4 Jan — Before the code becomes private

**Step (20–30 min):** The four steps under "What changes on 4 January": the build from the frozen code, both files downloaded, the bundle signed and everything kept twice, `pulse` disabled, then the switch. Leave the website's repository public.
**To:** nobody.

### Tue 5 Jan — The frozen build to the closed test (only if U was before the freeze)

**Step (15 min):** Take the frozen `.aab` that you signed on 4 January with the same key as on day U. In Play Console, open the closed test, create a new release with it, paste the release notes as they are now in `release_notes.txt` (step 80), and send it for review. The testers' 14 days go on; they only get an update.
**To:** Google (Play Console).

### Thu 14 Jan — Lohri, and Sankranti on the central government's list

**Step (15 min):** Send the festival message, together with a word about the forwards that are coming. Skip it if no tester has the app yet.
**To:** Android testers with "done" (and iPhone testers, without the 14-day sentence).
**Words** (`invite_whatsapp.md` §2, with the festival added). **Changed on 27 December:** the old text had "7 of the 14 days" and "until 22 January" for a D on 8 January. "22 January" fits only that D, and "7" was one too many even then: a tester who opted in on 8 January has 6 full days on 14 January, as `invite_whatsapp.md` §2 counts them ("7 of the 14 days" on D + 7). Now `[n]` = "On Thu 14 Jan, days done" and `[date]` = D + 14, both from table B.
- EN:
  > Happy Lohri and Sankranti! 🪁 [n] of the 14 days are done. Please keep Tidymento and stay in the test until [date]. Festival greetings will come in over the next few days. After the festival, open the Festivals shelf and tell me if anything you want to keep was ticked. You don't need to buy anything.
- HI:
  > लोहड़ी और मकर संक्रांति की शुभकामनाएँ! 🪁 14 में से [n] दिन पूरे हो गए। कृपया [तारीख़] तक टाइडीमेंटो फ़ोन में रहने दीजिए और टेस्ट न छोड़िए। अगले कुछ दिनों में त्योहार की शुभकामनाएँ आएँगी। त्योहार के बाद 'त्योहार' वाली शेल्फ़ खोलकर बताइए कि कहीं कोई ऐसी तस्वीर तो नहीं चुनी गई जिसे आप रखना चाहते हैं। कुछ भी ख़रीदना नहीं है।

For testers in the south, say "Happy Pongal and Sankranti" / "पोंगल और संक्रांति की शुभकामनाएँ" instead. If table B shows "–" for your D, leave out the sentence with `[n]`.

**Check today:** Dates: Lohri 13 or 14 January (sources split); Makar Sankranti 14 January on the central government's 2027 list and timeanddate, 15 January in our festival file and Drik Panchang; Pongal 15–17 January (`docs/input/festivals.csv`, `packages/engine/assets/rules/festival_dates.csv`).

### Sat 16 Jan — Ask how the festival forwards looked

**Step (15 min):** Ask testers what the Festivals shelf showed after Lohri, Sankranti and Pongal.
**To:** all testers, one by one, or a broadcast list if they already know each other.
**Words (new on 25 December):**
- EN:
  > Did Sankranti, Lohri or Pongal greetings come in? 🙏 When you have a minute, open Tidymento and look at the Festivals shelf. Two quick answers, please: 1. Were most of the greetings there? 2. Was anything you want to keep ticked? Cards with words only in Tamil, Bengali or another script that the app cannot read yet may not be found.
- HI:
  > क्या संक्रांति, लोहड़ी या पोंगल की शुभकामनाएँ आईं? 🙏 एक मिनट मिले तो टाइडीमेंटो खोलकर 'त्योहार' वाली शेल्फ़ देखिए। बस दो जवाब: 1. क्या ज़्यादातर शुभकामनाएँ वहाँ थीं? 2. क्या कोई ऐसी तस्वीर चुनी गई जिसे आप रखना चाहते हैं? जिन कार्ड पर सिर्फ़ तमिल, बांग्ला या किसी ऐसी लिपि में लिखा है जिसे ऐप अभी नहीं पढ़ता, वे शायद न मिलें।

**Check today:** Do not promise that every festival card is found. On the second exam (January forwards) 113 of 174 were ticked, and cards in scripts the phone does not read stay unticked (`docs/TRACK_A.md`, A22).

### Mon 25 Jan — Draft the Republic Day post

**Step (10 min):** Write the post of 27 January as a draft, with the links that are live by then. Then reply to new reviews, if any.
**To:** nobody today (draft only).

### Tue 26 Jan — Republic Day: no post about the app

**Step (5 min):** Post nothing about the app today. Look at Play Console and your email for Google's answer, if the application is in review. If someone asks "Is it on Play yet?", use the words under "Days between D + 15 and X".
**To:** nobody, unless someone asks.

### Wed 27 Jan — After Republic Day: one post

**Step (10 min):** If the app is out on at least one phone, post one status and send it to one group. People forward many Republic Day greetings, and they land on the Festivals shelf. Clearing it is free, 11 images at a time, and the post says so. If neither phone is out, skip it.
**To:** WhatsApp status; one family or office group.
**Words (new on 25 December; claims from `docs/PRODUCT.md` and the store texts only):**
- EN:
  > Lots of Republic Day wishes in your gallery? 🇮🇳 Tidymento looks for forwarded greetings, shows why it picked each one, and moves them to the bin only when you tap. Free, 11 images at a time; Pro takes them all in one go, ₹199 once, no subscription. Nothing leaves your phone.
  > iPhone: [App Store link]
  > Android: coming to Play Store after Google's test.
- HI:
  > गैलरी में गणतंत्र दिवस की ढेर सारी शुभकामनाएँ? 🇮🇳 टाइडीमेंटो फ़ॉरवर्ड की गई शुभकामनाएँ ढूँढता है, हर तस्वीर क्यों चुनी यह बताता है, और आपके कहने पर ही उन्हें बिन में डालता है। मुफ़्त, एक बार में 11 तस्वीरें; प्रो से सब एक साथ, बस एक बार ₹199, कोई सब्सक्रिप्शन नहीं। कुछ भी फ़ोन से बाहर नहीं जाता।
  > iPhone: [App Store link]
  > Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

**Check today:** Say nothing about how much space it frees or how many cards it finds. If Play is already live, use the Play link instead of the Android line.

---

## Reviews: where they can come from, and when

| From | Where you see it | Earliest in this plan |
| --- | --- | --- |
| Android testers | Play Console > Ratings and reviews > Testing feedback. Private: "Testers cannot leave public reviews on Google Play for test versions." | P + 1 |
| iPhone testers | App Store Connect > TestFlight > Feedback. Private. | T + 1 |
| The public, iPhone | App Store Connect > Ratings and Reviews. Public, one reply per review, editable. | R + 1 |
| The public, Android | Play Console > Ratings and reviews. Public; the reviewer gets a notice of your reply; at most 350 characters. | L (late January at best, table A) |

Rules for every reply: the language of the review; a word or two changed so it fits the person; never argue or blame; never promise a date or a feature; nothing the code does not do today (`docs/input/claims.md`); no offer in exchange for a rating.

## The steps most likely to slip

1. **Day A itself, and Google's first review of the closed test.** Until the track is "Published" there is no opt-in link, so every Android date waits on it.
2. **The 12th tester opting in with the right Gmail the day after P, and staying.** Holidays, a different Gmail in Play Store, or one uninstall moves the application day by day. Collecting the addresses before A (B1, B2) is what makes D = P + 1 possible.
3. **The free builds ending on 4 January.** If the frozen `first-upload.zip`, `iphone-trial.zip` and `app-store.zip` are not downloaded first, a new one costs Mac minutes or a Mac with Flutter.
4. **The iPhone path:** Apple membership through the Apple Developer app, the run on a real iPhone (A10 is not ticked), the first real signature with `iphone_upload.md` (nobody could try it without a paid account), the TestFlight review, and the Pro-page picture.

## What changed on 27 December (C32)

- The calendar counts from A, U, P, D, X, L and from I, T, S, R instead of fixed days from 5 January. Every step and every text of the C20 version is kept; the steps of 5–13 and 17–31 January now carry the day they are counted from.
- Two texts had a date that is wrong now: the Gmail message and the "Got it" reply said "The link comes in a day or two." (B1, B2), and the Lohri message said "7 of the 14 days" and "until 22 January" (now `[n]` and `[date]`; the 7 was one day too many even for D = 8 January). Nothing else in the texts was changed.
- Found while checking 4 January: after the code becomes private, `first_upload.md` can no longer sign a bundle, because its check asks GitHub without signing in. (Since then the script can ask for a token: point 4 of "What changes on 4 January".) So the frozen bundle is signed on 4 January, before the switch.
- The release key is made on upload day by `first_upload.md` (A40), not necessarily on 4 January.
- New: the steps for 3 and 4 January, because the code becomes private and GitHub's free test builds end.
- Lohri: one source (officeholidays) gives 13 January 2027, against 14 January in astrosage and our festival file. The step stays on Thu 14 Jan, whose message names both festivals.

## Sources

Read on 27 December 2026 (India time) unless another date is given.

- Google, [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en): 12 testers "opted in continuously for at least 14 days"; a tester who opts out and back in needs 14 consecutive days again; Apply for production on the Dashboard, three parts; review "usually takes seven days or less, but can occasionally take longer"; more testing may be needed with fewer than 12 testers or "insufficient tester engagement". The page does not say whether Play Console shows the number of opted-in testers, and says nothing about the review of the closed test itself.
- Google, [Set up an open, closed, or internal test](https://support.google.com/googleplay/android-developer/answer/9845334) (read 25 December): the opt-in link "displays only when an app status is 'Published'"; testers cannot leave public reviews for test versions; closed-test testers cannot find the app by search.
- Google, [Publish your app](https://support.google.com/googleplay/android-developer/answer/9859751?hl=en): for "certain developer accounts", "review times of up to seven days or longer in exceptional cases". The page does not say whether this covers closed tests; this plan assumes it can.
- Google, [Device verification requirements for new developer accounts](https://support.google.com/googleplay/android-developer/answer/14316361): a new personal account must "verify that they have access to a real Android mobile device" with the Play Console app, on Android 10 or later, "before they can make their app available on Google Play"; it "should take less than a minute".
- Google, [Required information to create a Play Console developer account](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en-AU): contact email, phone and developer email are verified with a one-time password; identity must be verified to publish; no time is given for identity verification; payment method verification "can take up to five days".
- Google, [View and analyze your app's ratings and reviews](https://support.google.com/googleplay/android-developer/answer/138230?hl=en) (read 25 December): one public reply per review, editable; "Don't solicit or promote"; testers' feedback under Testing feedback. The 350-character limit comes from [Reply to Reviews](https://developers.google.com/android-publisher/reply-to-reviews), as cited in `docs/input/launch/README.md`.
- Apple, [Enrollment](https://developer.apple.com/help/account/membership/program-enrollment/): after the purchase "you'll receive a confirmation email"; contact Apple "If you haven't received a membership confirmation within 24 hours of your purchase"; a wrong legal name or someone else's card delays it. No processing time is given. [Enrolling, verifying, and renewing with the Apple Developer app](https://developer.apple.com/help/account/membership/enrolling-in-the-app/): individuals enrol in the app with a government photo ID; India is named only for paying with an Apple Account balance; no processing time is given.
- Apple, [Invite external testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/): "The first build you submit requires a full review"; public link with a tester limit; "You can only have one build of each version in review at a time". No review time is given.
- Apple, [Select an App Store version release option](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option/) (read 25 December): manual release, "Pending Developer Release", "it may take up to 24 hours for it to appear on the App Store", a reminder after 30 days.
- Apple, [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/) (read 25 December): Add for Review, then Submit for Review. The first in-app purchase goes with a new app version: [Submit an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/), as cited in `stores_step_by_step.md`.
- Apple, [Get your apps ready for the holidays](https://developer.apple.com/news/?id=uijoypq9) (5 December 2023, the newest Apple figure found): "On average, 90% of submissions are reviewed in less than 24 hours." It is old, so the plan allows two days.
- Apple, [Respond to reviews](https://developer.apple.com/help/app-store-connect/monitor-ratings-and-reviews/respond-to-reviews/) and [Ratings, reviews, and responses](https://developer.apple.com/app-store/ratings-and-reviews/) (read 25 December): responses "may take up to 24 hours to appear"; keep them "respectful" without "marketing language".
- GitHub, [GitHub Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions): free "for standard GitHub-hosted runners in public repositories"; GitHub Free includes $12 of compute a month and 500 MB of storage, "expressed as a monetary amount, not a fixed number of minutes"; without a payment method "usage is blocked once you consume the included compute usage"; "The included amount resets at the start of each billing cycle". [Actions runner pricing](https://docs.github.com/en/billing/reference/actions-minute-multipliers): Linux 2-core $0.006, macOS 3- or 4-core $0.062 a minute; jobs are rounded up to whole minutes. [Product usage included with each plan](https://docs.github.com/en/billing/reference/product-usage-included): 2,000 minutes a month on GitHub Free.
- GitHub, [Disabling and enabling a workflow](https://docs.github.com/actions/managing-workflow-runs/disabling-and-enabling-a-workflow): Actions, the workflow in the left sidebar, the options button, **Disable workflow**.
- GitHub, [What is GitHub Pages?](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages) (read 25 December): Pages is "available in public repositories with GitHub Free", and in private ones only on paid plans.
- Festival dates: `packages/engine/assets/rules/festival_dates.csv` (Lohri 14 Jan, Makar Sankranti 15 Jan, Pongal 15–17 Jan, Republic Day 26 Jan 2027) and `docs/input/festivals.csv` (Makar Sankranti 14 Jan on the central government's 2027 list and timeanddate). Lohri 2027: [astrosage](https://panchang.astrosage.com/festival/lohri?date=2027) gives Thursday 14 January; [officeholidays, Chandigarh](https://www.officeholidays.com/holidays/india/chandigarh/pongal) gives Wednesday 13 January. Drik Panchang and timeanddate could not be opened on 27 December.
- In the repository: `.github/workflows/nightly.yml` (its Mac jobs and the `first-upload` and `nightly` pages), `pulse.yml` (four timers an hour), `upload.yml` and `trial.yml`; `docs/TRACK_A.md` (A10, A22, A40, A41); `tool/TEST_KEY.md`; `store/README.md` ("Check first"); `docs/input/launch/` (all files), `docs/input/claims.md` (F3), `docs/input/hindi.md`; `store/ready/forms/notes_for_apple.txt`; `apps/app/lib/l10n/app_en.arb` and `app_hi.arb` for button names.
