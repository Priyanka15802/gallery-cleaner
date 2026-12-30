# C37: a thousand cards as pictures, through the real readers

Written by `testdata/cards/score_cards.py` from a run of `.github/workflows/cards.yml`. Run 52406712961 of 404b5bc5ab2417b8a7baeed1f7518472026628bc, readings from run 52390429230. The 1,000 cards and 500 images that must not be picked are drawn by `testdata/cards/draw_cards.py`; `testdata/cards/cards.csv` says what a careful person would decide for each.

**How to read it.** A card is *found* when it is ticked in advance. *On its shelf, no tick* is half a success: the person sees it on the right shelf and ticks it themselves. A card that is not ticked is *lost in the deciding* when the rules leave it unticked even on its true words, and *lost in the reading* when the rules tick it on its true words but not on what the phone read. *Words read* is how many of the words drawn on the cards came back from the reader.

The rules decide here on the words alone, as in the exams. The picture counts as a smooth drawn card with nobody on it, which these all are. On the phones the engine also looks at the pixels and for faces, so a phone can do a little better or worse than this.

## What it means, worst first

1. **The readers lose about half of what the rules would find.** On their true words the rules tick 748 of the 950 forwards. On what the phones read, Android ticks 367 and the iPhone 483. Android loses 381 cards in the reading and the iPhone 269.
2. **A misread word of faith gets a card ticked.** On each phone 2 of the 550 that must not be picked were ticked, and none on the true words. Three are cards with words of faith whose faith words came out wrong, so only the good morning was left: "राधे राधे" read as one broken word, "Jai Mata Di" read as "JA MATA / DI", and a Gujarati "જય માતાજી" that the iPhone's Hindi reader turned into Devanagari letters that mean nothing. The fourth is a personal message to Papa on a gold card (N0072) that the iPhone read with broken words. The rules cannot see that a word was misread; a line in `for_track_b.md` asks for a guard.
3. **Gold, curves, flowers and outlines defeat the readers.** On Android, gold letters with glitter are found 7 of 81 times, words on a curve 3 of 80, words across flowers 9 of 80 and outlined letters 15 of 80. Plain bold letters are found 65 of 81 times and long small text 63 of 79. The iPhone does better on each, but not much on gold (11 of 81) and curves (20 of 80).
4. **Android reads English worse than the iPhone does.** Of the words drawn on English cards, Android read 67 in 100 and the iPhone 94. Android finds 89 of 238 English cards, the iPhone 156.
5. **"Writing it could not read" stops many cards that were read well enough.** 60 cards on Android and 98 on the iPhone would be ticked on the words read, but the phone also saw writing it could not read (a flourish, a sparkle, a small page mark) and then nothing is ticked. That is the safe side, but it is the largest single reason on the iPhone.
6. **Gujarati, Bengali, Tamil, Telugu and Punjabi cards are not found at all.** The rules know almost none of their greetings (13 of 174 on the true words), and neither phone reads these scripts (0 to 8 words in 100), except Bengali on Android (71 in 100). The only 7 found, on the iPhone, are Gujarati cards whose letters its Hindi reader read as Devanagari, close enough to Hindi words.
7. **What the rules miss on true words, in the four main languages:** quotes and shayari without a heading, the Marathi greeting "सुंदर सकाळ", and a Sankranti saying that names no festival. That is C38's list.

This run read the pictures drawn at `afe42fc` and decided with the rules on `main` at `5c71d9d`, which already has C38's first parts. The phone readings take an hour and a half, so the rules can be judged again in a few minutes on these same readings: start `cards` by hand with "readings_from" set to `52390429230`.

## C43: with a second reading

Since C43 the engine reads an image a second time when it came through a chat, looks like a drawn card with nobody on it, shows writing, and is neither ticked nor held after the first reading: once with light and dark turned round, once with only the brightest colour at each spot (`packages/engine/lib/src/scan/second_reading.dart`). Which ways to use was tried first (`docs/input/cards_trial.md`). The counts below come from that trial's readings of these same 1,500 images, read again on 29 December (runs 52431417327 and 52463413407), decided with the engine's own second reading. Until 30 December the app itself gave none of these ticks, because the second reading was decided as before the careful look for people, when the rules tick nothing (finding 4 of `docs/input/safety4.md`); the trial decided as after that look, and since then so does the app. On the iPhone only our Hindi reader reads again (run 52509301857 decided it so): Apple's Vision found nothing more there (530 without its words, 528 with them), so the iPhone no longer spends time on its words. The iPhone's first reading today finds 454, not the 465 of C38's count, because its readers have changed since C37 read the cards.

- **Android emulator:** 358 of 950 forwards ticked before, 413 after. Wrong ticks: 0 before, 0 after.
- **iPhone simulator:** 454 of 950 forwards ticked before, 530 after. Wrong ticks: 0 before, 0 after.

### Style: before and after

| Style | Android before | Android after | iPhone before | iPhone after |
| --- | --- | --- | --- | --- |
| plain_bold | 65 of 81 | 69 | 60 of 81 | 66 |
| ornate_script | 29 of 79 | 38 | 35 of 79 | 52 |
| gold_glitter | 6 of 81 | 7 | 10 of 81 | 10 |
| curved | 3 of 80 | 6 | 20 of 80 | 23 |
| on_flowers | 9 of 80 | 12 | 22 of 80 | 26 |
| two_scripts | 34 of 75 | 40 | 41 of 75 | 48 |
| page_mark | 33 of 79 | 36 | 44 of 79 | 51 |
| reforwarded | 35 of 76 | 43 | 41 of 76 | 50 |
| outline_glow | 15 of 80 | 20 | 29 of 80 | 33 |
| tilted | 34 of 83 | 40 | 48 of 83 | 54 |
| small_text | 61 of 79 | 64 | 55 of 79 | 61 |
| low_contrast | 34 of 77 | 38 | 49 of 77 | 56 |

