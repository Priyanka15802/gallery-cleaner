# C52: what Track C's fifth look found that B81 does not name

1 January 2027, Track C. Read again on `main` at eec146d.

Track C began C52 on 31 December: four fresh readers, none of whom had written any of the code since noon on 29 December, each took one of its four parts and found eight problems. Nothing of it reached GitHub, so B81 took the fifth look over (`docs/TRACK_C.md`, Thursday 9 pm). This file holds only the part that is Track C's: the four problems that B81's own `safety5.md` (branch `claude/b-81-safety5`) and its pull requests #366 to #371 do not name. Each was read again on today's `main` and still holds there.

**No failing tests come with this file.** The readers' tests stood on a computer that is gone. Each line below says what a test has to show. Track C has not run anything tonight.

## The other four of Track C's eight

Mended or named by B81 already, so not repeated: the shot that stays deleted, binned or made a favourite elsewhere, for own photos and for copies between two rounds (#366, #367); and very likely the last shot of a moment after test build 363, since #367 looks at every own photo again after the update (Track C did not check that).

## 1. "Tick all" on Take a look ticks a labelled saying of faith

**What a person sees:** "Suvichar: Prarthana mein bahut shakti hoti hai" or "Quote of the day: Pray more worry less" stands among the sayings on Take a look. One tap on "Tick all" ticks it. That breaks the promise that faith is never picked, which stands on the first screen, in the store and on the website.

**Why:** since C49 such a saying is held at `_justNoTick` (75) by `_confidence` (`packages/engine/lib/src/rules/decision_rules.dart:548-552`). It then goes to Take a look at `:289` with the reason `quoteText` alone, and no devotional reason. `_wantsCarefulLook` (`packages/engine/lib/src/scan/scan_store.dart:1240-1249`) keeps out only `devotionalText`, so the careful look passes it and "Tick all" may take it.

**Sure** in the code, both phones. Worst of the four, because it is in today's file for Google and it breaks a promise in words.

**Mend, proposed:** give a saying held for faith `Reason.devotionalText` as well, or a confidence of 40 or less, so it stays on Take a look but out of "Tick all".

**Test to write:** a labelled saying of faith in Latin letters and one in English reach Take a look, and neither passes the careful look's filter.

## 2. A chain message of faith stands on "News, tips and messages"

**What a person sees:** a prayer chain with "share this with everyone" stands among the news, where "Tick all" for its year takes it.

**Why:** the news rules know faith only from the rule book's headings (`packages/engine/lib/src/news/news_rules.dart:159-161`, `_faith` at `:212`), not from the words C49 added for sayings ("pray", "faith", "grace", "angels", "kripa").

**Sure** for the rule, both phones.

**Mend, proposed:** let the news and the poster rules use C49's check (`speaksOfFaith` in `decision_rules.dart`).

**Test to write:** "Please pray for everyone tonight, share this with everyone" and "Uski kripa se sab hota hai, sabko bhejo" are no news.

## 3. After "Erase this app's data" or a reinstall, the last shot of a moment is offered as blurred (could cost a photo)

**What a person sees:** the shot the app had called "We would keep this one", whose other shots are still in the phone's bin, now stands on "Blurred or dark photos" as a photo that was always alone, and "Tick all" for its year takes it.

**Why:** what holds it back since B80 lives only in the database (`may_matter` and `moment` in `own_photo_store.dart`, read by `poorPhotos` in `own_photo_findings.dart:36-46`), and the erase deletes the database (`real_engine.dart:1004`). None of #366 to #371 touches the erase. B81's "Left as it is" names a last shot whose others went before the app was installed, which nobody can know; this one the phone's bin still shows.

**Possible** on a phone: the erase has to come within the bin's 30 days.

**Mend, proposed:** on Android, leave a blurred photo out of the year tap when a camera photo from the same minute is in the phone's bin; on the iPhone, keep a small note outside the database.

**Test to write:** three shots of a moment, two moved through the app, then an erase and a new search: the third is not in one tap on "Blurred or dark photos".

## 4. A tick from "Tick all" on Take a look outlives the careful look for people

**What a person sees:** rarely, a card ticked with "Tick all" goes on Move after a search running meanwhile found it changed, or found a larger copy that waits for the careful look again.

**Why:** when the careful look sends a smaller set of images that passed, `_lookCarefully` only stores it (`apps/app/lib/src/state/review_controller.dart:443-452`). `checkTicks` (`:510-530`) takes back ticks the engine no longer offers, but on Take a look it never asks whether the image still passed the careful look.

**Possible but rare**, both phones.

**Mend, proposed:** in `checkTicks` on Take a look, take back group ticks of images that are no longer in `_passed`. Ticks made with the person's own tap stay.

**Test to write:** tick all on a group of Take a look, then the careful look sends a set without one of them: that one loses its tick, a hand tick does not.
