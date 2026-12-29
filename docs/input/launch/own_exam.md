# My own exam, every tap (B66)

How many of the real forwards on your phone does the app find, and does it ever pick one of your own images? Only you can say. **Engine Lab**, the plain test app that goes to no store, asks you about images from your own chats and then compares your answers with the engine's.

It moves and deletes nothing. Your answers stay on the phone. Only a table of numbers leaves it, and only when you copy and paste it.

## Before you start

1. On the phone, open the [test build page](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/nightly), tap **engine_lab-android.apk** and install it. It installs over the Engine Lab that is there. Look at the time in the page's title: the build must be newer than the merge of B66.
2. Charge the phone to at least a third. Below 15 percent the engine rests until it charges.

For an iPhone, Engine Lab comes in the zip from [iphone_trial.md](iphone_trial.md). There only images count that WhatsApp has saved to its album in Photos.

## The exam

1. Open **Engine Lab** and tap **My own exam**, at the top.
2. If the phone asks about photos, tap **Allow** or **Allow all**. Then it lists your images, which can take some seconds on a large gallery.
3. **Which days?** Tap one. Under each stands how many images came from chats.
   - **Since 31 December, noon**: for the great wave. Take this one on 1 January. Before that it says 0.
   - **The last seven days**: good for a first try today.
   - **The week of Diwali 2026**: 5 to 11 November.
   - **Another day**: opens a calendar. Tap a day, then **OK**.
4. **How many images at most?** Tap **100**, **200** or **300**. If there are more images than that, it draws some by chance. Start with 100.
5. Tap **Start**. The engine looks at the images first. Keep the screen open until the first image appears.
6. For each image, tap one of the three buttons at the bottom:
   - **Forward, can go**: somebody sent it on, and you would not miss it. Greetings, festival cards, quotes, jokes, and prayers too.
   - **Mine, stays**: your people, your papers, or anything else that you want to keep, also when it was forwarded.
   - **Can't say**: you are not sure. It is then not counted on either side.

   Two fingers make the image larger. **One back**, at the top, returns to the image before, and your new answer replaces the old one.
7. You can stop at any time and close Engine Lab. Next time, tap **My own exam**, then **Go on**. **Numbers**, at the top, shows the result so far. The images come in a random order, so half an exam counts too.

## The result

1. After the last image comes **Finished**. Tap **Copy the numbers** and paste them into the project chat.
2. Scroll down to **Where you and the engine disagree**. Your own images with a tick come first, in red. That is the worst mistake the app can make. Tap an image to see it large.
3. If you like, describe one or two of them in the chat in your own words, such as "a photo of a wedding card with names". Please send no picture that shows people or papers.

**Erase it and begin a new exam** asks once more, then erases your answers and everything that was read for them. Your images stay as they are. Uninstalling Engine Lab erases it all too.

When a newer Engine Lab is installed and you tap **Go on**, your old answers are compared with the newer rules. So you need not answer again to see whether it became better.

## What the numbers mean

| Line | Meaning |
| --- | --- |
| ticked | The app would have ticked it for you. Right for a forward, wrong for your own. |
| on a shelf for forwards, not ticked | On Good morning, Festivals, Birthdays, Quotes or Exact copies, but the tick is yours to give. |
| in Take a look | The app is not sure. |
| on another shelf (Devotional) | Never ticked, on purpose. |
| on Kept safe | The app protects it. Right for your own, a miss for a forward. |
| nowhere | The app does not show it at all. |

The six numbers under **Forwards** add up to the number beside it, and so do those under **My own**. Under **Why forwards were not ticked** one image can count several times.

The exam cannot tell which of the shelves for forwards is the right one, because you only say "forward". It also looks only at the images of those days, and at files of the same size elsewhere. So a copy that was made smaller, and whose twin came on another day, can stand under Exact copies in the app and not here.

## What the copied text holds

The phone's model and Android version, the number of the rules, which choice of days you made (for a day of your own only that it was one, not which), and counts. No image, word, name, date or file. A test in `packages/engine/test/exam` holds that.