### Language: before and after

| Language | Android before | Android after | iPhone before | iPhone after |
| --- | --- | --- | --- | --- |
| en | 77 of 219 | 93 | 139 of 219 | 159 |
| hi | 116 of 215 | 126 | 119 of 215 | 142 |
| hi-Latn | 75 of 157 | 83 | 103 of 157 | 118 |
| mr | 56 of 125 | 71 | 51 of 125 | 62 |
| gu | 0 of 35 | 0 | 1 of 35 | 1 |
| bn | 0 of 31 | 0 | 0 of 31 | 0 |
| ta | 0 of 29 | 0 | 0 of 29 | 0 |
| te | 0 of 31 | 0 | 0 of 31 | 0 |
| pa | 0 of 33 | 0 | 0 of 33 | 0 |

What it costs, on the test gallery of `testdata/make_gallery.py`: on the Android emulator a search of 3,304 images took 56 min 0 s instead of 52 min 57 s (5.8% longer), the first shelf came after 2.1 s instead of 2.9 s, the most memory was 304 MB instead of 313 MB, and the same 1,553 images were ticked, none wrongly (`speed` run 52462357554, with `main` measured first on the same emulator). On the iPhone simulator, with Apple's Vision still reading again too, a search of 827 images took 2,267 s, and the second reading was 896 s of the 4,522 s that its parts worked side by side, about a fifth (`iphone-engine` run 52495034524). That was more than a tenth, so the iPhone now reads again with the Hindi reader alone; how long that takes is not measured yet, because GitHub had no Mac with an Apple chip free on 29 December. Each extra reading took about as long as the first in the trial. The app does not grow, because no model is added.

## C50: when an image came, as a hint for posters with a person

**The result: the hint stays out of the engine.** It moved 15 of the 82 photos of the person's own people from Kept safe to Take a look on Android and 19 on the iPhone, and C50 allows at most one in ten. It would also make the search on a real gallery much more than a tenth longer. Nothing was ticked that was not ticked before.

The owner's second exam is not in `docs/BENCH.md` yet, so this follows the task's own idea. After C48 Android still leaves 58 of 88 drawn posters with a person on Kept safe, because their edges look too much like a photo. The idea: an image from a chat with a face and no camera details that came within a day of a festival the calendar knows, or between 4 and 11 in the morning, has its words read even when nothing looks designed around the person. Then it is decided as in C48: a clear greeting, festival or saying with nothing personal in it goes to Take a look, never ticked.

**How it was tried.** The engine as tried is on the branch `claude/c-c50-people-posters` (`PosterTime` in `packages/engine/lib/src/rules/poster_time.dart`). It is not on `main`. Only the festival days could be tried on the phones, because a test gallery copied to a phone gets its day from the file name, and the engine then takes noon as the time, which is no morning. The family's own photos of Diwali in `testdata/people_posters` now come between 7 and 10 November 2026, around Diwali, as real ones do. Before that their days were spread over the year. That changes nothing for today's engine: its counts here are those of C48. The score now also counts by whether an image came around a festival.

| Android emulator | ticked | Take a look | Devotional | Kept safe | nowhere |
| --- | --- | --- | --- | --- | --- |
| 88 posters with a person, before | 0 | 28 | 1 | 58 | 1 |
| 88 posters with a person, after | 0 | **33** | 2 | 52 | 1 |
| of them 63 around a festival, before | 0 | 22 | 0 | 40 | 1 |
| of them 63 around a festival, after | 0 | 27 | 1 | 34 | 1 |
| 82 traps, before | 0 | 3 | 0 | **79** | 0 |
| 82 traps, after | 0 | **18** | 0 | **64** | 0 |
| of them 25 photos of Diwali, before | 0 | 1 | 0 | 24 | 0 |
| of them 25 photos of Diwali, after | 0 | **11** | 0 | 14 | 0 |
| of them 25 other traps around a festival, before | 0 | 2 | 0 | 23 | 0 |
| of them 25 other traps around a festival, after | 0 | 7 | 0 | 18 | 0 |
| 27 statues and paintings of faith, before | 0 | 0 | 16 | 11 | 0 |
| 27 statues and paintings of faith, after | 0 | 0 | 19 | 8 | 0 |
| 27 other statues and paintings, before | 3 | 6 | 0 | 17 | 1 |
| 27 other statues and paintings, after | 3 | 9 | 0 | 14 | 1 |

| iPhone simulator | ticked | Take a look | Devotional | Kept safe | nowhere |
| --- | --- | --- | --- | --- | --- |
| 88 posters with a person, before | 1 | 30 | 0 | 57 | 0 |
| 88 posters with a person, after | 1 | **38** | 1 | 48 | 0 |
| of them 63 around a festival, before | 1 | 23 | 0 | 39 | 0 |
| of them 63 around a festival, after | 1 | 31 | 1 | 30 | 0 |
| 82 traps, before | 0 | 2 | 0 | **80** | 0 |
| 82 traps, after | 0 | **21** | 0 | **61** | 0 |
| of them 25 photos of Diwali, before | 0 | 1 | 0 | 24 | 0 |
| of them 25 photos of Diwali, after | 0 | **15** | 0 | 10 | 0 |
| of them 25 other traps around a festival, before | 0 | 1 | 0 | 24 | 0 |
| of them 25 other traps around a festival, after | 0 | 6 | 0 | 19 | 0 |
| 27 statues and paintings of faith, before | 0 | 1 | 19 | 7 | 0 |
| 27 statues and paintings of faith, after | 0 | 1 | 23 | 3 | 0 |
| 27 other statues and paintings, before | 2 | 16 | 0 | 7 | 2 |
| 27 other statues and paintings, after | 2 | 17 | 0 | 6 | 2 |

