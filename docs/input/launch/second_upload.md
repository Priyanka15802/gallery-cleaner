# The second upload to Google Play: the search behind other apps (Track A, task A47)

For the owner, during the 14-day test. With this version a search goes on while people use other apps or the screen is dark. The first upload cannot do that on purpose, because Google wants a form and a film for it. Read [`first_upload.md`](first_upload.md) first: this paper says only what is different.

**Before you start**

- The first upload is in Play Console, and your key and its password are where you put them.
- The film is on YouTube as "unlisted", and you have its address: "The video" in [`google_play_search_behind_other_apps.md`](../../../store/ready/forms/google_play_search_behind_other_apps.md).
- "Before a version in which the search goes on behind other apps" in [`store/README.md`](../../../store/README.md) is ticked, except for what you do in step 4 below.

## 1. Let GitHub build it

It is never built by itself. Ask Claude for "the second upload", or do it yourself:

1. Open [the page "upload"](https://github.com/Priyanka15802/gallery-cleaner/actions/workflows/upload.yml) and sign in to GitHub.
2. Click **Run workflow** on the right. Leave the branch at `main`.
3. Tick **The second upload: a search goes on behind other apps**, and click the green **Run workflow**.
4. Wait about two hours. GitHub takes the apps for a phone out of this very file and tries them on simulated phones with Android 14 and 16. Only when all of that has passed does the file appear on [its own page](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/second-upload).

**Look at the number** in the title of that page. It must be higher than that of every version you have uploaded, because Google takes each number only once. It grows with every change on `main`, so a file built some days after the first one has a higher number by itself.

## 2. Download it

As in part 2 of `first_upload.md`, but take [second-upload.zip](https://github.com/Priyanka15802/gallery-cleaner/releases/download/second-upload/second-upload.zip). The folder is called `second-upload`. `first-upload.zip` is still built every day, without the search behind other apps. Do not mix them up.

## 3. Sign it

As in part 3 of `first_upload.md`, with this line:

```
bash ~/Downloads/second-upload/tool/sign_upload.sh
```

It uses the key that you have and asks for its password once. Among the permissions it now names three more: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC` and `WAKE_LOCK`. Under them it says that a search goes on behind other apps. If that line is missing, you have the wrong file. If it asks for a **new** password, it did not find your key: close the window and ask Track A.

## 4. Give it to Google

1. Upload the file to the **internal test** first, as in part 5 of `first_upload.md`. The file is in **Downloads > second-upload > finished**.
2. Open **Monitor and improve > App content > Foreground service permissions**. Google's page does not say when the form appears. It should be there once the file is uploaded.
3. Fill it in with the texts and the address of the film from [`google_play_search_behind_other_apps.md`](../../../store/ready/forms/google_play_search_behind_other_apps.md). Google reviews this.
4. If Play Console does not let you start the internal test before the form is filled in, do the form first and come back.
5. Try it on your own phone: start a search, open another app, look at the notification, tap **Stop** there, and open the app again. It should say that you stopped the search.
6. Then add it to the closed test with **Add from library**. The testers get it as an update and keep everything. The 14 days go on, as long as they stay in the test.

If Google refuses the form, nothing is lost: the testers keep the version they have. Send the words of the refusal to Claude. A later version without this search is an ordinary `first-upload.zip` with a higher number.

**Checked.** What GitHub does before the file appears: the whole way with a key that is thrown away, on Linux and, when one is free, on a Mac; `bundletool` from Google; and on Android 14 and 16 the way from the first screen to an empty bin, and a search of 3,000 images behind other apps with a dark screen. Nobody has walked part 4, because that needs your account. [Google's page about the form](https://support.google.com/googleplay/android-developer/answer/13392821) was read in a copy of 24 December 2026.
