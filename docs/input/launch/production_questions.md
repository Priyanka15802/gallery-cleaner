# What Google asks before the app may go public (C29)

27 December 2026

After the 14-day closed test, a new personal developer account applies for production access in Play Console and answers questions about the test, the app and its readiness. This file gives each question, a draft answer that is true for the app on `main` today, and marked gaps for what only the test can tell. Everything goes to Google in English. The owner sends it; nobody else.

Gaps look like this: **[From the test: …]**. Each one says where its fact comes from: a question in [`tester_questions.md`](tester_questions.md) (T1 to T7, where T1 is its question 1), the owner's private tally of invitations and opt-ins, or Play's own testing feedback. Fill a gap only with what really happened. If something did not happen, say so; Google asks for a description, not for good news.

## Sources

| Page | Link | Read | What it gives |
| --- | --- | --- | --- |
| Play Console Help, "App testing requirements for new personal developer accounts" | https://support.google.com/googleplay/android-developer/answer/14151465 | 26 December 2026. The page shows no date of its own. The reading tool served a copy it had fetched on 24 December 2026. | The rule, the three parts of "Apply for production" with every question, the reasons for more testing, the review time, Google's advice on testers and feedback. |
| Play Console Help, "Set up an open, closed, or internal test" | https://support.google.com/googleplay/android-developer/answer/9845334 | 26 December 2026 (copy fetched 25 December 2026). No date shown. | The feedback channel on the opt-in page, private feedback through Play, no public reviews for test versions. |

A search of Google's help for "apply for production" and "production access questions" found no other Google page with the questions. Pages by app builders and blogs came up too; they are not used here.

**How Google words the questions.** The help page does not print the form's field labels. It lists each question as a step ("Select …", "Provide details …", "Describe …"). Those steps are quoted below exactly as the page words them. The labels in Play Console on the day may be worded a little differently. For the two questions where you pick an option, the page does not list the options, so they are not known here.

## The rule around the questions

- At least 12 testers "opted in continuously for at least 14 days". A tester who opts out and back in: "the 14 days must be consecutive to count toward the minimum requirement."
- Where: "Open the Dashboard in Play Console", then "Click **Apply for production**". Three parts, each with Next, the last with Apply.
- "**Important:** If you click **Discard** or leave the page without clicking **Next**, your changes are not saved." Write the answers in a note first, then paste them.
- "Review usually takes seven days or less, but can occasionally take longer."
- "If your app requires additional testing, you may need to continue running your closed test." Reasons Google gives: "fewer than 12 opted-in testers", and insufficient tester engagement during the test.
- Google's advice during the test, which these answers draw on: "Encourage testers to use as many features as possible to provide holistic feedback", "Maintain a record of received feedback", and "Set up and run a pre-launch report to proactively identify issues before reaching users." Testing feedback is under Monitor and improve > Ratings and reviews > Testing feedback.

## The questions

Google asks **8 questions** in three parts. One of them has two points that Google names; both are answered.

### Part 1: About your closed test

**Q1. "Select an option indicating how easy it was to recruit testers for your app."**

The options are not on the help page. Pick the one that matches the tally.

