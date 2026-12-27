# C18: Bengali, read aloud

25 December 2026

## How I read it

The reader is not a native speaker. Every suggested line still needs a native speaker before the language is shown to people.


I read all 237 lines of `apps/app/lib/l10n/app_bn.arb` and the Bengali tagline in `brand/brand.json`. I read each one as a 55-year-old in a West Bengal town would hear it read aloud. I compared each line with its English source in `app_en.arb`, with the word choices in `docs/input/languages_b19.md`, and with what the Hindi and Marathi reviews found (`hindi.md`, `marathi.md`). I also looked at the Bengali screen pictures in `apps/app/test/pictures/*_bn_1x.png` to see where each line sits on the screen.

On the whole the Bengali is good. It is warm and plain, and it says আপনি throughout. It already avoids most of the traps that the Hindi and Marathi reviews found. Untick is টিক তুলে দিন, not "don't pick". Restore purchase is আগে কেনা প্রো আবার চালু করুন, which doesn't sound like a refund. binEmptyNote says the images go চিরদিনের মতো. Limited access is "দেখতে দিয়েছেন", not "showed". The Pro lines say "বিনে পাঠাতে পারবেন" and never say that a shelf is cleaned. I found no junk, trash or "pure" sense and no unmeasured claim. পরিষ্কার appears only about the gallery (`welcomeLine`, `calmGalleryClean`).

Three things matter most:

1. **The word বিন itself.** In Bengali, বিন is the snake charmer's pipe (সাপুড়ের বিন), and বিনে is the everyday word for "without" (বিনে পয়সায়, বিনে মেঘে বজ্রপাত). So the swipe button "বিনে", standing alone, reads as "without". In `reviewProNote`, "বিনামূল্যে … বিনে পাঠানো" puts "free" and "to the bin" side by side.
2. **`videosLooking` "আপনার ভিডিও দেখছি".** This says "we are watching your videos", which is the wrong thing for a private app to say.
3. **The money line "একবারই টাকা দিতে হবে".** It sounds like "you will have to pay", an order to pay, rather than "you pay only once".

After those come a few lines that sound translated or unclear: `scanOrder`, `swipeKept`, `reviewTickPicks`, `binUnconfirmed`, `backToShelves` and `videosUseSelected`. The rest are small fixes.

Placeholders are kept exactly as they are. Lines not listed here are fine as they stand. Every suggestion uses আপনি.

## 1. Problems, worst first

