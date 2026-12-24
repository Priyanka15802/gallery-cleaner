# Decisions: Track B

One line each: date, what was chosen, why, how to undo it.


- 25 Dec: `material_ui` 1.14.0 (BSD-3, 14 Dec 2026), because Flutter 3.50 creates new apps on it instead of `flutter/material.dart`. `ui_kit` must use the same import. Undo: change the imports.
- 25 Dec: `intl` 0.20.3 (BSD-3, 25 Jun 2026) and `flutter_localizations` (part of Flutter), for Flutter's own text files in two languages. Undo: replace `lib/l10n`.
- 25 Dec: State uses Flutter's own `ChangeNotifier` and routes its own `Navigator`, so there is no package to keep up to date. Undo: change `app_scope.dart` and `routes.dart`.
- 25 Dec: Android reads the name and app id straight from `brand/brand.json`. iPhone and Dart cannot, so `tool/brand.dart` copies them and a test fails if a copy is old.
- 25 Dec: Android backup and phone-to-phone transfer are off for this app, so what it finds stays on the phone. Undo: `data_extraction_rules.xml` and the manifest.
- 25 Dec: The engine can restore ids but cannot list what is in the bin, so the app remembers the ids it moved. In memory for now; B3 has to store them so that "bring back" works after a restart.
- 25 Dec: `ENGINE=real` stops the app with a clear error until B8, instead of quietly showing pretend photos.
- 25 Dec: "Allow all photos" opens the phone's settings, because the contract has no call that shows the photo picker again. Undo: change `permission_screen.dart` and `shelves_screen.dart`.
- 25 Dec: While a scan runs, shelves keep their place and new ones come below, so none moves away under a finger. At the end the largest is first, and "Kept safe" is always last. Undo: `_inOrder` in `scan_controller.dart`.
