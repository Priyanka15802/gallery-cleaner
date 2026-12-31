# The two stores, step by step (Track C, task C15)

Written on 25 December 2026 for the owner, who has never published an app, and followed once more from the first line to the last on 27 December (Track B, B52). Part 1 goes from opening a personal Google Play developer account to day 1 of the closed test. Part 2 goes from joining the Apple Developer Program to the first TestFlight testers. Each numbered line is one click or one action.

## How to read this

- **[Owner only]**: a step that only the owner can do, because it pays, proves who the owner is, signs an agreement or accepts terms, or gives tax or bank details. Nobody else, and no Claude session, does these.
- **[Not ready: …]**: a step that needs something that does not exist yet. The link goes to the file in this repository that tracks it.
- `store/ready/...`: a file to copy from or upload. Open it on GitHub, or in your copy of the repository. Never type the texts again by hand: copy and paste the whole file.
- `[your email]`, `support@tidymento.app` and the like: placeholders. Fill them in on the day. Never write the real values into this repository, which is public.
- Text in "quotes" is copied from Google's or Apple's help pages. Everything else is our reading of them.

**Sources.** Each part names the help pages it comes from. They were read on 24 and 25 December 2026, India time. None of them showed a "last updated" date, so the date given with each link is the day it was read. Two pages could not be used: `play.google.com/console/about` now sends visitors to another site, and `developer.apple.com/programs/enroll/` did not load. Both count as tried. Menus in the consoles change often. If a button has another name on the day, look for the nearest match, and do not guess an answer to a question that is not here: answer it from what the app does.

## The shortest way to a first upload

Not all 100 steps come before the first upload. In this order, each part can start as soon as the one before it is done:

1. **The account and the app:** steps 1 to 17 and 27 to 36. Google's check of who you are can take days, so start here.
2. **The upload, for yourself only:** step 63, then [`first_upload.md`](first_upload.md), then part 6b. No store page, no forms and no review are needed for it.
3. **Getting paid and Pro:** steps 18 to 26 and 87 to 94, to try buying on your own phone.
4. **The store page and the forms:** steps 37 to 62. Your name is on the website since 29 December.
5. **The closed test with 12 people or more:** steps 67 to 86 and 95 to 100.

## Before you start

Have these ready. Without them, you will stop halfway. The top of [`store/README.md`](../../../store/README.md) says which of them are still missing.

| What | For | Where it is tracked |
| --- | --- | --- |
| The decision to go ahead under the name Tidymento. The app id `app.tidymento.gallery` can never change after the first upload. | Both stores | "Check first" in [`store/README.md`](../../../store/README.md) |
| A support email address that receives mail. **Ready since 26 December:** `support@tidymento.app` | Both stores | [`brand/brand.json`](../../../brand/brand.json) (`supportEmail`) |
| Your full legal name, Nitin Vijay Pandit, spelled the same in both accounts. It is in `ownerName` since 29 December | Both stores, copyright line, website | [`brand/brand.json`](../../../brand/brand.json) |
| The website live, with `privacy.html`, `hi/privacy.html`, `support.html` and `hi/support.html` showing your name and the support email | Both stores | "Check first" in [`store/README.md`](../../../store/README.md) |
| The private Android upload key and its password. It is made on your Mac during the first upload, not before. | Google Play | Part 3 of [`first_upload.md`](first_upload.md) |
| A Mac with Xcode 26 or later | The iPhone build | [`tool/RELEASE.md`](../../../tool/RELEASE.md) |
| An Android phone with Android 10 or later that is not rooted | Google's device check | Below, step 15 |
| A credit or debit card in your own name. Not a prepaid card. | Google's fee | Below, step 9 |
| An Indian government photo ID and a proof of address issued within the last 90 days, with the same name and address as each other | Google's identity check | Below, steps 11 and 12 |
| An iPhone or iPad with Face ID, Touch ID or a passcode, signed in to iCloud, with your Apple Account using two-factor authentication | Apple's enrolment | Below, Apple steps 1 to 3 |
| 15 to 20 testers' Gmail addresses, kept privately, never in this repository | Google's closed test | [`docs/input/launch/README.md`](README.md) |
| The price. **Decided on 26 December:** ₹199 at launch | Both stores | [`brand/brand.json`](../../../brand/brand.json) (`launchPriceInr`) |

---

# Part 1: Google Play

## 1. Open the developer account