1. **`binTitle`** (and with it every বিন line): "বিন" → "রিসাইকেল বিন" for the title only (12 characters, against 3 now). Keep "বিনে পাঠান", "বিনে আছে" and so on in sentences. Why: on its own, বিন is heard as the snake charmer's pipe, and the title is the first place people meet the word. Windows and many phone galleries call it "Recycle bin", so a 55-year-old may know রিসাইকেল বিন. Never ট্র্যাশ, ডাস্টবিন or আবর্জনা. **Native speaker to decide:** keep বিন as in Hindi, or use রিসাইকেল বিন. Check what a Samsung or Xiaomi gallery set to Bengali calls it.
2. **`swipeBin`**: "বিনে" → "বিনে পাঠান" (10 characters, the same words as `reviewMove`), or "বিনে যাক" (8) if that doesn't fit. Why: on its own, "বিনে" reads as "without". It also doesn't match its neighbour "রাখুন", which is an action. **Native speaker to decide** between the two.
3. **`videosLooking`**: "আপনার ভিডিও দেখছি" → "আপনার ভিডিওর মধ্যে কপি খুঁজছি…". Why: the current line says "we are watching your videos". That sounds like spying, and this app promises that nothing leaves the phone. The new line copies `scanLooking`.
4. **`reviewProNote`** (from B17, not read a second time): "এখানে সব কিছু দেখা বিনামূল্যে। বিনে পাঠানো প্রো-তে পাওয়া যায়।" → "এখানে সব কিছু দেখতে কোনো টাকা লাগে না। এগুলো বিনে পাঠাতে প্রো লাগবে।" Why: "প্রো-তে পাওয়া যায়" sounds translated. বিনামূল্যে next to বিনে makes "free" and "to the bin" sound almost alike.
5. **`proOnce`**: "একবারই টাকা দিতে হবে। কোনো সাবস্ক্রিপশন নেই, কোনো বিজ্ঞাপন নেই।" → "শুধু একবার টাকা দিলেই হবে। কোনো সাবস্ক্রিপশন নেই, কোনো বিজ্ঞাপন নেই।" Why: "দিতে হবে" sounds like an order to pay. "দিলেই হবে" means "paying once is enough". **Native speaker to decide** (money words): whether a 55-year-old understands সাবস্ক্রিপশন, or whether "মাসে মাসে টাকা দিতে হবে না" is clearer.
6. **`doneProBody`**: "…একবারই টাকা দিতে হবে, কোনো সাবস্ক্রিপশন নেই।" → "প্রো নিলে এই তাকগুলোর ছবিও বিনে পাঠাতে পারবেন: {shelves}। শুধু একবার টাকা দিলেই হবে, কোনো সাবস্ক্রিপশন নেই।" Why: the same problem as 5.
7. **`doneProBodyVideos`**: "…একবারই টাকা দিতে হবে, কোনো সাবস্ক্রিপশন নেই।" → "প্রো নিলে আপনার ভিডিও আর এই তাকগুলোর ছবিও বিনে পাঠাতে পারবেন: {shelves}। শুধু একবার টাকা দিলেই হবে, কোনো সাবস্ক্রিপশন নেই।" Why: the same problem as 5.
8. **`shelfQuotes`**: "বাণী আর শায়েরি" → "ভালো কথা ও শায়েরি" (18 characters) or "উক্তি ও শায়েরি" (15). Why: বাণী is the word for a saint's or guru's teaching (স্বামীজির বাণী), so the shelf sounds devotional. It then sits right next to ভক্তি, which PRODUCT.md never ticks. **Native speaker to decide:** what Bengali quote cards are really called. শায়েরি is understood but feels Hindi. Some may prefer "ভালো কথা ও কবিতা".
9. **`reasonQuoteText`**: "এতে কোনো বাণী বা শায়েরি আছে।" → "এতে কোনো ভালো কথা বা শায়েরি লেখা আছে।" (or whatever word 8 ends with). Why: the same বাণী problem as 8.
10. **`swipeKept`**: "…এটা আমরা আর বেছে দেব না। … এগুলো আমরা আর বেছে দেব না।" → "{count, plural, =1{আপনি 1টি ছবি রেখে দিয়েছেন। এটা আমরা আর বিনে পাঠানোর জন্য বাছব না।} other{আপনি {number}টি ছবি রেখে দিয়েছেন। এগুলো আমরা আর বিনে পাঠানোর জন্য বাছব না।}}". Why: "বেছে দেব না" could mean "won't pick it out for you" or "won't choose for you". It doesn't say what will no longer happen.
11. **`scanOrder`**: "চ্যাট থেকে আসা ছবি আগে দেখা হয়, সবচেয়ে নতুনগুলো দিয়ে শুরু করে। …" → "অ্যাপ আগে চ্যাটে আসা ছবিগুলো দেখে, একেবারে নতুনগুলো থেকে শুরু করে। হাজার হাজার ফটো থাকলে একটু সময় লাগে।" Why: the passive "দেখা হয়" is followed by "শুরু করে", which has no subject, so the sentence sounds translated. The passive also sounds like someone is looking at the photos.
12. **`reviewTickPicks`**: "আমাদের বাছাইয়ে টিক দিন" → "বেছে রাখা ছবিতে টিক দিন" (23 characters, the same as now). Why: "আমাদের বাছাইয়ে" ("on our selection") is translated and unclear. "বেছে রাখা" matches the words under the big number on the scan screen (`scanPicked`).
13. **`binUnconfirmed`**: "এগুলোর কয়েকটি বিনে যাওয়ার কথা ফোন হয়তো জানায়নি।" → "এগুলোর কয়েকটি বিনে গেছে কি না, ফোন তখন ঠিক করে জানায়নি।" Why: "বিনে যাওয়ার কথা … জানায়নি" is hard to follow aloud. The new line uses the same shape as `someFailed`, which reads well.
14. **`backToShelves`**: "আপনার ফরওয়ার্ডে ফিরে যান" → "ফরওয়ার্ডগুলোতে ফিরে যান" (24 characters, against 25 now). The shorter "তাকগুলোতে ফিরে যান" (18) works too. Why: "ফরওয়ার্ডে" is singular and sounds like "back to your (one) forward". "ফরওয়ার্ডগুলো" is also the title of the screen it goes back to.
15. **`videosUseSelected`**: "এই ভিডিওগুলোই দেখুন" → "এই ভিডিওগুলোতেই খুঁজুন" (22 characters). Why: as it stands, it tells him to watch the videos himself. This is the same problem the Hindi review found in `permissionUseSelected`, and the photo button already says "খুঁজুন".
16. **`festivalName`, `other`**: "অন্য উৎসব" → "অন্যান্য উৎসব" (13 characters, against 9). Why: "অন্য উৎসব 2026" means "another festival". The heading needs the plural "other festivals". For the Bengal festival names, see section 3.
17. **`reviewPicked`**: "…টি ছবিতে টিক দেওয়া" → "{count, plural, =0{কোনোটিতে টিক নেই} =1{1টি ছবিতে টিক আছে} other{{number}টি ছবিতে টিক আছে}}". Why: "টিক দেওয়া" without আছে sounds cut off when read aloud. The new line is also 3 characters shorter, which helps the bar beside the Move button.
18. **`videosPicked`**: the same change → "{count, plural, =0{কোনোটিতে টিক নেই} =1{1টি ভিডিওতে টিক আছে} other{{number}টি ভিডিওতে টিক আছে}}". Why: the same as 17.
19. **`scanStopped`**: "…যেখানে থেমেছিল, সেখান থেকেই আবার চলতে পারে।" → "আপনি খোঁজা থামিয়েছেন। চাইলে যেখানে থেমেছিল, সেখান থেকেই চালিয়ে যেতে পারেন।" Why: the second sentence has no subject ("can run again"). The new line speaks to him and matches the button "চালিয়ে যান".
20. **`whyNotSure`**: "…তাই আপনিই ঠিক করুন।" → "এটা নিয়ে আমরা নিশ্চিত নই, তাই দয়া করে আপনি একবার দেখে ঠিক করুন।" Why: "আপনিই ঠিক করুন" can sound like "you sort it out yourself", which passes the job back to him. Marathi had the same problem.
21. **`whyVideoNotSure`**: "…তাই আপনিই ঠিক করুন।" → "ভিডিওতে কী আছে অ্যাপ তা দেখে না, তাই দয়া করে আপনি দেখে ঠিক করুন।" Why: the same as 20.
22. **`videosNote`**: "…বাকিটা আপনিই ঠিক করুন।" → "শুধু একই ভিডিওর বাড়তি কপিতে টিক দেওয়া আছে। বাকিগুলো আপনি দেখে বেছে নিন।" Why: the same as 20. "বাকিটা" is also singular for many videos.
23. **`remindersDetail`**: "উৎসবের পরে একটা হালকা নোটিস, মাসে বড়জোর দুটো।" → "উৎসবের পরে ছোট্ট একটা নোটিফিকেশন, মাসে বড়জোর দুটো।" Why: to an older reader, নোটিস means an official or legal notice. **Native speaker to decide:** নোটিফিকেশন (what people say), বার্তা, or Android's বিজ্ঞপ্তি.
24. **`remindersBlocked`**: "…নোটিস দেখাতে দিচ্ছে না। …" → "আপনার ফোন এই অ্যাপকে নোটিফিকেশন দেখাতে দিচ্ছে না। ফোনের সেটিংসে অনুমতি দিন।" Why: the same as 23.
25. **`eraseWhat`**: "অ্যাপ যা যা খুঁজে পেয়েছিল, আর এখানে আপনার বেছে নেওয়া ভাষা, লেখার মাপ আর মনে করানো, সব ভুলে যাবে। …" → "অ্যাপ যা যা খুঁজে পেয়েছিল সব ভুলে যাবে, আপনার বেছে নেওয়া ভাষা, লেখার মাপ আর উৎসবের পরে মনে করানোর সেটিংও। আপনার ফটো যেমন আছে তেমনই থাকবে।" Why: "মনে করানো, সব ভুলে যাবে" puts "remind" and "forget" side by side. In an erase dialog that is confusing, and "মনে করানো" alone doesn't say it is a setting.
26. **`permissionSelectedTitle`**: "আপনি অ্যাপকে কয়েকটা ফটোই দেখতে দিয়েছেন" → "আপনি অ্যাপকে শুধু কয়েকটা ফটো দেখতে দিয়েছেন" (44 characters, against 40). Why: "কয়েকটা ফটোই" leans on -ই to mean "only", which is easy to miss aloud. "শুধু" says it plainly.
27. **`scanSelectedNote`**: "আপনি অ্যাপকে কয়েকটা ফটোই দেখতে দিয়েছেন, তাই অ্যাপ শুধু সেগুলোর মধ্যেই খোঁজে।" → "আপনি অ্যাপকে শুধু কয়েকটা ফটো দেখতে দিয়েছেন, তাই অ্যাপ সেগুলোর মধ্যেই খোঁজে।" Why: the same as 26.
28. **`videosSelectedTitle`**: "আপনি অ্যাপকে কয়েকটা ভিডিওই দেখতে দিয়েছেন" → "আপনি অ্যাপকে শুধু কয়েকটা ভিডিও দেখতে দিয়েছেন". Why: the same as 26.
29. **`videosSelected`**: "…বাকি ভিডিও দেখাতে চাইলে ফোনের সেটিংসে সব ভিডিওর অনুমতি দিন।" → "অ্যাপ শুধু সেগুলোই দেখতে পারবে। বাকি ভিডিওও যাতে দেখতে পায়, তার জন্য ফোনের সেটিংসে সব ভিডিওর অনুমতি দিন।" Why: "দেখাতে চাইলে" ("if you want to show") brings back the "show" confusion that the Hindi review removed.
30. **`binFailed`**: "এটা হল না। …" → "কাজটা হল না। আপনার ছবি যেখানে ছিল, সেখানেই আছে।" Why: "এটা হল না" is a word-for-word "That did not work". "কাজটা হল না" is what people say.
31. **`remindersFailed`**: "এটা হল না। আবার চেষ্টা করুন।" → "কাজটা হল না। আবার চেষ্টা করুন।" Why: the same as 30.
32. **`reviewHintProtected`**: "কেন আমরা ছবিটা নিরাপদে রাখছি, জানতে ছবিটা ছুঁয়ে দেখুন।" → "কোনো ছবি কেন নিরাপদে রাখা হয়েছে জানতে, সেই ছবিটা ছুঁয়ে দেখুন।" Why: "ছবিটা" ("the image") comes before any image has been picked. Marathi had the same problem.
33. **`guardFavourite`**: "এটা আপনার পছন্দের তালিকায় আছে।" → "এটা আপনি পছন্দের (Favourites) তালিকায় রেখেছেন।" Why: "পছন্দের তালিকা" doesn't point to the phone's Favourites. **Native speaker to decide:** the Bengali label a Bengali gallery shows for Favourites.
34. **`guardDocument`**: "এটা কোনো কাগজপত্র বলে মনে হচ্ছে।" → "এটা কোনো দরকারি কাগজ বলে মনে হচ্ছে।" Why: কাগজপত্র means "papers" as a pile, so "কোনো কাগজপত্র" is awkward for one image.
35. **`proReminders`**: "এতে উৎসবের পরে মনে করানোও পাবেন।" → "এতে উৎসবের পরে মনে করিয়ে দেওয়ার সুবিধাও পাবেন।" Why: "মনে করানোও পাবেন" is clumsy aloud.
36. **`nothingFoundSelected`**: "যে ফটোগুলো অ্যাপকে দেখতে দিয়েছেন, তাতে কোনো ফরওয়ার্ড নেই।" → "যে ফটোগুলো অ্যাপকে দেখতে দিয়েছেন, সেগুলোর মধ্যে কোনো ফরওয়ার্ড নেই।" Why: "তাতে" is singular after "ফটোগুলো".
37. **`permissionNoInternet`**: "এর তো ইন্টারনেট ব্যবহারের অনুমতিই নেই।" → "এই অ্যাপের তো ইন্টারনেট ব্যবহারের অনুমতিই নেই।" Why: the line starts with "এর" ("its"), and a listener doesn't know what it refers to.
38. **`scanOpenNow`**: "খোঁজা চলার মধ্যেও আপনি যেকোনো তাক খুলতে পারেন।" → "খোঁজা শেষ হওয়ার আগেই আপনি যেকোনো তাক খুলে দেখতে পারেন।" Why: "খোঁজা চলার মধ্যেও" is stiff. The new line says plainly that he needn't wait.
39. **`videosWhy`**: "সবচেয়ে বড় ভিডিও আর একাধিকবার থাকা ভিডিও দেখাতে…" → "আপনার সবচেয়ে বড় ভিডিওগুলো, আর যে ভিডিও ফোনে একাধিকবার আছে সেগুলো দেখাতে, এই অ্যাপকে আপনার ভিডিও দেখতে হবে। কিছুই আপনার ফোনের বাইরে যায় না।" Why: "একাধিকবার থাকা ভিডিও" is a translated compound.
40. **`binHolds`**: "…বিন খালি করলে {size} জায়গা খালি হবে।" → "{count, plural, =1{1টি ছবি বিনে আছে। বিন খালি করলে ফোনে {size} জায়গা হবে।} other{{number}টি ছবি বিনে আছে। বিন খালি করলে ফোনে {size} জায়গা হবে।}}". Why: "খালি … খালি" twice in one sentence sounds clumsy aloud. "জায়গা হবে" is the idiom. It still says the space comes only after emptying.
41. **`binHoldsVideos`**: the same change → "{count, plural, =1{1টি ভিডিও বিনে আছে। বিন খালি করলে ফোনে {size} জায়গা হবে।} other{{number}টি ভিডিও বিনে আছে। বিন খালি করলে ফোনে {size} জায়গা হবে।}}". Why: the same as 40.
42. **`binHoldsMixed`**: → "{number}টি ছবি আর ভিডিও বিনে আছে। বিন খালি করলে ফোনে {size} জায়গা হবে।" Why: the same as 40.
43. **`binFreed`**: "বিন খালি হয়েছে। {size} জায়গা খালি হল।" → "বিন খালি হয়েছে। ফোনে {size} জায়গা হয়েছে।" Why: the same repetition, and "হয়েছে … হল" mixes two tenses.
44. **`shelfGoodMorning`**: "শুভ সকাল আর শুভ রাত্রি" → "শুভ সকাল ও শুভ রাত্রি" (21 characters, against 22). Why: in a written title Bengali uses ও. আর is for speech. The festival names already use ও (দোল ও হোলি).
45. **`shelfBirthdays`**: "জন্মদিন আর বিবাহবার্ষিকী" → "জন্মদিন ও বিবাহবার্ষিকী" (23 characters, against 24). Why: the same as 44.

