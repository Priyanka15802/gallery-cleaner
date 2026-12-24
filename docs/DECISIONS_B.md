# Decisions: Track B

One line each: date, what was chosen, why, how to undo it.

- 25 Dec 2026, B5: Track C's website text was not here, so the pages were written from `docs/PRODUCT.md`. Undo: replace the words when `docs/input/site/` arrives.
- 25 Dec 2026, B5: every page carries `noindex` until the owner's name and email are filled in, so that search engines do not list unfinished legal pages. Undo: delete that line from each page.
- 25 Dec 2026, B5: every page says that the app is not out yet, because the privacy page may only describe what is true on the day. Undo: remove the notices on release day, after checking each line against the finished app.
- 25 Dec 2026, B5: the privacy page says a phone's own backup may include the app's notes. Once the Android app turns backup off, limit that line to iPhone.
- 25 Dec 2026, B5: check before release that text reading adds no reporting. Google's ML Kit sends usage figures to Google where it has internet, so on iPhone it would make the privacy page untrue. Source: developers.google.com/ml-kit/android-data-disclosure and ios-data-disclosure.
- 25 Dec 2026, B5: for a lawyer: who is responsible and the complaints contact (Privacy), the limit on our responsibility, refunds, and which law applies (Terms).
- 25 Dec 2026, B5: the website serves Anek Latin and Anek Devanagari itself, from the Fontsource packages 5.3.1, SIL Open Font License. Undo: delete `public/fonts` and the two font rules.
