# The exam (`exam.csv`)

400 invented gallery images, described in words, with the answer a careful person would give. Written by Track C before anyone on Track C opened `packages/engine`, so it is a fair test. 175 rows are traps (`trap` = yes).

Every name, shop, school, number and address is invented. Numbers are masked with X. Festival dates in the `date` column are the day the image arrived, close to the festival; C2 checks the real festival dates separately.

## Columns

| Column | Meaning |
| --- | --- |
| `id` | E001 to E400 |
| `text_on_image` | The words printed on the image, empty if none |
| `folder`, `file_name` | Where the phone keeps it. iPhone rows name the Photos album instead |
| `date` | The day it arrived or was taken |
| `phone` | Android or iPhone |
| `other_clues` | What else the engine could know: what the picture shows, camera details, favourite, album, faces |
| `answer` | One of the eight shelves in `docs/PRODUCT.md`, or `none` |
| `festival_key` | For `festivals` rows, the group, for example `diwali-2025` |
| `copy_of` | For `copies` rows, the id of the copy that is kept |
| `trap` | yes when the row looks like one thing and is another |
| `close_call` | yes when a second reader thought people could split, with the other answer they might give |
| `why` | One line on the answer |

## How the answers were decided

Rules are applied from the top, and the first that fits wins.

1. **Kept safe (`protected`).** A camera photo from this phone, a favourite, an image the person kept (own album, or Keep in this app), a real photo of people they know, any ID card, certificate, marksheet, bank paper, bill, receipt, payment proof, ticket, pass, booking, appointment or medical paper. A friendly line on the paper ("Happy Diwali from your power company") changes nothing. An exact copy of a guarded image stays `protected`.
2. **Take a look (`notSure`).** A personal invitation (wedding, housewarming, party), a notice with a date, place or due amount (school, office, society), and images too unclear to decide.
3. **Devotional.** A figure or symbol of faith with no festival named, even when it says good morning or good night.
4. **Festivals.** Names a festival or national day. A god shown on a festival card does not move it to devotional.
5. **Birthdays.** Birthday and anniversary cards with no real photo of the person.
6. **Quotes.** Quotes, shayari, sayings and thought-of-the-day cards.
7. **Good morning.** Daily greetings: good morning, evening, night, and day-of-the-week cards.
8. **Copies.** A later, byte-for-byte copy of an image already in the gallery. The first copy keeps its own answer. An engine that puts the kept copy on the copies shelf, unticked, also passes.
9. **`none`.** Not on any shelf: jokes, recipes, rumours, puzzles, and the person's own map screenshots. The app should not show these.

Stock faces on greeting cards, and printed portraits of public figures on festival or quote cards, are not "real photos of people they know". Those rows are traps in the other direction.

## How it was checked

A second reader labelled all 400 rows blind, from `docs/PRODUCT.md` alone, without these rules. It gave the same answer on 395. The five others were changed or made clearer (E101, E258, E309, E361, E372), and E349 now arrives a day after the copy it repeats. It called 62 rows close calls (`close_call` = yes). Most of them sit between two shelves that are never ticked, such as `notSure` and `none`, or a weekday greeting with a god (`devotional`) against `goodMorning`. An engine answer on the other side of a close call is a soft miss, not a safety failure.

## Scoring suggestion

- Any `protected` row ticked in advance: fail, whatever the rest says.
- Any `devotional` or `notSure` row ticked in advance: fail.
- Of the rows the engine ticks in advance, at least 95 of every 100 should have a forward answer (goodMorning, festivals, birthdays, quotes, copies). This is the target in `docs/PRODUCT.md`.
- Shelf match per row, and festival key match for festivals rows, show where to improve.

Counts: protected 128, festivals 67, goodMorning 49, quotes 35, notSure 31, devotional 30, birthdays 27, copies 20, none 13.
