# How fast the scan is

The numbers that count come from a real phone. The first ones are from 26 December 2026. Emulator numbers only show which part is slow and whether a change helps, so never quote them as the app's speed.

## On a real phone

| Target (PRODUCT.md) | Pixel 10, Android 17, build 7f55d28 | Met |
| --- | --- | --- |
| First shelf within 10 seconds | 14.7 s | no |
| 3,000 WhatsApp images read within 5 minutes | 7 min 20 s | no |
| The screen stays smooth | 2 of 37,070 frames late, the slowest 59 ms | yes |
| 10,000 images without a crash, under 300 MB | 406 MB after 6,224 images, no crash, then stopped by hand | no |

The whole report, 26 December 2026:

```
Speed run on Google Pixel 10, Android 17 (API 37)
Release build, 8 processors
Ended: cancelled, 6224 of 32896 after 10 min 19 s
32896 images: 27134 from WhatsApp, 1706 from the camera
First shelf: 14.7 s (target 10 s)
First ticked image: 35.5 s
First 50 ticked images: none
3000 chat images read after 7 min 20 s (target 5 min)
Most memory: 406.3 MB (target 300 MB)
Screen: 37070 frames, 2 late, slowest 59 ms
Reading words with 1 at once: 199 ms per image
Reading words with 2 at once: 164 ms per image
Reading words with 3 at once: 170 ms per image
Time spent, several images at once:
  save a page of the list: 66 times, 63.7 ms each
  compare a file of equal size: 4885 times, 5.6 ms each
  open, and look for faces: 4497 times, 125.0 ms each
  open, and read words: 2081 times, 272.4 ms each
  measure the preview: 4494 times, 11.5 ms each
  decide and save a few images: 643 times, 20.8 ms each
  find changed copies: 1 times, 494.9 ms each
```

What it says: on this phone, opening images and looking for faces takes as long in total (562 s of work) as reading words (567 s), because every image is searched for faces and only 46 of 100 are read. The camera's 1,706 photos count as done when they are listed, so about 4,500 images were opened, 440 a minute. At that pace the whole gallery takes about 70 minutes. Fewer than 50 images were ticked in that time (A30).

### How to measure

1. Install `engine_lab-android.apk` from Releases > Test build.
2. Charge the phone to at least half, let it cool down, close other apps, and open Engine Lab. On a warm phone the search goes slower on purpose, and the report then says NOT AT FULL SPEED.
3. Tap **Speed run** at the top, then **Start**, and allow all photos. It moves and deletes nothing.
4. Leave that screen open until it says **Finished**. With many images this can take an hour. **Stop** gives the numbers so far.
5. Tap **Copy the numbers** and paste them into the project chat. They hold counts, sizes and times, and nothing from the images.

From A30 on, the report ends with a table that says why images were not ticked. For that table ten minutes and then **Stop** are enough. It holds only numbers too: no word, name, file or date of any image.

The report also says after how many seconds the first 50 images were ticked. Chat images are read first, those from WhatsApp and Telegram mixed, so it counts both towards the 3,000.

## On an emulator, NOT a phone

GitHub's machine, 4 processors, Android 15, release build, 826 drawn images. The `speed` workflow repeats it. GitHub's machines differ, so compare only numbers from one run.

| 25 December 2026, no animation | EMULATOR, 826 images | EMULATOR, 9,912 images |
| --- | --- | --- |
| First shelf | 8.4 s | 10.0 s |
| WhatsApp images read | 611 in 6 min 12 s | 3,000 in 26 min 14 s |
| Whole scan | 7 min 52 s | 87 min 40 s, no crash |
| Most memory during the scan | 215 MB | 244 MB |
| Images opened | 679 of 749 | 8,148 of 8,988 |
| Reading words, 40 newest images, with 1, 2 and 3 readers | 437, 450, 440 ms each | 464, 474, 467 ms each |

