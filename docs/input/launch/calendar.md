# The launch, day by day (Track C, task C20)

25 December 2026. Destination in the repository: `docs/input/launch/calendar.md`.

One small step a day for one person, the owner, from Tuesday 5 to Sunday 31 January 2027. Each step takes about 20 minutes or less. **The owner sends, posts, uploads and replies. Claude sends nothing, posts nothing and replies to no one, in this plan or anywhere else.** Every text below is a draft for the owner to copy.

This repository is public. Testers appear here only as roles ("Android testers 1–18", "iPhone testers 1–5", "family group"). Keep names, numbers and Gmail addresses in Play Console, TestFlight or a private sheet, and only counts in `docs/input/`.

Placeholders, as in the other launch files: `[opt-in link]`, `[Play link]`, `[App Store link]`, `[TestFlight link]`, `[your name]` / `[आपका नाम]`. **₹199** is the launch price in `brand/brand.json`. The owner confirmed it on 26 December.

Hindi follows the word list in `docs/input/hindi.md` ("Use these the same way everywhere"): आप, "बिन में डालना", "चुनाव हटाना", "छूना / दबाना" instead of "टैप", "प्रो", "खाता". It avoids first-person verbs that show gender, so it works as written whoever sends it. Where a text is taken from `docs/input/launch/`, the entry says which, and says what was changed.

---

> **If you upload sooner (27 December):** the first upload can be an internal test for yourself, as early as 29 December, and needs none of the dates below (part 6b of [`stores_step_by_step.md`](stores_step_by_step.md)). If the closed test then also starts before 5 January, move every Android date below forward by the same number of days. D, the day on which the 12th tester opts in, still decides.

## The three dates that decide everything

| Date | What must be true | If it slips |
| --- | --- | --- |
| **Tue 5 Jan** | The signed Android bundle is uploaded to the closed test and sent to Google for review. This needs the Play account verified, the app and its forms filled in, the key made during the first upload, and the website's privacy page naming the owner and a support address. | Every Android date below moves by the same number of days. While Android waits, do the iPhone steps of the coming days first. |
| **Fri 8 Jan** | The **12th Android tester has opted in**. Call this day **D**. Google needs at least 12 testers who stay opted in for at least 14 days in a row, so the earliest day to apply for production is **D + 14 = Fri 22 Jan**. | Each day later moves the application by one day (table below). If D falls after Sun 17 Jan, the application falls in February: switch to plan B on 17 Jan. |
| **Wed 13 Jan** | The **iPhone version is sent to App Review**, with Pro, after TestFlight testers have used it on real iPhones and nobody reported a photo they wanted to keep being ticked. | The App Store day moves with it. If the iPhone is not out by Fri 22 Jan, drop the posts of 19 and 27 January and launch both phones together on the Play day. |

