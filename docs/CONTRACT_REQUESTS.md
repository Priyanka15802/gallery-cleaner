# Contract requests

One line each: date, track, what must change in `packages/contracts`, why, link to the pull request. The owner merges these in the evening.

- 25 Dec, Track A: a new `ReminderApi` (status, turn on, turn off) with `FakeReminders`, so that Settings (B12) can offer festival reminders (A12). It only adds; nothing that exists changes. Pull request: https://github.com/Priyanka15802/gallery-cleaner/pull/22
- 25 Dec, Track A: a new `VideoApi` (its own permission, scan, list, largest first) with pretend videos in `FakeEngine`, for videos (A14), which are a part of Pro. It only adds; nothing that exists changes. When Track B shows videos, the app also asks for `READ_MEDIA_VIDEO`, so the store forms and the privacy page must mention videos. Pull request: https://github.com/Priyanka15802/gallery-cleaner/pull/33
- 25 Dec, planning chat: a new `OverviewApi` (how many images came from each place, known from the list alone) in `FakeEngine`, so that the first seconds of a search can show something true about the person's gallery (B29, A24). It only adds; nothing that exists changes.
- 26 Dec, Track A: `ScanProgress.rest` says why a search rests (the phone is hot, or its battery is low and it does not charge), and `FakeEngine.rest` acts it out. From A27 on the engine rests by itself then, and without this the app can only show a count that stands still. It only adds; nothing that exists changes. Pull request: https://github.com/Priyanka15802/gallery-cleaner/pull/126
