# C43: a second reading, tried in six cheap ways

Written by `testdata/cards/score_trial.py` from a run of `.github/workflows/cards_trial.yml`. Run 52473218076 of eedae62, readings from runs 52431417327 and 52463413407 (the iPhone's first reading only came in the second).

The 1,000 drawn cards and 500 images that must not be picked of C37 (`testdata/cards`) were read again by both phones, each time prepared in one way (`testdata/cards/prepare_ways.py`). Nothing in the app was changed for this. *First* is today's reading alone. *With a second reading* means: the image is ticked when the first or the second reading is ticked by the same rules, and nothing in either reading, nor in their words together, holds the tick (a paper, a word of faith, a name, a message, a face, the person's choice, a joke, everyday paper words). *On all words together* is stricter: all the words of both readings must be ticked together, with the writing that either could not read. *Asked for* counts the images a second reading would be asked for: from a chat, writing seen, and neither ticked nor held after the first. *Read time* is the time of one reading on the emulator or simulator, which is slower than a phone; the second reading costs it only for the images asked for.

## What it means, worst first

1. **Both phones gain most from the same two cheap ways, one after the other:** light turned to dark, then only the brightest colour at each spot. Android finds 413 of 950 forwards instead of 358 (+55), the iPhone 528 instead of 454 (+74). Neither ticks anything wrongly, and no first tick is lost. The engine now reads again in just these two ways (`packages/engine/lib/src/scan/second_reading.dart`).
2. **Android's reader for Latin letters would find a little more, but costs memory.** With light turned to dark it finds 427 (+69). In a search of 3,304 images on the emulator it raised the most memory from 312 to 438 MB (`speed` run 52446567201), so the engine does without it. It would add only about 90 KB to the app.
3. **Gold glitter and curves stay hard.** The second reading helps ornate, reforwarded, outlined and tilted cards most, but gold glitter goes only from 6 to 7 of 81 on Android and from 10 to 11 on the iPhone.
4. **Two ways tick a word of faith on the iPhone.** Grey and twice as large each tick K0759, "Jai Shri Krishna" above "Good Morning" on a curve, because they read the greeting and lose the faith words. Brightest and dark turned light do not.
5. **Deciding on all words of both readings together finds little** (+5 to +10), because the broken words and the "writing it could not read" of the first reading stay with it. So a second reading counts by itself, by the same rules, and what holds a tick in either reading or in their words together still holds it.
6. **Each extra reading takes about as long as the first,** 0.4 s on the emulator and 1.9 s in the simulator, but only for the images it is asked for. Here 623 and 564 of 1,500 are asked for, because nearly all are drawn cards from a chat; on the test gallery the whole search took longer by the amount in `cards_result.md`.


## Android emulator

**First reading:** 358 of 950 forwards ticked, 0 wrongly. Read time 381 ms. A second reading would be asked for 623 of 1500 images.

| Second reading | Found | More than first | Wrong ticks | Ticks taken back | Alone it finds | On all words together | Read time, ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| light turned to dark + Android's reader for Latin letters | 427 | +69 | 0 | 0 |  | 368 (0 wrong) | 675 |
| only the brightest colour at each spot + Android's reader for Latin letters | 424 | +66 | 0 | 0 |  | 362 (0 wrong) | 735 |
| grey, contrast stretched + Android's reader for Latin letters | 423 | +65 | 0 | 0 |  | 366 (0 wrong) | 947 |
| twice as large + Android's reader for Latin letters | 417 | +59 | 0 | 0 |  | 366 (0 wrong) | 776 |
| Android's reader for Latin letters + black and white by the light around each spot | 416 | +58 | 0 | 0 |  | 363 (0 wrong) | 776 |
| only the brightest colour at each spot + light turned to dark | 413 | +55 | 0 | 0 |  | 363 (0 wrong) | 722 |
| grey, contrast stretched + light turned to dark | 413 | +55 | 0 | 0 |  | 364 (0 wrong) | 934 |
| only the brightest colour at each spot + twice as large | 409 | +51 | 0 | 0 |  | 362 (0 wrong) | 823 |
| light turned to dark + twice as large | 408 | +50 | 0 | 0 |  | 367 (0 wrong) | 763 |
| light turned to dark + black and white by the light around each spot | 407 | +49 | 0 | 0 |  | 365 (0 wrong) | 763 |
| only the brightest colour at each spot + grey, contrast stretched | 407 | +49 | 0 | 0 |  | 361 (0 wrong) | 994 |
| grey, contrast stretched + twice as large | 406 | +48 | 0 | 0 |  | 365 (0 wrong) | 1035 |
| grey, contrast stretched + black and white by the light around each spot | 403 | +45 | 0 | 0 |  | 363 (0 wrong) | 1035 |
| Android's reader for Latin letters | 401 | +43 | 0 | 0 | 222 | 361 (0 wrong) | 344 |
| only the brightest colour at each spot + black and white by the light around each spot | 400 | +42 | 0 | 0 |  | 361 (0 wrong) | 823 |
| twice as large + black and white by the light around each spot | 400 | +42 | 0 | 0 |  | 366 (0 wrong) | 864 |
| light turned to dark | 397 | +39 | 0 | 0 | 345 | 366 (0 wrong) | 331 |
| only the brightest colour at each spot | 392 | +34 | 0 | 0 | 340 | 361 (0 wrong) | 391 |
| grey, contrast stretched | 390 | +32 | 0 | 0 | 348 | 363 (0 wrong) | 603 |
| twice as large | 387 | +29 | 0 | 0 | 341 | 366 (0 wrong) | 432 |
| black and white by the light around each spot | 381 | +23 | 0 | 0 | 226 | 363 (0 wrong) | 432 |