**D and the day to apply (Google's rule, our arithmetic):**

| 12th opt-in (D) | Fri 8 | Sat 9 | Sun 10 | Mon 11 | Tue 12 | Wed 13 | Thu 14 | Fri 15 | Sat 16 | Sun 17 |
|---|---|---|---|---|---|---|---|---|---|---|
| Apply for production | Fri 22 | Sat 23 | Sun 24 | Mon 25 | Tue 26 | Wed 27 | Thu 28 | Fri 29 | Sat 30 | Sun 31 |

Each tester has their own 14 days. If one of the first 12 leaves on day 10, the clock does not start again for everyone: the 13th tester takes their place, and the day to apply is the day that the 13th tester has 14 days. That is why the plan invites 18, not 12.

**What this plan gives, if nothing slips:** apply for Play production on **Fri 22 Jan**. Google's review of the application "usually takes seven days or less, but can occasionally take longer", so access around Fri 29 Jan, and then the production release has its own review: **Play live at the very end of January at best, more likely early February.** The App Store: sent on Wed 13 Jan, released by hand on **Mon 18 Jan**.

**Release the iPhone first, or wait?** This plan releases the iPhone version on 18 January, because Play cannot come before late January, and Sankranti and Republic Day forwards fall in between. If you would rather launch both together, leave the approved iPhone version waiting ("Pending Developer Release"; Apple emails a reminder after 30 days) and move the posts of 19 and 27 January to the Play day.

### Before 5 January (from `stores_step_by_step.md`, not daily steps)

- Play: account verified (Part 1, steps 1–17), payments profile (18–26), app created (27–36), listing (37–51), App content (52–62). Identity checks give no time limit and can take days, so start them now.
- The internal test for yourself (Part 1, 6b), with the key made on the way, and the last `.aab` after the freeze (steps 63–66, or `first_upload.md`).
- Apple: membership active (Part 2, steps 1–15), Paid Apps agreement, tax and bank (16–24), app record, Pro product with the Pro-page picture from a real iPhone (25–61), the iPhone build uploaded (62–68).
- `ownerName` filled in (`docs/input/claims.md`, F3). Without it the privacy page names no one. The support address is there since 26 December.
- The price, ₹199, set in both stores.
- 15–20 Android testers and 3–5 iPhone testers in mind, all people who already know you. Their addresses stay out of this repository.

---

## Week 1: the test starts

### Tue 5 Jan — Send the Android test to Google

**Step (20 min):** In Play Console, open the closed test, upload the `.aab`, paste the release notes, check that there are no errors, and send the changes for review (`stores_step_by_step.md`, Part 1, steps 76–86).
**To:** Google (Play Console). No message to people today.
**Words (release notes, from step 80 of the guide, as is):**
- EN: First test version. Please tell us if anything you wanted to keep was ticked.
- HI: पहला टेस्ट वर्ज़न। अगर कोई ऐसी तस्वीर चुनी गई जिसे आप रखना चाहते थे, तो हमें ज़रूर बताएँ।

**Check today:** "Publishing overview" shows the changes as sent. Open https://tidymento.app/privacy.html and https://tidymento.app/hi/privacy.html on a phone. The main code became private on 4 January. If the website's own repository is made private as well, GitHub Pages stops on a free plan ("available in public repositories with GitHub Free", GitHub's own page), and both stores need that privacy page. Also check https://tidymento.app/samples.html, which the notes for Apple's reviewers use.

### Wed 6 Jan — Ask 18 people for their Gmail

**Step (20 min):** Send the message below to 18 people with Android phones, one at a time, not in a group, so nobody sees anyone else's address. Skip anyone who already sent theirs in December.
**To:** Android testers 1–18 (family and friends, separately).
**Words** (a shorter version of the invitation in `invite_whatsapp.md` §1; the full one works too, but its Hindi uses "टैप"):
- EN:
  > Hi! 🙏 I have made an app called Tidymento. It finds good morning, festival and quote forwards in your gallery, and moves them to the bin only when you tap. Nothing leaves your phone.
  > Google needs 12 people to try it for 14 days before it can go on the Play Store. Could you be one? You need an Android phone with Android 11 or later, and you don't have to buy anything.
  > If yes, please send me the Gmail address you use in Play Store on your phone. The link comes in a day or two.
- HI:
  > नमस्ते! 🙏 मैंने टाइडीमेंटो नाम का एक ऐप बनाया है। यह आपकी गैलरी में सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड ढूँढता है, और आपके कहने पर ही उन्हें बिन में डालता है। कुछ भी फ़ोन से बाहर नहीं जाता।
  > Play Store पर आने से पहले Google चाहता है कि 12 लोग इसे 14 दिन तक चलाकर देखें। क्या आप उनमें से एक बनेंगे? इसके लिए Android 11 या उसके बाद वाला फ़ोन चाहिए, और कुछ भी ख़रीदना नहीं है।
  > अगर हाँ, तो आपके फ़ोन के Play Store में जो Gmail चलता है, वह मुझे भेज दीजिए। एक-दो दिन में लिंक आ जाएगा।

**Check today:** Is Google's review of the closed test still running? Note privately who answered.

### Thu 7 Jan — Send the iPhone version to TestFlight review

**Step (20 min):** In App Store Connect, fill in Test Information, make the internal group "Owner" and the external group "Family testers", add the build, paste "What to Test", and click Submit Review (`stores_step_by_step.md`, Part 2, steps 69–82). The first build needs a full review by Apple.
**To:** Apple (TestFlight App Review).
**Words ("What to Test", EN from step 80 of the guide; HI added for Hindi-speaking testers):**
- EN: Please try one shelf, "Why is this here?", Move to bin, and the bin. Tell us if anything you wanted to keep was ticked.
- HI: कृपया कोई एक शेल्फ़, "यह यहाँ क्यों है?", "बिन में डालें" और बिन चलाकर देखिए। अगर कोई ऐसी तस्वीर चुनी गई जिसे आप रखना चाहते थे, तो हमें ज़रूर बताइए।

To each person who sent a Gmail address since yesterday:
- EN: Got it, thank you! 🙏 The link comes in a day or two.
- HI: मिल गया, धन्यवाद! 🙏 एक-दो दिन में लिंक आ जाएगा।

**Check today:** Play Console: has the closed test become "Published"? The opt-in link appears only then.

### Fri 8 Jan — Add the testers and send them the link (target: D)

**Step (20 min):** In Play Console, add the Gmail addresses you received to the email list (Part 1, steps 68–74). If the track shows **Published**, copy the opt-in link (step 95) and send the message below to each of them, one at a time. If it is not Published yet, add the addresses today and send the link on the day it is.
**To:** Android testers who sent a Gmail address.
**Words (step 2–4 of `invite_whatsapp.md` §1, shortened):**
- EN:
  > You're added! 🙏 Please open this link on your phone, with the same Gmail, and press the button to become a tester: [opt-in link]
  > Then install Tidymento from here: [Play link]
  > Please keep it for 14 days and don't leave the test. Reply "done" once it's installed.
- HI:
  > आप जुड़ गए हैं! 🙏 यह लिंक अपने फ़ोन पर उसी Gmail से खोलिए और टेस्टर बनने वाला बटन दबाइए: [opt-in link]
  > फिर यहाँ से टाइडीमेंटो इंस्टॉल कीजिए: [Play link]
  > कृपया 14 दिन तक ऐप फ़ोन में रहने दीजिए और टेस्ट न छोड़िए। इंस्टॉल हो जाए तो "हो गया" लिख भेजिए।

**Check today:** Keep a private tally of each "done" with its date. Google's help pages do not say whether Play Console shows how many testers have opted in, so the tally is yours. When the 12th "done" arrives, write down that date: it is **D**.

### Sat 9 Jan — Invite the iPhone testers

**Step (15 min):** If Apple has approved the TestFlight build (it emails the account holder), click Create Public Link for "Family testers", set a limit of 10, and send the link to each iPhone tester (Part 2, step 84). If not approved yet, wait and do this the day it is.
**To:** iPhone testers 1–5 (family and friends with iPhones, separately).
**Words (new):**
- EN:
  > Hi! 🙏 Could you try my app Tidymento on your iPhone before it goes on the App Store? 1. Install Apple's free TestFlight app. 2. Open this link on your iPhone: [TestFlight link] 3. Try one shelf. Nothing moves until you tap, and moved images stay in Photos, under Recently Deleted, for 30 days. Thank you!
- HI:
  > नमस्ते! 🙏 App Store पर आने से पहले क्या आप मेरा ऐप टाइडीमेंटो अपने iPhone पर चलाकर देखेंगे? 1. Apple का मुफ़्त TestFlight ऐप इंस्टॉल कीजिए। 2. यह लिंक अपने iPhone पर खोलिए: [TestFlight link] 3. कोई एक शेल्फ़ देखिए। आपके कहे बिना कुछ नहीं हटता, और बिन में डाली तस्वीरें 30 दिन तक Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) में रहती हैं। धन्यवाद!

