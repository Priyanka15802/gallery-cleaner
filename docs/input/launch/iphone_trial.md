# The app on your own iPhone, click by click (Track A, task A41)

For the owner, on the Mac, with Apple's free program Xcode and nothing else: no Flutter, no terminal, no paid account. You have never opened Xcode? That is fine.

GitHub has already built the apps. What is missing is your signature, because an iPhone opens only apps that somebody has signed. Xcode makes it with your own Apple Account, for free.

**Good to know first**

- **These are your real photos.** The app shows what is on your iPhone. Nothing goes away unless you tap Move and then **Delete** in the iPhone's own question. After that it is in Photos under **Recently Deleted** for about 30 days. With iCloud Photos switched on, it also leaves your other devices. So try it with a few forwards that you can spare.
- **It stops opening after 7 days.** That is Apple's rule for free accounts. Part 7 brings it back in a minute.
- **The Pro page is only pretend.** It costs nothing and sells nothing.
- It is a separate trial app with an id of its own, so it does not get in the way of the App Store later.

**What you need**

- A Mac with an Apple chip and macOS 26.6 or later. To check, click the Apple menu at the top left, then **About This Mac**. If macOS is older, update it first under **System Settings > General > Software Update**. If the line says **Intel**, see the table at the end.
- An iPhone with iOS 17 or later (**Settings > General > About**), its passcode, and a cable to the Mac.
- Your Apple Account and its password.
- Plenty of free space on the Mac. 30 GB is a safe guess; nobody has measured it.

## 1. Install Xcode (once; mostly waiting)

