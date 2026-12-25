# Track B: the Experience

You own `apps/app`, `packages/ui_kit`, `store`, `brand`, and everything in the website repository `gallery-cleaner-site`.

Work from the top. The dates are targets. B1 and B5 can run beside B0. "Must have" comes before everything else. You never wait for Track A: until task B8, every screen runs on `FakeEngine` and `FakeStore`.

**The icon is chosen:** the wooden camera that washes. The owner picked it on 25 December in place of the washing line, and its files are in `brand/icons`. Use it everywhere.

## Must have

- [x] **B21. No image is lost against a choice** (Fri 25). Track C read the code for ways an image could reach the bin, or be deleted, against what the person chose: `docs/input/safety.md`. Ours are finding 2, the app's side of finding 5, and the app's part of finding 1. The rest is Track A's, in `docs/input/for_track_a.md`.
  *Done when:* a test for each of the three fails before the fix and passes after it.
- [x] **B16. What the checks found** (Fri 25). Do this first. Claude Duet read the app, the website and the store pack with fresh eyes: `docs/input/store.md`, `docs/input/website.md` and `docs/input/hindi.md`. Check each point yourself. Fix every one that could get the app rejected, then the Hindi lines, then the rest, one pull request for each file. Leave what needs the owner (the name, the address, a lawyer) and list it in your report.
  *Done when:* each point in the three files is fixed, or has one line saying why not.

- [x] **B0. App on the pretend engine** (Fri 25 Dec, night). The starting files of both repositories are uploaded from the owner's planning chat. `apps/app` starts with `--dart-define=ENGINE=fake`, which is also the default for now. Navigation, state, and text files in English and Hindi from the first screen. The name and app id come from `brand/brand.json`. Release builds must not ask for internet access. Sign the Android builds with `tool/test.keystore` (see `tool/TEST_KEY.md`), so that new test builds install over old ones.
  *Done when:* the nightly APK opens on a phone and walks from Welcome to Done with pretend photos.
- [x] **B1. The look** (Fri 25, night). `packages/ui_kit`: colour, type, spacing, shape and motion as named values, in light and dark, then buttons, tiles, sheets and progress. Type: the Anek family, one design that covers English and nine Indian scripts, under a free licence. Offer three app icons as SVG on one preview page: (1) the letter शु as one bold, simple shape; (2) a stack of photos fading away behind one clear photo; (3) a photo tile with one swipe wiped clean across it.
  Limits: no broom, no sparkle, no purple or indigo gradient, no religious sign, and no saffron-with-green pair, which reads as politics. No tick on a card and no dark-with-gold colours, because another photo app called Shuddhi uses them. Text contrast of at least 4.5 to 1. The icon must be clear at 48 pixels beside WhatsApp and Gmail.
  *Done when:* the three icons are ready for the owner to choose at 10 am on Friday 25 December. Put them on a page in the website repository at `public/preview/icons.html`, so the owner can open it on a phone. If the owner has not chosen by 2 pm, carry on with (3). The choice can change until Thursday 31 December.
- [x] **B2. Welcome, permission, scan, reveal** (Fri 25, morning). Follow PRODUCT.md. Shelves appear while the scan runs. All five permission answers have a clear next step.
  *Done when:* tests cover every permission answer and a scan that is cancelled and continued.
- [x] **B3. Review, confirm, done, bin** (Fri 25, afternoon, to Sat 26). A smooth grid for 10,000 items, a bar with count and size, hold to enlarge, "Why is this here?" in plain words. The iPhone versions of Done and Bin show steps instead of buttons.
  *Done when:* tests show that nothing says "freed" before the bin is emptied, and that guarded, devotional and unsure items start unticked.
- [x] **B4. Hindi, large text, screen readers** (Sat 26). Every string in both languages. Layouts hold at twice the normal text size. Every control has a spoken label.
  *Done when:* picture tests pass for the main screens in both languages at normal and double size.
- [x] **B5. Website** (Fri 25 to Sun 27). It will live at an address the owner buys for the name Tidymento. Plain HTML and CSS in `public/`, relative links, English and Hindi. Home, How it works, Privacy, Terms, Support, Questions (including what the name means). No cookies, trackers or outside scripts. The privacy page says exactly what the app does and nothing more. Use the text in `docs/input/site/` when it is there. Leave the owner's name and email as clearly marked blanks and list them in your report. The owner will say when support@shuddhify.app receives mail.
  *Done when:* the site is live on GitHub Pages and works on a small phone.