**Check today:** Your tally. Is it at 12? If yes, D = the date of the 12th "done", and the day to apply comes from the table at the top.

### Sun 10 Jan — Follow up, and plan B if needed

**Step (20 min):** Write to each tester who got the link but has not said "done". If your tally is below 12, send the message of 6 January to 5 more people today.
**To:** Android testers without "done"; then up to 5 more people (plan B).
**Words (new):**
- EN: Hi! Did the link open? 🙏 If it says something is wrong, please check that Play Store on your phone uses the same Gmail you sent me. And if you'd rather not test, that's completely fine, just tell me.
- HI: नमस्ते! क्या लिंक खुल गया? 🙏 अगर कोई गड़बड़ दिखे, तो देख लीजिए कि आपके फ़ोन के Play Store में वही Gmail चल रहा है जो आपने भेजा था। और अगर टेस्ट न करना चाहें, तो कोई बात नहीं, बस बता दीजिए।

**Check today:** Tally. **Plan B, if fewer than 12 by tonight:**
1. Every day without the 12th moves the application one day (table at the top).
2. Ask people who already know you, one by one: family on the other side, old school or office friends with Android phones. Do not post the opt-in link in a public group or on social media to collect strangers.
3. Someone who left can opt in again, but their 14 days start again from that day.
4. If the 12th has not opted in by Sun 17 Jan, the application falls in February. Keep the test running, and launch the iPhone on its own as planned.

---

## Week 2: questions, Lohri, Sankranti, Pongal

### Mon 11 Jan — Send the questions

**Step (15 min):** Send the seven questions to every tester who has had the app for about three days.
**To:** Android testers with "done"; iPhone testers who installed it.
**Words:** `tester_questions.md`, the English or the Hindi block, as is. For iPhone testers change the optional last line to: "Optional: your iPhone model and iOS version, if you know them." / "चाहें तो: आपके iPhone का मॉडल और iOS वर्ज़न, अगर पता हो।"

**Check today:** Google's application asks whether testers used the app's features, so answers matter more than the count alone.

### Tue 12 Jan — Read the answers and the private feedback

**Step (20 min):** Read the WhatsApp answers, Play's private feedback (Ratings and reviews > Testing feedback) and TestFlight's feedback. Testers cannot leave public reviews on Play for a test version, so this is the only feedback for now. Count the answers to question 3 ("Was anything picked that you would have wanted to keep?"). Put only counts and kinds of picture, no names, into a private note.
**To:** each tester who answered (WhatsApp, or a reply on Play's Testing feedback page).
**Words (new):**
- Thanks — EN: Thank you so much for the answers! 🙏 They help a lot. Please keep the app until I say Google has said yes.
- Thanks — HI: जवाबों के लिए बहुत-बहुत धन्यवाद! 🙏 इनसे बहुत मदद मिलेगी। जब तक मैं न बताऊँ कि Google ने हाँ कह दी है, कृपया ऐप फ़ोन में रहने दीजिए।
- "Yes" to question 3 — EN: Thank you for telling me, this matters most. What kind of picture was it, in a few words? Please don't send the picture. If it went to the bin, you can bring it back: on Android from the app's Bin, on iPhone from Photos > Recently Deleted, within 30 days.
- "Yes" to question 3 — HI: बताने के लिए धन्यवाद, यही सबसे ज़रूरी बात है। वह किस तरह की तस्वीर थी, दो-चार शब्दों में बताइए। तस्वीर मत भेजिए। अगर वह बिन में चली गई हो, तो 30 दिन के अंदर वापस ला सकते हैं: Android पर ऐप के बिन से, iPhone पर Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) से।

**Check today:** If anyone answered "yes" to question 3, do not send the iPhone version to App Review tomorrow until you know what kind of picture it was. Tell Track A or B with the kind only.

### Wed 13 Jan — Send the iPhone version to App Review

**Step (20 min):** In App Store Connect, on the version page: check the screenshots, the description, the privacy policy address, and that Pro (`pro_lifetime`) is added to this version, because the first in-app purchase must go with a new app version. Choose **"Manually release this version"**, click Add for Review, then Submit for Review.
**To:** Apple (App Review).
**Words:** the Review Notes are `store/ready/forms/notes_for_apple.txt`, as is. Apple's reviewers read English, so no Hindi is needed here.

**Check today:** The version shows "Waiting for Review". The tally for Android: is D set?

### Thu 14 Jan — Lohri, and Sankranti on the central government's list: day 7 reminder

**Step (15 min):** Send the day-7 reminder, together with a word about the festival forwards that are coming.
**To:** Android testers with "done" (and iPhone testers, without the 14-day sentence).
**Words** (`invite_whatsapp.md` §2, with the festival added; `[date]` = the day to apply from the table, 22 January if D was 8 January):
- EN:
  > Happy Lohri and Sankranti! 🪁 7 of the 14 days are done. Please keep Tidymento and stay in the test until 22 January. Festival greetings will come in over the next few days. After the festival, open the Festivals shelf and tell me if anything you want to keep was ticked. You don't need to buy anything.