Photos from the camera are never opened, and the other unopened images equal one that was. The large gallery is the drawn one twelve times, with a few bytes added to each copy. Its memory stayed level from beginning to end. Android's own count, once a minute, was between 183 and 222 MB, and 281 MB only at the very end, when the comparison of readers had probably begun.

This is far from 3,000 images in 5 minutes, which is 100 ms each. The first real phone needed 147 ms for each, half of it for faces and half for words. The ways left are to look for faces on a smaller picture, to read less of an image, to accept a longer scan that begins with the newest images as it does now, or to change the target.

What this showed on 25 December 2026:

- **Reading words takes nearly all the time**, about 150 ms for each line of words on the emulator. An image without words takes about 70 ms, a card with three lines about 560 ms and a medical report about 1,400 ms. Looking for faces takes about 85 ms, and everything else about 15 ms.
- **More readers at once do not help there.** One reader already keeps more than three of the four processors busy: 525 ms per image with one, 524 with two, 523 with three or four. A phone with eight processors may differ, so the speed run compares one, two and three.
- **Smaller images help little.** With 500,000 pixels instead of 800,000 the processors had about a tenth less to do, but fewer Hindi words were read (94 instead of 97 in 100, on 138 images). So the size stays.
- **An animation on the screen nearly doubled the time**, because an emulator draws with the processor. The script therefore shows none. A phone has its own chip for that.

What changed because of it:

- Words are not read when they cannot change the answer: photos with camera details, and real photos of people. The drawn gallery has none, so this shows only on a real one.
- Of several files with equal bytes, only one is opened.
- The first image is saved and shown at once, and then at least every two seconds. Before, eight had to be ready.
- A slow image no longer holds up the others.
- Files of equal size are compared four at a time instead of one by one, because the first shelf waits for them. This came after both runs above.

### Before and after A26, 26 December 2026

EMULATOR, NOT A PHONE. The same 826 drawn images, the version of `main` with A29 and then the new one, one after the other on the same emulator (run 51863894924). A pair on another machine saved 22 in 100 (run 51860160220).

| | Before | After |
| --- | --- | --- |
| Whole search | 13 min 9 s | 10 min 2 s (24 in 100 less) |
| First shelf | 7.5 s | 2.8 s |
| First ticked image | 20.0 s | 6.4 s |
| First 50 ticked images | 3 min 19 s | 2 min 27 s |
| Most memory | 301.9 MB | 278.5 MB |
| Open an image and look for faces | 691 times, 254 ms | 691 times, 120 ms |
| Read words | 690 times, 1,343 ms | 565 times, 1,043 ms, and only the upper part of 148 papers, 912 ms |
| Known from the same picture | - | 18 times |
| Look again for people | 240 times, 1,857 ms | 217 times, 1,729 ms |
| Ticked, wrong ticks | 226, 0 | 221, 0 |
| Guarded images on Kept safe | 190 of 190 | 190 of 190 |

What is left is mostly reading words, about 60 in 100 of the work, and the second look for people, about 30 in 100. The second look keeps photos of people safe, so A26 did not shorten it.

**What holds the memory.** 3,304 images, each in a shape of its own, needed 270 MB up to the first thousand, 286 up to the second and 289 at the end (run 51862402409). It does not pile up with the number of images or shapes. Of the 289 MB, 178 are native memory, where ML Kit, its models and the open images are, 60 are code and files, 32 are Java's and 41 are Dart's and the rest. **What took the Pixel 10 to 406 MB was not found on an emulator.** The speed run now says there what holds the memory, and how much it was after each 1,000 images.

The `speed` workflow has three inputs: how often to load the gallery, a branch to measure first on the same emulator, and whether each image gets a shape of its own.

### The first minute with two processors (B65), 29 December 2026

EMULATOR, NOT A PHONE. Android 15, two processors, release build, 9,912 drawn images, the first two and a half minutes of a search. Before and after, twice each, in turn on the same emulator (run 52405961627). The question about photos is answered five seconds after the app has opened, as a person would.

