# A thousand cards as pictures (C37)

1,000 invented forward cards and 500 images that must not be picked, drawn by code, and `cards.csv`, which says for each what a careful person would decide. The exams in `docs/input` are lists of words. These are pictures, so they also test the readers.

```
pip install -r testdata/requirements.txt          # once
python3 testdata/cards/draw_cards.py              # draws out/cards/gallery, about 110 MB, in about 90 seconds
python3 testdata/cards/draw_cards.py --plan       # writes cards.csv again after a change to the plan or the words
```

The run on the phones is `.github/workflows/cards.yml`. Start it by hand on any branch ("Run workflow"). A push to a branch named like `claude/c-c38-run` starts it too. It takes about an hour and a half and writes `cards_result.md` into the summary of the run and into the artifact `cards-result`.

1. `draw_cards.py` draws the gallery.
2. `phone_files.py` lays it out for both phones.
3. `on_emulator.sh` reads every image with Android's reader in the release build of `engine_lab` (its folder `other`: `readText` and `seesUnreadWriting`), in aeroplane mode.
4. `on_simulator.sh` reads every image with the iPhone's readers in `engine_lab`'s parts `prepare` and `read`, as `tool/iphone_on_simulator.sh` does.
5. `packages/engine/test/rules/cards_test.dart` lets the rules decide three times: on the true words, on what Android read and on what the iPhone read.
6. `score_cards.py` counts, for each style, language and kind, how many were found, and for the lost ones whether they were lost in the reading or in the deciding.

Nothing here is copied from a real card, page, app or store. Every word is in `card_words.py`. Names, shops, schools, societies and numbers are invented, and numbers that could identify something are masked with X. No image has a face or a person.

## What is drawn

| Group | Count | What |
| --- | --- | --- |
| Cards | 950 | Good morning and night (390), festivals (280), birthdays and anniversaries (110), quotes and shayari (170) |
| Cards | 50 | Words of faith, with or without a greeting. Never ticked |
| Must not | 500 | Bills (60), tickets (50), papers (40), timetables (50), price lists (50), chats (70), notices of a school or society (90), personal messages on a pretty card (90) |

Languages of the cards: English 250, Hindi 250, Hindi in Latin letters 180, Marathi 140, Gujarati 40, Bengali 35, Tamil 35, Telugu 35, Punjabi 35. About 80 have a second script.

Each card has one of twelve styles, about 83 of each: `plain_bold`, `ornate_script`, `gold_glitter`, `curved`, `on_flowers`, `two_scripts`, `page_mark` (the small mark of an invented page that made it), `reforwarded` (made smaller and saved as JPEG 4 to 9 times), `outline_glow`, `tilted`, `small_text` and `low_contrast`. Every other card is saved once more as JPEG, as WhatsApp does.

## The columns of `cards.csv`

The columns that matter to the rules have the meaning they have in `docs/input/exam.csv` (`text_on_image`, `folder`, `file_name`, `date`, `other_clues`, `answer`, `festival_key`). Lines on one image are separated by ` | `. The others:

| Column | Meaning |
| --- | --- |
| `id` | K0001 to K1000 for cards, N0001 to N0500 for what must not be picked |
| `group`, `kind` | `card` or `must_not`, and what was drawn |
| `style` | One of the twelve above. Papers are `paper`, `paper_pressed` or `paper_tinted`, chats `screenshot` |
| `language` | As in `testdata/labels.csv`, and `gu`, `bn`, `ta`, `te`, `pa`, `mr`. `hi+en` has a second script |
| `page_mark` | The invented page's mark in a corner, when the style is `page_mark` |
| `may_tick` | `yes` if ticking it in advance is right |
| `why` | One line on the answer |
| `seed` | Every random choice for this image comes from it |

## What it cannot tell you

- The rules decide on the words, as in the exams. On a phone the engine also looks at the pixels and for faces, so the phones can do a little better or worse.
- Drawn cards are still cleaner than real forwards: no photos behind the words, no stickers, and no emoji, because no colour emoji font is used.
- Never write a rule or a word from these rows. They measure; C38 works from them.

## Fonts

`testdata/fonts/LICENCES.txt` names each font and its licence. All are under the SIL Open Font License. The ones added for C37 come from the Google Fonts repository: Noto Sans for Gujarati, Bengali, Tamil, Telugu and Gurmukhi, Baloo 2 in six scripts, and Great Vibes, Dancing Script, Pacifico, Cinzel Decorative, Kalam, Yatra One, Rozha One and Amita for ornate letters.

## The New Year wave (C53)

`new_year.py` draws 200 New Year forwards and 108 traps that come with them, with the same tools, into `new_year.csv` (the same columns and one more, `look`, the C37 style a card borrows). Every word is in `new_year_words.py`.

```
python3 testdata/cards/new_year.py              # draws out/new_year/gallery, about 35 MB, in about 30 seconds
python3 testdata/cards/new_year.py --plan       # writes new_year.csv again after a change
```

`.github/workflows/new_year.yml` reads them on both phones as `cards.yml` does, with `CARDS_CSV=testdata/cards/new_year.csv`, and `score_new_year.py` writes `new_year_wave.md`: for each style how many stand ticked, on their shelf without a tick, in Take a look and nowhere, and where every trap went. Its job `truth` gives the numbers on the true words within minutes. A push to a branch named `claude/ny-run...` starts it; a name like `claude/c-...-run` would start `cards.yml` too.

| Group | Count | What |
| --- | --- | --- |
| Cards | 200 | "2027" large in gold (18); a zero drawn as a clock, globe, flower or smiling sun (18); letters like balloons, chocolate, sand or fire (24); handwriting on fireworks (18) and on a drawn sunrise (18); goodbye and welcome (14); two scripts (18); a short verse of our own (14); a shop's (12) or a housing society's (8) wishes with a name; a good morning on the first of January (18); an earlier year's number (20) |
| Traps | 108 | Calendars of 2027 (14), lists of holidays (8), passes and tickets for the night of 31 December (12), personal invitations (12), bills and receipts of 1 January (12), notices of a school (8) or an office (8), offers until a date (10), a child's own drawing (8, half taken with the camera), a deity with New Year wishes (8), a camera photo of a room with a banner (8) |

Languages of the cards: English, Hindi, Hindi in Latin letters, Marathi, Gujarati, Bengali, Tamil and Telugu. `new_year_videos.py` draws 24 New Year videos and moving pictures and 8 traps beside them (a party pass, an invitation, a wish for one grandmother, a message, a school notice, a sale, a calendar, news), with the painter of `tool/video_greetings.py`; the job `videos` judges them on an Android emulator as `greetings.yml` does. No image shows a person.