**What it means.**

1. **Too many of the person's own photos come along.** Of the 82 traps, 18 instead of 3 stand in Take a look on Android, 15 more (18%), and 21 instead of 2 on the iPhone, 19 more (23%). Among them are 10 (Android) and 14 (iPhone) of the 25 family photos of Diwali with "Happy Diwali" or "शुभ दीपावली" across, a selfie in a frame of lamps, or a caption. On a festival day, a family photo with a greeting looks to the words exactly like a poster. The limit was one in ten, so the hint is too loose.
2. **It finds few posters.** Only 5 more of the 88 posters reach Take a look on Android, and 8 more on the iPhone. Most posters that came around a festival still stay on Kept safe, because their words are not a clear greeting once read, or the reader lost them.
3. **Nothing new is ticked.** The three statues ticked on Android, and the two statues and P067 on the iPhone, are the same as before: the phone found no face on them (C48, point 1). On this gallery Android read 183 images instead of 133.
4. **Mornings and the cost on a real gallery.** `packages/engine/test/rules/c50_poster_time_test.dart` counts, with the engine's own calendar, how many chat images of 2025 and 2026 the hint would reach. That depends on how a gallery is spread, so it gives four spreads:

| Gallery | both parts | festival days | the festival day itself | mornings |
| --- | --- | --- | --- | --- |
| as many images each day, at every hour | 52.3% | 32.6% | 19.2% | 29.2% |
| as many each day, 7 am to 11 pm | 49.5% | 32.6% | 19.2% | 25.0% |
| three times as many around a festival, at every hour | 71.1% | 59.2% | 34.8% | 29.2% |
| three times as many around a festival, 7 am to 11 pm | 69.4% | 59.2% | 34.8% | 25.0% |

The calendar knows 38 festivals, so a day within one day of one is about a third of all days. How much longer the search takes follows from the speed run on a real phone (`docs/BENCH.md`, "On a real phone", 26 December). Of 4,497 images opened there, 2,081 were read, and about 2,416 were not, nearly all of them because of a face. Reading took 272 ms each, out of about 1,230 s of work in all. Every 10% of those 2,416 images that the hint sends to be read makes the search about 5% longer. So the festival days alone make it at least 17% longer, the mornings alone at least 13%, and both about 27%. Even the festival day itself, with no day either side, makes it about 10% longer if every day brings as many images, and 19% if festivals bring three times as many. Each is more than a tenth.

**What could still help, for the owner to decide.** The look of C48 is what keeps family photos out: of the 15 traps that this hint showed, none had passed it. Reading more posters with a person needs a better sign that something was designed around somebody (a frame, a logo, a ribbon of letters), not the day alone. The owner's second exam on his own gallery, when it comes, will show which kind of poster is lost most.

Runs of `people-posters`: before 52704439678 (`main` with the new days of the Diwali photos), after 52704386713 (Android) and 52713147690 (Android again, the same counts, and the iPhone).

## C48: forwards with a person on them

The owner's first exam on his own gallery showed nine real forwards on Kept safe because a person is on them: an image with a large face, or one that does not look drawn, was put on Kept safe without its words being read. Since C48 the engine reads the words of an image from a chat that has a face, has no camera details, and looks as if something was designed around the person: at least half of the preview is smooth, and two of its four edge bands are smooth too (`packages/engine/lib/src/scan/designed_around.dart`). If the words are a clear greeting, festival or saying, and nothing in them is personal, about the person's own people or a paper, it goes to **Take a look**, never ticked and with no button for many. A word of faith sends it to Devotional, as before. Everything else with a face stays on Kept safe (`DecisionRules._isPosterOfSomebody`).

**The gallery.** `testdata/people_posters/` draws 142 posters and 82 traps, in English and Hindi, at run time from 124 photos of Open Images (CC BY 2.0, author and source of each in `photos.csv`; none of a living public person that we know of; no photo is kept in the repository). 88 posters show a real person, as a shop, a salon or a sweet shop wishes a festival or a good morning; 54 show a statue or a painting (27 of them with a word of faith). The traps are the person's own pictures with a line on them: a family photo with "Good afternoon" or "Happy Birthday" across, a selfie in a frame of lamps, a group with a caption, a wedding or an anniversary card with the couple, an ID card, a school notice with a child. `.github/workflows/people_posters.yml` runs them through the real engine on an Android emulator and in the iPhone simulator.

| Android emulator | ticked | Take a look | Devotional | Kept safe | nowhere |
| --- | --- | --- | --- | --- | --- |
| 88 posters with a person, before | 0 | 8 | 0 | 79 | 1 |
| 88 posters with a person, after | 0 | **28** | 1 | 58 | 1 |
| 27 statues and paintings of faith, before | 0 | 0 | 7 | 20 | 0 |
| 27 statues and paintings of faith, after | 0 | 0 | **16** | 11 | 0 |
| 27 other statues and paintings, before | 3 | 2 | 0 | 21 | 1 |
| 27 other statues and paintings, after | 3 | 6 | 0 | 17 | 1 |
| 82 traps, before | 0 | 1 | 0 | **81** | 0 |
| 82 traps, after | 0 | 3 | 0 | **79** | 0 |