| Seconds after the permission | Before | After |
| --- | --- | --- |
| First image opened | 2.5 | 0.3 and 0.4 |
| **First shelf** | **12.6 and 12.2** | **3.3 and 4.3** |
| First exact copies | 12.6 and 12.2 | 3.7 and 4.5 |
| Last page of the list saved | 1.9 | 3.3 and 4.1 |
| First ticked image | 12.6 and 12.2 | **16.6 and 16.3, later than before** |
| First 50 ticked images | 147 and 147 | not within 150 |
| Images done after two and a half minutes | 1,005 | 984 and 990 |
| Most memory | 280 and 277 MB | 262 and 302 MB (aim: 300) |

**Where the time went before:** 2 s for the list, 10 s for comparing 1,819 files of equal size and, at the same time, for loading the models, reading the first words (3.8 s for one image here) and looking a second time for people (4.7 s). The first shelf waited for all of that.

**The price:** the first tick comes about four seconds later. Images are shown now before that second look, and only that look allows a tick. The processors are busy with the first images in the meantime. The search as a whole is neither faster nor slower.

**What this does not show:** an emulator reads words much more slowly than a phone, and its files are small. How long the first shelf takes on the owner's Galaxy M31, only that phone can tell. **It did, on 30 December, two minutes past midnight:** with the build of 23:32 almost 30 seconds went by before any image showed, after almost a minute the night before (B72). On an iPhone nothing but the notes and the rules is loaded ahead, so less is gained there, and nothing was measured.

**Ticks:** 826 drawn images on a computer had the same shelf, tick and reasons before and after, one by one. On an emulator with four processors, `main` at d082706 and then this version (run 52410936922), each shelf had the same number of ticks:

| 826 images, four processors | Before | After |
| --- | --- | --- |
| First shelf | 9.3 s | 1.7 s |
| First ticked image | 9.3 s | 6.8 s |
| First 50 ticked images | 2 min 16 s | 1 min 54 s |
| Whole search | 16 min 33 s | 16 min 14 s |
| Most memory | 294 MB | 296 MB |
| Ticked, wrong ticks | 362, 0 | 362, 0 |
| Guarded images on Kept safe | 190 of 190 | 190 of 190 |

So with four processors the first tick does not come later.

### Something to see from the first second (B72), 29 December 2026

EMULATOR, NOT A PHONE. Android 15, two processors, release build, 9,912 drawn images, the first minute of a search. Before and after, twice each, in turn on the same emulator (run 52591410831).

| Seconds after the permission | Before | After |
| --- | --- | --- |
| **A number of images to show** | not measured | **0.0 and 0.0** |
| **First three small pictures ready to pass by** | not measured | **0.1, 0.2 and 0.4, both times** |
| First image opened | 0.3 and 0.2 | 0.7 and 0.6 |
| First shelf | 2.4 and 3.4 | 2.6 and 2.5 |
| First ticked image | 15.4 and 16.8 | 10.1 and 10.1 |
| Phone has named all its images | 2.2 and 3.0 | 0.7 and 0.6 |
| Most memory | 310 and 271 MB | 260 and 270 MB (aim: 300) |

These are the engine's times, not the screen's. The app draws a picture when it has it.

**Why the owner's Galaxy M31 was silent for almost 30 seconds, most likely.** After an update with better rules the engine judged every image that it had read before again, from its notes, and only then answered the first question. Nothing could be shown until the end, and then everything was there, which is what he saw. The build that he measured at 00:44 that day had older rules than the one of 23:32 (version 15 and 16, C38); whether he opened one between the two is not known. On a computer, 20,000 such images took 4.8 s, and a phone like his is several times slower. This was not measured on his phone. Now the search does that work in small steps: on the same computer the first tick was there after 0.3 s, and the rest comes back while one looks.

**A phone as slow as his**, in `test/scan/slow_phone_test.dart`: notes that open after 20 s, a list of 30 s, readers that load for 15 s, a first image that takes 10 s, each alone and all together, on Android and iPhone. In each the engine says the first word within half a second, a number within one, and names three pictures within one and a half. **What it does not show:** how long a real M31 needs for a small preview. If that takes 2 s, the first picture is on the screen after about 2.5 s. On an iPhone the number does not grow while our notes are still closed, because the phone first has to know which names we have.

