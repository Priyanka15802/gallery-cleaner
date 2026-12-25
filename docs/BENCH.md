# How fast the scan is

The numbers that count come from a real phone. **None has been measured yet.** Emulator numbers only show which part is slow and whether a change helps, so never quote them as the app's speed.

## On a real phone

| Target (PRODUCT.md) | Owner's phone | Met |
| --- | --- | --- |
| First shelf within 10 seconds | not measured yet | |
| 3,000 WhatsApp images read within 5 minutes | not measured yet | |
| The screen stays smooth | not measured yet | |
| 10,000 images without a crash, under 300 MB | not measured yet | |

### How to measure

1. Install `engine_lab-android.apk` from Releases > Test build.
2. Charge the phone to at least half, close other apps, and open Engine Lab.
3. Tap **Speed run** at the top, then **Start**, and allow all photos. It moves and deletes nothing.
4. Leave that screen open until it says **Finished**. With many images this can take an hour. **Stop** gives the numbers so far.
5. Tap **Copy the numbers** and paste them into the project chat. They hold counts, sizes and times, and nothing from the images.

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

This is far from 3,000 images in 5 minutes, which is 100 ms each. Whether a phone comes near that is not known. If it does not, reading words is the reason, and the ways left are to read less of an image, to accept a longer scan that begins with the newest images as it does now, or to change the target.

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