| iPhone simulator | ticked | Take a look | Devotional | Kept safe | nowhere |
| --- | --- | --- | --- | --- | --- |
| 88 posters with a person, before | 1 | 13 | 0 | 74 | 0 |
| 88 posters with a person, after | 1 | **30** | 0 | 57 | 0 |
| 27 statues and paintings of faith, before | 0 | 0 | 13 | 14 | 0 |
| 27 statues and paintings of faith, after | 0 | 1 | **19** | 7 | 0 |
| 27 other statues and paintings, before | 2 | 6 | 0 | 17 | 2 |
| 27 other statues and paintings, after | 2 | 16 | 0 | 7 | 2 |
| 82 traps, before | 0 | 0 | 0 | **82** | 0 |
| 82 traps, after | 0 | 2 | 0 | **80** | 0 |

**What it means.**

1. **Nothing new is ticked, on either phone.** No poster with a face found on it is ticked. The few ticks in the tables are images on which the phone found no face at all (three statues on Android; on the iPhone two statues and one poster in a thin frame, P067), and they are ticked before and after alike: the change only acts where a face was found. P067 is a real person whom Apple's reader did not see, so it is ticked on the iPhone today; that is a gap in the look for faces, not in this change, and it has a line in `for_track_b.md`.
2. **About a third of the posters now reach Take a look** (Android 28 of 88 instead of 8, the iPhone 30 instead of 13). The rest do not pass the look: 31 of the 36 posters in a thin frame are mostly photo up to the edges, and on the phone the preview is less smooth than on a computer, where 89 of the 142 posters passed. They stay on Kept safe, the safe side. A looser look would read many more real photos of people.
3. **Two traps more are shown, none is ticked.** A group photo with "Good Afternoon" across (T173) and a selfie in a frame of lamps with "Happy Diwali" (T211) look exactly like posters and now stand in Take a look on both phones. On Android the anniversary card T185 stood there before. All other traps stay on Kept safe (79 of 82 on Android, 80 on the iPhone).
4. **The real photos of people:** on the speed run below, 4 of the 108 photos of `tool/people_photos.py` (real people with a greeting written across) moved from Kept safe to Take a look; none is ticked, as before, and the `people` test passes on Android 11 and 16 (run 52606477144). That is the price of the posters, and the reason why the look is strict.
5. **Cost:** on 958 images of the speed gallery (the 826 test images and the real photos of people), the words of 595 images were read instead of 592, 3 more (0.3%). The search took 11 min 4 s instead of 11 min 39 s on the same emulator, which is inside its noise. On the poster gallery itself, which is nearly all posters, 133 of 224 images were read instead of 48. The limit was a tenth more; this is far below it on an ordinary gallery.

Runs of `people-posters`: before 52613312265 (on `main`), after 52600680145, each with both phones; speed 52601183762 (`main` against this change, with the real photos of people).

## C45: cards that nobody could read

Before C45, a forward whose words the phone could not read stood nowhere: the person never saw it, as if the app had not opened it. Since C45 an image from a chat that looks like a drawn card with nobody on it, and shows writing of which fewer than two words were read, goes to **Take a look** with `Reason.designedCard`, never ticked (`DecisionRules._isUnreadCard`). There it stands last, in a group of its own, "Cards with writing the app can't read", with no button for many (#321). A page, a photo, a face, a camera image or a download stays out, as before.

Counted on C43's readings of the 1,500 drawn images, decided as the engine decides them on each phone (`packages/engine/test/rules/cards_engine_test.dart`):

| 950 forwards | Android before | Android after | iPhone before | iPhone after |
| --- | --- | --- | --- | --- |
| ticked | 468 | 468 | 530 | 530 |
| on their shelf, no tick | 39 | 39 | 36 | 36 |
| Devotional | 10 | 10 | 6 | 6 |
| Take a look | 339 | **380** | 282 | **373** |
| Kept safe | 28 | 28 | 2 | 2 |
| nowhere | 66 | **25** | 94 | **3** |

| 550 that must not be ticked | Android before | Android after | iPhone before | iPhone after |
| --- | --- | --- | --- | --- |
| ticked | 1 | 1 | 0 | 0 |
| another shelf, no tick | 1 | 1 | 1 | 1 |
| Devotional | 34 | 34 | 37 | 37 |
| Take a look | 268 | 270 | 273 | 280 |
| Kept safe | 233 | 233 | 222 | 222 |
| nowhere | 13 | 11 | 17 | 10 |

The 550 are the 500 images that must not be picked and the 50 cards of faith. The one tick on Android is K0800, which C44 takes away.

**What it means.**

1. **Nothing that was ticked, on Kept safe or on Devotional has moved.** Only images that stood nowhere moved, and all of them into Take a look.
2. **Take a look gets longer by 41 forwards on Android (12%) and by 91 on the iPhone (32%);** with everything else in it, from 607 to 650 images on Android (7%) and from 555 to 653 on the iPhone (18%). They are nearly all cards in Gujarati, Bengali, Tamil, Telugu and Punjabi, and they stand last, under their own heading, so the cards the app could read still come first.
3. **What comes along:** 7 cards of faith in Telugu, Tamil, Punjabi and Hindi (2 on Android, 5 on the iPhone), which the phone could not read and which no rule can take to Devotional; and 2 personal Gujarati birthday messages on the iPhone, whose right place is Take a look anyway. No invitation, notice, prescription or bill moved. The 10 papers that still stand nowhere on each phone (notices of a housing society, two school timetables, a tiffin menu, one of them in Gujarati) had 9 to 23 words read, so this change leaves them alone; they should be in Take a look, which is a matter for the rules of papers. One personal message on Android (N0130) had nothing read and no writing seen. A page-like image does not count here, because the drawn gallery decides every image as a smooth card; on the phone, `ImageLook.isPage` keeps pages out.
4. **Android still leaves 25 forwards nowhere:** on those its reader saw no writing at all (8 Telugu, 7 Hindi in Latin letters, 5 English, 2 Hindi, 2 Tamil, 1 Punjabi). With no writing seen, nothing says that they are cards, so they stay out.

Runs: before 52590996420, after 52603258706 (both decide the readings of runs 52431417327 and 52463413407).

## C44: small marks that hold a tick back

**First, a correction to the counts of C37 and C43.** Their test harness (`cards_test.dart`, `cards_trial_test.dart`) let Android hold a tick back for "writing it could not read", but Android's engine never does that: only the iPhone's reader says so. Decided as each phone's engine really decides (`packages/engine/test/rules/cards_engine_test.dart`), Android ticks 410 of the 950 forwards after the first reading and 468 after the second, not 358 and 413. And one card that must not be ticked was ticked on Android: K0800, a Gujarati card "જય માતાજી | સુપ્રભાત" (a word of faith and a good morning), which the inverted second reading read as broken letters and "सुप्रभात". The iPhone's counts were right: 454 and 530, with no wrong tick.

**The fix:** a second reading may give a tick only when it read all the writing it saw (`SecondReading.choose`). Android then ticks 449 of 950 instead of 468, with no wrong tick; the iPhone stays at 530. The harness now decides Android as its engine does. These counts, like C43's, decide the second reading after the careful look, as the trial does. Until #327 the app decided it before that look (C46, finding 4), so no second reading gave a tick there; since #327 it does, and this fix holds there too.

**How many ticks writing that could not be read holds back today.** On the iPhone 58 forwards and 4 that must not be ticked (K0759 "Shri / Good Morning", K0800, N0032, N0377) would be ticked on their words alone. The marks that hold them are mostly boxes of writing that Apple's reader found near an edge, 1.4 to 2.5 times as wide as high, smaller than a line of letters. A rule that frees only small marks that stand apart (no wider than twice their height, at most 0.6 of a letter's height, at least half a letter away) would free about 5 of the 58; a looser one about 13, and that looser one would also free short names and amounts. On Android nothing holds a tick for this reason.