- Draft: no text to write; choose an option.
- **[From the test: how many people were invited, how many opted in, and how many days passed from the first invitation to the 12th opt-in. Source: the owner's private tally, not the testers.]**
- If there is a box for a note: "We invited [number] family members and friends one by one on WhatsApp. [Number] opted in, and the 12th joined [number] days after the first invitation."

**Q2. "Provide details about tester engagement during your closed test, including:"**
**"Whether testers used all available app features"**
**"Whether tester usage matched expected production user behavior, including details on any observed differences"**

Draft, true today (the features):

> Tidymento finds forwarded images in the phone's gallery (good-morning cards, festival and quote cards, and copies of the same image), shows why each one was picked, and moves them to the phone's bin only when the person taps. The main features are: the search and its shelves; "Why is this here?" on each image; "Go one by one", to decide on one image at a time; Move to bin; and bringing images back from the bin inside the app. Settings has language (English, Hindi, Marathi), text size and "Write to us". Videos, festival reminders and clearing the festival, birthday, quote and devotional shelves are part of Pro, a one-time purchase; testers were not asked to buy it, so they could see those shelves but not clear them.

> We expect a person to open the app when the phone's storage is full, let the first search run, which can take a while on a large gallery, clear the free shelves (good morning and copies) the same day, and come back after a festival.

Gaps:

- **[From the test: how many testers let the search finish. Source: T1.]**
- **[From the test: how many cleared something in the first five minutes. Source: T2.]**
- **[From the test: how many used "Why is this here?", "Go one by one", Move to bin, and bringing back. Source: T4.]**
- **[From the test: on how many days testers opened the app. Source: T6, and the day-14 repeat of it if you send one.]**
- **[From the test: where usage differed from the expectation above, for example a search that did not finish, few images ticked on a gallery with few greetings, or nobody bringing images back. Source: T1, T2, T4, T6.]**

Building block: "[Number] of [number] testers who answered let the first search finish. [Number] cleared something in the first five minutes. [Number] opened 'Why is this here?', [number] used 'Go one by one', [number] moved images to the bin and [number] brought one back. Most opened the app on [1 / 2–3 / 4 or more] days. Differences from what we expected: [one or two sentences, or: none that we saw]."

**Q3. "Summarize the feedback received from testers and describe how feedback was collected."**

Draft, true today (how it is collected):

> We collected feedback in three ways: seven short questions sent to each tester on WhatsApp in English or Hindi, Play's private testing feedback, and email to support@tidymento.app, which is the feedback address on the test's opt-in page and is also opened by "Write to us" in the app's Settings. We kept a record of every answer, without names.

Gaps:

- **[From the test: how many testers answered the questions. Source: the owner's note.]**
- **[From the test: how many said something was picked that they would have wanted to keep, and what kind of picture it was. Source: T3.]**
- **[From the test: how many said the app closed by itself or got stuck, and on which screen. Source: T5.]**
- **[From the test: the two or three things testers found hard or would change. Source: T7, Play's Testing feedback, and the support mailbox.]**

Building block: "[Number] testers answered. [Number] reported that something they wanted to keep had been picked ([kind of picture]); [number] reported that the app closed or got stuck ([screen]). The most common comments were about [theme] and [theme]."

Check before you send: the sentence about the opt-in page is true only once the feedback address is filled in on the closed track (step 73 in [`stores_step_by_step.md`](stores_step_by_step.md)).

### Part 2: About your app/game

**Q4. "Specify the target audience for your app or game. Be as specific as possible."**

Draft, true today:

> Adults (18 and over) in India and in Indian families abroad who use Android phones and receive many forwarded images in WhatsApp family and office groups, so that their phone storage keeps filling up. Many are 32 to 55 years old and use a phone around ₹15,000 to ₹18,000; others are older people whose family installs the app for them, which is why it offers Hindi and Marathi as well as English, and large text.

No gap. The ages and phone price come from `docs/PRODUCT.md`; they describe who the app is made for, not a measured audience. The content rating form gives 18 and over (`store/ready/forms/google_play_forms.md`).

**Q5. "Describe your app or game value proposition:" "For apps: Describe how your app provides value to users."**

Draft, true today:

> Forwarded greetings fill people's galleries and are slow to remove by hand, and they sit among photos that matter. Tidymento finds them, puts them on shelves, and says in words why each one was picked. Nothing moves until the person taps, and the system bin keeps images for 30 days, so they can be brought back. The app is built to keep photos taken with the camera, favourites, photos of people, documents, bills, tickets and medical papers safe and leave them unticked, and it never ticks devotional images in advance. Everything happens on the phone: the app has no internet permission, no account, no ads and no analytics, and collects no data. Good-morning cards and copies can be cleared for free; Pro is one payment, with no subscription.

No gap. "Built to keep … safe" is chosen on purpose: `docs/input/a29_outside.md` (C26) found ways in which a photo of people can still be ticked, so do not write "never" about those until Track A has closed them. Before you send, check the price decision of 28 December if you add a price, and leave out any number the app has not measured.

**Q6. "Select an estimated install range for your app or game during its first year."**

The ranges are not on the help page. **[Owner decides.]** Nothing measured supports a high range: there is no advertising budget, and the launch plan is word of mouth in family groups ([`calendar.md`](calendar.md)). Choose the lowest range that you honestly expect.

### Part 3: About your production readiness

**Q7. "Describe any changes made to your app or game based on what you learned from your closed test."**

- **[From the test: each change made because of a tester's answer, with the version that carries it. Source: T3, T5, T7, Play's Testing feedback, and what Tracks A and B changed for them.]**
- If nothing needed a change, say so plainly. Building block: "Testers reported [problem]; in version [x] we [change]. [Or:] Testers did not report a problem that needed a change in the app. We used their answers to [plan the next update / reword a screen]."

Do not list work that was planned before the test as a change "based on the test".

**Q8. "Describe how you determined that your app or game was ready for production."**

Draft, true today (what was checked before the test):

> Before and during the test, every build ran automated tests that walk through every screen in each language, at large text sizes and with the phone on its side, and random-use tests that tap through the app for thousands of steps and check that nothing moves without a confirmed question and that nothing kept safe is ticked. A check on every release build confirms that the app has no internet permission. We also tested the detection against sets of invented test images, including many that are made to look like greetings but must be kept.

Gaps:

- **[From the test: how many testers saw the search finish with no crash or freeze. Source: T1, T5.]**
- **[From the test: whether anyone reported that something they wanted to keep was picked, and what was done about it. Source: T3.]**
- **[From the test: the pre-launch report's result, if one was run. Source: Play Console.]**

Building block: "In the closed test, [number] testers on [number] phone models used the app for 14 days; [number] reported a crash or freeze, and [none / number] reported a picked image they wanted to keep. [What was fixed.] We decided it was ready when [these were zero / fixed and checked]."

## Gaps only the test can fill

| Gap | Question | Where the fact comes from |
| --- | --- | --- |
| Invited, opted in, days to reach 12 | Q1 | Owner's private tally |
| Search finished | Q2, Q8 | T1 |
| Cleared something in the first five minutes | Q2 | T2 |
| Picked something they wanted to keep, and what kind | Q3, Q7, Q8 | T3 |
| Features used: "Why is this here?", "Go one by one", bin, bringing back | Q2 | T4 |
| Closed by itself or got stuck, and where | Q3, Q7, Q8 | T5 |
| How often they opened it | Q2 | T6 |
| What was hard or what they would change | Q3, Q7 | T7, Play's Testing feedback, support mailbox |
| Number of testers who answered | Q3 | Owner's note |
| Phone models | Q8 | Optional last line of the questions |
| What changed because of the test | Q7 | T3, T5, T7, and the tracks' pull requests |
| Pre-launch report | Q8 | Play Console |

## `tester_questions.md`, held against this

The eight questions of C8 (25 December) gave most of these facts, but not all, and some gave facts Google does not ask for.

| Before | Now | Why |
| --- | --- | --- |
| 1. Finished looking through your photos? | T1, kept | Q2 and Q8. |
| — | T2. Did you clear anything in the first five minutes? | Asked for by C29. Q2: whether the first use matched what we expect. |
| 3. Anything you wanted to keep ticked for you? | T3. Was anything picked that you would have wanted to keep? | Asked for by C29, in its words. Kept as number 3, so the steps in `calendar.md` still point to it. Q3, Q7, Q8. |
| 6. Moved anything to the bin? Brought it back? | T4, one letter per feature tried | Q2 asks whether testers used all the features; one question now covers four of them. |
| 2. Closed by itself or froze? | T5, and on which screen | Q3, Q7, Q8: a crash without a screen cannot be fixed. |
| — | T6. On how many days did you open it? | Q2 asks whether usage matched what we expect; nothing asked this before. |
| 5. "Why is this here?" easy, 1 to 5; 7. Which language, any hard sentence? | T7. Anything hard to understand, or anything you would change? | Q3 and Q7 need what was hard, in their words. "Why is this here?" is now a feature in T4; the language goes in the optional line. |
| 4. How many forwards found, 1 to 5 | Dropped | Google does not ask it, and a guess on a scale says little. A missed forward still comes up in T7. |
| 8. Pay ₹199 once? | Dropped | Google does not ask it, and the price is decided on 28 December, before any tester answers. |

Seven questions now, down from eight. T6 asked early gives the days so far; to give Google the whole 14 days, ask T6 once more with the thank-you on day 14.

## Rules followed

- Every draft says only what the app on `main` does today (27 December 2026): `apps/app/lib` (screens, `state/app_settings.dart` for the three languages), `docs/PRODUCT.md`, `store/ready/forms/google_play_forms.md`, `tool/check_no_internet.sh`, and the tests in `apps/app/test`.
- No unmeasured numbers. The test's numbers stay gaps until the owner fills them.
- No tester names, numbers or addresses here or in the answers to Google; counts and kinds only.