- [x] **B6. Pro and payments** (Sun 27 to Mon 28). A real `StoreApi` with Flutter's own `in_app_purchase` package. One permanent product, `pro_lifetime`. Prices always come from the store. Handle UPI payments that finish later. Add a local StoreKit file so the iPhone flow can be tested without an account. The payments library may try to add internet access on Android: remove it again and check that buying still works.
  *Done when:* buy, cancel, pending and restore all work on the pretend store, and on the local StoreKit file.
- [ ] **B6b. Prove payments in the stores' own test shops.** The code is written and tested against a pretend store only. iPhone: Track A is asked to run `ProStoreTests` on a Mac (`docs/input/for_track_a.md`), then walk the Pro screen from Xcode with `STORE=real`. Android: needs the owner's Play Console account, the product `pro_lifetime` and a licence tester. Try buy, cancel, a slow test card that finishes later, restore on a second phone, and a refund, all without internet permission.
- [x] **B7. Settings** (Mon 28). Language, text size, erase this app's data, restore purchase, how it works, open-source licences, version.
- [ ] **B8. Join the real engine** (Wed 30). Add `packages/engine`, make `ENGINE=real` the default in release builds, which also switches on the real store (`STORE` follows `ENGINE`), and keep the pretend one for tests. Walk the whole path on an emulator with Track A's test gallery. The iPhone app also needs `NSPhotoLibraryUsageDescription` in English and Hindi, or it closes when it asks for photos. The sentence is `permissionWhy`. Join the reminders too: give the app Track A's `ReminderApi` in `main.dart` instead of `FakeReminders`.
  *Done when:* the nightly APK finds and moves real images on the owner's phone.
- [x] **B9. Polish** (Tue 29 to Thu 31). Motion, small vibrations, dark mode, and calm screens for nothing found, partial access and errors.
- [x] **B10. Store pack** (Thu 31). In `store/`: title (30 characters at most), short and full descriptions in English and Hindi, six screenshots for each phone made by a script from the pretend engine, the feature graphic, answers for Google's data safety and Apple's privacy forms, the reason we need access to all photos, content rating answers, and notes for the reviewers. Claim only what the app does. Use the text in `docs/input/store/` when it is there.
  *Done when:* the owner can fill in both stores by copying from this folder.

## Should have

- [x] **B11. Swipe through "Take a look"** (Thu 31 to Fri 1 Jan). Left for the bin, right to keep, with undo.
- [x] **B12. Reminders and "Stop it at the source"** (Fri 1). Settings for festival reminders, and a short guide to turning off automatic downloads for noisy WhatsApp groups.
- [x] **B13. Marathi and a share card** (Fri 1 to Sat 2). The card opens the share sheet. It is never saved to the gallery by itself. Gujarati, Bengali, Tamil and Telugu only if everything else is finished, and marked for a native speaker to check.

- [x] **B17. A newcomer's eye** (Fri 25 to Sat 26). Look at every picture in `apps/app/test/pictures`, in light and dark, at normal and double text size, as a 55-year-old who opens the app for the first time. Write the ten worst problems in the pull request, worst first, and fix them.
- [ ] **B18. Videos (Track C)** (after the contract change for videos has merged). A place for videos on `VideoApi`, a part of Pro: its own question for permission when the person opens it, largest first, only an extra copy ticked. The privacy page and the store forms then mention videos.
- [x] **B19. Four more languages (Track C)** (Sat 26 to Sun 27). Gujarati, Bengali, Tamil and Telugu in the app, with the same tests as Hindi. A native speaker reads each one before it is switched on, so keep them hidden behind one list until then.
- [x] **B20. Marathi, put right** (Fri 25). Work through `docs/input/marathi.md`, Track C's reading of every Marathi line. The lines it marks for a native speaker stay as they are.

## Finish

- [ ] **B14. New Year fixes** (Sat 2 to Sun 3). The owner's notes from real New Year forwards come before everything else.
- [ ] **B15. Last pass** (Sun 3). Run `bash store/make.sh`, look at the pictures, and read `store/words` beside the finished app. Remove `public/preview/` from the website. Final website, every word read once more in both languages, and an accessibility check of every screen.

## Log