Sources: [Get started with Play Console](https://support.google.com/googleplay/android-developer/answer/6112435) (read 25 Dec 2026), [Required information to create a Play Console developer account](https://support.google.com/googleplay/android-developer/answer/13628312) (read 25 Dec 2026), [Verify your developer identity information](https://support.google.com/googleplay/android-developer/answer/10841920) (read 25 Dec 2026), [Required documents: India](https://support.google.com/googleplay/android-developer/answer/15633622?hl=en&co=GENIE.CountryCode%3DIN) (read 25 Dec 2026), [Device verification requirements](https://support.google.com/googleplay/android-developer/answer/14316361) (read 25 Dec 2026), [Registering Play package names](https://support.google.com/googleplay/android-developer/answer/16984799) (read 25 Dec 2026), [Supported locations](https://support.google.com/googleplay/android-developer/answer/9306917) (read 25 Dec 2026).

Google's rules, quoted: you must be "at least 18 years of age". "There is a US$25 one-time registration fee." Accepted cards: Mastercard, Visa, American Express, and Visa Electron outside the US. "Google Play does not accept prepaid cards." Google "may require a valid government ID and a credit card, both issued under your legal name", and "If this information is invalid, Google does not refund your registration fee." India supports both developer and merchant registration, in INR.

What Google shows to everyone for a personal account: your legal name, your country, your developer email, and, because the app sells Pro, "your full address". This was the owner's choice on 25 December. Decide before step 3 if that has changed.

**Trader or non-trader.** Google asks every new account. The answer here is **Non-trader** (29 December), and it holds only while the app is not offered in the United Kingdom or the European Economic Area ([Google's page](https://support.google.com/googleplay/android-developer/answer/17594752), read in a copy of 26 December 2026). It can be changed under **Manage account > Account details > About you**. As a "Trader", your phone number is shown in the store too. **[Owner only]**

1. On a computer, sign in to the Google Account that will own the developer account: `[your Google Account]`. Use one you will keep for years.
2. Open Play Console and choose to create a developer account (the "Get started" page links to the sign-up page).
3. Choose the account type **Personal**. **[Owner only]**
4. Enter the developer name, which is shown on Google Play: `Nitin Vijay Pandit`. It could differ from your legal name, but the app and the website show this one.
5. Enter your legal name and legal address, exactly as on your ID and proof of address. **[Owner only]**
6. Enter the contact email and contact phone number for Google, and type in the one-time code that each receives. **[Owner only]**
7. Enter the developer email, which is shown on Google Play (`support@tidymento.app`), and type in its one-time code. The page says these addresses "must remain operational for the duration of your developer account".
8. Read and accept the Google Play Developer Distribution Agreement. **[Owner only]**
9. Pay the one-time fee of US$25 with your own card. **[Owner only]** (Our note, not Google's: ask your bank first whether the card is enabled for international online payments.)
10. When asked, link a Google payments profile, or create a personal one. Its name and address must match your documents exactly. **[Owner only]**
11. Upload one Indian government photo ID: an India passport, a driving licence, a voter ID or a PAN card. It must be valid, in colour, clear and well lit, and not a photocopy. **[Owner only]**
12. Upload one proof of address: a government photo ID with the address on it, a utility bill (electricity, water, gas, internet, cable TV), an insurance statement, or a credit card or bank statement. It must be "issued within the last 90 days", and the name and address must exactly match the payments profile. **[Owner only]**
13. Wait for the result by email. The pages give no time for this.
14. In Play Console, on the Home page, find the task "Verify that you have access to an Android mobile device" and click **View details**.
15. Scan the QR code with your Android phone (Android 10 or later, not rooted) and install the Play Console app.
16. In the Play Console app, sign in as the account owner, select your developer account, tap **Verify** and follow the screens. **[Owner only]** Google says it "should take less than a minute".
17. Back on the computer, open **Manage account > Account details** and check that your identity shows as verified.

Package names: since 30 September 2026, "all Play packages must be registered to meet Android developer verification requirements". Google "will attempt to auto-register both existing and new Play apps". After the first upload (part 6b), look at the notice above the app list on the Home page. If it says that registration failed, follow its guidance and tell Track A, because the manual way needs a small signed APK.

## 2. Set up getting paid

**You can do part 3 and the internal test (part 6b) first**, in the order of [`yes_day.md`](yes_day.md). This part is needed before Pro can have a price. Sources: [Create a payments profile](https://support.google.com/googleplay/android-developer/answer/7161426) (read 25 Dec 2026), [Enter merchant bank account information](https://support.google.com/googleplay/android-developer/answer/7161440) (read 25 Dec 2026), [Tax rates and VAT](https://support.google.com/googleplay/android-developer/answer/138000) (read 25 Dec 2026).

18. In Play Console, open **Settings > Payments profile** and click **Create payments profile**. **[Owner only]**
19. Enter the name and a physical address (not a PO box). The name "appears to customers and on receipts". **[Owner only]**
20. Enter yourself as the primary contact, with `[your email]`. **[Owner only]**
21. Under public business information, enter the website `https://tidymento.app/`, the customer support email `support@tidymento.app`, a product category, and the name for customers' card statements (for example `TIDYMENTO`).
22. Click **Submit**.
23. Open **Manage account > Play apps settings > Monetization settings > Payments profile**. Under "How you get paid", click **Choose payment method**, then **Add Payment Method**. **[Owner only]**
24. Choose the bank's country, India, and fill in the fields it shows. Enter the account holder name "exactly as it appears on your bank statement". Google's India section says "Payouts will arrive in US Dollars" and asks for the SWIFT-BIC and the account details: "work with your bank" to get them right. **[Owner only]**
25. Click **Save**. If Google asks you to verify a small deposit, check your bank statement within 72 hours and follow the link it gives. Google says it "will never ask for your account info via email". **[Owner only]**
26. Tax: for developers in India, Google says it is your responsibility "to determine whether you need to obtain a Goods and Services Tax Identification Number (GSTIN)", and that Google deducts "withholding tax and GST TCS (Tax Collection at Source), if any". Ask a tax adviser before the first sale. **[Owner only]**

## 3. Create the app

Source: [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152) (read 25 Dec 2026). Answers from [`store/ready/forms/google_play_forms.md`](../../../store/ready/forms/google_play_forms.md).

**[Not ready: the name decision in "Check first", [`store/README.md`](../../../store/README.md)]** The package name entered here is "unique and permanent", and Google says it "can't be deleted or reused".

27. In Play Console, click **Create app**.
28. App name: paste `store/ready/google_play/english/title.txt` (Tidymento: Gallery Cleaner).
29. Package name: `app.tidymento.gallery`. Look at every letter, because it can never be changed.
30. Default language: **English (India) – en-IN**.
31. App or game: **App**.
32. Free or paid: **Free**. Pro is sold inside the app, and a free app can never be made paid.
33. Contact email: `support@tidymento.app`.
34. Under **Declarations**, tick "Developer Program Policies" and "US export laws". **[Owner only]**
35. Tick to accept the "Play App Signing Terms of Service". **[Owner only]**
36. Click **Create app**.

## 4. Store settings and the store listing

Sources: [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152) (read 25 Dec 2026), [Add preview assets](https://support.google.com/googleplay/android-developer/answer/9866151) (read 25 Dec 2026). Limits from Google: app name 30 characters, short description 80, full description 4,000; feature graphic 1024 × 500; 2 to 8 phone screenshots; alt text 140 characters or fewer. Every file in `store/ready` fits these limits (checked in [`docs/input/store.md`](../store.md)).

37. Open **Grow users > Store presence > Store settings**. Category: **App**, then **Tools**.
38. Under "Contact Details", enter the email `support@tidymento.app` and the website `https://tidymento.app/`. Leave the phone number empty. Click **Save**.
39. Open **Grow users > Store presence > Main store listing** (under "Store listings").
40. App name: paste `store/ready/google_play/english/title.txt`.
41. Short description: paste `store/ready/google_play/english/short_description.txt`.
42. Full description: paste `store/ready/google_play/english/full_description.txt`.
43. App icon: upload `store/ready/google_play/icon_512.png`.
44. Feature graphic: upload `store/ready/google_play/english/feature_graphic.png`. Alt text: the line under `feature_graphic.png` in `store/ready/google_play/english/picture_descriptions.txt`.
45. Phone screenshots: upload `1_shelves.png`, `2_review.png`, `3_alike.png`, `4_why.png`, `5_safe.png`, `6_confirm.png` and `7_private.png` from `store/ready/google_play/english/`, in that order.
46. For each screenshot, paste its alt text: the line under its file name in `store/ready/google_play/english/picture_descriptions.txt`.
47. Click **Save**.
48. Only after somebody who speaks Hindi at home has read it (otherwise skip steps 48 to 51, and the Hindi parts of steps 80 and 91): add Hindi (hi-IN) as a store listing language. Google's page says "You can also add localized graphic assets for your store listing pages" but does not name the button; look on the store listing page for the option to manage translations and add your own.
49. In Hindi, paste `store/ready/google_play/hindi/title.txt`, `short_description.txt` and `full_description.txt`.
50. In Hindi, upload `store/ready/google_play/hindi/feature_graphic.png` and the seven screenshots from the same folder, in number order, with the alt texts from `store/ready/google_play/hindi/picture_descriptions.txt`.
51. Click **Save**.

**If the full description in Play Console has no line "Photos that look alike",** you pasted the older texts. Then paste these again (English; Hindi the same way, once it is read):

- **a.** Full description (step 42).
- **b.** Screenshots (step 45): take away `1_shelves.png` and `4_safe.png`, upload `1_shelves.png`, `3_alike.png` and `5_safe.png` from the new folder, and drag them to the first, third and fifth place. The other four are the same pictures as before. Then paste the texts of these three (step 46).
- **c.** Sign-in details (step 54): the notes for Google's reviewers.
- **d.** Photo and video permissions (step 83): the reason for photos.

**If that text has no line "Look for moved images in the app's Bin",** paste **a** and **c** again (since 1 January).

Everything else is unchanged: name, short description, icon, wide picture, data safety and all other forms.

## 5. App content

Source for the path: [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455) (read 25 Dec 2026). All forms are on **Monitor and improve > Policy and programs > App content**. Answers from [`store/ready/forms/google_play_forms.md`](../../../store/ready/forms/google_play_forms.md).

52. **Privacy policy**: click **Start declaration**, enter `https://tidymento.app/privacy.html`, click **Save**. Google: it must be a public web page, "not a PDF".
53. **Ads**: click **Start declaration**, choose **No**, click **Save**.
54. **Sign-in details (app access)**: Google asks for details only "if access is restricted". Say that the whole app works without signing in. If there is a box for other instructions, paste `store/ready/forms/notes_for_google.txt`, or, if it is too long for the box, the short notes in `google_play_forms.md`. Click **Save**.
55. **Content rating**: click **Start**, enter `[your email]` for the rating body (IARC), choose the category for all other app types, answer as in the "Content rating" table of `google_play_forms.md`, check the summary, then submit. Source: [Content ratings](https://support.google.com/googleplay/android-developer/answer/9859655) (read 25 Dec 2026). Google's pages do not list the questions, so the table comes from general knowledge: read each question.
56. **Target audience and content**: click **Start**, choose **18 and over** only, answer the questions, click **Save**. On the same screen there is an optional box to stop users Google believes are minors from downloading or buying. That is your choice; the forms do not ask for it. Source: [Target audience](https://support.google.com/googleplay/android-developer/answer/9867159) (read 25 Dec 2026). Google reviews this answer, "up to 7 days".
57. **News and magazine apps**, if it is in the list: answer that it is not a news app. Source: [News and magazine apps](https://support.google.com/googleplay/android-developer/answer/16189314) (read 25 Dec 2026).
58. **Data safety**: click **Start**, read the overview, click **Next**. To "collects or shares any of the required user data types", answer **No**. Click **Next**, check the store listing preview, and click **Submit**. Source: [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) (read 25 Dec 2026; its newest change-log entry is 5 December 2023). This "No" stays true only while the release build has no internet permission (risk 12 in [`docs/input/store.md`](../store.md)).
59. **Government apps**: click **Start**, say that it is not a government app, click **Save**. Source: [Government information](https://support.google.com/googleplay/android-developer/answer/9514050) (read 25 Dec 2026).
60. **Financial features**: click **Start**, tick "My app doesn't provide any financial features", click **Next**, then **Save**. Every app on a testing track must fill this in. Source: [Financial features declaration](https://support.google.com/googleplay/android-developer/answer/13849271) (read 25 Dec 2026).
61. **Health apps**: click **Start**, tick "My app doesn't provide any health features", click **Next**, then **Save**. Source: [Health apps declaration](https://support.google.com/googleplay/android-developer/answer/14738291) (read 25 Dec 2026).
62. **Advertising ID**, if it is in the list: answer that the app does not use it. The help page read for this ([Advertising ID](https://support.google.com/googleplay/android-developer/answer/6048248), read 25 Dec 2026) does not describe the form.

The photo and video permissions form comes later (step 83), because Google checks permissions "when you add your Android App Bundle to a release".

## 6. Make the signed app bundle (on your Mac)

**The easy way, without Flutter:** GitHub builds the bundle, and your Mac only signs it. Do step 63, then follow [`first_upload.md`](first_upload.md) in place of steps 64 to 66. It has every click.

Steps 64 to 66 are the way for a Mac that has Flutter, from [`tool/RELEASE.md`](../../../tool/RELEASE.md). Neither way uploads anything.

63. Check that every box under "Before the first upload" in "Check first" of [`store/README.md`](../../../store/README.md) is ticked. The other boxes there come later. **[Not ready: the name decision]**
64. Once only: run `bash tool/make_release_key.sh`, choose a password of at least 12 characters, save it in your password manager, and copy the key from `release-keys` in your home folder to a second safe place. **[Owner only]**
65. Get the newest `main` and run `bash tool/build_release.sh android`. It asks for the key's password and stops if anything is wrong (the pretend gallery, internet permission, other photo permissions than the forms name, a target below Android 16, the public test key).
66. Find the `.aab` in `out/release/android-<version>-<number>/`, and keep that whole folder.

Google's side of signing: a new app is enrolled in Play App Signing with Google-generated keys. Your key is only the upload key. If you lose it, Google can reset it ("Request upload key reset" on the Play app signing page). Source: [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756) (read 25 Dec 2026).

## 6b. The internal test, for yourself first

Sources: [Set up an open, closed, or internal test](https://support.google.com/googleplay/android-developer/answer/9845334), [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465), [Test in-app billing with application licensing](https://support.google.com/googleplay/android-developer/answer/6062777), [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348) (all read 27 Dec 2026, from copies stored between 8 and 25 December).

An internal test takes up to 100 people whom you name. A new personal account may start one at once, before the store page and the forms are filled in, and Google may skip its review. These days do not count towards the 14 days of the closed test. The steps have letters, because other files name the numbers of this one.

- **a.** Open **Test and release > Testing > Internal testing** and click **Create new release**.
- **b.** Upload the `.aab`: part 5 of [`first_upload.md`](first_upload.md).
- **c.** Release name and notes: also in part 5 of `first_upload.md`.
- **d.** Click **Next**, mend every error, and start the rollout. If Google asks for the form about photos and videos already here, do step 83 now.
- **e.** Open the **Testers** tab, click **Create email list**, name it `Owner`, enter the Gmail address of the Play Store on your own phone, click **Save changes**, then **Create**. Tick the list.
- **f.** Feedback: `support@tidymento.app`. Click **Save changes**.
- **g.** **First remove the test build from GitHub from that phone**, if it is there: hold the icon of Tidymento, then **Uninstall**. It has the same id and another signature, so Android does not let Google's version over it, and the other way round. Before that, bring back from the bin what you still want. Your images stay where they are, Engine Lab may stay too, and the app searches once more from the start. *Suggestion:* take the Galaxy M31 for Google's version and leave the test build on the Pixel, so that you can go on trying each day's build there.
  Then copy the link on that page, open it on your phone with that Google account, become a tester, and install the app from there. The first link can take some hours to work. The app may have a name that Google made up until its first review.
- **h.** For buying: open **Manage account > Play apps settings > Monetization settings > License testing**, choose your list and click **Save changes**. Your own publishing account is always a licence tester. A licence tester pays nothing.
- **i.** Create Pro now, steps 87 to 93 (it needs the payments profile, steps 18 to 26; leave out step 91 until Hindi is one of the languages), and try it: buy it, close the payment page once without paying, and tap "Restore purchase" in Settings. Tell Track B what happened (task B6b).
- **j.** When you move on to the closed test, leave the internal test with the same link. As long as you are in it, your phone does not get the version from the closed test. Do not put the 12 testers on the internal list.

## 7. The closed test

Sources: [Set up an open, closed, or internal test](https://support.google.com/googleplay/android-developer/answer/9845334) (read 25 Dec 2026), [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348) (read 25 Dec 2026), [Photo and video permissions](https://support.google.com/googleplay/android-developer/answer/14115180) (read 25 Dec 2026).

Limits from Google: 2,000 testers per email list, 50 lists per track. A CSV upload replaces the addresses already in the list, and "Play Console doesn't accept CSV files in UTF-8 with BOM format".

67. Open **Test and release > Testing > Closed testing** and click **Manage track**.
68. Open the **Testers** tab and click **Create email list**.
69. List name: `Tidymento testers`.
70. Paste the testers' Gmail addresses, separated by commas, or click **Upload CSV file**. Keep the list only in Play Console or a private sheet, never in this repository.
71. Click **Save changes**, then **Create**.
72. Tick the new list. (Or, with a Google Group: choose **Google Groups** and enter the group's `@googlegroups.com` address; testers then join the group before they opt in.)
73. Feedback URL or email: `https://tidymento.app/support.html` or `support@tidymento.app`. It is shown on the opt-in page.
74. Click **Save changes**.
75. Choose the countries for the track. Include India and the countries of every tester. Google's page points to a separate article for this; the suggested list is in `google_play_forms.md`. Leave out the United Kingdom and the European Economic Area while the account is "Non-trader": Google's page makes no exception for tests. So a tester whose Play Store is set to one of these countries cannot take part yet.
76. Open the **Releases** side of the track and click **Create new release**.
77. Follow the on-screen steps for Play App Signing and keep Google's key.
78. Click **Add from library** and choose the version from the internal test (part 6b). If there is a newer one, or you skipped the internal test, click **Upload** and choose the `.aab` from step 66 or from [`first_upload.md`](first_upload.md).
79. Release name: the version and number from the folder name, for example `0.1.0 (123)`. Only you see it.
80. Release notes: paste the text of `store/ready/google_play/english/release_notes.txt` between `<en-IN>` and `</en-IN>`, and that of `hindi/release_notes.txt` between `<hi-IN>` and `</hi-IN>`, if Hindi goes along. Google takes at most 500 characters in each language, and `store/make.sh` checks that.

81. Click **Save as draft**, then **Next**.
82. Under "Errors summary", click **Show more** and fix every error. Warnings can wait.
83. Go back to **App content** and open **Photo and video permissions**. For photos, paste the reason under "For photos, paste this as the reason" in `store/ready/forms/google_play_forms.md`. If there is room for more, add the second paragraph. If videos are asked about, paste the paragraph under "For videos, paste this". Click **Save**. (Google allows broad access for apps whose core use is "managing and maintaining all of users' photos/videos". The form's own questions are not on Google's pages, so read them on the day.)
84. Back on the release, click **Save** or **Start rollout to Closed testing**, whichever the button says.
85. Open **Publishing overview**. Under "Changes ready to send for review", send the changes for review. **[Owner only: this sends your app and answers to Google]**
86. Wait for the review. The track shows **Published** when it is done. Google says the test link "can take several hours to become available" after a first publish.

## 8. The Pro product

Source: [Create an in-app product](https://support.google.com/googleplay/android-developer/answer/1153481) (read 25 Dec 2026). The app must declare the billing permission. The app's payment library adds it, and Play Console usually needs an uploaded bundle that has it, so do this after the first upload (part 6b). Google's page [Getting ready](https://developer.android.com/google/play/billing/getting-ready) says the same: an app on any track, the internal test included, comes first (read 27 Dec 2026). Limits: title up to 55 characters, description up to 200. "You can't change or reuse a product ID after the product has been created."

87. Open **Monetize with Play > Products > One-time products** and click **Create product**.
88. Product ID: `pro_lifetime`.
89. Title: paste `store/ready/google_play/english/pro_title.txt` (Pro).
90. Description: paste `store/ready/google_play/english/pro_description.txt`.
91. Add Hindi and paste `store/ready/google_play/hindi/pro_title.txt` and `pro_description.txt`.
92. Price: enter ₹199 for India and check the prices Google works out for the other countries.
93. Click **Save**, then **Activate**. **[Owner only: this puts a price on sale]**
94. Trying the purchase in Google's test shop is Track B's task B6b, and needs a licence tester on your account ([`docs/TRACK_B.md`](../../TRACK_B.md)). Steps h and i of part 6b are the way.

## 9. Day 1 of the closed test

Sources: [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465) (read 25 Dec 2026), [Set up a test](https://support.google.com/googleplay/android-developer/answer/9845334) (read 25 Dec 2026).

The rule: "Developers with personal accounts created after November 13, 2023, must run a closed test for their app" with at least 12 testers who stay opted in for 14 days in a row. Until then, Production is closed.

95. On **Closed testing > Manage track > Testers**, copy the opt-in link. It appears only when the track is **Published**. Give it to Claude too: it goes into https://tidymento.app/testers.html, which has the steps for your testers (`store/README.md`, "Fill in").
96. Send it to each tester with the message in [`invite_whatsapp.md`](invite_whatsapp.md), with `[opt-in link]` filled in. **[Owner only: you send the messages]**
97. Each tester opens the link on their phone with the same Google Account that you listed, taps to become a tester, and installs the app from Play.
98. Write down, privately, the date on which the 12th tester opted in. The 14 days count from that day. A tester who leaves and comes back starts again.
99. On day 7, send the reminder in `invite_whatsapp.md`, and collect answers with [`tester_questions.md`](tester_questions.md).
100. After 14 full days with 12 or more testers, open **Dashboard** and click **Apply for production**. Fill in the three parts: "About your closed test", "About your app/game" and "About your production readiness". The questions and draft answers are in [`production_questions.md`](production_questions.md). Unsaved answers are lost if you leave the page. **[Owner only]**

What to expect: Google says the review "usually takes seven days or less, but can occasionally take longer". The earliest day to apply is 14 days after the 12th tester has opted in: 18 January if that is 4 January, and Production about a week later. Google may also ask for more testing if engagement was low.

---

# Part 2: Apple App Store and TestFlight

## 1. Join the Apple Developer Program as an individual

Sources: [Enrollment](https://developer.apple.com/support/enrollment/) (read 25 Dec 2026), [Purchase and activation](https://developer.apple.com/support/purchase-activation/) (read 25 Dec 2026), [Enrolling in the Apple Developer app](https://developer.apple.com/help/account/membership/enrolling-in-the-app/) (read 25 Dec 2026), [Identity verification](https://developer.apple.com/help/account/membership/identity-verification/) (read 25 Dec 2026).

Apple's rules, quoted: "Enrollment in India is only available through the Apple Developer app." "The Apple Developer Program annual fee is 99 USD … in local currency where available. Prices may vary by region and are listed in local currency during the enrollment process." In the app, "membership is provided on an annual basis as an auto-renewable subscription that renews until cancelled." For individuals, "your personal legal name will be listed as the seller on the App Store."

1. Pick the device: an iPhone or iPad with Face ID, Touch ID or a passcode, or a Mac with the T2 Security Chip and Apple silicon. "You must use the same device for the entire enrollment process."
2. Sign in to iCloud on it, and make sure your Apple Account has two-factor authentication turned on.
3. Install, or update to, the latest Apple Developer app.
4. Open the app and tap the **Account** tab.
5. Sign in with your Apple Account.
6. If asked, review the Apple Developer Agreement and tap **Agree**. **[Owner only]**
7. Tap **Enroll Now**, review the benefits and requirements, and tap **Continue**.
8. Enter your first name, last name and phone number, exactly as on your ID. No nickname or company name. **[Owner only]**
9. Take a picture of your passport or other government photo ID when asked. **[Owner only]**
10. Review what you entered and tap **Continue**.
11. Choose **Individual** as the entity type.
12. Review the Apple Developer Program License Agreement and tap **Agree**. **[Owner only]**
13. Review the yearly subscription and its price in rupees, and tap **Subscribe**. You can pay with a payment method on your Apple Account; for developers in India, Apple Account balance is also accepted. **[Owner only]**
14. Wait for the confirmation email. If none comes "within 24 hours", contact Apple Developer Support with your Enrollment ID.
15. On developer.apple.com/account, note your Team ID (ten letters and digits). The iPhone build needs it as `APPLE_TEAM_ID`. It is not secret, but keep it out of this repository.

## 2. Agreement, tax and bank (App Store Connect > Business)

Sources: [Sign and update agreements](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/) (read 25 Dec 2026), [Provide tax information](https://developer.apple.com/help/app-store-connect/manage-tax-information/provide-tax-information/) (read 25 Dec 2026; the page has no section on India), [Enter banking information](https://developer.apple.com/help/app-store-connect/manage-banking-information/enter-banking-information/) (read 25 Dec 2026).

The Paid Apps Agreement "must be active in order for you to submit or update paid apps and In-App Purchases."

16. Sign in to App Store Connect and click **Business** at the top.
17. On the **Agreements** tab, find the **Paid Apps** row and click **View and Agree to Terms**. Enter the two-factor code if asked. **[Owner only]**
18. Read the terms and click **Agree**. "Once you've accepted the terms of this agreement, you can't undo this action." **[Owner only]**
19. In **Tax Forms**, click **Add Tax Info**. If you live outside the United States, the W-8BEN "may be required"; answer the questions and Apple picks the form. **[Owner only]**
20. Check the answers and click **Submit**. **[Owner only]**
21. In **Bank Accounts**, click **Add Bank Account**. **[Owner only]**
22. Choose India as the bank's country and click **Next**.
23. Choose the account currency and Checking or Savings. Use "Don't know your [local clearing code number]?" to find your branch. Enter the account number. Click **Next**. **[Owner only]**
24. Enter the account holder's details "exactly as it appears on your bank account", tick "I have read and agree to the statement above", and click **Add**. **[Owner only]**

## 3. Register the bundle id

Source: [Register an App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/) (read 25 Dec 2026).

**[Not ready: the name decision, "Check first" in [`store/README.md`](../../../store/README.md)]** Apple: the bundle id "can't change … after you upload a build".

25. On developer.apple.com/account, open **Certificates, Identifiers & Profiles**, click **Identifiers**, then the **+** button.
26. Choose **App IDs** and click **Continue**. Check that the type **App** is selected and click **Continue**.
27. Description: `Tidymento`.
28. Choose **Explicit App ID** and enter `app.tidymento.gallery`.
29. Leave the capabilities as they are. "In-App Purchase is enabled by default for an explicit App ID."
30. Click **Continue**, check the details, and click **Register**.

## 4. Create the app in App Store Connect

Sources: [Add a new app](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/) (read 25 Dec 2026), [App information reference](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) (read 25 Dec 2026), [Localize app information](https://developer.apple.com/help/app-store-connect/manage-app-information/localize-app-information/) (read 25 Dec 2026). Answers from [`store/ready/forms/app_store_forms.md`](../../../store/ready/forms/app_store_forms.md). Name and subtitle: 2 to 30 characters.

31. In App Store Connect, open **Apps**, click **+** and choose **New App**.
32. Platform: **iOS**.
33. Name: paste `store/ready/app_store/english/name.txt`.
34. Primary language: **English (U.K.)**. Apple has no English (India).
35. Bundle ID: choose `app.tidymento.gallery`.
36. SKU: `gallery-cleaner-1`. It can never change, and only you see it.
37. User Access: **Full Access**.
38. Click **Create**.
39. In the sidebar, click **App Information**. Subtitle: paste `store/ready/app_store/english/subtitle.txt`.
40. Category: **Utilities**; secondary category: **Photo & Video**.
41. Content Rights: say that the app does not contain, show or access third-party content. It only shows what is already on the person's phone.
42. Click **Save**.
43. Click the language at the top right, find **Hindi** under "Not Localized" and click its **+**.
44. In Hindi, paste `store/ready/app_store/hindi/name.txt` as the name and `store/ready/app_store/hindi/subtitle.txt` as the subtitle, enter the privacy policy URL `https://tidymento.app/hi/privacy.html`, and click **Save**.

## 5. Age rating and App Privacy

Sources: [Set an app age rating](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/) (read 25 Dec 2026), [Manage app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/) (read 25 Dec 2026).

45. In **App Information**, under Age Ratings, click **Set Up Age Ratings**.
46. In the first list (in-app controls and capabilities), select nothing and click **Next**.
47. Go through each section and answer as in the "Age rating" table of `app_store_forms.md`: none or no for everything. Leave the age suitability URL empty.
48. Click **Save**. The forms expect 4+.
49. In the sidebar, click **App Privacy**. Next to Privacy Policy, click **Edit** and enter `https://tidymento.app/privacy.html`. Save. **[Not ready: the website, "Check first" in [`store/README.md`](../../../store/README.md)]**
50. Click **Get Started**, choose "No, we do not collect data from this app", and click **Save**. "You don't need to answer any further questions." If a **Publish** button shows at the top right, click it. This answer holds only while the iPhone app uses Apple's Vision and not Google's ML Kit (`app_store_forms.md`).

## 6. The Pro product

Sources: [Create consumable or non-consumable In-App Purchases](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/create-consumable-or-non-consumable-in-app-purchases/) (read 25 Dec 2026), [In-App Purchase information](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/) (read 25 Dec 2026), [Set a price for an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-a-price-for-an-in-app-purchase/) (read 25 Dec 2026), [View and edit In-App Purchase information](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/view-and-edit-in-app-purchase-information) (read 25 Dec 2026), [Turn on Family Sharing](https://developer.apple.com/help/app-store-connect/configure-in-app-purchase-settings/turn-on-family-sharing-for-in-app-purchases) (read 25 Dec 2026), [Submit an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/) (read 25 Dec 2026).

Limits from Apple: reference name up to 64 characters; product ID up to 100 and never editable or reusable; display name 2 to 30; description up to 45; review notes up to 4,000 characters.

51. In the sidebar, under **Monetization**, click **In-App Purchases**, then **+**.
52. Choose **Non-Consumable**.
53. Reference name: `Pro`. Product ID: `pro_lifetime`. Click **Create**.
54. Under **Price Schedule**, click **Add Pricing**.
55. Base country or region: **India**. Choose the price point nearest ₹199 (click "See Additional Prices" if needed), then **Next**.
56. Look at the prices Apple works out for the other countries, change none unless you want to, click **Next**, then **Confirm**.
57. Under **Localization**, click **Add Localization**: English (U.K.), display name from `store/ready/app_store/english/pro_name.txt`, description from `store/ready/app_store/english/pro_description.txt`. Save.
58. Add Hindi the same way, from `store/ready/app_store/hindi/pro_name.txt` and `pro_description.txt`. Save.
59. Leave **Family Sharing** off. "Once you turn on Family Sharing for an In-App Purchases in App Store Connect, you can't turn it off."
60. Under **Review Information**, click **Choose File** and upload a screenshot of the Pro page taken on a real iPhone. **[Not ready: the owner's picture of the Pro page, "Only the owner can do these" in [`store/README.md`](../../../store/README.md)]**
61. In **Review Notes**, paste the paragraph that starts "What Pro adds" from `store/ready/forms/notes_for_apple.txt`. Click **Save**.

The product is sent for review later, with the first App Store version: "The first … non-consumable … In-App Purchase … must be submitted with a new app version." That is after this guide ends.

## 7. Build and upload the iPhone app (on your Mac)

Sources: [Upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/) (read 25 Dec 2026), [Export compliance for beta builds](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-export-compliance-information-for-beta-builds/) (read 25 Dec 2026), and [`tool/RELEASE.md`](../../../tool/RELEASE.md).

Who does it: you, on your Mac. The repository's `iphone` workflow (`.github/workflows/iphone.yml`) only builds for the simulator and rehearses an App Store archive "without an Apple account. Its files are not kept." It cannot upload. Apple requires iOS apps to be built with Xcode 26 or later. **[Not ready: the iPhone engine is not ticked in [`docs/TRACK_A.md`](../../TRACK_A.md) (A10, waiting for a run on your iPhone), and "Check first" in [`store/README.md`](../../../store/README.md) is still open]**

62. Open Xcode, go to **Xcode > Settings > Accounts**, and sign in with your Apple Account.
63. Get the newest `main` and run `APPLE_TEAM_ID=XXXXXXXXXX bash tool/build_release.sh iphone`, with your Team ID from step 15 in place of the Xs.
64. Find the `.ipa` in `out/release/iphone-<version>-<number>/`, and keep that whole folder.
65. Install Apple's free **Transporter** app from the Mac App Store and sign in with your Apple Account. (Apple's page links to Transporter's own help for the steps.)
66. Add the `.ipa` to Transporter and click **Deliver**.
67. Wait for Apple's email that the build has been processed.
68. In App Store Connect, open the **TestFlight** tab. If the build says **Missing Compliance**, click **Manage**, answer that the app uses no encryption (as in `app_store_forms.md`), and click **Save**. The app's `Info.plist` already declares this, so the question should not come up.

## 8. TestFlight

Sources: [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/) (read 25 Dec 2026), [Provide test information](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-test-information/) (read 25 Dec 2026), [Add internal testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) (read 25 Dec 2026), [Invite external testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/) (read 25 Dec 2026), [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-review-information) (read 25 Dec 2026).

Limits from Apple: up to 100 internal testers, who must be App Store Connect users; up to 10,000 external testers per app. "You can test a build for up to 90 days." Up to six builds for TestFlight App Review in 24 hours. Apple has no 14-day rule like Google's.

69. In the **TestFlight** tab, under **Additional**, click **Test Information**.
70. Beta App Description (required): paste `store/ready/app_store/english/promotional_text.txt`.
71. Feedback Email: `support@tidymento.app`. It is also the reply-to address of the invitations.
72. Fill in the review contact: name, phone in international format (+91 …) and email. **[Owner only]**
73. Sign-in required: **No**. Review notes: paste `store/ready/forms/notes_for_apple.txt` (the limit is 4,000 characters, and `make.sh` checks it).
74. Click **Save**.
75. In the sidebar, click **+** next to **Internal Testing**, name the group `Owner`, and click **Create**. Apple needs an internal group before an external one.
76. Click **Invite Testers**, tick yourself, and click **Add**.
77. Tick **Enable automatic distribution**, then click **Add Builds** and choose the build.
78. Click **+** next to **External Testing**, name the group `Family testers`, and click **Create**.
79. Click **Add Builds**, choose the platform, version and build, and click **Add**.
80. In **What to Test**, paste: `Please try one shelf, "Why is this here?", Move to bin, and the bin. Tell us if anything you wanted to keep was ticked.`
81. Tick **Automatically notify testers**.
82. Click **Submit Review**. This sends the build to TestFlight App Review. **[Owner only: this sends your app to Apple]**
83. Wait. "The first build you submit requires a full review." Apple emails when it is approved. If it is rejected, open **App Review** in the sidebar to read why.
84. Add testers: click **+** next to **Testers** and add them by email, or click **Create Public Link**, choose **Open to Anyone**, set a tester limit (for example 25), click **Confirm**, and copy the link. **[Owner only: you send the invitations]**
85. Each tester installs Apple's free **TestFlight** app, then opens the email invitation or the public link on their iPhone.

What to expect: Apple gives no time for the first review. Testing starts as soon as the build is approved. Later builds of the same version "might not" need a full review.

---

## Counting

- Google Play: 100 steps, from the account to the request for Production, and the ten steps a to j of the internal test.
- Apple: 85 steps, from enrolment to the first external testers.

## Where these steps could stop

1. **Google's closed test clock.** Nothing can shorten the 12 testers × 14 days, and it starts only when the 12th tester opts in on a Published track. That needs the name decision, the signed app and your name on the website first. Production on Google Play is the second half of January at the earliest.
2. **Identity and payment checks for a personal account in India.** Google needs a proof of address from the last 90 days whose name and address match the payments profile exactly, and refuses prepaid cards. Apple enrols Indians only through the Apple Developer app on one device. A mismatch in either delays everything after it, and only the owner can fix it.
3. **Things that do not exist yet.** The iPhone engine tried on the owner's iPhone (A10), and the Pro-page picture for Apple. Both block a step above.
