# Decisions: Track B

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: Deep blue is the main colour, on cool white or blue-black. It is calm, not purple, and unlike WhatsApp and Gmail. Pink is kept for Pro. Undo: change `packages/ui_kit/lib/src/colors.dart`.
- 25 Dec: Only the Devanagari font file of Anek is bundled (0.9 MB). It also covers English and Marathi. The other scripts are added with B13. Undo: add files in `packages/ui_kit/pubspec.yaml`.
- 25 Dec: The bundled Anek is cut to the normal width and weights 400 to 800, and its line is moved so words sit in the middle of buttons. Undo: use the original file, see `packages/ui_kit/fonts/make_font.py`.
- 25 Dec: Dependency `material_ui` in `packages/ui_kit`, because Flutter's own app template now uses it in place of `package:flutter/material.dart`. By the Flutter team, BSD 3-Clause, last release 14 December 2026.

- 25 Dec: `material_ui` 1.14.0 (BSD-3, 14 Dec 2026), because Flutter 3.50 creates new apps on it instead of `flutter/material.dart`. `ui_kit` must use the same import. Undo: change the imports.
- 25 Dec: `intl` 0.20.3 (BSD-3, 25 Jun 2026) and `flutter_localizations` (part of Flutter), for Flutter's own text files in two languages. Undo: replace `lib/l10n`.
- 25 Dec: State uses Flutter's own `ChangeNotifier` and routes its own `Navigator`, so there is no package to keep up to date. Undo: change `app_scope.dart` and `routes.dart`.
- 25 Dec: Android reads the name and app id straight from `brand/brand.json`. iPhone and Dart cannot, so `tool/brand.dart` copies them and a test fails if a copy is old.
- 25 Dec: Android backup and phone-to-phone transfer are off for this app, so what it finds stays on the phone. Undo: `data_extraction_rules.xml` and the manifest.
- 25 Dec: The engine can restore ids but cannot list what is in the bin, so the app remembers the ids it moved. In memory for now; B3 has to store them so that "bring back" works after a restart.
- 25 Dec: `ENGINE=real` stops the app with a clear error until B8, instead of quietly showing pretend photos.
