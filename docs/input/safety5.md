# A fifth look at safety (C52, done as B81)

31 December 2026, read on `main` at 12cfe0e. Three tasks of Nitin's project, none of which had written the code it read: the person's own photos (part 1), the rounds of 11 and "All shelves together" (part 2), one tap for many, and today's build over older ones (parts 3 and 4). Whoever wrote a mend did not judge it: another of the three tried to break it.

## Summary

No photo from the camera is ticked in advance, nothing moves without a tap on Move and the phone's own question, and nothing is deleted. But some sayings of faith were ticked in advance (15), and in several ways a tap on "Tick the others", "Tick all" or Move took more than the person could know, and two of them could cost the last copy or the only good shot. All of these are mended. Everything was tried on pretend phones and emulators, nothing on a real phone.

File 0.1.0 (368) still has all of these faults, so the first file for Google needs a higher number.

| # | What could happen | Harm | Mended in |
| --- | --- | --- | --- |
| 1 | The copy or the shot that stays was deleted, moved to the bin or edited in another app while ours was open. The others stayed ticked, and Move took them. Also among videos | The last copies of an image, or every shot of a moment, are in the bin | #366, and #367 for own photos |
| 2 | "Tick the others" took a shot with somebody at its edge who is on no other shot | The only photo of that person is in the bin | #367 |
| 3 | After ticking the sharpest shot by hand, "Tick the others" ticked all that was left | Every shot of the moment is in the bin | #370 |
| 4 | The last shot of a moment could still be offered as a blurred one, where "Tick all" takes it: when two were left that no longer look alike, and when the person had shared only some photos for a while | Nothing is left of a moment of which we had said "We would keep this one" | #367 |
| 5 | "Tick all" on posters, old screenshots, Take a look and video greetings took an image that the person had brought back from the bin in the phone's gallery. On an iPhone that is the only way back | It goes to the bin a second time | #368 |
| 6 | "Tick all" on a year of posters or news took those with a person on them, against the owner's "never for images with a person" | A poster with somebody dear on it is in the bin | #368, #369 |
| 7 | An image that was made a favourite in another app stayed ticked until the next search | A favourite is in the bin | #366, and #367 for own photos |
| 8 | In a next round our question does not come. A tick taken off between the press on Move and the phone's question did not count | One image goes that the person had just kept | #371 |
| 9 | After the first photo of a moment was edited in place, a last shot could join a group that it does not look like | It could be ticked together with others | #367 |
| 10 | The raw file that some cameras save beside a photo counted as a second shot. An edit within two minutes of taking a photo was not known as an edit | One tap takes a file that somebody wants | #367 |
| 11 | In the first search after an update, posters stood on their page before today's rules had judged them | "Tick all" could take one that is no poster by today's rules | #368 |
| 12 | After a wrong date on the phone, a poster was on no page any more | It cannot be found in the app. Nothing is lost | #368 |
| 13 | When all 11 images of a round had been deleted elsewhere, they stayed first in line | Nothing else could move. Nothing is lost | #371 |
| 14 | After "Erase this app's data" or a new installation, the last shot of a moment, with the others still in the phone's bin, was an ordinary blurred photo to the app (Track C, `safety5_track_c.md`, 3) | "Tick all" could take it, and nothing is left of the moment | #367, on Android |
| 15 | Some sayings of faith were ticked in advance on Quotes: "Praying together stays together". The spelling was put right first ("praying" became "paying", "dharma" became "Sharma"), and about 40 words, such as "devotion" and "miracle", were on no list | An image of faith is in the bin without a tap of its own. It breaks a promise | #377 |
| 16 | "Tick all" on Take a look took a saying of faith under a heading: "Suvichar: Prarthana mein bahut shakti hoti hai" (Track C, 1) | The same | #377 |
| 17 | A prayer with "share this with everyone" stood on News, and "Tick all" for its year took it (Track C, 2) | The same | #377 |
| 18 | A tick from "Tick all" on Take a look stayed after a search had found the image changed (Track C, 4) | An image on which nobody has looked for people is in the bin | #380 |

## Where the tests are

Each finding was a failing test first. They stand in the packages' own tests now, not in a folder `c52_tests`, because the mends came at once.

- 1, 7: `packages/engine/test/safety/safety5_between_rounds_test.dart`, `test/iphone/iphone_engine_test.dart`, and for own photos `test/alike/own_photos_test.dart`
- 2, 4, 9, 10: `packages/engine/test/alike/own_photos_test.dart`, group "C52", and `looks_test.dart`
- 3: `apps/app/test/own_photos_test.dart`
- 5, 6, 11, 12: `packages/engine/test/safety/safety5_one_tap_test.dart`, `apps/app/test/safety5_person_on_poster_test.dart`
- 8, 13: `apps/app/test/safety5_rounds_test.dart`
- 14: `packages/engine/test/alike/own_photos_test.dart`, group "C52", and `apps/engine_lab/integration_test/bin_test.dart` for the phone's side
- 15, 16, 17: `packages/engine/test/safety/safety5_faith_test.dart`
- 18: `apps/app/test/safety5_careful_ticks_test.dart`