## 2. Lines that are too long on screen

`languages_b19.md` names no Bengali line as too long. The shelves title was already shortened to "ফরওয়ার্ডগুলো" (13 characters). Bengali passes the screen check at double text size on a 320-wide phone (`every_screen_test.dart`). So no line has to be shortened today.

Where a change above makes a line longer, or where a group title is long, here are the lengths:

| Key | Now | Suggested | Length now → new |
| --- | --- | --- | --- |
| `swipeBin` | বিনে | বিনে পাঠান, or বিনে যাক if that doesn't fit | 4 → 10, or 8 |
| `binTitle` | বিন | রিসাইকেল বিন (if chosen) | 3 → 12 |
| `cancel` | থাক | না, থাক (if chosen, see section 3) | 3 → 7 |
| `festivalName` `other` | অন্য উৎসব | অন্যান্য উৎসব | 9 → 13 |
| `festivalName` `dussehra` | দশেরা ও বিজয়া দশমী | বিজয়া দশমী | 19 → 11 |
| `festivalName` `eid_al_adha` | ঈদ-উল-আজহা (বকরি ঈদ) | ঈদুল আজহা, or বকরি ঈদ | 20 → 9, or 7 |
| `reviewPicked` (for 95) | 95টি ছবিতে টিক দেওয়া | 95টি ছবিতে টিক আছে | 21 → 18 |
| `videosPicked` (for 95) | 95টি ভিডিওতে টিক দেওয়া | 95টি ভিডিওতে টিক আছে | 23 → 20 |
| `backToShelves` | আপনার ফরওয়ার্ডে ফিরে যান | ফরওয়ার্ডগুলোতে ফিরে যান, or তাকগুলোতে ফিরে যান | 25 → 24, or 18 |
| `reviewTickPicks` | আমাদের বাছাইয়ে টিক দিন | বেছে রাখা ছবিতে টিক দিন | 23 → 23 |
| `permissionSelectedTitle` | …কয়েকটা ফটোই… | …শুধু কয়েকটা ফটো… | 40 → 44 |