1. On the Mac, open [Xcode in the App Store](https://apps.apple.com/app/xcode/id497799835). Click **Get**, then **Install**. It is large and can take an hour or more, so start this the evening before.
2. Open **Xcode** from the Applications folder. If it shows a licence, click **Agree**, and type the password of your Mac if it asks.
3. If it asks which platforms you want, tick **iOS** only and click **Install** or **Download & Install**. Wait until it has finished.
4. If it did not ask: in the menu bar at the top, click **Xcode > Settings**, then **Components** at the side. If there is a **Get** button beside **iOS**, click it and wait.

## 2. Tell Xcode who you are (once)

1. In the menu bar, click **Xcode > Settings**, then **Apple Accounts** (in older versions **Accounts**).
2. Click **Add Apple Account** or the **+**, and sign in with your Apple Account. If it asks for a code, it is on your iPhone.
3. Your name appears, with a team called **Personal Team**. That is the free one. Close the window.

## 3. Download the apps

1. Click [iphone-trial.zip](https://github.com/Priyanka15802/gallery-cleaner/releases/download/nightly/iphone-trial.zip). If your browser asks whether to allow downloads from GitHub, allow it.
2. Open the Downloads folder. There should be a folder named `iphone-trial`. If you see only `iphone-trial.zip`, double-click it.
3. Open the folder and double-click **trial** (its full name is `trial.xcodeproj`, with a blue icon). Leave everything else in the folder as it is.
4. If the Mac says that it was downloaded from the internet, click **Open** or **Trust and Open**. If it asks whether Xcode may access your Downloads folder, click **Allow**.

## 4. Connect the iPhone (once)

1. Plug the iPhone into the Mac and unlock it. If the Mac asks whether to allow the accessory to connect, click **Allow**. If the iPhone asks **Trust This Computer?**, tap **Trust** and type its passcode.
2. In the Xcode window, look at the middle of the bar at the top. It shows the name of an app and, to the right of it, a device. Click the **device** and choose your iPhone.
3. Your iPhone is not in the list? Click **Manage Devices** in the same list, choose the iPhone at the side, and click **Pair** if there is such a button. Then choose it in the bar.
4. On the iPhone, open **Settings > Privacy & Security**, scroll to the bottom, tap **Developer Mode** and switch it on. Tap **Restart**. (The line only appears once the iPhone has met Xcode. If it is missing, do step 3.)
5. After the restart, unlock the iPhone. It asks once more: tap **Turn On** or **Enable**, and type the passcode.

## 5. Put the app on the iPhone

1. In Xcode, click the blue **trial** at the very top of the list on the left. If there is no list, press **Command 1**.
2. In the middle, under **TARGETS**, click **Tidymento**. Then click **Signing & Capabilities** above it.
3. There are two ways it can look:
   - There is a button **Set Up Signing**: click it, choose your name with **(Personal Team)** beside **Team**, leave the Bundle Identifier as it is, and click **Set Up**.
   - There is no such button: **Automatically manage signing** should be ticked. Beside **Team**, choose your name with **(Personal Team)**.
4. If a button **Register** or **Register Device** appears, click it. A red line about the iPhone often goes away after that.
5. In the bar at the top, make sure that the app is **Tidymento** and the device is your iPhone. Click the app's name there to change it.
6. Keep the iPhone unlocked and press the **Run** button, the triangle ▶ at the top left.
7. The Mac may ask whether **codesign** may use a key in your keychain. Type the password of your Mac and click **Always Allow**. It can ask several times.
8. The first time, Xcode first gets the iPhone ready, which can take some minutes. When it says **Build Succeeded** but the app does not open, go on with step 9. That is expected.
9. On the iPhone, open **Settings > General > VPN & Device Management**. Under **Developer App**, tap your Apple Account, then **Trust**, and confirm. On newer iPhones the button is **Allow & Restart**, and the iPhone starts again. It has to be online for this.
10. Open **Tidymento** from the Home Screen. From now on you no longer need the cable.

**The second app.** Engine Lab is a plain test app that measures. Do steps 2 to 6 again with **Engine Lab** instead of Tidymento, both under **TARGETS** and in the bar at the top. The other steps are not needed again.

## 6. What to look at

**In Tidymento**

1. When it asks for your photos, allow all of them. Does the search begin, and does the first shelf appear? After about how many seconds?
2. Leave it open for ten minutes. Does it stay smooth, and does the iPhone get warm?
3. Open Good morning, Festivals and Exact copies. **Is a photo of people, a bill or a document ticked?** That is the most important question of all. If so, do not move it. Write down what kind of picture it is.
4. Are cards in Hindi found too? Is the WhatsApp album there, if WhatsApp saves to Photos on this iPhone?
5. Untick all but two or three images that you can spare. Tap Move, then **Delete** in the iPhone's question. Are exactly those in Photos under **Recently Deleted**?
6. Bring one back there with **Recover**. Open the app again: the image must not be ticked again.
7. Close the app halfway through a search and open it again. Does it go on, with everything it had found?
8. While a search is running, tap **Tell me when it's done** and allow notices. When the search is nearly over, go to the Home Screen and look at the clock. Does one notice come, and after about how many seconds or minutes? If none comes within half an hour, open the app: had the search finished, or had it stopped halfway?

**In Engine Lab**

1. Tap **describePhone**.
2. Tap **Speed run**, then **Start**, and allow all photos. It reads everything afresh, and moves and deletes nothing. Keep it open for at least ten minutes, or until it has finished.
3. Tap **Stop**, then **Copy the numbers**. They hold counts and times only: no name, no word and no date of any image.

**Paste this into the project conversation.** You can paste on the iPhone itself, or on the Mac if both use the same Apple Account.

```
iPhone model and iOS version:
First shelf after about ... seconds
A photo of people, a bill or a document was ticked: yes / no. What kind:
Hindi cards found: yes / no
Moved ... images, and exactly those were in Recently Deleted: yes / no
The one I brought back was not ticked again: yes / no
It went on after closing: yes / no
The notice that the search is done came: yes / no, after about ... When I opened the app, the search had finished / had stopped halfway
Smooth: yes / no. Warm: yes / no
What looked odd:
The numbers from Engine Lab:
```

Please describe pictures in words. Do not send screenshots that show your photos: what lands in the repository is public.

## 7. After 7 days, or for a newer version

- **It no longer opens:** connect the iPhone, open `trial` in the same folder again, choose the app and the iPhone at the top, and press **Run**. What the app has found stays, as long as you do not delete it from the iPhone.
- **A newer version:** move the old `iphone-trial` folder to the Bin, then do parts 3 and 5 again. Trust is only asked for again if you have deleted all apps of this kind.
- **When you have finished:** delete both apps from the iPhone like any other, and switch **Developer Mode** off in the same place.

A free account may have 3 apps of this kind on an iPhone at once, and may use 10 new app ids in 7 days. This needs two of each.

## If something goes wrong

| What you see | What to do |
| --- | --- |
| The Mac has an **Intel** processor | Xcode 27 does not run on it. Xcode 26.6 is on [Apple's download page](https://developer.apple.com/download/all/) (sign in with your Apple Account) and needs macOS 26.2 or later. The other parts stay the same, with small differences in the buttons. |
| The link to the zip shows **404** | A new test build is just being put up. Try again in a few minutes. |
| **Signing requires a development team**, or **No team is chosen yet** | Part 5, steps 2 and 3, for the app whose name is in the bar at the top. |
| **Failed Registering Bundle Identifier**, or it is **not available** | Somebody else has used this id. In **Signing & Capabilities**, add a few letters to the end of **Bundle Identifier**, such as `.priya`, and press **Return**. |
| **The finished app is not beside the project** | `trial` was moved out of its folder. Unpack the zip again and open it there. |
| **Developer Mode disabled** | Part 4, steps 4 and 5. |
| **Untrusted Developer**, or **has not been explicitly trusted** | Part 5, step 9. |
| **Unable to Verify App** | The iPhone must be online. Try another Wi-Fi or mobile data, and switch a VPN off. |
| The iPhone is **locked**, **busy** or **being prepared** | Unlock it, wait a few minutes, and press **Run** again. |
| **iOS … is not installed**, or a **Get** button at the top | Part 1, step 4. |
| **Maximum number of apps** reached | Delete another app that you once put on this iPhone with Xcode. |
| The app opens and closes at once | Say so in the project conversation, with the iPhone model and what you did last. |
| Anything else | Click the red sign in Xcode, copy the text, and paste it into the project conversation. Leave out your e-mail address and the ten letters and digits of your team, if they are in it. |

**Checked.** GitHub tries the zip on a Mac of its own with Xcode 26 before it goes on the page, and with Xcode 27 whenever such a Mac is free (both worked on 27 December 2026): both apps build from the project, come out unchanged except for the id, and take a signature. Nobody has walked parts 1, 2, 4 and 5 yet, because they need an Apple Account and an iPhone. Their buttons are from Apple's pages on [running an app on a device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices), [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device), [Device Hub](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub), [components](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components), [what each Xcode needs](https://developer.apple.com/xcode/system-requirements) and [free accounts](https://developer.apple.com/support/compare-memberships), and for trusting from [Apple's support page](https://support.apple.com/118254) and [this walk-through](https://borel.one/blog/run-xcode-app-on-iphone) (all read on 27 December 2026).