## How the mends work, and what they cost

- **Asking the phone (1, 7).** Just before each move the engine asks the phone about every image on that page and about the copies that stay. What left the gallery or was edited is taken out of our notes until the next search. It costs one more question for each 500 images. For 781 images it took 65 to 104 ms on three test phones. How long it takes on a slow real phone with thousands is not known.
- **Asking for the bin (14).** On Android 11, 16 and 17 the emulators showed the app what another app, since removed, had moved to the bin ([run 53022299646](https://github.com/Priyanka15802/gallery-cleaner/actions/runs/53022299646)).
- **What a shot shows (2).** Two shots were compared only where they overlap. Now each shot of a moment carries which part of the scene it shows. One tap takes it only when the first shot of the moment and the one that stays both show all of it, but for a strip of a thirtieth of the photo. The shot still stands in its group and can be ticked by itself. Of 58 pairs of free photos that stand together, one tap still takes 56. A judge broke the first version of this mend, and the second held.
- All own photos are looked at once more after the update, because the old look did not note this.

## Left as it is, and why

- **Somebody small in the middle of the scene can be missed.** On 60 pairs of free photos for each height, one with a person pasted in and one without, the two were still taken for one moment 9 times when the person was 1/13 of the photo's height, 2 times at 1/8, 2 times at 1/6, and never at 1/4. Those that we looked at were slim figures before something busy, such as a wheel or a fence. A stricter comparison would lose most real groups. The page says "We can be wrong, so please look before you choose."
- **The sharpest shot is not always the best one.** Closed eyes are not seen. The page says the same sentence, and nothing is ticked in advance.
- **If "Tick the others" comes first and the person then ticks the large one too,** every shot goes. Each tick was their own tap, and the picture says "We would keep this one".
- **A tick set by hand stays, also when the shot that stays is then deleted in another app.** Somebody who ticks the second shot themselves, because the first one stays, can lose both. The same holds for copies. The person's own tap has counted since C36. For the owner to decide. Read in the code, not tried.
- **A keyboard connected to the phone** can still change a tick between the press on Move and the phone's question (8). Read in the code, not tried.
- **A shot that was put into an album on an iPhone since the last search** can still go with the others until the next search.
- **A last shot whose brothers left the phone's bin before the app was installed, or that got a new number from the phone,** can stand among the blurred ones. Nobody can know.
- **On an iPhone, 14 stays.** It lets no app look into Recently Deleted, and a note that outlives "Erase this app's data" would break the promise that everything is erased.
- **A phone whose gallery has a bin of its own** does not show Android what is in it, so 14 is mended only for what lies in Android's bin. Everything that this app moves is there.
- **Of several equal greetings one stays, and the next search ticks it as a greeting of its own.** It is a forwarded greeting like any single one, never an own photo. For the owner to decide.
- **Words of faith that no list has** are still not known. "Soul" and "eternal" are left out on purpose, because many plain sayings have them. A greeting with such a word ("Good morning, God bless you") is ticked as before (C49).
- **While a hot phone makes the careful look pause,** what 18 asks can be a little old. The search pauses then as well. Read in the code, not tried.
- **After "Go one by one" the button says only "Move to bin"** when 100 are ticked and 11 go. The question that follows says the number.
- **A wrong date on the phone** can make a new poster look older than a month. WhatsApp refuses to run with one.
- **A tick that the person took off comes back after the app was closed.** Decided on 30 December (C46).

## What held

- Own photos: a shot that joins or becomes the sharpest while the page is open, "Tick the others" for a group that is only half on the screen or half loaded, a favourite and an edited photo known to the search, a clock set back or forward and daylight saving time (two shots must also look the same), photos copied from an old phone, a paper photographed twice.
- Rounds: a no in the first clean of 51, a double tap, a tick that a search takes back between two rounds, each image in one place on "All shelves together" and no Devotional or Take a look there, and 60 steps of taps and refusals at random on three pages.
- One tap: News left out what came back from the bin already.
- Today's build over older ones: databases made by the real code of 25 December (7f55d28) and of the files 306, 355 and 363, with 2,329 invented images, some kept, moved and brought back. After the update no tick stands that a fresh search would not give, what was kept and binned stays so, and nothing that was brought back is ticked. Installed over 306, 355 and 363 on Android 11 and 16: all six runs passed ([run 52999358500](https://github.com/Priyanka15802/gallery-cleaner/actions/runs/52999358500)), with the mends of #368 and without those of #367. The kept image stayed kept, the bin held its nine, and the one that was brought back stayed unticked. In two runs there was one tick fewer afterwards (371 instead of 372). Nobody looked for which one.

## Not tried

A real phone, an iPhone in the hand, and the phone's own gallery apps (Samsung, Xiaomi), which may edit a photo in ways that ours do not know.