### Four ways to a faster search (B63), 29 December 2026

EMULATOR, NOT A PHONE, for every number here. Android 15, 4 processors, release build. **None of the four went into the app.** The engine is as before.

**Where the time goes.** First each step was measured alone, on 252 drawn images and 132 images from real photos, nearly all of them of people (run 52419898564). The second look for people, which came with A29 and A32 and that the owner's report of 26 December does not have yet, is now the largest part. It is done for each image that is about to be ticked. The drawn gallery has many of those (362 of 826), a real one probably fewer, and its share is smaller there.

| Work for the 826 drawn images, added up from single steps | Seconds | Share |
| --- | --- | --- |
| Open, and look for faces | 35 | 4 in 100 |
| Open, and read words | 255 | 32 in 100 |
| Second look: faces, in the whole image and in parts | 357 | 45 in 100 |
| Second look: whole people | 146 | 18 in 100 |

**The four ideas of the task.** The most that each could save was worked out from these steps. None saves a tenth once its own cost is counted, so none was built.

| Idea | Could save at most |
| --- | --- |
| Open each picture once for all readers | 2 in 100. Opening takes 7 to 14 ms |
| Do not read an image without writing | 0.3 in 100 here. Reading one without words takes 59 to 79 ms, one with words 354. In a gallery where half have no words and one in ten gets a tick, about 10 in 100, but only if finding that out cost nothing and never missed a word |
| Stop reading at a paper or a long text | 5 in 100, if half of every text from 80 letters on were left out. Most papers already stop at their upper part (A26) |
| Look for faces on a smaller picture where no tick can come | 3 in 100, if that look cost nothing at all |

**Three trials on the second look**, because most of the time is there. Each time a whole search with the version before and with the trial, on the same emulator, on three machines. 958 images: the drawn ones and 132 from real photos. The shelf, tick, guards, reasons, words and faces of each image were compared.

| Trial | Machine | Before | With it | Whole time | Most memory |
| --- | --- | --- | --- | --- | --- |
| A. The model for whole people on one processor instead of two (run 52422926835) | Xeon 6975P-C | 12 min 55 s | 13 min 44 s | 6 in 100 more | 293, 330 MB |
| | EPYC 9V45 | 10 min 4 s | 10 min 13 s | 1 in 100 more | 294, 291 MB |
| | Xeon 8370C | 20 min 1 s | 19 min 46 s | 1 in 100 less | 312, 294 MB |
| B. The same model run with XNNPACK, and the old way near its limit (run 52423070607) | Xeon 6975P-C | 12 min 56 s | 11 min 50 s | 9 in 100 less | 285, 300 MB |
| | EPYC 7763 | 17 min 3 s | 15 min 5 s | 12 in 100 less | 309, 319 MB |
| | EPYC 9V74 | 17 min 27 s | 16 min 32 s | 5 in 100 less | 292, 317 MB |
| C. One search for faces in a picture of 1,536 pixels, instead of one in the whole and up to nine in parts of 768 (run 52432298464) | EPYC 7763 | 16 min 47 s | 14 min 10 s | 16 in 100 less | 291, 429 MB |
| | Xeon 6975P-C | 13 min 16 s | 10 min 14 s | 23 in 100 less | 292, 396 MB |
| | Xeon 6975P-C | 13 min 2 s | 10 min 2 s | 23 in 100 less | 292, 391 MB |

