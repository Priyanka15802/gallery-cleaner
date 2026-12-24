# Decisions: Track A

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: Calls that are not built yet throw an error naming their task instead of returning empty lists, so nobody mistakes them for an empty gallery. To undo, change `_notBuilt` in `real_engine.dart`.
- 25 Dec: `pigeon` 31.1.0 (BSD-3-Clause, released 18 Dec 2026), only while developing: it writes the Dart, Kotlin and Swift sides of the bridge from one file, so they cannot disagree.
- 25 Dec: `material_ui` 1.13.0 (BSD-3-Clause, that version is from 2026-12-07, newest is 1.14.0 from 14 Dec 2026), only in `engine_lab`: Flutter 3.50's own app template takes its Material widgets from there.
- 25 Dec: `RealEngine` has one call outside the contract, `describePhone()`, because timings in the lab app and `docs/BENCH.md` mean little without the phone's model. To undo, delete it and its button.