- 25 Dec: B1 finished. `packages/ui_kit` has the colours, type, measures, motion and widgets. The owner chose the washing line icon. Its final files are in `brand/icons`.
- 25 Dec: B0. The app walks from Welcome to Done on the pretend engine, in English and Hindi. Simple versions of every screen are there for B2, B3, B6 and B7 to finish.
- 25 Dec: B2 finished. Welcome, permission, scan and reveal use the new look. Each of the five permission answers has its own words and buttons, and a change made in the phone's settings is noticed on return.
- 25 Dec, B5: the website is published, six pages in English and Hindi. Still open: the owner's name and email, the app icon, Track C's text (C4), a lawyer's look at Privacy and Terms, and the last check in B15.
- 25 Dec: B3. Review, confirm, done and bin are finished. Festivals are grouped by name and year, a single image can be brought back, and the bin's list survives a restart.
- 25 Dec, B6: Pro can be bought through Google Play and the App Store in code, with payments that finish later, restore and refunds. Test builds keep the pretend store. Not yet tried in a real test shop: see B6b.
- 25 Dec, B4: every main screen is opened by tests in English and Hindi, at normal and double text size, down to 320 pixels wide, and checked for cut words, small buttons, weak contrast and missing spoken labels. Pictures are in `apps/app/test/pictures`. A new screen goes into `apps/app/test/support/visit.dart`. Not yet tried with TalkBack or VoiceOver on a real phone, and the Hindi has not been read by a native speaker.
- 25 Dec: B7 finished. Settings has language, text size, Pro and restore, how it works, licences, version and erasing the app's data. Choices are kept after a restart. Reminders come with B12, and a contact line when the support address works.
- 25 Dec: B9 finished. Ticks, moves and problems can be felt, pictures and notes arrive softly, and nothing found, some photos only and errors have calm screens. Dark mode is in the picture tests. Still to try on a real phone: how the vibrations feel, how smooth the movement is, and the first moment after opening the app in dark mode.
- 25 Dec, B11: "Take a look" can be gone through one image at a time, left for the bin and right to keep, with undo and with buttons that do the same. Not yet swiped on a real phone: try how far a swipe has to go, Android's own back swipe from the screen's edge, and TalkBack or VoiceOver.
- 25 Dec, B13: the app speaks Marathi, and Done offers a card with the number of images cleared, which opens the phone's share sheet. Still open: a native speaker has to read the Marathi (`apps/app/lib/l10n/app_mr.arb`), the share sheet has not been tried on a real phone, and the website's privacy page needs a line about the card in B15. Gujarati, Bengali, Tamil and Telugu are not started.
- 25 Dec: B10. The store pack is in `store/`, made by one script. Nothing goes to a store until the list "Check first" in `store/README.md` is done. Run the script again after the new icon and after the last change to a screen.
- 25 Dec: the icon changed to the wooden camera that washes, in `brand/icons` and in the app. The store pictures were made again with it.
- 25 Dec: B12 finished on pretend reminders. Settings has a switch for festival reminders, a part of Pro, and "Stop it at the source", a guide to two WhatsApp settings for the phone it runs on. No real notice is shown before B8. Still to check on real phones: WhatsApp's menu names, because its help pages could not be opened from the cloud, and above all the Hindi ones. When real reminders join, the website's privacy page and the store forms must mention the daily check.
- 25 Dec: B17. The ten worst problems a newcomer meets are fixed; the list is in the pull request. Among them: the shelves say how to go on, each image has a magnifier, a Pro shelf says so before the work starts, and the warning about emptying the bin stands above the button. Still to try on a real phone: whether people hit the magnifier when they mean the tick. The new Hindi and Marathi lines (`permissionNext`, `scanOpenShelf`, `reviewProNote`) need a native speaker.
- 25 Dec: the app is now called Tidymento (टाइडीमेंटो), chosen by the owner. Changed in `brand/brand.json`, the app, the store pack, the launch texts and the website. Still open: the app id, a web address for the new name, and a search of the trademark registers.
- 25 Dec: B16 finished. Every point of the three checks is fixed or answered in `docs/input/b16_answers.md`. The app now shows the privacy policy itself: its words are in `apps/app/assets/privacy`, and the website's Privacy page must change together with them. Still open: the owner's name and email, a lawyer, and a Hindi and a Marathi reader.
- 25 Dec, B19 (Track C): Gujarati, Bengali, Tamil and Telugu are in the app, hidden in `waitingForReader` until a native speaker reads each one, with screen checks and pictures. Tamil and Telugu still need shorter words at double text size. How to read and switch one on: `docs/input/languages_b19.md`.
- 25 Dec: B20 finished. The Marathi points of `docs/input/marathi.md` that held up are in the app. What was done with each point, and what waits for a native speaker, is at the end of that file.
- 25 Dec: B21. Nothing is ticked that the grid does not show, an image brought back from the bin is not ticked again, and when the phone does not say what it moved, the app says so and can still bring those images back. Still to try on a real phone: "Don't keep activities" on, then Allow in the box that stays open. The new lines (`someFailed`, `binUnconfirmed`) need a reader in every language but English.
