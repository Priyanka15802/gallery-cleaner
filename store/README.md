# The store pack

Everything for the Google Play and App Store pages, in English, Hindi and Marathi.

## Still missing before the upload to Google (27 December 2026)

1. **The owner:** decide to go ahead under the name Tidymento, with or without a trademark lawyer's view. The app id can never change after the first upload.
2. **The owner:** open the Google Play account and create the app: steps 1 to 36 in [`stores_step_by_step.md`](../docs/input/launch/stores_step_by_step.md). Google checks who you are, and names no time for it.
3. **The owner:** sign the app and upload it as an internal test, for yourself: [`first_upload.md`](../docs/input/launch/first_upload.md). That needs only 1 and 2, and no review. Do it before the code becomes private on 4 January, because the signing check needs the public repository.
4. **The owner:** try that version on a real phone, and create Pro and buy it as a licence tester (part 6b of the steps).
5. **The owner, before the closed test:** say which name to show as the maker. **Claude** then puts it into the app and the website, and a new build is needed.
6. **The owner, before the closed test:** ask somebody who speaks Hindi at home to read the Hindi texts and pictures. Without that, upload English alone. Marathi waits for its own reader.
7. **The owner:** collect 15 to 20 Gmail addresses, none from the United Kingdom or the European Economic Area. At least 12 people must stay in the closed test for 14 days before the app can be public.

> **Nothing in Marathi goes to a store before a native speaker of Marathi has read every line**, the words on the pictures too. Claude wrote it. `docs/input/marathi_store.md` lists the words to decide. Both `marathi` folders in `ready/` say so in `READ_FIRST.txt`. Delete that file from `words/mr/google` and `words/mr/apple`, and from `ready/`, once it is done. English and Hindi do not wait for it.

> **The name and the icon.** The owner chose the name Tidymento on 25 December 2026, searched the Indian trademark register that day and found nothing that blocks it. A trademark lawyer has not looked at it yet. The icon is final: the wooden camera that washes.

## After a new name, a new icon or a changed screen

```
bash store/make.sh
```

It writes everything in `ready/` again, and copies the name and icon into the app. The name, taglines, app id and prices come from `brand/brand.json`, and the icon from `brand/icons/icon_1024.png`. Then look at the pictures, and commit `ready/` with the change. A test fails when the texts in `ready/` are old. Another test fails when a picture is missing or has a size the stores refuse. No test notices old pictures.

| Folder | What |
| --- | --- |
| `words/` | The texts to edit. `{name}` and similar marks are filled in from `brand/brand.json`. |
| `ready/google_play`, `ready/app_store` | Copy and upload from here. Never edit by hand. |
| `ready/forms` | Answers for the forms, and notes for the reviewers |

The screenshots are the real screens of the app with pretend images, drawn by `apps/app/tool/store_pictures.dart`. No picture is of a real person or a real document.

If the new name does not fit the store's 30 letters, the script says so. The Hindi title is in `words/hi/google/title.txt` and `words/hi/apple/name.txt`, the Marathi one in the same places under `words/mr`.

## What's new, for each upload

Google Play shows testers up to 500 characters about each version. They are in `words/en/google/release_notes.txt` and `words/hi/google/release_notes.txt`, and the owner pastes them from `ready/` ([`first_upload.md`](../docs/input/launch/first_upload.md), part 5).

- Whoever changes something that a tester sees adds one plain line to both files in the same pull request, and runs `make.sh`. It stops when a text is too long. The first upload has its text already, so lines begin after it.
- When the owner says that a version was uploaded, empty both files and run `make.sh`. The closed test gets the same file as the internal test before it, and the same text: empty the files only when that is done too.

## The film

```
bash store/film.sh
```

It films the app in about five minutes, from Welcome to the bin and back, and puts nine films into `out/film`: upright for chats, wide for YouTube, and in Apple's size for the App Store, each in English, Hindi and Marathi. They are 24 seconds long and silent. The lines beside the phone are in `words/<language>/film.json`, the story is in `apps/app/tool/film.dart`. The finished films are not in this repository, because together they are over 40 MB. Their place is a release of their own named `film`. **It does not exist yet**, because Claude may not create releases: see "Only the owner can do these".

| Film | Where it goes |
| --- | --- |
| `tidymento_chat_…` | Send it in WhatsApp with the invitation. About 2.5 MB. |
| `tidymento_youtube_…` | Google Play takes only a YouTube address: upload it there first, public or unlisted, not for a certain age, with adverts turned off. Then paste the video's own address into the store listing of that language. |
| `tidymento_app_store_…` | App Store Connect, App previews, for the large iPhone (886 by 1920). Apple shows a still picture where films do not play by themselves, taken at 5 seconds unless you choose. Choose the shelf, at 8 seconds. |

Film again after a changed screen, watch all nine from beginning to end, and replace the files on the release, if there is one. The film shows only what the real engine can do. When it learns something new, add that to `apps/app/tool/film_gallery.dart`.

## Check first

**Before the first upload, the internal test:**

