# engine_lab

A plain test app for `packages/engine`: one button per engine call, with the result and how long it took. It is never published.

The "Pretend engine" switch uses the contract's `FakeEngine`, to compare answers. Test builds are signed with `tool/test.keystore`, so a new one installs over the old one.