Run the double-size screen check again after `swipeBin`, `binTitle` and `permissionSelectedTitle` change. Tamil showed that the count and the Move button can crowd each other on a phone on its side. The shorter `reviewPicked` helps Bengali there too.

## 3. Native speaker to decide

1. **The word for the bin** (`binTitle`, `swipeBin` and every বিন line): বিন as in Hindi, or রিসাইকেল বিন. On its own, বিন is the snake charmer's pipe, and বিনে also means "without". Check what a Bengali Samsung or Xiaomi gallery calls it. ট্র্যাশ and ডাস্টবিন stay banned.
2. **তাক for shelf** (every shelf line, `scanOpenShelf`, `howShelvesTitle`, `reviewEmpty` and others): তাক is homely and works well in "তাকে তাকে সাজায়". It is unusual for categories in an app, though, and also appears in তাক করা (aim) and তাক লাগানো (amaze). The other option is ভাগ.
3. **`shelfQuotes` / `reasonQuoteText`**: বাণী (sounds devotional), ভালো কথা, or উক্তি. Also whether শায়েরি stays.
4. **`shelfProtected`** "নিরাপদে রাখা ছবি": the shelf also holds documents and bills. Another option is "যত্নে রাখা ছবি" (14 characters), which is warm, like the Marathi জপূন.
5. **`festivalName`, the Bengal names**: `new_year` নতুন বছর or ইংরেজি নববর্ষ (in Bengal নববর্ষ means Poila Baishakh). `makar_sankranti` মকর সংক্রান্তি or পৌষ সংক্রান্তি (what Bengal calls the day, same length). `holi` দোল ও হোলি, or দোলযাত্রা. `dussehra` দশেরা ও বিজয়া দশমী or just বিজয়া দশমী (the শুভ বিজয়া cards are the ones Bengal forwards). `eid_al_fitr` ঈদ-উল-ফিতর or ঈদুল ফিতর (the usual Bengali spelling). `eid_al_adha` ঈদুল আজহা or বকরি ঈদ. `lohri` লোহরি or লোহড়ি. `karwa_chauth` করবা চৌথ or করওয়া চৌথ. `baisakhi` বৈশাখী: in Bengal people may take this for Poila Baishakh, which falls on the same days. A note for the owner: the festival list has no Poila Baishakh, Kali Puja, Saraswati Puja or Lakshmi Puja, so those Bengal cards fall into "অন্যান্য উৎসব". (`languages_b19.md` raised this too.)
6. **Numbers**: the file writes Latin digits ("1টি", "30 দিন", and the counts on screen show 95, 113). Many older Bengali readers expect Bengali digits (১টি, ৩০ দিন), as in the newspapers. Changing this means changing the fixed "1" and "30" in the lines, and the way the app formats `{number}`, `{size}` and `{year}`. That is a Track B change.
7. **`cancel`** "থাক": natural and gentle. It is also the word in the tagline ("স্মৃতি থাক কাছে"). The options are "না, থাক" (7 characters, clearly a polite "no") and "বাতিল করুন" (10, more formal). I'd use "না, থাক".
8. **Money words** (`proOnce`, `doneProBody`, `doneProBodyVideos`): "শুধু একবার টাকা দিলেই হবে" is my choice. Also decide whether সাবস্ক্রিপশন is understood, or whether "মাসে মাসে টাকা দিতে হবে না" is clearer.
9. **Pro** (`proBadge`, `proTitle` and every Pro line): প্রো is clear and matches Hindi and Marathi. Check that it doesn't read as an unknown word to an older reader. "প্রো সংস্করণ" is longer and more formal.
10. **Notifications** (`remindersDetail`, `remindersBlocked`): নোটিস (sounds official), নোটিফিকেশন, বার্তা or বিজ্ঞপ্তি.
11. **আপনি or তুমি**: the file uses আপনি everywhere, which is right for a 55-year-old and for an app that speaks with respect. Keep it.
12. **iPhone steps** (`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`): "ফটো", "ইউটিলিটি", "সম্প্রতি মুছে ফেলা", "বাছুন", "মুছে ফেলুন" and "ফিরিয়ে আনুন" are guesses. Apple's Bengali may use নির্বাচন করুন for Select and পুনরুদ্ধার করুন for Recover. Copy the exact labels from an iPhone set to Bengali. The English stays in brackets.
13. **WhatsApp steps** (`sourceOpenAndroid`, `sourceOpenIphone`, `sourceStorage`, `sourceUntick`, `sourceRepeat`, `sourceNever`, `sourceGroupAndroid`, `sourceGroupIphone`): the Bengali words describe the menu items. Check them against WhatsApp set to Bengali on both phones.
14. **`guardFavourite`**: the Bengali name a Bengali gallery shows for Favourites.
15. **`shareLine`** "ছবি আমার গ্যালারি থেকে সরালাম": it reads well under the big number on the card ("95 / ছবি আমার গ্যালারি থেকে সরালাম"), and সরালাম is casual in the right way for something he shares himself. "সরিয়েছি" is the other option. I'd keep সরালাম.
16. **`binEmptyNow`** "এখনই বিন খালি করুন": I agree with naming the real action rather than "free the space now", because the button deletes for good. Keep it.
17. **Tagline, `brand/brand.json` `taglineBn`**: "ফরওয়ার্ড সাফ, স্মৃতি থাক কাছে।" On its own, "থাক" is poetic for "let it stay". It is also the everyday "never mind", and the same word as the Cancel button, so "স্মৃতি থাক" can be heard as "forget the memories". "ফরওয়ার্ড সাফ, স্মৃতি থাকুক কাছে।" (33 characters, against 31) can't be misheard. The owner question from C7 applies here too: the tagline uses সাফ about forwards.

