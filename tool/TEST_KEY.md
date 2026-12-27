# The test key

`test.keystore` signs test builds only, so that a new test build installs over the old one. Its password is public on purpose: store password `android`, alias `test`, key password `android`.

The real release key is made on the owner's Mac during the first upload to Google Play and never enters this repository. `docs/input/launch/first_upload.md` has the steps, and `tool/make_release_key.sh` makes it.
