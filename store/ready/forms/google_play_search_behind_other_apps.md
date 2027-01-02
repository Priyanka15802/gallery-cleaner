# Google Play: the search that goes on behind other apps

> **Not for the first upload.** This is only for the second upload, the version in which the search goes on behind other apps. GitHub builds it when somebody starts it by hand with a tick: the steps are in [`second_upload.md`](../../../docs/input/launch/second_upload.md), and this form belongs to its part 4. The first upload has no such service, and Play Console asks nothing about it. Compared with A43 on 27 December 2026. If the engine changes before you use it, Claude compares it again.

Google asks for this because the app then uses a foreground service of the type "data sync". Play Console shows the form after a bundle with it was uploaded: Monitor and improve > App content > Foreground service permissions. It may be worded a little differently on the day.

## What to answer

| Question | Answer |
| --- | --- |
| Type | Data sync (`FOREGROUND_SERVICE_DATA_SYNC`) |
| What it is used for | Local processing: other |
| Video | The YouTube address of the film below |

What the app does with it. Paste this:

> The person taps Start, and the app looks through the images on the phone to find forwarded greetings and exact copies. All of it is worked out on the phone, and the app has no internet permission. A large gallery can take an hour or more. The service lets this search go on when the person uses another app, closes this one or the screen goes dark. It starts only from the person's tap, while the app is open. A notification shows the progress and has a Stop button, and a tap on it opens the app. The service ends with the search. It only looks and sorts, and never moves or deletes anything.

What happens if the work is put off or interrupted. Paste this:

> The person has started the search and is waiting for its result. If it is put off, nothing seems to happen after the tap. If it is interrupted, only a part of the images has been looked at, and the person has to keep the app open on the screen, for an hour or more with a large gallery. No image is lost or changed. The search goes on from where it stopped when the app is opened again, or while the phone charges.

## The video

Google wants to see that the person starts the work, and what the notification does. **The film is ready**, so nobody has to film: `search_behind_other_apps.mp4`, 35 seconds, without sound. It is in the project of Track B (Library, `track-b/b85/`), not in this repository. Do not use the one in `track-b/b57/`, which shows an older app. It was taken in one piece on 2 January 2027, on a simulated phone with Android 16, and shows invented images only. A dot shows where the finger is.

| Seconds | What happens | What can be seen |
| --- | --- | --- |
| 0 to 4 | Tidymento is opened | Its first screen |
| 4 to 6 | A tap on Start | The search begins after the tap |
| 6 to 11 | Nothing is touched | The progress, and the line "Still looking. You can use other apps meanwhile." |
| 11 to 16 | The home screen, then the phone's clock | Tidymento is no longer on the screen |
| 16 to 23 | The notifications are pulled down | The notification with the progress, which goes on growing (from 77 to 80 images; a simulated phone is slow), and Stop |
| 23 to 27 | A tap on Stop | The notification goes away |
| 27 to 35 | Tidymento is opened again | After a moment: "You stopped the search." |

**What is left to do**

1. Watch it once from beginning to end. If the app that you upload looks different or behaves differently, ask Claude to film again: `bash apps/app/tool/film_search_behind.sh` with a simulated phone.
2. Upload it to YouTube as "unlisted", without adverts and without an age limit.
3. Open the link in a private window. If it plays there, paste it into the form, at "Video".

## Where this comes from

- The form, and what it asks: https://support.google.com/googleplay/android-developer/answer/13392821, read on 27 December 2026. "Local processing: other" is one of its choices for data sync, for work that the person starts.
- The type of service: https://developer.android.com/develop/background-work/services/fgs/service-types, read on the same day. It names local file processing.
