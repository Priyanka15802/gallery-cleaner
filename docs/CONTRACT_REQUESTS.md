# Contract requests

One line each: date, track, what must change in `packages/contracts`, why, link to the pull request. The owner merges these in the evening.

- 25 Dec, Track A: a new `ReminderApi` (status, turn on, turn off) with `FakeReminders`, so that Settings (B12) can offer festival reminders (A12). It only adds; nothing that exists changes. Pull request: https://github.com/Priyanka15802/gallery-cleaner/pull/22
- 25 Dec, Track A: a new `VideoApi` (its own permission, scan, list, largest first) with pretend videos in `FakeEngine`, for videos (A14), which are a part of Pro. It only adds; nothing that exists changes. When Track B shows videos, the app also asks for `READ_MEDIA_VIDEO`, so the store forms and the privacy page must mention videos. Pull request: https://github.com/Priyanka15802/gallery-cleaner/pull/33
