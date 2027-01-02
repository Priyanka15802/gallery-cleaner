# The iPhone app to Apple, tap by tap (B84)

For the owner, on the Mac, with Xcode and nothing else. There is one line to paste. GitHub has already built the app. What is missing is your signature, and Xcode makes it with your paid Apple account.

**Before you start**

- Apple has confirmed your membership, and the app exists in App Store Connect: steps 1 to 38 in [`stores_step_by_step.md`](stores_step_by_step.md), Part 2. The id `app.tidymento.gallery` can never change after this upload.
- Xcode 26 or later is installed and was opened once: part 1 of [`iphone_trial.md`](iphone_trial.md). Not a beta.
- Your **Team ID**: on [developer.apple.com/account](https://developer.apple.com/account), under **Membership details**, ten letters and digits.

## 1. Tell Xcode who you are (once)

1. Open Xcode. In the menu bar, click **Xcode > Settings**, then **Apple Accounts** (in older versions **Accounts**).
2. Is the Apple Account there that pays for the membership? If not, click **+** or **Add Apple Account** and sign in. Your team has your name, without "(Personal Team)".

## 2. Download and sign

1. Click [app-store.zip](https://github.com/Priyanka15802/gallery-cleaner/releases/download/app-store/app-store.zip). Once the code is private, sign in to GitHub in this browser first.
2. Open the Downloads folder. If you see only `app-store.zip`, double-click it, and the folder `app-store` appears. An older folder of that name has to go somewhere else first.
3. Press **Command** and the **space bar** together, type `Terminal`, and press **Return**.
4. Copy this line, paste it into the window with **Command V**, and press **Return**:

   ```
   bash ~/Downloads/app-store/tool/sign_app_store.sh
   ```

5. If the Mac asks whether Terminal may access your Downloads folder, click **Allow**.
6. Type your Team ID and press **Return**. **(Nobody has walked it from here on.)**
7. If the Mac asks whether **codesign** may use a key, type the password of your Mac and click **Always Allow**. It can ask more than once.
8. When you see **DONE**, a Finder window shows the finished file. Its name ends in `.ipa`.

If it says **STOPPED**, nothing was sent and nothing is broken. The words beside it say what to do. Then paste the same line again.

## 3. Give it to Apple

1. Install Apple's free [Transporter](https://apps.apple.com/app/transporter/id1450874784) from the App Store and open it. Agree to the licence, click **Sign In**, and use the same Apple Account.
2. Drag the `.ipa` from the Finder window into the Transporter window.
3. Click **Deliver**. Wait until the file stands under **Delivered**.
4. Apple looks at the file and sends an email. Then go on with step 68 in [`stores_step_by_step.md`](stores_step_by_step.md): TestFlight.
5. Move the folder `app-store` from Downloads to Documents and keep it. It makes crash reports of this version readable.

## If something goes wrong

| What you see | What to do |
| --- | --- |
| The link shows **404** | Sign in to GitHub in this browser. Still 404? There is no file yet: ask Claude for one. |
| `No such file or directory` | Type `bash` and a space, drag `sign_app_store.sh` from **app-store > tool** into the window, and press **Return**. |
| `Operation not permitted` | **System Settings > Privacy & Security > Files and Folders**: switch on **Downloads Folder** under Terminal. |
| Transporter says that the number was used already | Apple takes each number once. It needs a newer file: ask Claude. |
| Anything else, also an email from Apple with "ITMS" in it | Copy the words into the project conversation, without your e-mail address and Team ID. What lands in the repository is public. |

**Checked:** before the file goes on the page, a Mac of GitHub walks part 2 up to the Team ID with the real Xcode 26, which then rightly says that it has no account. A Mac with Xcode 27 does the same afterwards, if one is free (both worked on 2 January 2027). The script's looks at the finished file are tried with a stand-in for Apple, with good files and wrong ones. **Nobody has walked:** part 1 with a paid account, Xcode's real signature (part 2, steps 6 to 8), and part 3. Others report that Xcode signs an app built this way ([one of them](https://zenn.dev/yorifuji/articles/build-automatically-manage-singin-on-ci?locale=en)). Sources, read on 2 January 2027: Apple on [the oldest Xcode it takes](https://developer.apple.com/news/upcoming-requirements/), [signing](https://developer.apple.com/help/account/create-certificates/cloud-managed-certificates/) and [Transporter](https://support.apple.com/guide/transporter-app/welcome/mac).

**For Claude:** a new file is made by **Actions > app-store > Run workflow** on `main`, and by nothing else. Look at its job `xcode-27` too: it does not hold the file back.