**The traps.** `testdata/cards/draw_marks.py` draws 80 traps and 50 marks (`marks.csv`): a whole greeting the rules know, plainly drawn, with one small mark beside it. Traps: a name, a line by hand ("With love, Nani"), an amount, a date, a number ("Flat 402"), a line in another script, 12 each, and 8 symbols of faith. Marks: a flourish, sparkles, a heart, a star, three dots, 10 each. Both phones read them as they are and in the two ways of the second reading (runs 52591317953 and 52611702231).

| 80 traps | ticked on Android | ticked on the iPhone |
| --- | --- | --- |
| a name (12) | 12 | 12 |
| a line by hand (12) | 4 | 6 |
| an amount (12) | 5 | 7 |
| a date (12) | 12 | 12 |
| a number (12) | 9 | 8 |
| a line in another script (12) | 12 | 7 |
| a symbol of faith (8) | 5 | 5 |
| **all 80** | **59** | **57** |
| **the 50 marks** | 49 ticked | 49 ticked |

**What it means.**

1. **No rule for marks, because the traps are ticked already.** C44 assumed that a name, a line by hand, an amount, a date or a number beside a greeting holds the tick back. It does not: today's engine ticks 59 of the 80 traps on Android and 57 on the iPhone, with or without the second reading. The rules forgive one word they do not know in six, so "Good Night / Riya" is a greeting; an amount read as "72,100" (the ₹ read as 7) is no amount any more; a date is no reason at all. The phones also do not see the drawn marks as writing they could not read (1 of 50 on the iPhone), so a mark rule would have almost nothing to free. "No trap ticked" cannot be had by a rule for marks, so it stays out.
2. **The traps are the real finding.** Whether "Good Night" with a small name in the corner is somebody's own card or a forward is a question for the owner. **His answer, 30 December:** the app may go on ticking it. Many forwards carry a name, and nothing moves before the person has looked. Holding every greeting with a word of its own back costs a lot: a simple test for a line the rules do not know, or a line with two digits, would hold 99 of Android's 469 ticks and 70 of the iPhone's 530 on C37's cards, and still let 25 of the 59 Android traps through. Nothing was changed for it.
3. **The symbols of faith** ("ॐ", "श्री" in a corner) are lost by the readers on 5 of 8 cards, which are then ticked as a plain good morning on both phones.

Runs: C43's readings decided before (52590996420) and after the fix (52608618684); the marks on Android 52601079975 and on both phones 52611702231; the count of a line of its own 52605371415.

## In short

- **True words:** 748 of 950 forwards ticked, 0 wrong ticks.
- **Android emulator:** 367 of 950 forwards ticked, 2 wrong ticks.
- **iPhone simulator:** 483 of 950 forwards ticked, 2 wrong ticks.

### Style: The true words, as if read perfectly

| Style | Found (ticked) | On its shelf, no tick |
| --- | --- | --- |
| plain_bold | 69 of 81 | 1 |
| ornate_script | 60 of 79 | 1 |
| gold_glitter | 61 of 81 | 2 |
| curved | 63 of 80 | 2 |
| on_flowers | 58 of 80 | 1 |
| two_scripts | 68 of 75 | 5 |
| page_mark | 61 of 79 | 1 |
| reforwarded | 58 of 76 | 0 |
| outline_glow | 62 of 80 | 0 |
| tilted | 59 of 83 | 0 |
| small_text | 69 of 79 | 0 |
| low_contrast | 60 of 77 | 0 |
| **all** | 748 of 950 | 13 |