## Use these the same way everywhere

- **Move to the bin:** বিনে পাঠানো. Never ফেলে দেওয়া, which means throwing away.
- **Delete for good:** মুছে ফেলা, only for emptying the bin, the iPhone Delete step and erasing the app's data. Always say the images can't be brought back.
- **Empty the bin / space:** "বিন খালি করলে ফোনে {size} জায়গা হবে". Space comes only after emptying.
- **Tick / untick:** টিক দিন / টিক তুলে দিন. The count bar says "টিক আছে".
- **Tap an image / press a button / hold:** ছুঁয়ে দিন / চাপুন / আঙুল চেপে রাখুন.
- **Limited access:** "শুধু কয়েকটা ফটো দেখতে দিয়েছেন". Never "দেখিয়েছেন", and never "দেখাতে" when the person gives the access.
- **The app looking:** "খুঁজছি" or "অ্যাপ … দেখে". Never "আপনার ভিডিও দেখছি".
- **Payment:** "শুধু একবার টাকা দিলেই হবে". Never "দিতে হবে".
- **Couldn't:** "কাজটা হল না", not "এটা হল না".
- **Titles:** join two words with ও, not আর.
- **Address:** আপনি everywhere. The team is আমরা, and the app is অ্যাপ.

Lines read: 237 in `app_bn.arb`, plus the tagline in `brand/brand.json`. Lines listed: 64 keys (45 problems in section 1, plus 19 more keys that only need a native speaker's choice in section 3: cancel, proBadge, proTitle, shelfProtected, binEmptyNow, shareLine, the five binStep lines and the eight WhatsApp source lines), plus the tagline.

## What Track B did (B30, 25 December 2026)

Checked against the app after B29.

- **Changed as suggested:** 3, 4, 10, 12, 13, 16 to 22, 25 to 32, 34 to 37 and 39 to 45.
- **Changed differently:** 14 is the shorter "তাকগুলোতে ফিরে যান", and 15 is "এগুলোতেই খুঁজুন" ("look through just these"). The longer words are wider than a small phone at double text size.
- **No longer in the app:** 11 and 38. B29 took `scanOrder` and `scanOpenNow` out.
- **Waiting for a native speaker:** 1, 2, 5, 8, 23, 33, the tagline, and everything else in section 3. Items 6 and 7 wait with 5, 9 with 8, and 24 with 23, so that the same thing is said the same way everywhere.
- **Not read by Track C:** the lines that came with B22b and B29: `scanCharging`, `scanStill`, `firstWaiting`, `firstReady`, `firstSee` and `doneGoesOn`.
- **Screen check:** passes at normal size, and at double text size on a phone 320 wide and on one of 740 by 360. At 568 by 320 the Move bar leaves too little room to scroll, as it did before.

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Bengali, and every change below should be read by one before Bengali is offered.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines and `binUnconfirmed`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. There is no Bengali privacy policy yet (`apps/app/assets/privacy/` has only en, hi and mr), so the privacy screen shows the English sentence and there is nothing to read there either. Placeholders are unchanged.
No Bengali word is wider than its space, but `firstSee` breaks onto two lines on its button.

The worst problem is the count under the heading. The heading says "আপনার ফটোর মধ্যে ফরওয়ার্ড খুঁজছি…", so "মোট 12,000টি ছবি" right under it sounds like 12,000 forwards were found. The number is everything in the gallery. Next, "ছবি তৈরি" in `firstReady` sounds like the app made pictures, and "আপনার তাকে" in `doneGoesOn` is heard as "to him".

1. **`scanCharging`**: fine.
2. **`scanStill`**: fine.
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "আপনার প্রথম {number}টি ছবি তৈরি" → "প্রথম {number}টি ছবি পাওয়া গেছে". Why: "ছবি তৈরি" means pictures were made, and "আপনার প্রথম ছবি" sounds like his earliest photos; "পাওয়া গেছে" says they were found. One line shorter at double size.
5. **`firstSee`**: "ছবিগুলো দেখুন" → "এগুলো দেখুন". Why: at double size "ছবিগুলো দেখুন" takes two lines on the button, and "এগুলো দেখুন" (see these) fits on one; the heading above already says they are pictures.
6. **`firstInAll`**: "মোট {number}টি ছবি।" → "ফোনে মোট {number}টি ছবি আছে।" Why: under a heading about finding forwards, the bare count sounds like forwards found; "ফোনে" makes it the whole gallery. One line longer, but the card's height is set by `firstFromChats`, so nothing moves.
7. **`firstFromChats`**: "মোট {number}টি ছবি, তার মধ্যে {chats}টি চ্যাট থেকে।" → "ফোনে মোট {number}টি ছবি, তার মধ্যে {chats}টি চ্যাট থেকে আসা।" Why: the same as 6, and "চ্যাট থেকে" alone needs "আসা" to be heard as "came from chats". One line longer (5 at double size), which can make the first-win card one line taller. **Native speaker to decide:** when a person let the app see only some photos, "ফোনে" says too much; "অ্যাপকে মোট {number}টি ছবি দেখতে হবে" is exact in both cases.
8. **`doneGoesOn`**: "অ্যাপ এখনও খুঁজছে। এরপর যা পাওয়া যাবে, তা আপনার তাকে দেখা যাবে।" → "অ্যাপ এখনও খুঁজছে। এরপর যা পাওয়া যাবে, তা আপনার তাকগুলোতে দেখা যাবে।" Why: heard aloud, "তাকে" is the everyday word for "him/her", so the sentence sounds like "it will be seen to him"; "তাকগুলোতে" can only be the shelves and matches `backToShelves`. One line longer.
9. **`someFailed`**: fine.
10. **`videosNotMoved`**: fine.
11. **`binUnconfirmed`**: fine.

Count: 5 of 11 changed (`firstReady`, `firstSee`, `firstInAll`, `firstFromChats`, `doneGoesOn`).

**Track B, 26 December 2026:** every change above is in the app. When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`.

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Bengali, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged. There is no Bengali privacy policy (`apps/app/assets/privacy/` has only en, hi and mr), so there is nothing to read there.

Nothing is wider than its space; `screenshotsTickYear` takes two lines on its button at double size, which its row has room for. The worst problem is the year's title, which keeps English word order. Next, "অ্যাপ এগুলোয় কখনও হাত দেয় না" under the camera's photos is untrue since the app shows one of them after a clean (finding 6 in `safety3.md`).

1. **`scanStill`**: fine.
2. **`scanCharging`**: fine.
3. **`noticeOffer`**: fine.
4. **`noticeOn`**: fine.
5. **`noticeTakeBack`**: fine.
6. **`noticeBlocked`**: fine.
7. **`noticeAllow`**: fine.
8. **`noticeChannel`**: fine.
9. **`noticeTitle`**: fine.
10. **`noticeBody`**: fine.
11. **`noticeBodyNone`**: fine.
12. **`howNotice`**: fine.
13. **`yearTitle`**: "ফরওয়ার্ডে আপনার {year}" → "{year} সালে আপনার কাছে আসা ফরওয়ার্ড". Why: "ফরওয়ার্ডে আপনার 2026" is English word order and sounds translated; the new title says what is counted. Widest word 198 of 280 at 1.7×; the "so far" title takes 5 lines at double size where it took 4. **Native speaker to decide.**
14. **`yearTitleSoFar`**: "ফরওয়ার্ডে আপনার {year}, এখন পর্যন্ত" → "{year} সালে এখন পর্যন্ত আপনার কাছে আসা ফরওয়ার্ড". The same.
15. **`yearMine`**: "ফরওয়ার্ডে আমার {year}" → "{year} সালে আমার কাছে আসা ফরওয়ার্ড". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "ফরওয়ার্ডে আমার {year}, এখন পর্যন্ত" → "{year} সালে এখন পর্যন্ত আমার কাছে আসা ফরওয়ার্ড". The same.
17. **`yearMornings`**: fine.
18. **`yearMorningsMine`**: fine.
19. **`yearAll`**: fine.
20. **`yearAllMine`**: fine.
21. **`yearMorningCards`**: fine.
22. **`yearFestivals`**: fine.
23. **`yearBirthdays`**: fine.
24. **`yearQuotes`**: fine.
25. **`yearBusiestDay`**: fine.
26. **`yearTopFestival`**: fine.
27. **`yearCounted`**: fine.
28. **`yearShareWhat`**: fine.
29. **`proScreenshots`**: fine.
30. **`screenshotsTitle`**: fine.
31. **`screenshotsFound`**: fine.
32. **`screenshotsNote`**: fine.
33. **`screenshotsTickYear`**: fine.
34. **`whyScreenshot`**: fine.
35. **`firstFromChatsSize`**: fine.
36. **`spaceTitle`**: fine.
37. **`spaceIntro`**: fine.
38. **`spaceChats`**: fine.
39. **`spaceChatVideos`**: fine.
40. **`spaceScreenshots`**: fine.
41. **`spaceDownloads`**: fine.
42. **`spaceCamera`**: fine.
43. **`spaceCameraNote`**: "অ্যাপ এগুলোয় কখনও হাত দেয় না।" → "অ্যাপ এগুলোয় কখনও টিক দেয় না, সরায়ও না।". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them. "হাত দেয় না" is vague as well.
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: fine.
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "এই ফটোটা আপনি রেখেছেন" → "এই ফটোটা আপনি যত্নে রেখেছেন". Why: "এই ফটোটা আপনি রেখেছেন" reads as a plain fact; "যত্নে" (with care) carries the warmth of "You kept this one". **Native speaker to decide.**
50. **`keptWeek`**: fine.
51. **`keptNotThis`**: fine.
52. **`keptOff`**: fine.
53. **`keptNoMore`**: fine.
54. **`keptOffNow`**: fine.
55. **`settingsKept`**: fine.
56. **`settingsKeptDetail`**: fine.
57. **`ratingAsk`**: fine.
58. **`ratingYes`**: fine.
59. **`ratingNo`**: fine.

Count: 6 of 59 app lines changed.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Bengali, and every change below should be read by one before it ships.

New since 638f528 in this language: one line, `screenshotsNote`, at the top of the Screenshots page (B43, changed in #188 so that it says what the engine leaves out). Read aloud against `app_en.arb` ("We leave out payments, tickets, papers, chats and anything we are not sure about. We can still miss one, so please look before you choose."). Widths were not measured this time: the line wraps freely on its page and has no word longer than those already there. No placeholders.

1. **`screenshotsNote`**: "তবু আমাদের চোখ এড়িয়ে যেতে পারে" → "তবু দু-একটা আমাদের চোখ এড়িয়ে যেতে পারে". Why: the verb has nothing that escapes our eyes, so read aloud it is unclear what may be missed; "দু-একটা" says one or two screenshots. The first sentence is fine.

Count: 1 of 1 changed.
