# engine_lab

A plain test app for `packages/engine`: one button per engine call, with the result and how long it took. It is never published.

The "Pretend engine" switch uses the contract's `FakeEngine`, to compare answers. Test builds are signed with `tool/test.keystore`, so a new one installs over the old one.

"move 2000 and bring back" tries the bin on up to 2,000 of the newest WhatsApp and Telegram images. Answer yes to every question from Android. If the app is closed in between, open it again and press "restoreAll".

"My own exam" shows images from the owner's chats, asks which ones are forwards, and compares the answers with the engine (B66). Every tap is in `docs/input/launch/own_exam.md`. `tool/exam_on_emulator.sh` takes it on an emulator.
