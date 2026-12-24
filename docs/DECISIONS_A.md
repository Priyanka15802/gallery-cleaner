# Decisions: Track A

One line each: date, what was chosen, why, how to undo it.

- 25 Dec: Calls that are not built yet throw an error naming their task instead of returning empty lists, so nobody mistakes them for an empty gallery. To undo, change `_notBuilt` in `real_engine.dart`.
- 25 Dec: `pigeon` 31.1.0 (BSD-3-Clause, released 18 Dec 2026), only while developing: it writes the Dart, Kotlin and Swift sides of the bridge from one file, so they cannot disagree.
- 25 Dec: `material_ui` 1.14.0 (BSD-3-Clause, released 14 Dec 2026), only in `engine_lab`: Flutter 3.50's own app template takes its Material widgets from there.
- 25 Dec: `RealEngine` has one call outside the contract, `describePhone()`, because timings in the lab app and `docs/BENCH.md` mean little without the phone's model. To undo, delete it and its button.
- 25 Dec: Near-copies must agree on a 24 by 24 grid of colours as well as the 64-bit hash, because cards with the same background and other words have nearly the same hash. On 120 drawn cards this rejected every card with another main message and missed about 1 in 5 copies that were compressed twice and shrunk. The limits are in `image_fingerprint.dart`. Measure them again on real forwards.
- 25 Dec: A changed small line, such as a date, is invisible in a preview, so `RepeatGroup` keeps exact copies and near-copies apart. Being a near-copy should not be enough on its own to tick an item. To undo, join the two lists.
