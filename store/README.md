# The store pack

Everything for the Google Play and App Store pages, in English and Hindi.

> **Nothing goes to a store yet.** The owner chose the name Tidymento on 25 December 2026. No trademark register has been searched for it, so a trademark lawyer should look at it before the first release. The icon is final: the wooden camera that washes. The app id can never change after the first upload, so do not upload a build until the name and the id are settled.

## After a new name, a new icon or a changed screen

```
bash store/make.sh
```

It writes everything in `ready/` again, and copies the name and icon into the app. The name, taglines, app id and prices come from `brand/brand.json`, and the icon from `brand/icons/icon_1024.png`. Then look at the pictures, and commit `ready/` with the change. A test fails when the texts in `ready/` are old. No test notices old pictures.

| Folder | What |
| --- | --- |
| `words/` | The texts to edit. `{name}` and similar marks are filled in from `brand/brand.json`. |
| `ready/google_play`, `ready/app_store` | Copy and upload from here. Never edit by hand. |
| `ready/forms` | Answers for the forms, and notes for the reviewers |

The screenshots are the real screens of the app with pretend images, drawn by `apps/app/tool/store_pictures.dart`. No picture is of a real person or a real document.

If the new name does not fit the store's 30 letters, the script says so. The Hindi title is in `words/hi/google/title.txt` and `words/hi/apple/name.txt`.

## Check first

The pack describes the finished app. These have to be true before anything is sent:

- [ ] A trademark lawyer has looked at the name, and the owner has decided to go ahead with it.
- [x] The new icon is in `brand/icons`, and `make.sh` was run after that.
- [ ] The real engine works on a phone. It is in every release build since B8, and was tried on emulators only.
- [ ] Buying, waiting payments and restoring were tried in both stores' test shops (B6b).
- [ ] iPhone: the engine exists (A10). The app has its sentence for the photo question.
- [ ] The website is live at the address in `brand.json`, and its privacy page matches the app.
- [ ] Every line of both descriptions was read once more beside the finished app. Videos are left out, because the app does not have them yet. Festival reminders came with B8 and can be added to the texts.
- [ ] Someone who speaks Hindi at home has read the Hindi texts.

## Only the owner can do these

**Decide**
- Whether to release under this name, after the lawyer's answer. If the name changes again, the app id and the web address change with it.
- The icon.
- A personal or a company account at Google. A personal account that sells something shows the owner's full address to everyone, and a new one needs a closed test with 12 people for 14 days before it can publish.
- The countries. The texts speak to Indian and desi families everywhere, and `ready/forms/google_play_forms.md` suggests where to start.
- The age group on Google Play. 18 and over is suggested.

**Fill in**
- `supportEmail` in `brand/brand.json`, once the address receives mail. Until then the forms say "not filled in yet".
- `ownerName` in `brand/brand.json`, spelled as in both store accounts. The app's Privacy policy page shows who is responsible as soon as the name and the email are there. The same name goes into the copyright line and the website.
- Address, phone number, bank and tax details in both accounts.
- A name, phone number and email for Apple's reviewers.

**Do**
- Pay for and open the two accounts, and create the product `pro_lifetime` in each.
- Buy a web address for the new name and connect it, then put it in `siteUrl` in `brand/brand.json`. Until then `siteUrl` is the page on GitHub, which works.
- Take the picture of the Pro page for Apple, on a real iPhone.
- Record the short video, if Google asks for one.