- HI:
  > लोहड़ी और मकर संक्रांति की शुभकामनाएँ! 🪁 14 में से 7 दिन पूरे हो गए। कृपया 22 जनवरी तक टाइडीमेंटो फ़ोन में रहने दीजिए और टेस्ट न छोड़िए। अगले कुछ दिनों में त्योहार की शुभकामनाएँ आएँगी। त्योहार के बाद 'त्योहार' वाली शेल्फ़ खोलकर बताइए कि कहीं कोई ऐसी तस्वीर तो नहीं चुनी गई जिसे आप रखना चाहते हैं। कुछ भी ख़रीदना नहीं है।

For testers in the south, say "Happy Pongal and Sankranti" / "पोंगल और संक्रांति की शुभकामनाएँ" instead.

**Check today:** App Review status. Dates: Lohri 14 January; Makar Sankranti 14 January on the central government's 2027 list and timeanddate, 15 January in our festival file and Drik Panchang; Pongal 15–17 January (`docs/input/festivals.csv`, `packages/engine/assets/rules/festival_dates.csv`).

### Fri 15 Jan — Makar Sankranti and Pongal: Apple's answer

**Step (10 min):** Look at App Review. If approved, the version waits as "Pending Developer Release": leave it there until Monday. If Apple asks a question or rejects it, open App Review in the sidebar, read the reason, and answer only what was asked.
**To:** Apple, only if it asked something.
**Words (EN only; it goes to Apple's reviewers):**
> Thank you for the review. [One or two sentences that answer exactly what was asked, taken from notes_for_apple.txt.] The app needs no account. Made-up greeting cards for trying it are at https://tidymento.app/samples.html.

If the reason is about something only the code can change, the code is frozen: write it down for after launch, and tell Track A or B in one line.

**Check today:** Android tally; nothing to send to testers on the festival itself.

### Sat 16 Jan — Ask how the festival forwards looked

**Step (15 min):** Ask testers what the Festivals shelf showed after Lohri, Sankranti and Pongal.
**To:** all testers, one by one, or a broadcast list if they already know each other.
**Words (new):**
- EN:
  > Did Sankranti, Lohri or Pongal greetings come in? 🙏 When you have a minute, open Tidymento and look at the Festivals shelf. Two quick answers, please: 1. Were most of the greetings there? 2. Was anything you want to keep ticked? Cards with words only in Tamil, Bengali or another script that the app cannot read yet may not be found.
- HI:
  > क्या संक्रांति, लोहड़ी या पोंगल की शुभकामनाएँ आईं? 🙏 एक मिनट मिले तो टाइडीमेंटो खोलकर 'त्योहार' वाली शेल्फ़ देखिए। बस दो जवाब: 1. क्या ज़्यादातर शुभकामनाएँ वहाँ थीं? 2. क्या कोई ऐसी तस्वीर चुनी गई जिसे आप रखना चाहते हैं? जिन कार्ड पर सिर्फ़ तमिल, बांग्ला या किसी ऐसी लिपि में लिखा है जिसे ऐप अभी नहीं पढ़ता, वे शायद न मिलें।

**Check today:** Do not promise that every festival card is found. On the second exam (January forwards) 113 of 174 were ticked, and cards in scripts the phone does not read stay unticked (`docs/TRACK_A.md`, A22).

### Sun 17 Jan — Get the iPhone posts ready; plan B cut-off for Android

**Step (15 min):** Fill in the WhatsApp status and family group texts of `launch_posts.md` for the iPhone only (texts on 19 January), and keep them as drafts. Then check the Android tally one last time for January.
**To:** nobody today (drafts only).
**Words (the line that replaces the Android link in every post until Play is live):**
- EN: Android: coming to Play Store after Google's test.
- HI: Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

**Check today:** **Plan B cut-off.** If the 12th Android tester has not opted in by today, the earliest application is 1 February or later. Then: keep the test and the testers, launch the iPhone as planned, and from 18 January treat every Android date in this calendar as "once D + 14 has passed".

---

## Week 3: the iPhone version goes out

### Mon 18 Jan — Release on the App Store

**Step (10 min):** On the version page, click **Release This Version**, then Confirm. Apple says it may take up to 24 hours to appear on the App Store. Then tell the iPhone testers.
**To:** iPhone testers 1–5.
**Words (new):**
- EN: Tidymento is now on the App Store: [App Store link] Thank you for testing it! 🙏 You can install it from there. The TestFlight version will stop working later.
- HI: टाइडीमेंटो अब App Store पर है: [App Store link] इसे टेस्ट करने के लिए दिल से धन्यवाद! 🙏 आप वहाँ से इंस्टॉल कर लीजिए। TestFlight वाला वर्ज़न कुछ समय बाद बंद हो जाएगा।

**Check today:** Search for the app on the App Store in the evening. Open the listing in English and Hindi.

### Tue 19 Jan — First posts, iPhone only

**Step (10 min):** Post your WhatsApp status, and send the family message to one family group.
**To:** WhatsApp status; one family group.
**Words** (`launch_posts.md` §1 and §2, with the App Store link and the Android line from 17 January; the family message is the full §2 text with "Android: [Play link]" replaced by that line):
- Status, EN:
  > My app Tidymento is out on iPhone! 🎉 It finds good morning, festival and quote forwards in your gallery and moves them to the bin only when you tap. Nothing leaves your phone.
  > [App Store link]
  > Android: coming to Play Store after Google's test.
- Status, HI:
  > मेरा ऐप टाइडीमेंटो iPhone पर आ गया! 🎉 यह गैलरी में सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड ढूँढता है, और आपके कहने पर ही उन्हें बिन में डालता है। कुछ भी फ़ोन से बाहर नहीं जाता।
  > [App Store link]
  > Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

In the Hindi family text of §2, replace "आपके टैप के बिना" with "आपके कहे बिना", as `hindi.md` asks.

**Check today:** App Store Connect > Ratings and Reviews. The first public reviews can only come from today on.

### Wed 20 Jan — Reply to the first App Store reviews

**Step (15 min):** Reply to every new review, in its language. Change a word or two so each reply fits the person. Apple asks for replies that are "concise", "respectful" and without "marketing language"; a reply may take up to 24 hours to appear.
**To:** reviewers on the App Store (public).
**Words — five stars** (`review_replies.md` #10, as is):
- EN: Thank you so much! 🙏 We are glad your gallery feels lighter. If your family groups keep sending good mornings, you know where to find us.
- HI: बहुत-बहुत धन्यवाद! 🙏 ख़ुशी है कि आपकी गैलरी अब हल्की लग रही है। फ़ैमिली ग्रुप में सुप्रभात आते रहें, तो हम यहीं हैं।

**Words — privacy worry** (#6, changed for iPhone: an iPhone has no internet permission to point to):
- EN: Fair question. Everything happens on your iPhone and nothing leaves it. There is no account, no adverts and no trackers, and the app's privacy label on the App Store says that no data is collected.
- HI: सही सवाल है। सब कुछ आपके iPhone पर ही होता है, कुछ भी बाहर नहीं जाता। न कोई खाता, न विज्ञापन, न ट्रैकर। App Store पर ऐप के प्राइवेसी लेबल में भी लिखा है कि कोई डेटा इकट्ठा नहीं होता।

**Check today:** Is the App Privacy answer still "Data Not Collected" on the listing?

### Thu 21 Jan — Day 14 for the first testers; reviews about the bin

**Step (15 min):** Check your tally: has every one of the 12 stayed in? Reply to new App Store reviews.
**To:** App Store reviewers.
**Words — "it deleted something"** (#2, iPhone part only, with the app's own Hindi menu names):
- EN: We are sorry this worried you. The app moves images only after you tap "Move to bin", and your iPhone asks once more. They stay for 30 days: open Photos, go to Utilities > Recently Deleted, tap Select, choose them and tap Recover.
- HI: माफ़ कीजिए, आपको परेशानी हुई। ऐप तस्वीरें तभी हटाता है जब आप "बिन में डालें" दबाते हैं, और iPhone एक बार फिर पूछता है। वे 30 दिन तक रहती हैं: Photos खोलिए, यूटिलिटी (Utilities) में 'हाल ही में डिलीट किए गए' (Recently Deleted) खोलिए, 'चुनें' (Select) दबाकर तस्वीरें चुनिए और 'रिकवर करें' (Recover) दबाइए।

**Words — "space is not freed"** (#4, as is in English; Hindi with the app's menu names):
- EN: On iPhone, Apple does not let any app empty Recently Deleted, so images still take up space until it is emptied. To free the space now: open Photos, go to Albums > Utilities > Recently Deleted, tap Select, choose the images and tap Delete. Sorry for the extra step.
- HI: iPhone पर Apple किसी भी ऐप को 'हाल ही में डिलीट किए गए' (Recently Deleted) ख़ाली करने नहीं देता, इसलिए ख़ाली होने तक तस्वीरें जगह लेती रहती हैं। अभी जगह बनाने के लिए: Photos खोलिए, यूटिलिटी (Utilities) में 'हाल ही में डिलीट किए गए' खोलिए, 'चुनें' (Select) दबाकर तस्वीरें चुनिए और 'डिलीट करें' (Delete) दबाइए। इस एक और क़दम के लिए माफ़ कीजिए।

**Check today:** If D was 8 January, the 12th tester reaches 14 full days today. Apply tomorrow, not today.

### Fri 22 Jan — Apply for Play production (if D was 8 January)

**Step (20 min):** In Play Console, open Dashboard and click **Apply for production**. Fill in the three parts ("About your closed test", "About your app/game", "About your production readiness") and save each with Next or Apply, because leaving the page loses the answers (Part 1, step 100). Answer only what is true; use the counts from your private note. Every question, with a draft answer and the gaps to fill, is in [`production_questions.md`](production_questions.md).
**To:** Google.
**Words (EN only; it goes to Google. Building blocks, to fit the questions on the day):**
> We recruited [number] testers among family and friends, invited one by one on WhatsApp. [Number] stayed opted in for 14 days or more.
> We collected feedback with seven short questions on WhatsApp and through Play's private feedback. [Number] testers answered. They asked about [one or two themes from your note].
> Testers used the main features: the shelves, "Why is this here?", Move to bin, and bringing images back from the bin.
> [What changed, or: The test version is the version we plan to publish. Feedback that needs a code change is planned for the next update.]

**Check today:** If D was later than 8 January, apply on the day in the table at the top instead, and use today for App Store reviews.

### Sat 23 Jan — Thank the Android testers

**Step (10 min):** Send the day-14 thank-you.
**To:** Android testers with "done".
**Words** (`invite_whatsapp.md` §3, as is; its Hindi needs no change):
- EN: The 14 days are done. Thank you so much for testing Tidymento! 🙏 Please keep the app a little longer, until I tell you that Google has said yes. If you have not answered the questions yet, a short reply would help a lot. Images you moved to the bin stay there for 30 days from the day you moved them. [your name]
- HI: 14 दिन पूरे हो गए। टाइडीमेंटो को टेस्ट करने के लिए दिल से धन्यवाद! 🙏 कृपया ऐप को थोड़े दिन और रहने दीजिए, जब तक मैं न बताऊँ कि Google ने हाँ कह दी है। अगर सवालों के जवाब अभी नहीं भेजे हैं, तो छोटा-सा जवाब भी बहुत काम आएगा। जो तस्वीरें आपने बिन में डालीं, वे डालने के दिन से 30 दिन तक वहीं रहती हैं। [आपका नाम]

**Check today:** Play Console: the application shows as sent. Google may ask for more testing "if you have fewer than 12 opted-in testers or insufficient tester engagement".

### Sun 24 Jan — Reviews about missed forwards and Hindi

**Step (15 min):** Reply to new App Store reviews.
**To:** App Store reviewers.
**Words — "it missed many forwards"** (#3, with one iPhone sentence added; fits iPhone, where cards with only Hindi words may be missed):
- EN: Thank you for telling us. When the app is not sure, it leaves an image alone rather than risk a photo you want to keep. Please look at the "Take a look" shelf too. On iPhone, cards with only Hindi words may be missed. If you write to support@tidymento.app and say what kind of images were missed (no pictures needed), it helps us improve.
- HI: बताने के लिए धन्यवाद। जिस तस्वीर पर ऐप को भरोसा नहीं होता, उसे वह छोड़ देता है, ताकि आपकी कोई ज़रूरी फ़ोटो न चुनी जाए। कृपया "आप देख लीजिए" शेल्फ़ भी देखिए। iPhone पर सिर्फ़ हिंदी शब्दों वाले कार्ड कभी-कभी छूट सकते हैं। किस तरह की तस्वीरें छूटीं, यह support@tidymento.app पर लिख दें (तस्वीर भेजने की ज़रूरत नहीं), इससे हमें सुधार में मदद मिलेगी।

**Words — "please add Hindi"** (#7; Hindi changed from "टैप कीजिए" to "दबाइए"):
- EN: Good news: the app is already in Hindi. Open Settings in the app, tap Language and choose हिन्दी. You can also make the text larger under Text size.
- HI: अच्छी ख़बर: ऐप हिंदी में भी है। ऐप में सेटिंग खोलिए, "भाषा" दबाइए और हिन्दी चुनिए। वहीं "अक्षरों का आकार" से अक्षर बड़े भी कर सकते हैं।

**Check today:** Send a mail to `support@tidymento.app` from another address and see that it arrives, before you give it to anyone.

### Mon 25 Jan — Reviews about refunds and crashes

**Step (15 min):** Reply to new App Store reviews. Then write the Republic Day post for Wednesday as a draft.
**To:** App Store reviewers.
**Words — refund** (#1, changed for iPhone: Apple handles the payment):
- EN: Sorry the app did not work out for you. On iPhone, Apple handles payments, so please ask Apple for a refund through its Report a Problem page. If that does not work, write to us at support@tidymento.app and we will look into it.
- HI: माफ़ कीजिए, ऐप आपके काम नहीं आया। iPhone पर भुगतान Apple संभालता है, इसलिए कृपया Apple के Report a Problem पेज से रिफ़ंड माँगिए। अगर वहाँ से न हो, तो हमें support@tidymento.app पर लिखिए, हम देखेंगे।

**Words — crash** (#8, "Android version" changed to the iPhone's):
- EN: Sorry the app closed on you. Nothing is moved unless you tap, so your images are safe. Please write to support@tidymento.app with your iPhone model, iOS version and what you were doing when it closed. That helps us find the problem.
- HI: माफ़ कीजिए, ऐप बंद हो गया। आपके कहे बिना कुछ नहीं हटता, इसलिए आपकी तस्वीरें सुरक्षित हैं। कृपया support@tidymento.app पर अपने iPhone का मॉडल, iOS वर्ज़न और ऐप बंद होते समय आप क्या कर रहे थे, यह लिखिए। इससे हमें गड़बड़ी ढूँढने में मदद मिलेगी।

**Check today:** Play Console for Google's answer or questions by email.

---

## Week 4: Republic Day and the Play answer

### Tue 26 Jan — Republic Day: no post about the app

**Step (5 min):** Post nothing about the app today. Look at Play Console and your email for Google's answer to the application.
**To:** anyone who asks "Is it on Play yet?"
**Words (new):**
- EN: Not yet. Google is checking it now, and says this usually takes a week or less. I'll tell you the day it's there. 🙏
- HI: अभी नहीं। Google अभी इसे जाँच रहा है, और उसके हिसाब से इसमें आम तौर पर एक हफ़्ता या उससे कम लगता है। जिस दिन आएगा, उसी दिन आपको बता दिया जाएगा। 🙏

**Check today:** Nothing else.

### Wed 27 Jan — After Republic Day: one post

**Step (10 min):** Post one status and send it to one group. People forward many Republic Day greetings, and they land on the Festivals shelf. Clearing that shelf needs Pro, so the post says so.
**To:** WhatsApp status; one family or office group.
**Words (new; claims from `docs/PRODUCT.md` and the store texts only):**
- EN:
  > Lots of Republic Day wishes in your gallery? 🇮🇳 Tidymento looks for forwarded greetings, shows why it picked each one, and moves them to the bin only when you tap. Clearing good morning cards and copies is free; festival greetings are part of Pro, ₹199 once, no subscription. Nothing leaves your phone.
  > iPhone: [App Store link]
  > Android: coming to Play Store after Google's test.
- HI:
  > गैलरी में गणतंत्र दिवस की ढेर सारी शुभकामनाएँ? 🇮🇳 टाइडीमेंटो फ़ॉरवर्ड की गई शुभकामनाएँ ढूँढता है, हर तस्वीर क्यों चुनी यह बताता है, और आपके कहने पर ही उन्हें बिन में डालता है। सुप्रभात वाली तस्वीरें और एक जैसी कॉपी हटाना मुफ़्त है; त्योहार वाली तस्वीरें प्रो में हैं, बस एक बार ₹199, कोई सब्सक्रिप्शन नहीं। कुछ भी फ़ोन से बाहर नहीं जाता।
  > iPhone: [App Store link]
  > Android: Google का टेस्ट पूरा होने के बाद Play Store पर।

**Check today:** Say nothing about how much space it frees or how many cards it finds. If Play is already live, use the Play link instead of the Android line.

### Thu 28 Jan — If Google said yes: send the production release

**Step (20 min):** If Play Console shows production access, open Production, create a release from the same bundle as the closed test, paste the notes below, and send it for review. If not, read any email from Google and answer only what it asks; the testers keep the app.
**To:** Google.
**Words (release notes, each under 500 characters):**
- EN: First version on Google Play. Tidymento finds good morning, festival and quote forwards and copies, shows why each one was picked, and moves them to the bin only when you tap.
- HI: Google Play पर पहला वर्ज़न। टाइडीमेंटो सुप्रभात, त्योहार और सुविचार वाले फ़ॉरवर्ड और एक जैसी कॉपी ढूँढता है, हर तस्वीर क्यों चुनी यह बताता है, और आपके कहने पर ही उन्हें बिन में डालता है।

**Check today:** Pro (`pro_lifetime`) is active with the decided price. If access has not come by today, it is still inside Google's "usually seven days or less" for an application on 22 January; move days 29–31 on by the same number of days.

### Fri 29 Jan — If Play is live: tell the Android testers

**Step (10 min):** Open the app's Play page from Play Console's link. If it is live, tell the testers. If not, reply to new App Store reviews instead (words on 30 January).
**To:** Android testers.
**Words (new):**
- EN: Google said yes, and Tidymento is now on the Play Store for everyone: [Play link] Thank you for staying in the test all these days! 🙏 You can keep the app as it is.
- HI: Google ने हाँ कह दी, और टाइडीमेंटो अब सबके लिए Play Store पर है: [Play link] इतने दिन टेस्ट में साथ रहने के लिए दिल से धन्यवाद! 🙏 ऐप जैसा है, वैसा ही रहने दीजिए।

Do not offer anything for a review, and do not ask testers to post five stars: Play's reply rules say "Don't solicit or promote".

**Check today:** The Play listing in English and Hindi, and that the price shown for Pro is the decided one.

### Sat 30 Jan — Launch posts with both links, or more review replies

**Step (15 min):** If Play is live: send the family message of `launch_posts.md` §2 with both links to the groups you did not use on 19 January, and post the LinkedIn text (§5) if you want to. If Play is not live: reply to App Store reviews.
**To:** family and office groups; LinkedIn (public, only if you choose to).
**Words:** `launch_posts.md` §2 and §5, as is, with `[Play link]` and `[App Store link]` filled in. In the Hindi of §2 and §5 replace "आपके टैप के बिना" with "आपके कहे बिना".
**Words, if Play is not live — "why does it need my photos"** (#12, as is):
- EN: To find forwards, the app has to see your photos. It looks at them only on your phone, and nothing leaves it. If you prefer, you can share only some photos, and the app will look only through those.
- HI: फ़ॉरवर्ड ढूँढने के लिए ऐप को आपकी फ़ोटो देखनी होती हैं। वह उन्हें सिर्फ़ आपके फ़ोन पर देखता है, कुछ भी बाहर नहीं जाता। आप चाहें तो ऐप को कुछ ही फ़ोटो देखने दे सकते हैं, तब ऐप सिर्फ़ उन्हीं में ढूँढेगा।

(Hindi of #12 changed from "कुछ ही फ़ोटो दिखा सकते हैं" to the wording in `hindi.md`.)

**Check today:** Every post says "only when you tap" and nothing about space freed or numbers found.

### Sun 31 Jan — First Play reviews, and close the month

**Step (20 min):** If Play is live, reply to the first Play reviews with `review_replies.md`, in the review's language. Play allows at most 350 characters, and every reply there fits; count again after filling a placeholder. Then write a private note: testers who stayed, answers to question 3, reviews and their kinds, and what waits for February.
**To:** Play and App Store reviewers.
**Words — "devotional image was ticked"** (#11; in the Hindi, "उस पर टैप कीजिए" becomes "उसे छूइए"):
- EN: We are sorry. The Devotional shelf is never ticked for you, but a good morning or festival card with a devotional picture can land on a ticked shelf. Tap it to untick it. If it was moved, bring it back from the Bin within 30 days. Please tell us at support@tidymento.app so we can fix it.
- HI: माफ़ कीजिए। भक्ति वाली शेल्फ़ में कुछ भी अपने आप नहीं चुना जाता, पर धार्मिक तस्वीर वाला सुप्रभात या त्योहार का कार्ड किसी चुनी हुई शेल्फ़ में आ सकता है। उसे छूइए, चुनाव हट जाएगा। अगर बिन में चला गया हो, तो 30 दिन के अंदर वापस लाइए। कृपया support@tidymento.app पर बताइए, ताकि हम इसे ठीक करें।

On iPhone, change "bring it back from the Bin" to "bring it back from Photos > Recently Deleted" / "Photos में 'हाल ही में डिलीट किए गए' (Recently Deleted) से वापस लाइए".

**Words — "no subscription?"** (#5; "Google अकाउंट" becomes "खाता", and the button has its new Hindi name):
- EN, Android: Pro is one payment, not a subscription. You pay once and keep it, and there are no adverts. If you change phones, tap "Restore purchase" with the same Google account.
- EN, iPhone: the same, ending "with the same Apple Account".
- HI, Android: प्रो एक बार का भुगतान है, सब्सक्रिप्शन नहीं। एक बार देकर यह आपका रहता है, और इसमें कोई विज्ञापन नहीं है। फ़ोन बदलें, तो उसी Google खाते से "पहले ख़रीदा प्रो फिर से पाएँ" दबाइए।
- HI, iPhone: the same, ending "उसी Apple खाते से …".

**Check today:** If Play is still not live, write down which of these was the cause: the application, Google's questions, or the production review, and carry days 28–31 into February.

---

## Reviews: where they can come from, and when

| From | Where you see it | Earliest in this plan |
| --- | --- | --- |
| Android testers | Play Console > Ratings and reviews > Testing feedback. Private: "Testers cannot leave public reviews on Google Play for test versions." | 9 January |
| iPhone testers | App Store Connect > TestFlight > Feedback. Private. | 10 January |
| The public, iPhone | App Store Connect > Ratings and Reviews. Public, one reply per review, editable. | 19 January |
| The public, Android | Play Console > Ratings and reviews. Public; the reviewer gets a notice of your reply; at most 350 characters. | The day Play goes live (end of January at best) |

Rules for every reply: the language of the review; a word or two changed so it fits the person; never argue or blame; never promise a date or a feature; nothing the code does not do today (`docs/input/claims.md`); no offer in exchange for a rating.

## The three steps most likely to slip

1. **Google's account checks and the first review of the closed test.** Until the track is "Published" there is no opt-in link, so every Android date waits on it.
2. **The 12th tester opting in with the right Gmail by 8 January, and staying.** Holidays, a different Gmail in Play Store, or one uninstall moves the application day by day.
3. **The iPhone path before 13 January:** Apple membership through the Apple Developer app, the run on a real iPhone (A10 is not ticked), the TestFlight review, the Pro-page picture, and a support address and owner name for the privacy page.

## Sources

Read on 25 December 2026 unless another date is given.

- Google, [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465): 12 testers "opted in continuously for at least 14 days"; Apply for production on the Dashboard, three parts; review "usually takes seven days or less, but can occasionally take longer"; more testing may be needed with fewer than 12 testers or "insufficient tester engagement". The page does not say whether Play Console shows the number of opted-in testers.
- Google, [Set up an open, closed, or internal test](https://support.google.com/googleplay/android-developer/answer/9845334): the opt-in link "displays only when an app status is 'Published'"; testers cannot leave public reviews for test versions; closed-test testers cannot find the app by search.
- Google, [Publish your app](https://support.google.com/googleplay/android-developer/answer/9859751?hl=en): for some accounts, reviews of "up to seven days or longer in exceptional cases".
- Google, [View and analyze your app's ratings and reviews](https://support.google.com/googleplay/android-developer/answer/138230?hl=en): one public reply per review, editable; the user gets a push and an email; "Don't solicit or promote"; testers' feedback under Testing feedback. The 350-character limit comes from [Reply to Reviews](https://developers.google.com/android-publisher/reply-to-reviews), as cited in `docs/input/launch/README.md`.
- Apple, [Invite external testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/): "The first build you submit requires a full review"; public link with a tester limit.
- Apple, [Select an App Store version release option](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option/): manual release, "Pending Developer Release", "it may take up to 24 hours for it to appear on the App Store", a reminder after 30 days.
- Apple, [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/): Add for Review, then Submit for Review. The first in-app purchase goes with a new app version: [Submit an In-App Purchase](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/), as cited in `stores_step_by_step.md`.
- Apple, [Get your apps ready for the holidays](https://developer.apple.com/news/?id=uijoypq9) (5 December 2023, the newest Apple figure found): "On average, 90% of submissions are reviewed in less than 24 hours." It is old, so the plan allows two days.
- Apple, [Respond to reviews](https://developer.apple.com/help/app-store-connect/monitor-ratings-and-reviews/respond-to-reviews/) and [Ratings, reviews, and responses](https://developer.apple.com/app-store/ratings-and-reviews/): responses "may take up to 24 hours to appear"; keep them "respectful" without "marketing language".
- GitHub, [What is GitHub Pages?](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages): Pages is "available in public repositories with GitHub Free", and in private ones only on paid plans.
- Festival dates: `packages/engine/assets/rules/festival_dates.csv` (Lohri 14 Jan, Makar Sankranti 15 Jan, Pongal 15–17 Jan, Republic Day 26 Jan 2027) and `docs/input/festivals.csv` (Makar Sankranti 14 Jan on the central government's 2027 list and timeanddate).
- In the repository: `docs/input/launch/` (all six files), `docs/input/claims.md`, `docs/input/hindi.md`, `docs/input/market.md`, `docs/TRACK_A.md` (A10, A22), `docs/TRACK_B.md` (B6b), `store/README.md`, `store/ready/forms/notes_for_apple.txt`, `apps/app/lib/l10n/app_en.arb` and `app_hi.arb` for button names.
