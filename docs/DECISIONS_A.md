# Decisions: Track A

One line each: date, what was chosen, why, how to undo it.


- 25 Dec: The test gallery is drawn by one pinned Pillow version (13.0.0, MIT-CMU licence, current release on PyPI on 25 December 2026), because another version changes the bytes. It is a tool only and never enters the app. Undo: change `testdata/requirements.txt` and commit the new `labels.csv`.
- 25 Dec: `labels.csv` is in the repository and the 190 MB of images are not, so tests can read the answers without drawing. Undo: change `testdata/.gitignore`.
- 25 Dec: Eight open fonts (SIL Open Font License, from Ubuntu's font packages, 3 MB) are in `testdata/fonts`, so that Hindi looks the same on every computer. Undo: delete the folder and name other fonts in `testdata/art.py`.
- 25 Dec: A card with both a greeting and words of faith is labelled devotional, so it is never ticked. Undo: change the `devotional` rows in `testdata/words.py`.
