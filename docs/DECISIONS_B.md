# Decisions: Track B

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: Deep blue is the main colour, on cool white or blue-black. It is calm, not purple, and unlike WhatsApp and Gmail. Pink is kept for Pro. Undo: change `packages/ui_kit/lib/src/colors.dart`.
- 25 Dec: Only the Devanagari font file of Anek is bundled (0.9 MB). It also covers English and Marathi. The other scripts are added with B13. Undo: add files in `packages/ui_kit/pubspec.yaml`.
- 25 Dec: The bundled Anek is cut to the normal width and weights 400 to 800, and its line is moved so words sit in the middle of buttons. Undo: use the original file, see `packages/ui_kit/fonts/make_font.py`.
- 25 Dec: The icon is the washing line, chosen by the owner over the three ideas in B1: a happy photo pegged up in the sun. Everyone knows it, and it shows our promise. No trademark search has been done yet. Undo: replace the files in `brand/icons`, possible until 31 December.
- 25 Dec: Dependency `material_ui` in `packages/ui_kit`, because Flutter's own app template now uses it in place of `package:flutter/material.dart`. By the Flutter team, BSD 3-Clause, last release 14 December 2026.

- 25 Dec: `material_ui` 1.14.0 (BSD-3, 14 Dec 2026), because Flutter 3.50 creates new apps on it instead of `flutter/material.dart`. `ui_kit` must use the same import. Undo: change the imports.
- 25 Dec: `intl` 0.20.3 (BSD-3, 25 Jun 2026) and `flutter_localizations` (part of Flutter), for Flutter's own text files in two languages. Undo: replace `lib/l10n`.
- 25 Dec: State uses Flutter's own `ChangeNotifier` and routes its own `Navigator`, so there is no package to keep up to date. Undo: change `app_scope.dart` and `routes.dart`.
- 25 Dec: Android reads the name and app id straight from `brand/brand.json`. iPhone and Dart cannot, so `tool/brand.dart` copies them and a test fails if a copy is old.
- 25 Dec: Android backup and phone-to-phone transfer are off for this app, so what it finds stays on the phone. Undo: `data_extraction_rules.xml` and the manifest.
- 25 Dec: The engine can restore ids but cannot list what is in the bin, so the app remembers the ids it moved, also after a restart (B3). Undo: `bin_log.dart`.
- 25 Dec: `ENGINE=real` stops the app with a clear error until B8, instead of quietly showing pretend photos.
- 25 Dec: "Allow all photos" opens the phone's settings, because the contract has no call that shows the photo picker again. Undo: change `permission_screen.dart` and `shelves_screen.dart`.
- 25 Dec: While a scan runs, shelves keep their place and new ones come below, so none moves away under a finger. At the end the largest is first, and "Kept safe" is always last. Undo: `_inOrder` in `scan_controller.dart`.
- 25 Dec 2026, B5: Track C's website text was not here, so the pages were written from `docs/PRODUCT.md`. Undo: replace the words when `docs/input/site/` arrives.
- 25 Dec 2026, B5: every page carries `noindex` until the owner's name and email are filled in, so that search engines do not list unfinished legal pages. Undo: delete that line from each page.
- 25 Dec 2026, B5: every page says that the app is not out yet, because the privacy page may only describe what is true on the day. Undo: remove the notices on release day, after checking each line against the finished app.
- 25 Dec 2026, B5: the privacy page says Android backups leave out the app's notes, and that an iPhone backup may include them. Undo: if the iPhone app also leaves them out, change that line.
- 25 Dec 2026, B5: check before release that text reading adds no reporting. Google's ML Kit sends usage figures to Google where it has internet, so on iPhone it would make the privacy page untrue. Source: developers.google.com/ml-kit/android-data-disclosure and ios-data-disclosure.
- 25 Dec 2026, B5: for a lawyer: who is responsible and the complaints contact (Privacy), the limit on our responsibility, refunds, and which law applies (Terms).
- 25 Dec 2026, B5: the website serves Anek Latin and Anek Devanagari itself, from the Fontsource packages 5.3.1, SIL Open Font License. Undo: delete `public/fonts` and the two font rules.
- 25 Dec, B3: `shared_preferences` 2.5.6 (BSD-3, 5 Oct 2026, by the Flutter team) for the few things the app remembers: the images in the bin, and that the Pro card was shown. Undo: replace `SavedNotes` in `phone_notes.dart`.
- 25 Dec, B3: "Tick our picks" ticks only what may be ticked in advance. A guarded, devotional or unsure image always needs its own tap. Undo: `tickPicks` in `review_controller.dart`.
- 25 Dec, B3: The bin shows its pictures only when the app's list and the phone's count agree, because another app may have brought some back. Otherwise it shows the count and "Bring all back". Undo: `showImages` in `bin_panel.dart`.
- 25 Dec, B3: The iPhone steps follow support.apple.com/en-us/124460. The Hindi text keeps the English names of Apple's buttons, because Apple's own Hindi names could not be checked here. Someone with an iPhone set to Hindi should read them. Undo: the `binStep` texts.
- 25 Dec, B6: `in_app_purchase` 3.3.2 (10 Dec 2026), with its two halves `in_app_purchase_android` 0.5.5 (19 Oct 2026) and `in_app_purchase_storekit` 0.4.17+1 (16 Dec 2026) named directly, because only they can tell an unfinished payment from a finished one. By the Flutter team, BSD-3. Undo: remove them and `lib/src/store`.
- 25 Dec, B6: we do not use the library's own "restore" on Android. It marks a UPI payment that is still waiting as restored, which would give Pro away before the money arrives. `heldOnPlay` reads the real state.
- 25 Dec, B6: the app keeps no copy of "has Pro". The store on the phone remembers it. If the store does not answer within 8 seconds, the status is unknown and Pro shelves ask again. Undo: store the last answer in `phone_store.dart`.
- 25 Dec, B6: `STORE` follows `ENGINE`, so a build with real photos can never have pretend payments that give Pro for nothing. `--dart-define=STORE=real` tries the real store on its own.
- 25 Dec, B6: Google's billing library brings in a part that sends usage figures to Google, and that part asks for internet access. The release manifest already takes the permission out, and the Android check proves it for each build. Buying goes through the Play Store app, so it should still work, but Google does not document this. B6b must prove it on a phone before release.
- 25 Dec, B4: the picture tests cover the app's name with a grey bar and forgive differences a person would not see, so a new name or icon, or another Flutter version, does not break them. After a wanted change: `flutter test --update-goldens test/pictures_test.dart` in `apps/app`, then look at the pictures. Undo: delete `test/pictures_test.dart` and `test/pictures`.
- 25 Dec, B4: a screen with one button keeps it in sight at the bottom, and Welcome drops its drawing at large text, so that "Start" is never hidden. Undo: `page_body.dart` and `welcome_screen.dart`.
- 25 Dec, B4: dates are written "23 December 2026", in the Indian order and with the whole month, because screen readers stumble over short ones. Undo: `date` in `words.dart`.
- 25 Dec, B4: the Hindi iPhone steps name each button in Hindi and, in brackets, in English, because many people use an English phone. The Hindi names are from Apple's Hindi iPhone guide, which spells "Recently Deleted" in two ways; the more frequent one is used. Check them once on an iPhone set to Hindi.
- 25 Dec, B7: Text size multiplies the phone's own size by 1.25 or 1.5, but never goes past double, because layouts are tested up to double. It never makes text smaller than the phone does. Undo: `LargerText` in `app_settings.dart`.
- 25 Dec, B7: "Erase this app's data" also puts language and text size back to the phone's own, forgets which images are in the bin, and returns to Welcome. If images are in the bin, the question says so and offers the bin first. Pro stays, because only the store remembers it. Undo: `_erase` in `settings_screen.dart`.
- 25 Dec, B7: The version on the settings screen is copied from `pubspec.yaml` by `tool/brand.dart`, and a test fails if the copy is old. This saves a dependency. Undo: use `package_info_plus`.
- 25 Dec, B7: Settings has no contact line yet, because `supportEmail` in `brand/brand.json` is empty. Add it when the owner's support address works.
- 25 Dec, B9: small vibrations come from Flutter's own `HapticFeedback`, so they need no permission or package and follow the phone's own setting. They mark a tick, a hold, a finished step and a problem. "Cancel" is not a problem, so it is not felt. Undo: `touch.dart` in `ui_kit`.
- 25 Dec, B9: an error uses the same calm look as an empty screen, not red, and says that nothing changed where that is true. Undo: `calm_note.dart` in `ui_kit`.
- 25 Dec, B9: Android and iPhone show the app's own background while it opens, also in dark mode. They hold copies of the colour, and a test fails if one is old. Undo: `launch_back` on Android, `LaunchBack` on iPhone.
- 25 Dec, B9: "Look again" on the empty screen starts another search. With only some photos shared it is left out, because "Allow all photos" is the better next step. Undo: `shelves_screen.dart`.
- 25 Dec, B11: a swipe to the left only ticks the image. Everything ticked moves together after the usual question, because the phone asks once per move and would otherwise ask after each swipe. Undo: `_swipe` in `review_screen.dart`.
- 25 Dec, B11: images swiped to the right are handed to the engine's `keep` when the person leaves the screen, not before, because the contract has no way to take `keep` back. Until then every choice can be undone. If the app is closed in the middle of a round, it asks about those images again. Undo: `_swipe` in `review_screen.dart`.
<<<<<<< HEAD
- 25 Dec, B13: `share_plus` 13.3.1 (1 Oct 2026, by Flutter Community, BSD-3) opens the phone's own share sheet. It asks for no permission. Undo: remove it and `share_card.dart`.
- 25 Dec, B13: the card shows the count of this one clean, the app's name and icon, and the tagline. It has no photo and no web address, because the address does not work yet. Undo: `ShareCard` in `share_card.dart`.
- 25 Dec, B13: the card is made only after a tap on Share, in the app's temporary folder, and deleted afterwards. On Android `share_plus` keeps one copy in the app's own cache until the next share. On iPhone "Save Image" is left out of the share sheet, because it would add to the gallery and needs a permission we do not ask for.
- 25 Dec, B13: Welcome shows the two other languages as buttons, each in its own script. Undo: `welcome_screen.dart`.
- 25 Dec, B13: Marathi says "इमेज" for forwards and "फोटो" for the person's own, uses "तुम्ही", and keeps the digits 0 to 9 as the rest of the app does. It shows the app's name as in Hindi (`nameHindi`), and `taglineMr` in `brand/brand.json` is new. A native speaker has to check all of it. The iPhone button names are from Apple's Marathi iPhone guide.
=======
- 25 Dec, B10: `store/ready` is made by `bash store/make.sh` from `store/words`, `brand/` and the app's real screens, so a new name, icon or screen needs one run. A test fails when the texts are old. The script is in `apps/app/tool`, so the usual checks read it. Undo: delete `store`, `apps/app/tool/store_*.dart` and `apps/app/test/store_test.dart`.
- 25 Dec, B10: The iPhone app is for iPhone only, not iPad. With iPad, Apple wants iPad screenshots, nobody has tried our layouts there, and iPad support is hard to take away after a release. It still opens on an iPad, in an iPhone-sized window. Undo: `TARGETED_DEVICE_FAMILY = "1,2"` in the Xcode project.
- 25 Dec, B10: The store texts leave out videos and festival reminders until the app has them, and give no price, because the store shows it. Undo: `store/words`.
- 25 Dec, B10: WhatsApp is named once in the Android text, to say what happens in a chat, and never in a title, keyword or picture, because it is another company's trademark. Undo: `store/words`.
- 25 Dec, B10: The pictures in the screenshots are drawn, with no people, no real papers and no religious sign. Undo: `store_cards.dart`.
- 25 Dec, B10: The store texts speak first to Indian and desi families all over the world, and start with good-morning messages, because the owner wants that focus. Others are welcome but not addressed. So the suggested countries are India and those with many Indian families, with the European Union second. Undo: `store/words`.
>>>>>>> origin/main
