# C4. The website, as a stranger

25 December 2026

**Summary.** I read the website as someone who has never heard of the app. The English and Hindi pages match each other closely: the same six pages, the same sections and the same anchors, and every link inside the site works. Most claims match `docs/PRODUCT.md`: one payment with no subscription or adverts, the 30-day bin, iPhone restore and emptying done in Photos, the name explained in one line ("A clean gallery, nothing more."), no religious sign, no banned words about anyone's images, and "images" kept apart from "photos". The worst problems are about trust and promises, not layout. Nobody is named as the maker and there is no working contact on the Privacy, Terms and Support pages, which both stores need. Pro promises videos and festival reminders that are not built yet. The privacy text does not mention Google's ML Kit. A launch price rise is announced with no date. The layout holds up at phone width in both languages.

**How I looked.** I used a cloud browser at 500 px wide, the narrowest it allows, with full-page screenshots of the home page in both languages, How it works, Privacy and the Hindi Support page. I clicked through the header, footer and language links. I read the source of every page in `public/` and `public/hi/` (a read-only clone of the website repository). A script checked every link and `#anchor` inside the site. For the outside links (GitHub's privacy statement, Google Play's refund page in English and Hindi, and Apple's reportaproblem.apple.com), I opened each one once and checked that it loads and goes where its text says. I did not sign in or click anything there. I compared the site against `CLAUDE.md`, `docs/PRODUCT.md`, the app's `app_en.arb` and `app_hi.arb`, `docs/TRACK_A.md`, `docs/TRACK_B.md` and both DECISIONS files. I could not test widths under 500 px. Going by the CSS, which has no fixed widths and scales the headings with the screen, 360 px should also be fine.

Items marked **Lawyer:** should be checked by a lawyer before release.

---

## 1. No maker and no working contact on any page

- **Where:** Privacy, under "Who is responsible". Terms, under "Who we are". Support, under "Write to us". The Hindi twins have the same gaps.
- **What a person sees:** yellow-highlighted placeholders, "[owner's name]" and "[support email, not open yet]". Support's refund steps say "If more than 48 hours have passed since you paid, write to us", but there is no address to write to.
- **Why it matters:** an app that asks to see every photo has to say who made it, or people will not trust it. Google Play wants the privacy policy to name the developer and give a privacy contact. The App Store wants a support URL with a way to reach you. Google's refund page, which the site links to, itself says that after 48 hours you should contact the developer, so this path ends nowhere.
- **Fix:** fill in both blanks on all six pages in one change, then remove the `robots` line as the README says. Until the address works, keep the "not out yet" notice and remove the "write to us" sentence from the refund steps.
- **Lawyer:** who is named as responsible for the data, whether a grievance or complaints contact is required for an Indian app, and whether a postal address has to be shown. Google Play shows a physical address publicly for developers who take payments, so the website and the store listing should agree.

## 2. Pro promises features that are not built yet

- **Where:** Questions, under "What is free, and what does Pro add?", which says "It also adds videos and festival reminders." The Hindi says the same: "साथ में वीडियो और त्योहारों के रिमाइंडर भी मिलते हैं". Terms, under "Free and Pro", points to "the features listed on the Pro screen".
- **What a person sees:** a firm promise that paying gets videos and reminders.
- **Why it matters:** PRODUCT.md does list them ("it adds the Pro shelves, videos and festival reminders"), but they are tasks still under "Should have" and not started: A12 (festival check), A14 (videos) and B12 (reminders) in the track files. The Pro screen today lists only shelves (`proWhat`: "Clear these shelves too:"). If launch comes without them, buyers paid for something missing. Those turn into refund requests and one-star reviews, and the claim is not "measured" in the CLAUDE.md sense. "Festival reminders" is also unclear to a stranger: a reminder of what, and when?
- **Fix:** list only what has merged. Until then, write "Later: videos and a gentle reminder after big festivals". Once they ship, explain reminders in one line, for example "After a big festival, the app can remind you once to clear the new wishes."
- **Lawyer:** whether selling a one-time purchase with features described as part of it, but not delivered, creates a refund duty.

## 3. The privacy page says nothing about Google's ML Kit

- **Where:** Privacy, under "What the app does not do". It says the app does not send "anything about them, to us or to anyone else" and has "no tools that report how you use it". The home page's "It works on your phone" makes the same promise.
- **What a person sees:** a promise that no outside code is involved.
- **Why it matters:** on Android the app reads text and finds faces with Google's ML Kit (`docs/TRACK_A.md` A4, `docs/DECISIONS_A.md` on 25 Dec). ML Kit is built to send usage figures to Google, and only the removed internet permission stops it (`apps/app/android/app/src/release/AndroidManifest.xml`, and the comment in the engine_lab manifest says "ML Kit asks for the internet to send usage reports"). `docs/DECISIONS_B.md` on 25 Dec already warns that on iPhone this would make the privacy page untrue. A10 says the iPhone app must use Apple's Vision instead. A4 is not finished yet, so "The Android app does not even have permission to use the internet" has not been checked with `tool/check_no_internet.sh` on a release build. The page is honest that it describes the app "as it is being built", but a privacy reader, a store reviewer or a journalist who opens the APK will find ML Kit.
- **Fix:** add one plain line, for example "To read words and notice faces on Android, the app uses Google's ML Kit, which runs on your phone. ML Kit is made to send Google basic usage figures, but the app has no internet permission, so nothing can be sent." Add the Hindi twin. Before release, run `tool/check_no_internet.sh` on the release APK and confirm that the iPhone build has no ML Kit.
- **Lawyer:** whether a bundled library whose reporting is blocked has to be disclosed, and whether Google Play's Data safety answers have to mention it.

## 4. A price rise is announced with no date

- **Where:** Questions, under "What is free, and what does Pro add?": "planned at ₹199 in India at launch and ₹299 later". The Hindi has the same line.
- **What a person sees:** a hint to buy early before the price goes up.
- **Why it matters:** PRODUCT.md does say "₹199 at launch and ₹299 later", but on a public page an open-ended "price goes up later" can read as pressure. If ₹299 never comes, ₹199 looks like a fake discount. PRODUCT.md also says "Never block or nag". If the launch price is not final yet, the site should not commit to it.
- **Fix:** say "One payment of ₹199 in India. No subscription and no adverts." Leave out the later price until there is a date, and update the line if the launch price changes.
- **Lawyer:** whether "launch price, higher later" with no end date falls under India's 2023 guidelines on dark patterns (false urgency) or the consumer protection rules on reference prices.

## 5. "Exact copies" also covers resized and re-compressed copies

- **Where:** How it works, step 2 ("compares images to find exact copies") and the "Exact copies" shelf. The Hindi is "एक जैसी कॉपी".
- **What a person sees:** a promise that only byte-for-byte copies are grouped.
- **Why it matters:** A3 in `docs/TRACK_A.md` also groups "near-copies with a 64-bit difference hash" and catches "resized or re-compressed copies". So the shelf will hold images that are not exact copies. That is honest-numbers territory: a person may trust the word "exact" and skip checking.
- **Fix:** let the owner decide (PRODUCT.md belongs to the owner). One option is to keep the shelf name and change the site's step to "finds copies of the same image, even when one is smaller or a little blurrier". The Hindi would be "एक ही तस्वीर की कॉपी ढूँढता है, चाहे कोई छोटी या थोड़ी धुंधली हो". If the shelf name changes in the app, change it here too.

## 6. "The best copy" is unexplained and uses a banned word

- **Where:** How it works, shelves list: "All ticked except the best copy." The Hindi says "सबसे अच्छी कॉपी". The app uses the same phrase (`copiesNote`, `whyBestCopy`).
- **What a person sees:** "best" with no reason given. Best by what?
- **Why it matters:** CLAUDE.md lists "best" among words not to use. A3 says what actually happens: "Keep the largest copy, and the oldest if they tie". Saying that is clearer and can be checked.
- **Fix:** "All ticked except one copy, the largest." In Hindi: "सबसे बड़ी कॉपी छोड़कर बाक़ी चुनी हुई।" Pass the same change to Track B for the app strings.

## 7. A WhatsApp side effect is hidden in the questions

- **Where:** Questions, under "What happens in my WhatsApp chats?": "On Android ... an image you move to the bin may no longer open in the chat." Nothing on Home or How it works mentions it.
- **What a person sees:** after a clean, an old photo in a family chat no longer opens. They had no warning on the main pages.
- **Why it matters:** this is the surprise that leads to an angry review from Amit or Rakesh Uncle ("If a choice helps Priya but hurts Amit, choose Amit"). It is honest and well written. It is just in the wrong place.
- **Fix:** add one sentence to How it works step 5, with its Hindi twin: "On Android, an image in the bin may no longer open in the WhatsApp chat it came from."

## 8. Support does not say what to do without the app

- **Where:** Support, under "Bring an image back" and "On Android": "Open the app, go to the bin..."
- **What a person sees:** no help if they uninstalled the app or used "Erase this app's data".
- **Why it matters:** the app's own string `eraseBin` says that after erasing, "this app can no longer bring them back", while the images stay in the phone's bin for the rest of the 30 days. A stranger needs to know where that bin is outside the app. Store reviewers also look for a short "delete your data" answer. That answer is spread across Privacy today.
- **Fix:** add "If you removed the app or erased its data", with the steps to find the bin on Android (test on real phones first, because Samsung's and Google's galleries differ). Add a short "Remove everything" section: erase the app's data, uninstall, and ask us to delete your emails. Add the Hindi twins.

## 9. The Hindi support steps name iPhone menus only in English

- **Where:** Hindi Support, under "तस्वीर वापस लाना" and "फ़ोन अब भी भरा हुआ है": "Photos ऐप खोलें और Recently Deleted ढूँढें ... Collections ... Utilities ... Select ... Recover ... Delete". Under "ऐप को मेरी फ़ोटो नहीं दिख रहीं", the steps for both phones use "Settings", "Apps", "Permissions", "Privacy & Security" and "Full Access" in English too.
- **What a person sees:** a phone set to Hindi shows Hindi menu names, so a reader cannot match them.
- **Why it matters:** PRODUCT.md says that Rakesh Uncle "needs large text, Hindi and respect". The app already does this better, for example `binStepFind`: "‘हाल ही में डिलीट किए गए’ (Recently Deleted)".
- **Fix:** use the app's pattern on the site: the Hindi label first, then the English in brackets. Copy the app's exact strings so that the two always agree.

## 10. "Faces" on the home page claims more than the app does

- **Where:** Home, under "It protects what matters": "Camera photos, favourites, faces, documents..." The Hindi says "चेहरे वाली फ़ोटो".
- **What a person sees:** a promise that any image with a face is kept safe.
- **Why it matters:** PRODUCT.md and How it works say "real photos with a face". `docs/DECISIONS_A.md` on 25 Dec says that a face on a greeting card is not guarded, which is right. But then a forwarded card with Grandma's portrait on it can be ticked, and the home page said it would not be.
- **Fix:** "real photos with faces". The Hindi is already close; keep "असली चेहरे वाली फ़ोटो" if Track B agrees.

## 11. The home page's free list leaves out "Take a look"

- **Where:** Home, under "No adverts, no subscription": "Clearing good-morning images and exact copies is free. One payment adds the rest." The Hindi says the same.
- **What a person sees:** a free list that is shorter than the real one, and "the rest" with no detail.
- **Why it matters:** PRODUCT.md marks "Take a look" as free too. Questions has it right, so the two pages disagree.
- **Fix:** "Clearing good-morning images, exact copies and 'Take a look' is free. One payment of ₹199 adds festivals, birthdays, quotes and devotional images." Settle the price first (see 4).

## 12. Internal design drafts are public

- **Where:** `/preview/icons.html` and `/preview/icons-2.html`. Every file in `public/` is published, and both pages loaded at phone width.
- **What a person sees:** 13 rejected icon ideas, notes like "The green and white neighbours are simple stand-ins for WhatsApp and Gmail", and "the wooden camera that washes".
- **Why it matters:** these are working notes, not the product. The pages are noindex but are reachable by anyone who guesses the address, and the site stays public after the code goes private. One rejected idea, the swan, is a well-known devotional symbol for many people. "A camera that washes photos" also sits oddly with an app that protects camera photos.
- **Fix:** move `public/preview/` out of `public/`, for example into `design/` in the website repository, or delete it after the owner agrees.

## 13. Privacy understates what the stores pass on

- **Where:** Privacy, under "If you buy Pro": "The store gives us sales records, such as an order number".
- **What a person sees:** an order number as the only example.
- **Why it matters:** Google Play's sales and earnings reports also carry the buyer's country, state and postal code, and Apple's carry the country. The rest of the page is very precise, so this one line is the weak spot.
- **Fix:** "such as the order number, the date, the price and the buyer's country and region".
- **Lawyer:** confirm the exact fields in each store's reports, and how long we keep them.

## 14. The privacy page has no rights, retention or legal basis section

- **Where:** Privacy, as a whole. Also "Children": "The app collects nothing from anyone, and that includes children."
- **What a person sees:** a clear and friendly page that does not say how to ask for access or deletion beyond emails, or how long emails and sales records are kept.
- **Why it matters:** the site invites families abroad ("an uncle in New Jersey", "Outside India, the store will show the price in your own currency"), so laws other than India's may apply. The app also looks at faces of anyone in the gallery, children included, even though nothing leaves the phone.
- **Fix:** have a lawyer add a short rights-and-retention section in plain words, with a Hindi twin.
- **Lawyer:** India's Digital Personal Data Protection Act and its rules (notice, grievance contact, retention); whether on-phone face detection counts as processing; GDPR and US state law for buyers abroad; and the wording of the Children section.

## 15. Several terms need a lawyer's eye

- **Where:** Terms: "By using the app, you agree to these terms"; "for yourself and your family"; "As far as the law allows, we are not responsible for images lost after you chose to delete them"; "The law of India applies to these terms"; and no age limit.
- **What a person sees:** plain and fair wording.
- **Why it matters:** agreement by use alone is weak. The Indian-law clause sits beside a worldwide audience. The limit on responsibility is the clause most likely to be read after a loss.
- **Fix:** none from me. This is legal wording.
- **Lawyer:** all five points, plus the refund sentence ("its refund rules apply ... Nothing here reduces the rights the law gives you") against the Consumer Protection Act 2019 and the E-Commerce Rules 2020.

## 16. A stranger cannot see the real app

- **Where:** Home. The only picture is "A drawing of the idea", 12 tiles in which the forwards fade after about a second.
- **What a person sees:** no screen from the app itself. The faded tiles can briefly look broken until the caption is read.
- **Why it matters:** Priya "cares about design and reads reviews". A real screen builds more trust than a drawing.
- **Fix:** once the store screenshots exist (B10), add one review-screen picture with "Why is this here?" open, in each language.

## 17. Small Hindi gaps

- **Where and what:**
  - The Hindi Privacy page marks GitHub's page "(अंग्रेज़ी में)", but the Hindi Support link to reportaproblem.apple.com does not say that it opens an English Apple sign-in page.
  - The site says "Pro", while the app's Hindi says "प्रो" (`proTitle`, `proBadge`).
  - Hindi Questions writes "Android 11" and "iOS 16" in English letters, while every other Hindi page writes "एंड्रॉइड" and "आईफ़ोन".
  - The Hindi settings path says "Shuddhify". That may be right, if the phone shows the Latin name, but a Hindi reader looking for शुद्धिफ़ाई will not know that.
- **Fix:** add "(अंग्रेज़ी में)" after the Apple link, use "प्रो" as the app does, write "एंड्रॉइड 11" and "iOS 16 वाले आईफ़ोन", and write "Shuddhify (शुद्धिफ़ाई)" in the settings path. C7 will read the Hindi aloud in full.

## 18. No page of our own for a wrong address

- **Where:** any mistyped address, for example `/delete-data.html`.
- **What a person sees:** GitHub's grey English "404 File not found" page, which scrolls sideways at 500 px and has no way back to the site.
- **Why it matters:** this is minor, but store reviewers and people following old links will land there.
- **Fix:** add `public/404.html` in the site's style, with links to Home in both languages. GitHub Pages uses it automatically.

## 19. Check the final address before filling in the store forms

- **Where:** `brand/brand.json` says `siteUrl` is `https://shuddhify.app/`, but the site currently lives on GitHub Pages under `/gallery-cleaner-site/`. Every page also carries `noindex`.
- **What a person sees:** nothing yet. I could not reach shuddhify.app from my network.
- **Why it matters:** if the store forms point to shuddhify.app/privacy.html before the domain is connected, the privacy link will fail review.
- **Fix:** before submitting, open the exact privacy and support addresses given to each store on a phone. Then remove the `robots` lines, as the website README says.

## 20. Cosmetic issues at phone width

- **Where:** the English footer at 500 px.
- **What a person sees:** "Questions" wraps alone onto a second line. The header order (How it works, Privacy, Questions, Support) also differs from the footer order (Home, How it works, Privacy, Terms, Support, Questions).
- **Fix:** use the header's order in the footer, with Terms last. Nothing else broke at 500 px in either language. Headings, the tile grid, the notice boxes and the lists all fit, and the Hindi line height reads comfortably.

---

**Checked and fine:** the name's meaning in one line in both languages; no religious sign in the icon (a wooden camera with a photo) or the drawn tiles (kite, boat, dog, chai); no junk, trash, spam, useless, boost, speed up, pure or purify; "images" for forwards and "photos" for the person's own; the 30-day bin; the honest line that space is freed only after the bin is emptied; the iPhone limits (restore and emptying in Photos, the iCloud warning); the Android backup exclusion, which matches `allowBackup="false"`; no cookies, trackers or outside fonts; every internal link and anchor in both languages; and the three outside links, which load where their text says. Google Play's Hindi refund page is Google's own Hindi version.
