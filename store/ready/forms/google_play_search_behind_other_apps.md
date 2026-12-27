# Google Play: the search that goes on behind other apps

> **Not for the first upload.** This is only for a version in which the search goes on behind other apps (A43 with its switch on: `search_behind=yes` in `tool/release_common.sh`). The first upload has no such service, and Play Console asks nothing about it. Compared with A43 on 27 December 2026. If the engine changes before you use it, Claude compares it again.

Google asks for this because the app then uses a foreground service of the type "data sync". Play Console shows the form after a bundle with it was uploaded: Monitor and improve > App content > Foreground service permissions. It may be worded a little differently on the day.

## What to answer

| Question | Answer |
| --- | --- |
| Type | Data sync (`FOREGROUND_SERVICE_DATA_SYNC`) |
| What it is used for | Local processing: other |
| Video | The address of the video below |

What the app does with it. Paste this:

> The person taps Start, and the app looks through the images on the phone to find forwarded greetings and exact copies. All of it is worked out on the phone, and the app has no internet permission. A large gallery can take an hour or more. The service lets this search go on when the person uses another app, closes this one or the screen goes dark. It starts only from the person's tap, while the app is open. A notification shows the progress and has a Stop button, and a tap on it opens the app. The service ends with the search. It only looks and sorts, and never moves or deletes anything.

What happens if the work is put off or interrupted. Paste this:

> The person has started the search and is waiting for its result. If it is put off, nothing seems to happen after the tap. If it is interrupted, only a part of the images has been looked at, and the person has to keep the app open on the screen, for an hour or more with a large gallery. No image is lost or changed. The search goes on from where it stopped when the app is opened again, or while the phone charges.

## The video, 30 seconds

Google wants to see that the person starts the work, and what the notification does.

**Before you film**

1. Use an Android phone with version 14 or later, and with the version that you upload. Nobody's photos may be seen, so take a phone without private ones.
2. The search must still run while you film. Put about 1,000 pictures on the phone, such as bursts of a wall or the sky, and the made-up cards from https://tidymento.app/samples.html.
3. Open the app once, allow all photos and tap "Tell me when it's done", so that the phone may show the app's notifications. Then Settings > "Erase this app's data", so that the search begins anew, and close the app.
4. Turn on "Do not disturb", so that no message from anybody comes into the picture. Take the phone off the charger.
5. Start the phone's own screen recorder. It needs no sound.

**What to film**

| Seconds | What you do | What must be seen |
| --- | --- | --- |
| 0 to 6 | Open Tidymento and tap Start | The search begins after your tap |
| 6 to 10 | Wait | The progress, and the line "Still looking. You can use other apps meanwhile." |
| 10 to 15 | Go to the home screen and open another app, such as the calculator | The app is no longer on the screen |
| 15 to 22 | Pull down the notifications | The notification with the progress, which has grown, and Stop |
| 22 to 26 | Tap Stop on it | The notification goes away |
| 26 to 30 | Open Tidymento again | "You stopped the search. It can continue from where it stopped." |

**Afterwards**

1. Watch it once from beginning to end. No private photo, name or message may be in it.
2. Upload it to YouTube as "unlisted", without adverts and without an age limit.
3. Open the link in a private window. If it plays there, paste it into the form.

## Where this comes from

- The form, and what it asks: https://support.google.com/googleplay/android-developer/answer/13392821, read on 27 December 2026. "Local processing: other" is one of its choices for data sync, for work that the person starts.
- The type of service: https://developer.android.com/develop/background-work/services/fgs/service-types, read on the same day. It names local file processing.
