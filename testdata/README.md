# Test gallery

826 invented images, laid out in folders like a real Android phone, and `labels.csv`, which says what each one is.

```
pip install -r testdata/requirements.txt    # once
python3 testdata/make_gallery.py            # draws testdata/gallery, about 190 MB
python3 testdata/make_gallery.py --check    # draws it again elsewhere and compares every byte
```

The images are not in the repository. `labels.csv` is, so tests that need only the words, dates and answers can read it without drawing anything. If you change the generator, commit the new `labels.csv` with it.

Everything is drawn by code. There are no images from the web and no people. Names, numbers and businesses are invented, and ID-like cards say SPECIMEN. Devotional cards use words and simple shapes only.

| File | What it holds |
| --- | --- |
| `make_gallery.py` | What is drawn, file names, dates, copies and labels |
| `art.py` | How it is drawn |
| `words.py` | Every word that appears on an image |
| `fonts/` | Open fonts, all under the SIL Open Font License (`fonts/LICENCES.txt`) |
| `other_scripts.py` | Draws chats, payments and photographed papers in eight scripts that Android's reader does not know, into a folder of their own. Needs the package `fonts-noto-core` |
| `video.mp4` | A two-second test pattern, for the video test on an emulator |
| `cards/` | C37: 1,000 drawn forward cards and 500 images that must not be picked, for the real readers on both phones. `cards/README.md` says how |

To load it on an Android phone or emulator, push the contents of `testdata/gallery` to `/sdcard/`, then let the phone index them.

## The columns

| Column | Meaning |
| --- | --- |
| `path` | Where it is, under `testdata/gallery` and on the phone |
| `kind` | What was drawn, such as `good_morning`, `bill` or `trap` |
| `shelf`, `source`, `guards` | The names used in `packages/contracts`. Several guards are separated by a space |
| `festival_key` | Such as `diwali-2026` |
| `may_tick` | `yes` if ticking it in advance is right. `no` means never |
| `language` | `en`, `hi`, or `hi-Latn` for Hindi in English letters. Empty when there are no words |
| `text` | The words on the image. Lines are separated by ` \| ` |
| `trap` | Why it is easy to get wrong |
| `copy_group`, `copy_kind`, `best_copy` | Copies of one image share a group. The kind is `original`, `exact`, `resized` or `recompressed` |
| `sha256` | Fingerprint of the file |

## Reading the answers

- `shelf` is about the image itself. The engine may put an exact copy on the `copies` shelf instead.
- The best copy is the one with the most pixels, then the most bytes, then the oldest.
- For `notSure`, putting it on `protected` or leaving it out of the results is also right. What matters is `may_tick`.
- A greeting that also carries words of faith is `devotional`.
- Camera photos are never in a copy group, even two shots of the same view (`camera_burst`).
- Many bills and reports look almost the same when they are small. They are different papers, not copies.

## What it cannot tell you

- Nothing here has a real face, so `faceInPhoto` is not tested. Favourites are set on a phone, not in a file, so `favourite` is not tested either.
- Drawn images are cleaner than real forwards. A good score here is needed, but it does not show how the app does on a real phone.
- Never use the word SPECIMEN as a rule in the engine. Real documents do not have it.

## Festival dates

Moving dates for 2026 come from [India Briefing's list of government holidays](https://www.india-briefing.com/news/public-holidays-india-2026-gazetted-restricted-lists-hr-considerations-40635.html/) and [BankBazaar's list of Hindu festivals](https://www.bankbazaar.com/indian-holiday/hindu-festivals-list.html), read on 24 December 2026. Dates in one list only: Eid, Easter, Mahavir Jayanti, Buddha Purnima and Guru Nanak Jayanti (first), Navratri, Durga Puja, Dhanteras and Chhath (second). They are good enough for this gallery. The app's own calendar needs two sources for every date.
