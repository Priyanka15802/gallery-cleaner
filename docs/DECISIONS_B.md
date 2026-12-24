# Decisions: Track B

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: Deep blue is the main colour, on cool white or blue-black. It is calm, not purple, and unlike WhatsApp and Gmail. Pink is kept for Pro. Undo: change `packages/ui_kit/lib/src/colors.dart`.
- 25 Dec: Only the Devanagari font file of Anek is bundled (0.9 MB). It also covers English and Marathi. The other scripts are added with B13. Undo: add files in `packages/ui_kit/pubspec.yaml`.
- 25 Dec: The bundled Anek is cut to the normal width and weights 400 to 800, and its line is moved so words sit in the middle of buttons. Undo: use the original file, see `packages/ui_kit/fonts/make_font.py`.
- 25 Dec: Dependency `material_ui` in `packages/ui_kit`, because Flutter's own app template now uses it in place of `package:flutter/material.dart`. By the Flutter team, BSD 3-Clause, last release 14 December 2026.