Where the engine's second reading, only the brightest colour at each spot + light turned to dark, wins, by style:

| Style | First | With it |
| --- | --- | --- |
| plain_bold | 65 of 81 | 69 |
| ornate_script | 29 of 79 | 38 |
| gold_glitter | 6 of 81 | 7 |
| curved | 3 of 80 | 6 |
| on_flowers | 9 of 80 | 12 |
| two_scripts | 34 of 75 | 40 |
| page_mark | 33 of 79 | 36 |
| reforwarded | 35 of 76 | 43 |
| outline_glow | 15 of 80 | 20 |
| tilted | 34 of 83 | 40 |
| small_text | 61 of 79 | 64 |
| low_contrast | 34 of 77 | 38 |

## iPhone simulator

**First reading:** 454 of 950 forwards ticked, 0 wrongly. Read time 1888 ms. A second reading would be asked for 564 of 1500 images.

| Second reading | Found | More than first | Wrong ticks | Ticks taken back | Alone it finds | On all words together | Read time, ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| only the brightest colour at each spot + grey, contrast stretched | 537 | +83 | 1 (K0759) | 0 |  | 461 (0 wrong) | 3915 |
| only the brightest colour at each spot + twice as large | 532 | +78 | 1 (K0759) | 0 |  | 465 (0 wrong) | 4543 |
| only the brightest colour at each spot + light turned to dark | 528 | +74 | 0 | 0 |  | 461 (0 wrong) | 3879 |
| grey, contrast stretched + black and white by the light around each spot | 528 | +74 | 1 (K0759) | 0 |  | 458 (0 wrong) | 3624 |
| grey, contrast stretched + twice as large | 526 | +72 | 1 (K0759) | 0 |  | 466 (0 wrong) | 4246 |
| only the brightest colour at each spot + black and white by the light around each spot | 523 | +69 | 0 | 0 |  | 459 (0 wrong) | 3921 |
| grey, contrast stretched + light turned to dark | 523 | +69 | 1 (K0759) | 0 |  | 462 (0 wrong) | 3582 |
| twice as large + black and white by the light around each spot | 516 | +62 | 1 (K0759) | 0 |  | 461 (0 wrong) | 4252 |
| light turned to dark + black and white by the light around each spot | 515 | +61 | 0 | 0 |  | 458 (0 wrong) | 3588 |
| only the brightest colour at each spot | 514 | +60 | 0 | 0 | 435 | 460 (0 wrong) | 2106 |
| grey, contrast stretched | 512 | +58 | 1 (K0759) | 0 | 463 | 460 (0 wrong) | 1809 |
| light turned to dark + twice as large | 512 | +58 | 1 (K0759) | 0 |  | 466 (0 wrong) | 4210 |
| light turned to dark | 495 | +41 | 0 | 0 | 440 | 461 (0 wrong) | 1773 |
| twice as large | 491 | +37 | 1 (K0759) | 0 | 455 | 464 (0 wrong) | 2437 |
| black and white by the light around each spot | 489 | +35 | 0 | 0 | 297 | 457 (0 wrong) | 1815 |

Where the engine's second reading, only the brightest colour at each spot + light turned to dark, wins, by style:

| Style | First | With it |
| --- | --- | --- |
| plain_bold | 60 of 81 | 65 |
| ornate_script | 35 of 79 | 48 |
| gold_glitter | 10 of 81 | 11 |
| curved | 20 of 80 | 23 |
| on_flowers | 22 of 80 | 28 |
| two_scripts | 41 of 75 | 47 |
| page_mark | 44 of 79 | 51 |
| reforwarded | 41 of 76 | 50 |
| outline_glow | 29 of 80 | 34 |
| tilted | 48 of 83 | 54 |
| small_text | 55 of 79 | 61 |
| low_contrast | 49 of 77 | 56 |

