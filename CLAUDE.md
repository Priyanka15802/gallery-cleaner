# Rules for every Claude session in this repository

Two Claude accounts build this app at the same time, one per track. Read this file, then your own track file: `docs/TRACK_A.md` (Engine) or `docs/TRACK_B.md` (Experience). Read `docs/PRODUCT.md` when a task changes behaviour or wording. You do not need the other track's file.

A third helper, Claude Duet, writes content and checks the work. Its list is `docs/TRACK_C.md` and its files are in `docs/input/`. Use them when they are there, check them like any other source, and never wait for them.

## What we are building

A private gallery cleaner for Indian phones, Android and iPhone. It finds forwarded images (good-morning, festival and quote cards, and repeats), shows why each one was picked, and moves them to the phone's bin only when the person says so. The app is called Tidymento. Code and screens read the name from `brand/brand.json` and never repeat it anywhere else.

## Who owns what

| Folder | Owner |
| --- | --- |
| `packages/engine`, `apps/engine_lab`, `testdata`, `tool`, `.github` | Track A |
| `apps/app`, `packages/ui_kit`, `store`, `brand`, and the website repository | Track B |
| `docs/input`, `docs/TRACK_C.md` | Track C. Tracks A and B may also change them. |
| `packages/contracts`, `CLAUDE.md`, `docs/PRODUCT.md`, `docs/PROJECT_INSTRUCTIONS_*.md` | The human owner |

`tool/track_guard.sh` rejects a pull request that touches both tracks.

## How work moves

1. One task from your track file is one thread and one pull request.
2. Branch from `main`. If you can choose the name, use `claude/a-<task>`, `claude/b-<task>` or `claude/c-<task>`. It must start with `claude/`.
3. Commit and push at least every 30 minutes. Work that is not pushed can be lost.
4. Before you open the pull request, run `bash tool/each_package.sh` and paste its last lines into the description.
5. Open the pull request when the task is finished, as a normal pull request and not a draft. In the same pull request, tick the task and add one line to the log in your track file.
6. A green pull request merges by itself. Do not merge by hand. If a check fails or a conflict appears, fix it on the same branch.
7. The iPhone check does not hold up a merge, because a free Mac can take an hour to become available. Track A looks at the latest `iphone` and `nightly` runs before each new task. A failed iPhone build comes first.
8. If `main` is red, the track whose folder fails repairs it before doing anything else.

## The contract

`packages/contracts` is the only place where the tracks meet. It is frozen. Track B builds on its `FakeEngine` and `FakeStore`. Track A builds the real `EngineApi`.

If you cannot go on without a change, open a pull request that touches only `packages/contracts`, add one line to `docs/CONTRACT_REQUESTS.md`, and move on to another task. The owner merges it in the evening.

## When the owner is away

The owner is often away for hours at a time. Do not wait for an answer. Take the choice that is easiest to undo, write one line about it in your DECISIONS file, and carry on. After two failed attempts at the same problem, write down what you tried, mark the task `blocked`, and take the next one.

Stop and ask only before spending money, deleting data or history, changing the contract or these rules, or publishing anything outside our two repositories.

## Never

- Internet permission, network calls, analytics, crash reporters or advertising code in the app.
- Keys, passwords, real photos, real documents or anyone's personal data in the repository. It is public.
- Deleting without a tap. Every move to the bin follows a person's choice.
- Ticking a guarded, devotional or unsure item in advance.
- Words like junk, trash, spam or useless about anyone's images, in any text a person sees.
- Claims we have not measured, such as "30 seconds" or "5 GB", and words like "best", "boost" or "speed up".
- Code or artwork copied from another gallery app.

## Technical ground rules

- If `flutter` is not installed where you work, run `bash tool/cloud_setup.sh` first. It takes a few minutes.
- Flutter stable (3.50 on 23 December 2026). Look up a package's current documentation before using it, with the Context7 connector if it is connected. Do not trust memory for versions.
- Thin native, thick Dart. Decisions live in Dart, with tests. Kotlin and Swift only fetch pixels, text and labels, and talk to the system.
- Android 11 (API 30) is the oldest version we support, because the system bin arrived there. Target API 36 or later. iPhone: iOS 16 or later, built with Xcode 26 or later.
- A new dependency needs one line in your DECISIONS file: why, its licence, and the date of its last release.

## Saving usage

Both accounts are Pro plans. One thread does one task. Open only the files the task needs. While working, run only the tests of the package you are changing, and run the full script once at the end. Keep status messages to three lines.
