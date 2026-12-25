# The test key

`test.keystore` signs test builds only, so that a new test build installs over the old one. Its password is public on purpose: store password `android`, alias `test`, key password `android`.

The real release key is made on the owner's Mac on 4 January and never enters this repository. `tool/make_release_key.sh` makes it, and `tool/RELEASE.md` has the steps.
