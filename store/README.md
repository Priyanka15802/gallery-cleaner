# The store pack

Everything for the Google Play and App Store pages, in English, Hindi and Marathi.

> **Nothing in Marathi goes to a store before a native speaker of Marathi has read every line**, the words on the pictures too. Claude wrote it. `docs/input/marathi_store.md` lists the words to decide. Both `marathi` folders in `ready/` say so in `READ_FIRST.txt`. Delete that file from `words/mr/google` and `words/mr/apple`, and from `ready/`, once it is done. English and Hindi do not wait for it.

> **Nothing goes to a store yet.** The owner chose the name Tidymento on 25 December 2026. No trademark register has been searched for it, so a trademark lawyer should look at it before the first release. The icon is final: the wooden camera that washes. The app id can never change after the first upload, so do not upload a build until the name and the id are settled.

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

The pack describes the finished app. These have to be true before anything is sent:

- [ ] A trademark lawyer has looked at the name, and the owner has decided to go ahead with it.
- [x] The new icon is in `brand/icons`, and `make.sh` was run after that.
- [ ] The real engine works on a phone. It is in every release build since B8, and was tried on emulators only.
- [ ] Buying, waiting payments and restoring were tried in both stores' test shops (B6b). On the iPhone it works in Apple's local test shop, in a simulator. Apple's Sandbox and Google's test shop still need the owner's accounts.
- [ ] iPhone: the app works on a real iPhone, with photos and videos. The engine exists (A10, A14) and has run in simulators only.
- [ ] Screenshots: the row under Videos is there with the real engine, and payments, tickets and papers are not in it. It comes with A37 in `docs/TRACK_A.md`. Until then the app shows no such row, so take the lines about screenshots out of every description, the Pro texts and the notes for reviewers if the app goes out without it.
- [ ] The website is live at the address in `brand.json`, and its privacy page matches the app.
- [ ] The notice when a search is done exists in the app (A35), came once on a phone, and the website's privacy page names it. The policy in the app, How it works and the forms name it since B41. The website's words wait on the branch `claude/project-thread-kq2uyp` of `gallery-cleaner-site`.
- [ ] "You kept this one" exists in the app (A38), was seen on a phone, and the website's privacy page names it. The policy in the app and the notes for both stores name it since B44. The website's words wait on the branch `claude/project-thread-0yyvju` of `gallery-cleaner-site`.
- [ ] Every line of both descriptions was read once more beside the finished app. Videos are in since the engine finds them on both phones. Festival reminders are in since B34, which read every line beside the app of 26 December.
- [ ] Someone who speaks Hindi at home has read the Hindi texts, the lines in the film too.
- [ ] Someone who grew up speaking Marathi has read the Marathi texts and pictures, and the lines in the film. Until then, leave Marathi out of both stores.

## Only the owner can do these

**Decide**
- Whether to release under this name, after the lawyer's answer. If the name changes again, the app id and the web address change with it.
- The icon.
- A personal or a company account at Google. A personal account that sells something shows the owner's full address to everyone, and a new one needs a closed test with 12 people for 14 days before it can publish.
- The countries. The texts speak to Indian and desi families everywhere, and `ready/forms/google_play_forms.md` suggests where to start.
- The age group on Google Play. 18 and over is suggested.

**Fill in**
- `ownerName` in `brand/brand.json`, spelled as in both store accounts. The app's Privacy policy page shows only the support address until then. The same name goes into the copyright line and the website.
- On the website, on the day that name is known: put it into the six gaps (`class="blank"` on Privacy, Terms and `press.html`, in both languages) and, in the same change, run the one command in that repository's `README.md` that takes `noindex` off. Everything else that search engines need is there. The two pages with sample cards, the two for testers and the "not found" page keep `noindex`. The two `press.html` keep it until the launch.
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
- Record the short video, if Google asks for one.
