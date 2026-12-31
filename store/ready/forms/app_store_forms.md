# App Store: answers for the forms

Written on 25 December 2026 from what the app is meant to do on iPhone and from Apple's help pages. The iPhone engine is built, with videos, but has run in simulators only, so read every answer again beside the app on a real iPhone.

**Before you send anything:** the lines under "Check first" in `store/README.md` must be true, those for the iPhone too.

## App information

| Field | Answer |
| --- | --- |
| Name, subtitle | `name.txt` and `subtitle.txt` in `app_store/english`, `app_store/hindi` and `app_store/marathi` |
| Main language | English (U.K.). Apple has no English (India). Then add Hindi. Marathi (mr-IN) comes last, and only after a native speaker has read every line of it. Apple takes Marathi since 31 March 2026. |
| Bundle id | `app.tidymento.gallery`. It can never change after the first upload. |
| SKU | `gallery-cleaner-1`. Only you see it. |
| Category | Utilities. Second: Photo & Video |
| Content rights | No, the app contains no content from others. It shows only what is on the person's phone. |
| Licence agreement | Apple's standard one |
| Privacy policy | https://tidymento.app/privacy.html, and https://tidymento.app/hi/privacy.html for Hindi. The website has no Marathi yet, so use the English address there. The same text is in the app, under Settings > Privacy policy. |

## Version page

| Field | Answer |
| --- | --- |
| Promotional text, description, keywords | The text files in the same folders |
| If Apple says the Hindi or Marathi keywords are too long | Remove words from the end, up to a comma, until it takes them. The most searched words come first. Apple's help pages disagree on whether the limit is 100 characters or 100 bytes. |
| Support address | https://tidymento.app/support.html, and https://tidymento.app/hi/support.html for Hindi. For Marathi, use the English one. Both show support@tidymento.app. |
| Website | https://tidymento.app/ |
| Screenshots | `iphone_medium` for the 6.3 inch group, which Apple asks for, and `iphone_large` for the 6.9 inch group. Upload them in the order of their numbers. |
| Copyright | 2027 Nitin Vijay Pandit |
| Sign-in needed for review | No |
| Notes for the reviewers | `forms/notes_for_apple.txt` |
| Release | By hand, so that nothing goes live before you say so |

## App privacy

| Question | Answer |
| --- | --- |
| Do you or your partners collect data from this app? | **No, we do not collect data from this app.** |

Apple counts data as collected only when it leaves the phone. Images and videos are read on the phone. Apple takes the payment, and the app never sees the details. “Write to us” in Settings opens the person's own mail app, with the app's version and the phone's model in the text. The person can read and change them, and sends the mail themselves.

This is true only while the iPhone app has no network code and reads images only on the phone, as it does now, with Apple's own Vision and two models that are part of the app. Google's ML Kit sends usage figures to Google where there is internet.

## Why the app needs the photos

iPhone shows this sentence when the app asks. It is in the app as `NSPhotoLibraryUsageDescription`, in English, Hindi and Marathi.

> To find forwards, this app has to see your photos. Nothing leaves your phone.

> फ़ॉरवर्ड ढूँढने के लिए इस ऐप को आपकी फ़ोटो देखनी होंगी। कुछ भी आपके फ़ोन से बाहर नहीं जाता।

> फॉरवर्ड शोधण्यासाठी या ॲपला तुमचे फोटो पाहावे लागतात. काहीही तुमच्या फोनबाहेर जात नाही.

On iPhone the same permission covers videos, so they need no sentence of their own. When the person opens Videos, the app says why first; the iPhone asks only if it has not asked before.

If a reviewer asks why all photos and not a few:

> The app manages and maintains the person's whole photo library, like a gallery app. Forwarded images are spread among all other images, and a copy, or a second shot of the same moment, can only be found by comparing images with each other. With a photo picker the person would have to find and pick each one first, which is the work the app is for. Images are read only on the phone. People can also share only some photos, and the app then looks at just those.

## Age rating

| Part | Answer |
| --- | --- |
| Parental controls, age assurance | No |
| Unrestricted web access, user-generated content, social media, messaging and chat, shared location, advertising | No |
| Profanity, horror, alcohol, tobacco, drugs, dating | None |
| Medical or treatment information, health or wellness | None. The app only notices that an image looks like a medical paper, so that it can leave it alone. |
| Sexual content, nudity, violence, weapons | None |
| Gambling, simulated gambling, contests, loot boxes | None |
| Made for Kids | No, choose "Not Applicable" |

These answers should give 4+.

## Encryption

The app sends nothing and brings no encryption of its own. Answer that it uses none.

## The one product

| Field | Answer |
| --- | --- |
| Type | Non-consumable |
| Reference name | Pro |
| Product id | `pro_lifetime`. It can never be changed or used again. |
| Name and description | `pro_name.txt` and `pro_description.txt`, in every language you added above |
| Price in India | ₹199 at launch, ₹299 later. Apple may only offer prices close to these. |
| Family Sharing | Off. It can be turned on later, but never off again. |
| Picture for the reviewers | A screenshot of the Pro page from a real iPhone |

Send the product together with the first version, or it is not reviewed.

## Countries

The same list as in `google_play_forms.md`, so without the United Kingdom and the European Economic Area for now. That keeps both stores alike: the reason is the declaration at Google. In the European Union, Apple also asks whether you are a trader and shows your address, phone and email there.

## Where these answers come from

- Screenshots: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
- App information: https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/
- Privacy: https://developer.apple.com/app-store/app-privacy-details/
- Age rating: https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/
- Product: https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/

The answers on encryption, Family Sharing, traders in the European Union and sending the product with the first version are from general knowledge. Read Apple's own words when you get there.
