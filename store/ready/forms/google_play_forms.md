# Google Play: answers for the forms

Written on 25 December 2026 from what the app does and from Google's help pages. A form may ask a little differently on the day. If a question is not here, answer it from what the app does, not from memory.

**Before you send anything:** the lines for that step under "Check first" in `store/README.md` must be true.

## Create the app

| Field | Answer |
| --- | --- |
| Developer name, when you open the account | Nitin Vijay Pandit |
| App name | `google_play/english/title.txt` |
| Default language | English (India), en-IN |
| Second language | Hindi, hi-IN, after somebody who speaks it at home has read it |
| Third language | Marathi, mr-IN, only after a native speaker has read every line of it. Google does not translate into it, so add the texts by hand. |
| App or game | App |
| Free or paid | Free. Pro is sold inside the app. A free app can never be made a paid one. |
| App id | `app.tidymento.gallery`. It can never change after the first upload. |

## Store listing

| Field | Answer |
| --- | --- |
| Texts | `google_play/english`, `google_play/hindi` and `google_play/marathi` |
| App icon | `google_play/icon_512.png` |
| Feature graphic, screenshots | The PNG files in the same folders. Upload them in the order of their numbers. |
| Descriptions of the pictures | `picture_descriptions.txt` in the same folders |
| Category | Tools |
| Website | https://tidymento.app/ |
| Email | support@tidymento.app |

## App content

| Form | Answer |
| --- | --- |
| Privacy policy | https://tidymento.app/privacy.html. The same text is in the app, under Settings > Privacy policy. |
| Ads | No, the app has no ads. |
| Sign-in details | Nothing needs a sign-in. If there is a box for notes, paste `forms/notes_for_google.txt`. If the box is too small for it, paste the short notes below this table. |
| Target audience | 18 and over. The app is made for adults, and this keeps it out of the rules for children's apps. |
| News app | No |
| Government app | No |
| Financial features | None |
| Health features | None. The app only notices that an image looks like a medical paper, so that it can leave it alone. |
| Advertising id | No, the app does not use it. |

The short notes:

> No account is needed, and the whole app works offline. To try it, open https://tidymento.app/samples.html on the phone and save at least five of the made-up cards, and the last two, which are the same. Open the app, tap Start, then Continue, and allow all photos. Open a shelf, tap "Move to bin" and confirm. The bin at the top of the list brings images back. Pro is one permanent purchase, pro_lifetime. Without it every shelf can be opened and cleared, 11 images in one move and 51 in the very first one.

## Data safety

| Question | Answer |
| --- | --- |
| Does the app collect or share any of the required types of user data? | **No** |

Google counts data as collected only when it leaves the phone. The app reads images and videos on the phone and has no internet permission, so nothing leaves it. Google Play itself takes the payment, and the app never sees card or UPI details. “Write to us” in Settings opens the person's own mail app, with the app's version and the phone's model in the text. The person can read and change them, and sends the mail themselves, so the app still sends nothing.

If a check in Play Console disagrees, look at the libraries for text reading, faces and payments first. They contain code that sends usage figures where an app has internet access. This app has none, and `tool/check_no_internet.sh` proves it for every build. Whole people are found with LiteRT, also from Google, and a model that is a file in the app.

If a form asks about work in the background, there are two kinds, both only while the phone charges, and nothing leaves the phone. A search that the person started and did not stop can finish by itself after the app is closed. It only looks and sorts, and never moves or deletes anything. If the person tapped “Tell me when it's done” and the app is not on the screen when the search ends, one quiet notice can say that it has finished, with the number of images picked. And only when the person has turned on festival reminders, the app counts new images from chat apps once a day. It does not open them for this. It asks for notifications (`POST_NOTIFICATIONS`) only after a tap on “Tell me when it's done” or when reminders are turned on, and uses `RECEIVE_BOOT_COMPLETED` to keep them after a restart.

## What the file asks for

Read out of the file for the first upload, 0.1.0 (306), on 29 December 2026, and compared again with 0.1.0 (363) on 31 December 2026: nothing new. (Neither of the two is for the upload any more. That needs a number higher than 368, which is not ready yet: `docs/input/launch/first_upload.md`, part 2.) It asks for these and for nothing else:

| Permission | Why | Which form |
| --- | --- | --- |
| `READ_MEDIA_IMAGES` | To look through the photos, on Android 13 and later | "Photo and video permissions", below |
| `READ_MEDIA_VIDEO` | Only once the person opens Videos | The same |
| `READ_MEDIA_VISUAL_USER_SELECTED` | On Android 14 and later, so that people can share only some photos | None |
| `READ_EXTERNAL_STORAGE`, up to Android 12 | The same as the first two, on older phones | None of its own |
| `POST_NOTIFICATIONS` | Only after a tap on “Tell me when it's done”, or for reminders | None |
| `RECEIVE_BOOT_COMPLETED` | To keep the planned work after a restart | None |
| `com.android.vending.BILLING` | To sell Pro | None. The product itself comes later. |
| `ACCESS_NETWORK_STATE` | It comes with a library from Google. It tells an app whether the phone is online, and opens no connection. Android calls it "view network connections". | None. If a reviewer or a person asks, this is the answer. |
| `app.tidymento.gallery.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | The app's own, made by an Android library, so that other apps cannot send it messages | None |

It does not ask for the internet, the advertising id, the place where a photo was taken, the camera or contacts. It has no foreground service: that comes with the second upload, which has a form of its own.

## Photo and video permissions

The app asks for `READ_MEDIA_IMAGES` when the person starts, and for `READ_MEDIA_VIDEO` only when the person opens Videos. Both are for Android 13 and later. On Android 11 and 12, `READ_EXTERNAL_STORAGE` covers both, and the app still looks at videos only once Videos or "Where the space is" is opened. That page counts them and reads their sizes, and asks for no permission. Play Console asks for a reason for each.

For photos, paste this as the reason:

> The app's core purpose is to manage and maintain the person's whole photo library. It finds forwarded images, copies, shots of the same moment and blurred photos among all images on the phone, and the person moves the ones they choose to the system bin or brings them back. That means comparing images with each other, so they cannot be picked in advance with the photo picker: finding them is the work the app does. Images are read only on the phone.

If there is room for more, or a reviewer asks why the photo picker is not enough:

> The app manages and maintains the person's whole photo library, like a gallery app. Forwarded images are spread among all other images, and a copy, or a second shot of the same moment, can only be found by comparing images with each other. With a photo picker the person would have to find and pick each one first, which is the work the app is for. Images are read only on the phone. People can also share only some photos, and the app then looks at just those.

Screenshots need no permission of their own: the phone counts them as photos. The app shows old ones by year and ticks none of them. It leaves out payments, tickets, papers, chats and anything it is not sure about.

Posters and notices from chat apps, more than a month old and without a day still to come, stand by year in the same way, and none is ticked either. So do news, tips and messages from chat apps that are more than a month old.

The app also shows two kinds of the person's own camera photos, and needs no other permission for them: several shots of one moment (“Photos that look alike”), and photos that are blurred or dark (“Blurred or dark photos”). It looks for them after a search, only while it is open, and never ticks one of them by itself.

For videos, paste this:

> Videos are part of the same core purpose: the app shows the person's videos largest first and finds exact copies among all videos on the phone, so that the person can move the ones they choose to the system bin. It also looks at a few still pictures of videos that came through a chat, to show which ones look like greetings. Finding copies means comparing every video with the others, so they cannot be picked in advance with the photo picker. The app asks for this permission only when the person opens Videos, and reads videos only on the phone.

If a form asks for a video, record one minute on a real phone: the photo permission, the scan, one shelf, "Why is this here?", move to the bin, bring back, then Videos with its own question. Use only images and videos you made for this purpose, never your own.

## Content rating

| Question | Answer |
| --- | --- |
| Email | The owner's. Google passes it to the rating body. |
| Category | The one for all other apps: not a game, not social or communication |
| Violence, fear, sexual content, bad language, drugs, gambling | No to all |
| Can people talk to each other or share content through the app? | No |
| Does it share the person's location with others? | No |
| Can people buy digital goods? | Yes, one permanent purchase |
| Is it a web browser or a search engine? | No |

The app shows images that are already on the person's phone. It brings none of its own.

## The one product

Monetize with Play > Products > One-time products.

| Field | Answer |
| --- | --- |
| Product id | `pro_lifetime`. It can never be changed or used again. |
| Name and description | `pro_title.txt` and `pro_description.txt`, in every language you added above |
| Price in India | ₹199 at launch, ₹299 later |
| Type | Bought once and kept. Not a subscription. |

## Countries

The app is for Indian and desi families everywhere, so do not limit it to India. Suggested for the start:

- India
- United States, Canada, Australia, New Zealand
- United Arab Emirates, Saudi Arabia, Qatar, Kuwait, Oman, Bahrain
- Singapore, Malaysia, Mauritius, South Africa, Nepal

**Not yet: the United Kingdom and the European Economic Area** (the European Union, Iceland, Liechtenstein and Norway). The Play account is declared as "Non-trader", and [Google's page](https://support.google.com/googleplay/android-developer/answer/17594752) allows that for an app that is not offered there. Before either is added, on any track, the owner changes the declaration to "Trader" in Play Console (Manage account > Account details > About you), and their phone number then stands in the store beside their address. So never tick "all countries". Google can take an app out of the store everywhere for a wrong declaration.

Everyone else is welcome later, and countries can be added at any time. Set the price in India by hand. For other countries, start from the price the store works out and look at it once.

The texts do not say "only for Indians", and they must not promise more languages than the app reads: English and Devanagari. On iPhone, Devanagari has not been tried on a real phone yet.

## Before Google lets you publish

A personal developer account made after 13 November 2023 must first run a closed test with at least 12 people who stay in it for 14 days in a row. Then you apply for production. Start this early, because nothing can shorten it.

If you sell anything, Google shows the full address of a personal account to everyone. Decide on the account type before you pay for it.

## Where these answers come from

- Pictures: https://support.google.com/googleplay/android-developer/answer/9866151
- Words: https://support.google.com/googleplay/android-developer/answer/9898842
- Data safety: https://support.google.com/googleplay/android-developer/answer/10787469
- Photo permission: the rule is https://support.google.com/googleplay/android-developer/answer/14115180, and the declaration is described in https://support.google.com/googleplay/android-developer/answer/16935362
- Closed test: https://support.google.com/googleplay/android-developer/answer/14151465
- What the store shows about you: https://support.google.com/googleplay/android-developer/answer/13628312

Google's help pages do not list the rating questions, so that part is from general knowledge.