- [ ] The owner has decided to go ahead with the name, after a trademark lawyer's view or without one.
- [x] The new icon is in `brand/icons`, and `make.sh` was run after that.
- [x] The pack was read beside the app of 27 December, and names nothing that is not in it (B52).

**Before the closed test, the first time Google and other people see it:**

- [ ] The app from Google Play works on a real Android phone.
- [ ] Buying, waiting payments and restoring were tried in Google's test shop, with a version from the internal test (B6b).
- [ ] The website is live at the address in `brand.json`, its privacy page matches the app, and it names the owner. It is live and matches. The name is missing.
- [ ] Someone who speaks Hindi at home has read the Hindi texts and the words on the pictures. Until then, leave Hindi out.

**Before the app is public:**

- [ ] Screenshots: on a real phone, the row under Videos shows no payment, ticket, paper or chat. The engine has it since A37, tried with invented screenshots only.
- [ ] The notice when a search is done came once on a real phone (A35). The website's privacy page names it.
- [ ] "You kept this one" was seen on a real phone, with real photos (A38), and the website's privacy page names it. The notes for both stores and the policy in the app name it.
- [ ] Every line of both descriptions was read once more beside the finished app.
- [ ] Someone who speaks Hindi at home has read the lines in the film.
- [ ] Someone who grew up speaking Marathi has read the Marathi texts and pictures, and the lines in the film. Until then, leave Marathi out of both stores.

**Before a version in which the search goes on behind other apps (the second upload, steps in [`second_upload.md`](../docs/input/launch/second_upload.md)):**

- [ ] `ready/forms/google_play_search_behind_other_apps.md` was compared with that version, its film still looks like the app, the film is on YouTube, and the texts and its address are in Play Console. The steps are there. Not for the first upload.
- [x] The website's privacy page names it, in both languages. It says that not every version of the app can do it, and that How it works in the app says whether yours can.
- [ ] The owner has added this notification to "Notices" in `docs/PRODUCT.md`, which allows two kinds. This is a third.

**Before the iPhone version goes to Apple:**

- [ ] The app works on a real iPhone, with photos and videos. The engine exists (A10, A14) and has run in simulators only.
- [ ] Buying was tried in Apple's Sandbox. It works in Apple's local test shop, in a simulator.

## Only the owner can do these

**Decide**
- Whether to release under this name. If the name changes again, the app id and the web address change with it.
- A personal or a company account at Google. A personal account that sells something shows the owner's full address to everyone, and a new one needs a closed test with 12 people for 14 days before it can publish.
- The countries. The texts speak to Indian and desi families everywhere, and `ready/forms/google_play_forms.md` suggests where to start. Not the United Kingdom or the European Economic Area while the Play account is "Non-trader".
- The age group on Google Play. 18 and over is suggested.

**Fill in**
- `ownerName` in `brand/brand.json`, spelled as in both store accounts. The app's Privacy policy page shows only the support address until then. The same name goes into the copyright line and the website.
- On the website, on the day that name is known: put it into the six gaps (`class="blank"` on Privacy, Terms and `press.html`, in both languages) and, in the same change, run the one command in that repository's `README.md` that takes `noindex` off. Everything else that search engines need is there. The two pages with sample cards, the two for testers and the "not found" page keep `noindex`. The two `press.html` keep it until the launch.
- On the website, on the day the app is out: say so to Claude. One command there does it (`design/launch.py`, the first lines of that repository's `README.md`). It needs the name above, and for the iPhone the address of the App Store page.
- On the website, once the closed test is published: copy the joining link from Play Console (Test and release > Testing > Closed testing > Manage track > Testers) into the marked gap (`class="blank"`) of `public/testers.html` and `public/hi/testers.html`, and take out the line "The test has not started yet" in both. Then send people https://tidymento.app/testers.html or https://tidymento.app/hi/testers.html together with the invitation in `docs/input/launch/invite_whatsapp.md`. No other page links there.
- Nothing for the question about a rating (B45), but one gap to know of: the app has no page in either store yet. On Android "Rate" opens `https://play.google.com/store/apps/details?id=` with the app id from `brand.json`, which says "not found" until the app is published. On the iPhone Apple's own question needs no number. The number Apple gives the app (Apple ID, under App Information in App Store Connect) **does not exist yet**. It is needed only if we ever link to the App Store page, from the website for example.
- Address, phone number, bank and tax details in both accounts.
- A name, phone number and email for Apple's reviewers.

**Do**
- Pay for and open the two accounts, and create the product `pro_lifetime` in each.
- Keep paying for tidymento.app every year (it is with Hostinger). The app and both stores link to it.
- Put the films on GitHub: https://github.com/Priyanka15802/gallery-cleaner/releases/new, tag `film`, the nine files from Claude's message or from `out/film`, and tick "Set as a pre-release". Everybody can see them there.
- Put the wide films on YouTube, if Google Play should show one. Nobody else may publish them.
- Take the picture of the Pro page for Apple, on a real iPhone.
- Put the film for Google's form on YouTube as "unlisted", before a version in which the search goes on behind other apps. It is filmed (B57): see "Check first".
