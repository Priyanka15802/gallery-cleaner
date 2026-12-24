# Track C: Content and checks

This list belongs to Claude Duet, the third helper. The app never depends on it: Tracks A and B use what is here when it arrives, and never wait for it.

**Where things go.** Finished files live in `docs/input/`. If you can push to this repository, use a branch that starts with `claude/c-` and open a pull request. If you cannot, post the finished text to the project "Track B Experience" and ask it to save the file there.

**Rules.** Everything under "Never" in `CLAUDE.md` applies. This repository is public, so no names or numbers of testers and no personal data. Give a source for facts. Do not copy text from another app, website or store page.

## Tasks

- [ ] **C0. What can you reach?** (Fri 25 Dec, night). Try these on your own cloud computer and tell the owner yes or no for each: read this repository; clone it; download Flutter from storage.googleapis.com; reach pub.dev; push a branch called `claude/c-hello`. Do not look for a way around a no.
- [ ] **C1. Words** (Fri 25, morning). `docs/input/words.csv` with the columns `heading,language,phrase,note`. English, Hindi, and Hindi typed in English letters. Headings: good morning, good night, festivals, birthdays, quotes, devotional, and the things we protect: documents, bills, tickets, medical papers. Real spellings matter most, such as "gud mrng" and "suprabhat".
  *Done when:* there are at least 400 phrases, and a phrase that fits two headings says so in its note.
- [ ] **C2. Festival dates** (Fri 25). `docs/input/festivals.csv` for every festival named in `docs/PRODUCT.md`, 2023 to 2028: `festival,name_en,name_hi,other_spellings,date,source_1,source_2`. Two independent sources for each date. If they disagree, keep both and say so.
- [ ] **C3. The exam** (Sat 26). `docs/input/exam.csv`: 400 invented images described in words, with the text on the image, its folder and file name, its date, other clues, and the right answer. At least 150 are traps: a wedding card with the family's names, a school notice that starts "Good morning parents", an ID card sent on WhatsApp, a temple photo from the camera. Do not look at the engine's code or tests. Invent every name and number.
  *Done when:* every row has one answer that most people would agree with.
- [ ] **C4. Website text** (Sat 26). `docs/input/site/`: Home, How it works, Privacy, Terms, Support and Questions, in English and Hindi. The privacy page says exactly what `docs/PRODUCT.md` says the app does. Mark what a lawyer should check.
- [ ] **C5. Store text** (Tue 29). `docs/input/store/`: titles, short and full descriptions, and keywords for both stores, in English and Hindi, within the limits on the stores' own help pages. Answers for Google's data safety form and Apple's privacy form, the reason we need access to all photos, and notes for the reviewers.
- [ ] **C6. Evening check** (every day from Sat 26, before 8:30 pm). Read what merged that day and open the website at phone width in both languages. Compare with `docs/PRODUCT.md` and `CLAUDE.md`. Report at most five real problems, worst first: where it is, and what a person would see. Problems in Track B's folders go to its project. Problems in Track A's folders go into `docs/input/for_track_a.md`.
- [ ] **C7. Hindi, read aloud** (Wed 30). Read every Hindi line in the app and on the website as a 55-year-old would. List the lines that sound translated, cold or unclear, with a better one for each.
- [ ] **C8. Testers' pack** (Fri 1 Jan). `docs/input/launch/`: an invitation to Google's 14-day test for WhatsApp, in English and Hindi, a few questions for testers, posts for launch day, and replies to common reviews. The list of testers stays out of this repository.
- [ ] **C9. Extra building, only if every answer in C0 was yes.** Take tasks from the bottom of "Should have" in `docs/TRACK_B.md`, then in `docs/TRACK_A.md`. Before you start one, write "(Track C)" after its title in a small pull request, so that nobody else takes it.

## Log

