# Track C: Content and checks

This list belongs to Claude Duet, the third helper. The app never depends on it: Tracks A and B use what is here when it arrives, and never wait for it.

**Where things go.** Finished files live in `docs/input/`. If you can push to this repository, use a branch that starts with `claude/c-` and open a pull request. If you cannot, post the finished text to the project "Track B Experience" and ask it to save the file there.

**Rules.** Everything under "Never" in `CLAUDE.md` applies. This repository is public, so no names or numbers of testers and no personal data. Give a source for facts. Do not copy text from another app, website or store page.

## Tasks

Work from the top. Most of the app's text exists since 25 December, so your main job is to check it with fresh eyes. The numbers are not in order on purpose, because other files refer to them.

- [x] **C0. What can you reach?** Try these on your own cloud computer and tell the owner yes or no for each: read this repository; clone it; download Flutter from storage.googleapis.com; reach pub.dev; push a branch called `claude/c-hello`. Do not look for a way around a no.
- [x] **C3. The exam.** Do this before you open anything in `packages/engine`, or it is no longer a fair test. `docs/input/exam.csv`: 400 invented images described in words, with the text on the image, its folder and file name, its date, other clues, and the right answer. At least 150 are traps: a wedding card with the family's names, a school notice that starts "Good morning parents", an ID card sent on WhatsApp, a temple photo from the camera. Invent every name and number.
  *Done when:* every row has one answer that most people would agree with.
- [x] **C7. Hindi, read aloud.** Read every Hindi line as a 55-year-old would: `apps/app/lib/l10n/app_hi.arb`, `store/words/hi`, and `public/hi` in the website repository. `docs/input/hindi.md` lists the lines that sound translated, cold or unclear, with where each one is and a better line.
- [x] **C4. The website, as a stranger.** Open https://priyanka15802.github.io/gallery-cleaner-site/ at phone width, in both languages. Follow every link. Compare each claim with `docs/PRODUCT.md`. `docs/input/website.md` lists what is wrong, unclear or missing, worst first, and marks what a lawyer should check.
- [x] **C5. The store pack, as a reviewer.** Read `store/`. Check the limits, the forms and the reason for access to all photos against the current help pages of Google Play and the App Store. `docs/input/store.md` lists what could get the app rejected, with the source.
- [x] **C2. Festival dates.** Check every date for 2025 to 2028 in `packages/engine/assets/rules/festival_dates.csv` against two independent sources. `docs/input/festivals.csv` lists only the dates that differ: festival, year, our date, their date, both sources.
- [x] **C1. Words.** Find what is missing in `packages/engine/assets/rules/words.csv`: real spellings in English, Hindi, and Hindi typed in English letters, such as "gud mrng", for greetings, festivals and quotes, and for the papers we protect. Put only the new ones in `docs/input/words.csv` with the same columns.
- [x] **C8. Testers' pack.** `docs/input/launch/`: an invitation to Google's 14-day test for WhatsApp, in English and Hindi, a few questions for testers, posts for launch day, and replies to common reviews. The list of testers stays out of this repository.
- [ ] **C6. Evening check** (every day, before 8:30 pm). Read what merged that day and open the website in both languages. Compare with `docs/PRODUCT.md` and `CLAUDE.md`. Report at most five real problems, worst first: where it is, and what a person would see. Problems in Track B's folders go to its project. Problems in Track A's folders go into `docs/input/for_track_a.md`.
- [ ] **C9. Extra building, only if every answer in C0 was yes.** Take tasks from the bottom of "Should have" in `docs/TRACK_B.md`, then in `docs/TRACK_A.md`. Before you start one, write "(Track C)" after its title in a small pull request, so that nobody else takes it.

- [x] **C10. Can a photo be lost by mistake?** (Fri 25). The most important check of all, so do it before any extra building. Read the code that ticks, moves, brings back and empties, in `apps/app/lib`, `packages/engine/lib` and `packages/engine/android`. Try to find any way in which an image that the person did not choose is moved or deleted: a changed list, a double tap, a scan that is still running, access to some photos only, the app closed halfway, two images with the same id. `docs/input/safety.md`: each way you found, the exact steps, and how sure you are. If you can run the tests, add a failing test for each one.
- [x] **C11. Marathi, read aloud** (Fri 25). The same as C7 for `apps/app/lib/l10n/app_mr.arb`, in `docs/input/marathi.md`. Mark the lines that a native speaker must decide.
- [x] **C12. What people search for and complain about** (Sat 26). In English and Hindi: which words people in India use when they look for an app like this, and what the reviews of the five nearest apps complain about most, in your own words and with links. `docs/input/market.md` ends with at most ten changes to our store text or app, best first.
- [x] **C13. Random use.** Write a test in `apps/app/test` that taps through the app on the pretend engine in random order for thousands of steps, with a fixed seed so a failure can be repeated. After every step check that nothing moved without a confirmed question, that nothing guarded, devotional or unsure was ticked in advance, and that the number on the Move button equals the ticks a person can see. Report what breaks.
- [ ] **C14. A second exam.** In a fresh task that has not opened `packages/engine`, write `docs/input/exam2.csv` in the format of `exam.csv`: 300 invented images for New Year 2027, Lohri, Makar Sankranti, Pongal and Republic Day, at least 120 of them traps. Score it as `exam_README.md` says and put the mistakes into `docs/input/for_track_a.md`.
- [x] **C15. A guide for the owner:** `docs/input/launch/stores_step_by_step.md`, from opening the Google Play developer account to day 1 of the closed test, then the same for Apple and TestFlight. One click per line, for a beginner, saying which text from `store/ready` goes where. Use only Google's and Apple's current help pages, with links.
- [x] **C16. Every promise, checked.** Compare each claim on https://tidymento.app, in the app's privacy policy and in `store/ready` with the code on `main`. In `docs/input/claims.md` list each claim, whether it is true today and which file proves it, false ones first.

## Log

- 25 Dec 2026: C0, C3, C7, C4, C5, C2, C1 and C8 done; files in `docs/input/`. C6 runs every evening.
- 25 Dec 2026: C10, C11 and C12 done; `docs/input/safety.md` (with failing tests in `docs/input/c10_tests/`), `marathi.md` and `market.md`. C9 took B19 (#52).