- **A stays out:** it saves nothing. All 958 images came out the same.
- **B stays out:** 9 in 100 on average is under a tenth, and it takes 10 to 25 MB more, over the aim of 300. All 958 came out the same. A phone would gain less: [TensorFlow's own numbers](https://blog.tensorflow.org/2021/09/faster-quantized-inference-with-xnnpack.html) are about 30 in 100 for this kind of model on phones, against five times on computers like GitHub's. The two ways also give slightly different answers, by up to 0.08, and without the old way near the limit one photo of a person would no longer have counted as one.
- **C stays out, although it is clearly faster:** it takes 100 to 140 MB more, and two photos of people went from Kept safe to Take a look, because the one large search did not see their small faces. No tick changed. The aim of 300 MB and the rule that photos of people come out exactly as before both speak against it.

**Still open.** A second reader for words made reading a sixth faster on the owner's Pixel 10 (199 against 164 ms for each image, above), and nothing here, because an emulator with four processors has none to spare. It holds about 64 MB more. Only a real phone can say what it does for a whole search.

**To repeat it:** the `speed` workflow with `before=<commit>`, `machines=3` and `people=1`. Every second machine measures the new version first. A run of another commit no longer cancels this one.

### Where the space is (A34), 26 December 2026

EMULATOR, NOT A PHONE. Android 16, 50,000 tiny images, all from WhatsApp (run of #167). The answer took 7.7 ms right after the list was complete, while the search went on, and 7.5 ms after the search. The whole search took 1,951 s, 1,536 images a minute, with at most 151 MB.

### 50,000 images on an iPhone (A18), 28 December 2026

SIMULATOR, NOT A PHONE. iOS 26.5 on GitHub's Mac with an Apple chip, debug build, tiny images. Runs 52198122964 and 52217279121, on two machines.

| | Before | After |
| --- | --- | --- |
| First list, before any image is opened | 702 s | about 600 s |
| List of a later search | 590 s | 14 s |
| Most memory | 380 MB | 379 MB |

The first list is slow because the phone says each image's name one by one, about 12 ms each here. The "after" run asked for several names at once, which gained little and was taken out again.

## Memory: how far we are from the limits (A42), 27 December 2026

**What Google Play will judge.** From 15 February 2027 an app that uses too much may be shown less or not be published ([Google's page](https://support.google.com/googleplay/android-developer/answer/18852573), read on 27 December 2026). It counts the memory that no file stands behind, in use or swapped out ("anonymous RSS + swap"), each day, over seven days, and looks at the value that 9 of 10 measurements stay under. The limit depends on the phone's memory:

| Phone | App open | Behind other apps |
| --- | --- | --- |
| under 3.2 GB | no limit | no limit |
| 4 GB | 2 GB | 1 GB |
| 6 GB | 2.25 GB | 1.25 GB |
| 8 GB | 2.25 GB | 1.5 GB |
| 12 GB | 3.25 GB | 1.75 GB |
| 16 GB | 4.25 GB | 2 GB |

Pictures are counted on their own: 200 MB behind other apps, 400 MB once Android has put the app to rest, no limit while it is open. An app with more than 10 MB of Java code must also shrink a quarter of it.

**What Android 17 does by itself.** It slows an app down near a limit and ends it above ([Android's page](https://source.android.com/docs/core/perf/memory-limiter)). Pixels do this now, and Google expects other makers to follow within a year. On a phone with 4 GB that is 2 GiB with the app on the screen and 1 GiB without, on one with 12 GB 8 and 4 GiB. It also counts the files that are open.

**Where we are.** EMULATOR, NOT A PHONE: Android 17, 4 GB, 826 drawn images, release build (run 52054096523). The smallest phone with a limit has the tightest one, so this compares with 4 GB.

| | Most | 9 of 10 looks up to | Limit | Used |
| --- | --- | --- | --- | --- |
| Google Play, app open | 268 MB | 259 MB | 2,000 MB | 13 in 100 |
| Google Play, searching behind another app | 259 MB | 250 MB | 1,000 MB | 25 in 100 |
| Pictures, searching behind another app | 15 MiB | - | 200 MB | 8 in 100 |
| Android 17, app open, files included | 399 MiB | - | 2,048 MiB | 19 in 100 |
| Android 17, behind another app, files included | 382 MiB | - | 1,024 MiB | 37 in 100 |
| Java code in the app | 2.4 MB | - | 10 MB | 24 in 100 |

The rows for Android 17 were looked at once a minute, so a short peak can be missing. They take all of the app's memory (RSS), the closest number that can be seen from outside, not Android's own count. "Behind another app" was a search that had begun on the screen. Android called it a service then, which Google counts as "background".

**Not measured:** these numbers on a real phone. The Pixel 10 had 406 MB on 26 December, counted in another way (its share of all memory, files included), and its limits are far higher. The speed run in Engine Lab now says Google's number, with the app open and behind other apps, and the limit of that phone. For the second one, open another app for some minutes during the run. No app can ask Android how much its pictures take, so that line comes only from the script on an emulator (`speed` workflow, `behind` = 1).

## Phones with little memory (A45), 27 December 2026

EMULATOR, NOT A REAL PHONE, in every number here. 10,000 images: the 826 drawn ones, and 9,174 without words. Release build with the search behind other apps (run 52161061956). In each run the test ended the app once by force after about 400 images, as a phone without memory does, and opened it again.

| Emulator, not a real phone | First shelf | All read after | Most memory (as Google counts) | The phone had left, at least |
| --- | --- | --- | --- | --- |
| Android 11, 2 GB, 2 processors, app open | 18.2 s | 44 min | 242 MB | 811 MB |
| Android 11, 2 GB, 2 processors, behind Chrome, YouTube and Maps | 17.7 s | 41 min | 238 MB | 682 MB |
| Android 14, 3 GB, 2 processors, app open | 16.3 s | 50 min | 255 MB | 1,437 MB |
| Android 14, 3 GB, 2 processors, behind the three | 15.5 s | 53 min | 254 MB | 1,326 MB |
| Android 11, 2 GB, 4 processors, app open | 6.5 s | 30 min | 241 MB | 800 MB |
| Android 11, 2 GB, 4 processors, behind the three | 7.2 s | 35 min | 236 MB | 567 MB |
| Android 14, 3 GB, 4 processors, app open | 10.6 s | 38 min | 251 MB | 1,362 MB |
| Android 14, 3 GB, 4 processors, behind the three | 8.0 s | 33 min | 247 MB | 1,262 MB |

With 2 processors the 9,174 others were tiny (24 by 18 pixels), with 4 they had 640 by 480 pixels. So the two halves of the table cannot be compared in time.

- **The phone never ended the app by itself**, in these eight runs and in four earlier ones of 140 minutes. So the search still opens two images at a time on such phones. One at a time saved about 6 MB and read 154 instead of 184 images a minute (4 processors, 2,000 images).
- **After the app was ended by force** the search went on at exactly the image count where it was, and all 10,000 were read.
- **Memory does not grow with the number of images.** It was level from the first 200 to the last.
- **A shelf scrolls while it searches** (emulator, not a real phone; a grid of our own in Engine Lab, not the app's screen): 870 to 1,076 frames in 15 s. Half were ready within about 16 ms, 9 of 10 within 20 ms, and at most 2 in a run took over 100 ms, the slowest 290 ms. A small picture came within 10 ms for half of them; right after the start, one in ten took a quarter of a second.
- **With two processors, reading words is about twenty times slower:** 3.1 s for an image instead of 0.15 s (emulator, not a real phone; one image at a time, the same images). That is inside Google's text reader (ML Kit); most likely its threads wait for each other. It has no setting for the number of threads. We know of no phone sold today with only two processors, but some phones may give an app in the background only a few. Then a search there would take many hours. Nobody has measured that.

The `small` workflow repeats it, by hand only, because it takes about an hour and a half.

## Why images were not ticked, in the drawn gallery

Not a phone: the scan in `test/scan/gallery_test.dart`, with the true words of the 826 drawn images, 26 December 2026. It prints this table again at each run. On a phone the words are read from the picture, so the numbers there will differ.

```
Why images were not ticked:
  Known so far: 749 of 826, equal files included
  With a face or a person: 0
  Safe without reading their words: 0
  With words: 716, 144 of them papers
  With a greeting: 205
  With a festival: 199
  With a birthday: 43
  With a quote: 29
  With a word of faith: 49
Greetings, festivals, birthdays and quotes: 476, 362 of them ticked
  up to 6 words: 188, 41 not ticked
  7 to 12: 282, 70 not ticked
  13 to 30: 6, 3 not ticked
Not ticked because of (one image can have several):
  the copy that stays: 63, for 58 the only reason
  a festival or a quote that is not clear: 19, for 12 the only reason
  a paper: 17, for 5 the only reason
  a message: a time, a price, a phone number, a notice: 13, for 1 the only reason
  words of faith: 13, for 12 the only reason
  a name on a birthday card: 11, for 6 the only reason
  a screenshot: 2, for 0 the only reason
  everyday words that papers use: 2, for 0 the only reason
On the shelves:
  protected: 0 ticked, 221 not
  festivals: 167 ticked, 23 not
  goodMorning: 152 ticked, 31 not
  copies: 25 ticked, 23 not
  notSure: 0 ticked, 53 not
  devotional: 0 ticked, 47 not
  birthdays: 24 ticked, 2 not
  quotes: 12 ticked, 3 not
```

An image can have several reasons. "The only reason" counts those that would have been ticked without it.

## The owner's own exam (B66)

What the owner says about images from his own chats, beside what the engine says about them. Counts only, as the button "Copy the numbers" gives them.

| Day | Phone | Rules | Which images | Answered | Forwards | ticked | Take a look | Devotional | Kept safe | nowhere | His own | ticked | Can't say |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 29 Dec 2026, 11:55 pm | Galaxy M31 (SM-M315F), Android 12 | 16 | the week of Diwali 2026, all 75 | 75 | 24 | **4** | 7 | 1 | **9** | 3 | 27 | **0** | 24 |

Of his own 27, one was in Take a look, 16 on Kept safe and 10 nowhere. Why the 20 forwards were not ticked (one can have several reasons): a face or a person 9, a festival or a quote that is not clear 4, unfamiliar words 3, no greeting seen in its words 2, words that the phone could not read 2, a message 1, no words found 1, words of faith 1.

What it says: nothing of his own was picked, and that must stay so. But only 4 of 24 real forwards were ticked, and 12 could be seen on a shelf that offers them. The largest single reason is a person on the picture, which none of our drawn cards has (C48). It is one week on one phone, so more exams have to confirm it.

## The greetings among the videos (B69), 30 December 2026

Emulators and a simulator, NOT phones. 76 drawn videos of 480 x 848: 18 greetings and 58 traps. `tool/video_greetings.py` draws them, and fetches the photos of people only for the run.

| | Android 11, 2 processors | Android 16, 4 processors | iPhone simulator, Apple chip |
| --- | --- | --- | --- |
| Traps among the greetings | 0 of 58 | 0 of 58 | 0 of 58 |
| Greetings found | 17 of 18 | 16 of 18 | 16 of 18 |
| Time for each video | 11,510 ms | 6,019 ms | 9,586 ms |
| Half of them within | 5,587 ms | 1,928 ms | 6,632 ms |
| 9 of 10 within | 36,185 ms | 22,051 ms | 23,687 ms |
| The slowest | 37,928 ms | 23,409 ms | 31,955 ms |
| All once more, nothing new | 22 ms | 17 ms | 1,405 ms |

Android's numbers are from the version that merged first (#312), the iPhone's from the one after it. GitHub's machines differ from run to run: the same videos took 3,249 ms each on Android 16 an hour earlier. The app took about 220 MB of memory on Android.

Two cards with a photo of somebody, a fifth and three tenths as wide as the card, came through at first, because nobody was found on them. Since then a small photo on a card is enough to leave the video out (`photo_inside.dart`). Its first form took large letters for a photo on the iPhone, whose small pictures are sharper, and left only 11 greetings of 18.

The slow ones are the greetings, because a video that would be one is read at eight places. A photo or a film is left out after the first look. What was missed on Android was misread, a dot too many in a Hindi word for example.

## "Tick all" on Take a look (B75), 30 December 2026

EMULATORS, NOT PHONES. 476 images: 132 from the photos of `tool/people_photos.py` with a second line that the engine does not know, so that the search ticks none of them, the 224 posters and traps of C48 as they are, and 120 drawn cards. `tool/take_a_look.py` makes them, the workflow `take-a-look` runs them (run 52694194982). Both emulators gave the same answer for every kind:

| Images | How many | In the three groups after the search | "Tick all" takes |
| --- | --- | --- | --- |
| Photos of people | 120 | 20 | **0** |
| Posters of C48 with a person | 88 | 1 | **0** |
| Statues and paintings of C48 | 54 | 0 | 0 |
| The 82 traps of C48 | 82 | 0 | 0 |
| Photos without people | 12 | 9 | 9 |
| Drawn cards | 120 | 105 | 105 |

So the quick look alone had let 21 images with a person into the groups that have the button, mostly people from behind or far away. The careful look found somebody on all 21, and lost none of the 114 without people.

**What it still misses:** none here, but 21 is a small number, and the look is known to miss people: on 278 photos of people with small heads it found nobody on 4 (`safety_reader.dart`). So the app says that we can miss one. The traps say little about "Tick all": the quick look already kept each of them out of the three groups.

| Time | 2 processors, 2 GB, Android 11 | 4 processors, 4 GB, Android 16 |
| --- | --- | --- |
| The search | 24 min 9 s | 4 min |
| The careful look at 135 images afterwards | 3 min 22 s | 3 min 16 s |
| For each image | 1.5 s | 1.5 s |

One image at a time, so two more processors change little. Before, the search itself gave this look to 8 images. With 1,000 such images it would take about 25 minutes on an emulator like these. A phone was not measured.

## Versions that were uploaded

Each version in Google Play gets a line here when it is uploaded: its number (it is in the file's name), its commit (`git rev-list HEAD | tail -n <number> | head -1` gives it on `main`) and the Flutter it was built with. The nightly `update` run installs today's app over the last one in this list.

| Day | Number | Commit | Flutter |
| --- | --- | --- | --- |
| 25 Dec 2026 | not uploaded, the first one to compare with (A44) | `7f55d28` | 3.50.3 |

## The person's own photos (B78)

30 December 2026, workflow `own-photos`: 348 photos from a pretend camera, made from free ones, and 70 forwards beside them, on two emulators. Repeat it with a push to a branch `claude/...-own-photos-engine`.

| | API 30, two processors | API 36, four processors |
| --- | --- | --- |
| Search from the start, alone | 216, 217 and 216 s | 15, 12 and 11 s |
| The same while a page waits for the look at own photos | 210, 217 and 216 s | 16, 12 and 11 s |
| Own photos opened during a search | none | none |
| The look afterwards, for each photo | 1,069 and 1,210 ms | 290 and 231 ms |
| Shots of one moment put together | 52 of 58 groups | 51 of 58 groups |
| Traps put together, of 89 | 0 | 0 |
| Ticked in advance | 0 | 0 |

So the search does not become slower, and 1,000 own photos take about 20 minutes on a phone as slow as that, only while the app is open. A photo with other shots beside it, or a blurred one, takes longer than a photo that stands alone. On this machine the comparison of two shots was also tried on 6,158 pairs, among them about 5,600 traps, and joined no trap.

How sure somebody has to be on a blurred photo was measured with the model for whole people alone, on 60 free photos with people and 60 without, each blurred in three ways and once made dark:

| Whole photo, part of it | With a person, seen (180 blurred) | Nobody there, taken for a person | With a person, seen (60 dark) |
| --- | --- | --- | --- |
| 0.05, 0.15 | 179 | 155 | 60 |
| **0.1, 0.2** | 171 | 120 | 50 |
| 0.25, 0.4 (elsewhere) | 147 | 56 | 34 |

The one tap for a year takes only photos on which nobody was seen, so it is shy, and it can still miss somebody. The page says so.
