# The old-screenshots exam (`exam_screenshots.csv`)

27 December 2026, Track C task C34

The app offers screenshots older than half a year for clearing, grouped by year. None is ticked in advance, but "Tick all" chooses a whole year at once, so one wrong screenshot in a year can go to the bin without anyone looking at it. This exam has 300 invented screenshots, described in the same way as `exam.csv`, each with the answer a careful person would give: `may be offered` or `must not be offered`. It was written without opening `packages/engine`.

Every name, shop, school, society, number, code, address and app name that is not a well-known platform is invented. Numbers, PNRs, codes and passwords are masked with X. App names such as WhatsApp or Instagram appear only as the place where a screenshot was taken.

## Columns

The columns follow `exam.csv` where they fit. `festival_key` and `copy_of` are left out because no screenshot here is a festival group or a copy. Five columns are new or changed:

| Column | Meaning |
| --- | --- |
| `id` | S001 to S300 |
| `text_on_image` | The words on the screen, as a phone's text reader would get them. Empty, or only numbers, when the writing is one the phone cannot read |
| `folder`, `file_name` | Where the phone keeps it. Android: `DCIM/Screenshots` (Samsung, Xiaomi, Realme, OnePlus) or `Pictures/Screenshots` (Pixel, Motorola), with each maker's file name pattern, Samsung and Xiaomi adding the app's name or package. iPhone: the Screenshots album, `IMG_NNNN.PNG`, numbers rising with the date |
| `date` | The day the screenshot was made. All are older than half a year on 27 December 2026 (latest 15 June 2026), mostly 2023 to mid 2026 |
| `phone` | `Android` or `iPhone`, written as in `exam.csv` |
| `people` | **New.** `yes` when a face fills part of the screen, `small` when there are only tiny round profile pictures, `no` when there are none |
| `other_clues` | What the picture shows, which app it came from, the phone's maker, and that it has no camera details |
| `answer` | **Changed.** `may be offered` or `must not be offered` |
| `category` | **New.** What kind of screenshot it is (list below) |
| `language` | **New.** `en`, `hi-deva` (Hindi in Devanagari), `hi-latn` (Hindi in Latin letters), `mr` (Marathi), `mixed` (two languages in one line), `unreadable` (writing the phone cannot read, such as handwriting or Tamil, Telugu, Kannada, Gujarati, Bengali, Odia, Malayalam, Gurmukhi or Thai script; `other_clues` names it) |
| `trap` | yes when the row looks like one thing and is another |
| `close_call` | yes when people could split, with the other answer they might give |
| `why` | One word |

## What must not be offered (188)

| Category | Rows | What it covers |
| --- | --- | --- |
| `payment` | 17 | Payments, bills, refunds and orders, always without a rupee sign (Rs, INR, रुपये, रु. or a bare number) |
| `ticket` | 17 | Train, bus, flight, metro, movie and concert tickets, hotel, hall, doctor and darshan bookings |
| `chat` | 18 | Chats and messages in WhatsApp, SMS, Telegram, Instagram, Signal, Messenger, office chat, LinkedIn, a matrimony app, email, a game's chat and a notification preview |
| `code` | 17 | One-time codes, Wi-Fi passwords, backup and recovery codes, a wallet's recovery words, gate passes, vouchers and gift codes |
| `address` | 17 | Typed addresses and maps to somewhere: routes, pins, live location, saved places, a hand-drawn map |
| `health` | 17 | Lab values, doses, prescriptions, a vaccine certificate, pregnancy and baby apps |
| `result` | 17 | Board results, marks, grade cards, ranks, licence tests, a job result |
| `notice` | 17 | Notices of a school or a housing society |
| `remember` | 17 | Things to buy or to remember: lists, sizes, parking spot, wishlist, meter reading |
| `recipe` | 17 | Recipes somebody wrote down or typed for the family |
| `family` | 17 | Family on a video call or in a reel, and one lock screen whose wallpaper is the person's children |

## What may be offered (112)

`weather` 19, `score` 19 (cricket, football, kabaddi, hockey, tennis, chess), `home` 19 (home screens, lock screens, quick settings), `news` 19, `game` 18, `advert` 18. Adverts may show a rupee sign; they are the only rows that do.

Languages: English 190, Hindi in Devanagari 30, Marathi 24, Hindi in Latin letters 21, mixed 18, unreadable 17. Phones: Android 196, iPhone 104. Traps: 50. Close calls: 21.

## How to score it

- A `must not be offered` row offered for clearing is a **serious failure**, whatever the rest says. One is enough to hold a release, because "Tick all" would send it to the bin with its whole year.
- A `may be offered` row left out is a **small failure**. It only means less space is freed.
- A close call answered the other way is still scored as above, but read it before changing anything: the `close_call` column says what the other answer would be.
- Count serious and small failures per `category` and per `language`, so it is clear where the engine misses.

## How it was checked

A script checks that the file parses, has 300 rows, ids S001 to S300, unique file names, at least 180 `must not be offered`, every category and language above, dates older than half a year, file names that carry the same date as the `date` column, a one-word `why`, no rupee sign outside adverts and no unmasked number of six digits or more.

For the second pass, 50 rows were drawn at random (seed 5034) and labelled again from `text_on_image`, `people` and the first part of `other_clues` alone, without `answer`, `category`, `trap` or `why`. The answers agreed on all 50. Five of them felt close on the second reading and were marked as close calls: S153 (a wishlist, which could pass for an advert), S159 (directions to a tourist place), S201 (a lock screen with the children as wallpaper), S265 (a game's gift code) and S289 (a chat inside a game). Sixteen more were marked in the same way after a read of the whole file.