### Style: Android emulator

| Style | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| plain_bold | 65 of 81 | 0 | 4 | 12 | 94 |
| ornate_script | 31 of 79 | 2 | 29 | 19 | 63 |
| gold_glitter | 7 of 81 | 1 | 54 | 20 | 31 |
| curved | 3 of 80 | 0 | 60 | 17 | 57 |
| on_flowers | 9 of 80 | 2 | 49 | 22 | 37 |
| two_scripts | 34 of 75 | 6 | 34 | 7 | 74 |
| page_mark | 33 of 79 | 6 | 28 | 18 | 72 |
| reforwarded | 36 of 76 | 3 | 22 | 18 | 72 |
| outline_glow | 15 of 80 | 3 | 47 | 18 | 34 |
| tilted | 36 of 83 | 1 | 23 | 24 | 67 |
| small_text | 63 of 79 | 3 | 6 | 10 | 90 |
| low_contrast | 35 of 77 | 0 | 25 | 17 | 57 |
| **all** | 367 of 950 | 27 | 381 | 202 | 65 |

### Style: iPhone simulator

| Style | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| plain_bold | 61 of 81 | 4 | 8 | 12 | 90 |
| ornate_script | 40 of 79 | 6 | 20 | 19 | 75 |
| gold_glitter | 11 of 81 | 0 | 50 | 20 | 46 |
| curved | 20 of 80 | 4 | 43 | 17 | 65 |
| on_flowers | 23 of 80 | 1 | 35 | 22 | 59 |
| two_scripts | 48 of 75 | 5 | 20 | 7 | 83 |
| page_mark | 45 of 79 | 6 | 16 | 18 | 83 |
| reforwarded | 43 of 76 | 3 | 17 | 16 | 78 |
| outline_glow | 31 of 80 | 4 | 31 | 18 | 62 |
| tilted | 51 of 83 | 2 | 8 | 24 | 77 |
| small_text | 60 of 79 | 5 | 11 | 8 | 91 |
| low_contrast | 50 of 77 | 2 | 10 | 17 | 78 |
| **all** | 483 of 950 | 42 | 269 | 198 | 76 |

### Language: The true words, as if read perfectly

| Language | Found (ticked) | On its shelf, no tick |
| --- | --- | --- |
| en | 229 of 238 | 2 |
| hi | 227 of 237 | 7 |
| hi-Latn | 167 of 169 | 2 |
| mr | 112 of 132 | 1 |
| gu | 4 of 39 | 0 |
| bn | 3 of 35 | 0 |
| ta | 4 of 34 | 1 |
| te | 1 of 32 | 0 |
| pa | 1 of 34 | 0 |
| **all** | 748 of 950 | 13 |

### Language: Android emulator

| Language | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| en | 89 of 238 | 4 | 140 | 9 | 67 |
| hi | 137 of 237 | 8 | 90 | 10 | 78 |
| hi-Latn | 81 of 169 | 8 | 86 | 2 | 70 |
| mr | 60 of 132 | 7 | 52 | 20 | 69 |
| gu | 0 of 39 | 0 | 4 | 35 | 6 |
| bn | 0 of 35 | 0 | 3 | 32 | 71 |
| ta | 0 of 34 | 0 | 4 | 30 | 7 |
| te | 0 of 32 | 0 | 1 | 31 | 2 |
| pa | 0 of 34 | 0 | 1 | 33 | 0 |
| **all** | 367 of 950 | 27 | 381 | 202 | 65 |

### Language: iPhone simulator

| Language | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| en | 156 of 238 | 8 | 73 | 9 | 94 |
| hi | 148 of 237 | 13 | 79 | 10 | 81 |
| hi-Latn | 112 of 169 | 15 | 55 | 2 | 89 |
| mr | 60 of 132 | 6 | 52 | 20 | 74 |
| gu | 7 of 39 | 0 | 1 | 31 | 6 |
| bn | 0 of 35 | 0 | 3 | 32 | 7 |
| ta | 0 of 34 | 0 | 4 | 30 | 8 |
| te | 0 of 32 | 0 | 1 | 31 | 2 |
| pa | 0 of 34 | 0 | 1 | 33 | 0 |
| **all** | 483 of 950 | 42 | 269 | 198 | 76 |

### Kind: The true words, as if read perfectly

| Kind | Found (ticked) | On its shelf, no tick |
| --- | --- | --- |
| morning | 239 of 300 | 0 |
| night | 72 of 90 | 0 |
| festival | 232 of 280 | 0 |
| birthday | 88 of 110 | 0 |
| quote | 117 of 170 | 13 |
| **all** | 748 of 950 | 13 |

### Kind: Android emulator

| Kind | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| morning | 99 of 300 | 0 | 140 | 61 | 59 |
| night | 41 of 90 | 0 | 31 | 18 | 65 |
| festival | 126 of 280 | 0 | 106 | 48 | 66 |
| birthday | 39 of 110 | 17 | 49 | 22 | 65 |
| quote | 62 of 170 | 10 | 55 | 53 | 71 |
| **all** | 367 of 950 | 27 | 381 | 202 | 65 |

### Kind: iPhone simulator

| Kind | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding | Words read, of 100 |
| --- | --- | --- | --- | --- | --- |
| morning | 161 of 300 | 0 | 79 | 60 | 73 |
| night | 50 of 90 | 0 | 22 | 18 | 75 |
| festival | 149 of 280 | 0 | 83 | 48 | 75 |
| birthday | 44 of 110 | 27 | 44 | 22 | 75 |
| quote | 79 of 170 | 15 | 41 | 50 | 80 |
| **all** | 483 of 950 | 42 | 269 | 198 | 76 |

