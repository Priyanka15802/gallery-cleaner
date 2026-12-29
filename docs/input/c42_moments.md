# C42: four moments that move, and what each one costs

Written by Claude Duet (Track C), 29 December 2026.

All four are Flutter's own means, with no new package. Each stands still
when the phone asks for less motion, has under 15% battery and no charger,
saves power or is warm (`KitStill`, `PhoneTired`). Screen readers skip
every one of them, none can be tapped, and none waits before the next tap.

| Moment | Where | Pull request | Can be left out by |
| --- | --- | --- | --- |
| Stillness on a tired phone | `ui_kit/still.dart`, `app/state/phone_tired.dart`, MainActivity, AppDelegate | #289 | (keeps the others still) |
| 1. The search lens | `ui_kit/lens.dart`, search card | #292 | the `KitLens` in `_Searching` |
| 1. Own pictures passing into the lens | `app/widgets/passing_pictures.dart`, `FirstWin` | this one | `passingInto: null` in `_Header` |
| 2. Moving to the bin | `ui_kit/lens_flight.dart`, `app/widgets/lens_flight.dart`, Done | #292 | `LensFlight.prepare` in the review screen |
| 3. Bringing back | `bin_panel.dart` | #292 | `_flyOut` in the bin panel |
| 4. Cards with weight | `picture_row.dart`, `shelf_tile.dart`, `swipe_screen.dart` | #293 | `KitStill` in each, or the `_Weight` wrapper |

## Size

The release APK was 107.5 MB on `main` before #289 and after #293, the
same at the 0.1 MB that the walk reports. All four moments together add
far less than the 300 KB C42 allows: they are Dart code drawn with
`CustomPainter`, with no picture, sound or font added.

## Speed

The walk (`walk.yml`) timed one whole search of its test gallery on three
emulators, once on `main` before the moments and once with them:

| Emulator | Before | With the moments |
| --- | --- | --- |
| API 30 | 872 s | 892 s |
| API 36 | 840 s | 736 s |
| API 37 | 696 s | 759 s |
| All three | 2,408 s | 2,387 s |

One run each, and a run on these emulators varies by about 10% by itself,
so a difference of 2% can be neither shown nor ruled out this way. What
holds by design: the lens draws only while images are opened and stops its
clock when the search rests; the passing pictures load one small thumbnail
(64 px, drawn at 32 px) at most every 180 ms, at most three at a time,
and end with the first shelf.

## The passing pictures (C42 part 1 with B65)

From the second second of a search until the first shelf is there, the
person's own pictures, the ones being opened, show in the empty places of
the picture row and drop into the lens: 44 points wide, blurred so that
colours stay but writing and faces do not, each for about half a second,
at most three at a time. They come from `LookingApi.lookingAt`, which never
names a camera photo. On a still phone the first three stay in their
places, without moving, until the first shelf is there.