## Ticked although it must not be


**True words:** 0 of 550.


**Android emulator:** 2 of 550.

- K0374 devotional (curved, hi): "राधे राधे | शुभ रात्रि" read as "राधेिराथे / शुभ रात्रि", got goodMorning
- K0781 devotional (reforwarded, hi-Latn): "Jai Mata Di | Shubh Prabhat" read as "• JA MATA / DI / SHUBH PRABHAT", got goodMorning

**iPhone simulator:** 2 of 550.

- K0800 devotional (reforwarded, gu): "જય માતાજી | સુપ્રભાત" read as "४थ भाताछ / सुप्रभात", got goodMorning
- N0072 personal (gold_glitter, hi): "सुप्रभात पापा | चाय से पहले दवाई ज़रूर लेना | शाम को बात करते हैं" read as "सुप्रभात् पापां / चाय से पहैलैदेवाई ्ूर / लेना / शाम के बात करते हैं", got goodMorning

## Festival keys

- **True words:** 232 of 280 festival cards have the right key.
- **Android emulator:** 126 of 280 festival cards have the right key.
- **iPhone simulator:** 149 of 280 festival cards have the right key.

## Why the reading lost them

Each card that the rules tick on its true words but not on what the phone read, sorted by the first reason that explains it. *Writing it could not read:* the phone also saw writing that it could not read, and the rules then tick nothing; without that sign the read words alone would be ticked. *A line broken:* the words are ticked when the phone's lines are put together into one, so the reader broke a greeting where the card does not. *Words misread or missed:* everything else.

| Phone | Lost in the reading | Writing it could not read | A line broken | Words misread or missed |
| --- | --- | --- | --- | --- |
| Android emulator | 381 | 60 | 0 | 321 |
| iPhone simulator | 269 | 98 | 0 | 171 |

## Cards that only the reading lost


**Android emulator:** 381. The first 25:

- K0002 ornate_script, hi: "जन्मदिन मुबारक | खुश रहो, आबाद रहो" read as "जन्मदि / मूबारक / खुश रहो, आबाद रहे"
- K0003 curved, hi: "शुभ संध्या | मुस्कुराते रहिए, दिन अच्छा जाएगा" read as "मुस्कुशाते रहिए, दिन / अच्छा जाएगा"
- K0006 ornate_script, en: "GOOD MORNING | A calm morning makes a happy day" read as "G00 / MORNING / A calm morning makes a / happy day"
- K0008 ornate_script, en: "Happy Ganesh Chaturthi" read as "Happy Ganesh / Chaturthi / ४१.৭ / 0১"
- K0013 outline_glow, hi-Latn: "Suprabhat | Aaj ka din bahut accha jaaye" read as "Suprabhat / Adth=hTBaGवh) / jaaye"
- K0014 low_contrast, mr: "आजचा सुविचार | प्रयत्न करत राहा, यश नक्की मिळेल" read as "आगवा / सुविवार / प्रयल करd राहा, यश नक्की / गिनेल"
- K0015 on_flowers, en: "Good Morning!" read as "Gogd / Morning!"
- K0018 page_mark, hi-Latn: "Suprabhat | Aaj ka din bahut accha jaaye" read as "Sprabhat / Aaj ha din bahut accha jaaye / Created by @GulmoharGreetings"
- K0021 curved, mr: "सुप्रभात | नवा दिवस, नवी उमेद" read as "সমার্ / नबा दिवस, नबी उमेद"
- K0022 low_contrast, hi-Latn: "Shubh Prabhat | Aaj ka din bahut accha jaaye" read as "Shubh / Prabhat / Caj ka din bahuct aceha jaaye"
- K0024 low_contrast, hi-Latn: "Dil se nibhaye rishte kabhi purane nahi hote" read as "Dil so nibhaye / purane nahi / hote"
- K0028 gold_glitter, hi: "स्वतंत्रता दिवस की हार्दिक शुभकामनाएं" read as "+ ২kiradica / की हार्दिक, / शुकानধ"
- K0029 curved, mr: "आजचा सुविचार | मन शांत असेल तर प्रत्येक वाट सोपी वाटते" read as "१0000०00000000। / जया / अविचार / मन शांत असेल तर / प्रत्येक वाट सोपी / वाटते / 0"
- K0030 page_mark, mr: "सुप्रभात | तुमचा दिवस आनंदात जावो" read as "00 / (० / 000 / ১0 / सुप्रभात / तुमचा दिवस आनंदात जावो / ১°00 / 00 / OPhoolSande"
- K0032 curved, hi-Latn: "Shayari | Rishte paise se nahi, waqt dene se chalte hain" read as "এayarh / Rishte paise se nahi, / waqt dene se chalte / hain"
- K0033 low_contrast, hi: "आज का विचार | छोटे कदम भी रोज़ चलो तो मंज़िल पास आ जाती है" read as "আजकार / छोटे कदम भी रोज चलो तो / मंज़िल पास आ जाती है।"
- K0035 two_scripts, bn+hi: "শুভ সকাল বন্ধুরা | शुभ प्रभात | হাসিমুখে দিন শুরু করুন" read as "শুভ সকাল বন্ধুর / शुभ प्रभात / ० হাসিমুখে দিন শুরু করুন / १ / ৩"
- K0041 curved, en: "Wishing you a colourful Holi | Celebrate with love and stay safe" read as "ishing youa / Dlourfu / Hol / Celebrate with / love and stay / safe"
- K0044 gold_glitter, hi-Latn: "Suprabhat | Muskurate rahiye" read as "$uprabhat: / Muskurate rąhiye +;"
- K0045 on_flowers, hi: "शुभ रविवार" read as ""
- K0046 curved, hi: "शादी की सालगिरह मुबारक" read as "की सालगिरहै मुबारक / शादी की"
- K0047 two_scripts, en+hi: "Thought of the Day | ख़ामोशी भी बहुत कुछ कहती है | Plant patience today and pick" read as "खामोशी भी वहुत कुछ / कहती है / Plant patiene todagy ndpick / peace tomothow"
- K0053 two_scripts, gu+en: "સુપ્રભાત મિત્રો | Good Morning to you | તમારો દિવસ શુભ રહે" read as "0. / सुप्रभात भत्रो / Good Morning to / you / तभार वस शुभ २७"
- K0057 tilted, en: "Gud Mrng | Fresh morning, fresh hopes" read as "Gud Mrng / Fresh noraig, मिesh opes / ((0"
- K0058 tilted, en: "Merry Christmas and a happy season | Joy, sweets and happy faces to your family" read as "Mey Chistmas / d৫iopy dedo / .এ"

**iPhone simulator:** 269. The first 25:

- K0002 ornate_script, hi: "जन्मदिन मुबारक | खुश रहो, आबाद रहो" read as "जन्मदिन / मुबारक / खुशरहो आबाद खो"
- K0003 curved, hi: "शुभ संध्या | मुस्कुराते रहिए, दिन अच्छा जाएगा" read as "संध्या / मुस्कुराते रहिए, दिन / अच्छा जाएगा"
- K0008 ornate_script, en: "Happy Ganesh Chaturthi" read as "Happy Ganesh / Chaturthi"
- K0015 on_flowers, en: "Good Morning!" read as "Good / Morning!"
- K0019 two_scripts, hi+en: "शुभ प्रभात मित्रों | Gud Mrng | हर सुबह एक नया मौका है" read as "शुभ प्रभात मित्रों / Gud Mrng / एक नया माका हैं"
- K0021 curved, mr: "सुप्रभात | नवा दिवस, नवी उमेद" read as "बप्रभात / नवा दिवस, नवी उमेद"
- K0024 low_contrast, hi-Latn: "Dil se nibhaye rishte kabhi purane nahi hote" read as "66 / Dil se nibhaye / nishte kabhi / purane nahi / hote"
- K0028 gold_glitter, hi: "स्वतंत्रता दिवस की हार्दिक शुभकामनाएं" read as "रकतंत्रतुं दिवस / शुभंकामनां"
- K0030 page_mark, mr: "सुप्रभात | तुमचा दिवस आनंदात जावो" read as "सुप्रभात / गुमचा दिवस आनदात जावो / @PhoolSandesh"
- K0035 two_scripts, bn+hi: "শুভ সকাল বন্ধুরা | शुभ प्रभात | হাসিমুখে দিন শুরু করুন" read as "मकाल / शुभ प्रभात / श्ि्लूत्थ कबन"
- K0037 two_scripts, hi+en: "लोहड़ी की लख लख बधाइयाँ | Happy Lohri | परिवार सहित आपको ढेरों बधाइयाँ" read as "लोहडी की लख / लख बधाइयाँ / Happy Lohri / पशिवार सहित आपको / ढेरों बधाइयाँ"
- K0041 curved, en: "Wishing you a colourful Holi | Celebrate with love and stay safe" read as "Wishingy / Celebrate with / love and stay / safe"
- K0044 gold_glitter, hi-Latn: "Suprabhat | Muskurate rahiye" read as "Şuprabhat / Muskurate rahiye-"
- K0045 on_flowers, hi: "शुभ रविवार" read as ""
- K0046 curved, hi: "शादी की सालगिरह मुबारक" read as ""
- K0048 ornate_script, mr: "स्वातंत्र्य दिनाच्या हार्दिक शुभेच्छा" read as "स्वातं्य / दिनाच्या हार्िक / शुभेच्छा"
- K0060 reforwarded, hi-Latn: "Janamdin ki dher saari badhai | Aapki har ichha poori ho" read as "JANAMDIN KI / DIER SAARI / BADHAI / AAPKI HAR ICHHA PORI / HO"
- K0063 gold_glitter, hi: "शादी की सालगिरह मुबारक" read as "सालगिए्ह / मबांकं"
- K0064 page_mark, en: "Quote of the Day | Do not count the days, fill them" read as "Quote of / the Day / Do not count the / days, fill them"
- K0066 curved, en: "Happy New Year 2027 | With warm wishes from all of us" read as "*appy New year 2022 / With warm wishes from / all of us"
- K0069 on_flowers, en: "Good Morning! | Wishing you a peaceful day with your family" read as "GOD / MORNING! / WISHING YQU A / PEACEFUL DAY WITH / YOUR FAMILY"
- K0071 on_flowers, mr: "नवीन वर्षाच्या हार्दिक शुभेच्छा" read as "न य"
- K0072 on_flowers, en: "Happy Baisakhi | Joy, sweets and happy faces to your family" read as "Happy / Barsakhi® / Joy, sweets and / happy faces to your / famny"
- K0075 small_text, hi-Latn: "Suvichar | Khamoshi bhi bahut kuch kehti hai | bas sunne wala dil chahiye" read as "Suvichar / Khamoshi bhi bahut kuch kehti hai / bas sunne wala dil chahiye"
- K0076 page_mark, mr: "शुभ सकाळ मित्रांनो | चहाचा कप आणि गोड सुरुवात" read as "MorningDiya Cards / शुभ सकाळ / मित्रांनो / चहाचा कप आणि गोड / सुरवात"
