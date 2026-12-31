# The first upload to Google Play, click by click (Track A, task A40)

For the owner, on the Mac, without Flutter, Xcode or Android Studio. You have never opened a terminal? That is fine: there is one line to paste.

GitHub has already built the app from `main` and checked it. What is missing is your signature, and that can only be made with a key that stays on your Mac. You need about half an hour the first time.

**Where it goes.** The first upload goes to the **internal test**: only the people you name can install it, up to 100, Google does not review it first, and the store page and the forms can still be empty. There you try the app and buy Pro on your own phone. The same file then goes to the closed test, without a second upload.

**No account yet?** You can do parts 1 to 4 while you wait for Google. For the day itself, [`yes_day.md`](yes_day.md) has the order and the minutes.

**Before you start** part 5

- Your developer account and the app exist in Play Console: steps 1 to 36 in [`stores_step_by_step.md`](stores_step_by_step.md).
- You have decided to go ahead under this name. The app id `app.tidymento.gallery` can never change after the first upload. "Check first" in [`store/README.md`](../../../store/README.md) lists what else should be true before this upload.
- Your password manager is open. You will make one new password.

## 1. Install Java (once)

Java is the free tool that signs the file. This one comes from Eclipse Adoptium.

1. Click the Apple menu at the top left of the screen, then **About This Mac**. Look at the line **Chip** or **Processor**.
2. Click the link that fits. A file ending in `.pkg` lands in your Downloads folder.
   - The line says **Apple** M1, M2 or any other M: [Java for Apple chips](https://api.adoptium.net/v3/installer/latest/25/ga/mac/aarch64/jdk/hotspot/normal/eclipse)
   - The line says **Intel**: [Java for Intel](https://api.adoptium.net/v3/installer/latest/25/ga/mac/x64/jdk/hotspot/normal/eclipse)
3. Open the Downloads folder and double-click that file. An installer opens.
4. Click **Continue** until it asks about the licence, click **Agree**, then **Install**.
5. Type the password that you use to unlock your Mac, and confirm.
6. When it says that the installation was successful, click **Close**. If it offers to move the installer to the Bin, you may agree.

## 2. Download the app

**Wait with this part: the file for Google is not ready yet (31 December).** [The page of the file](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/first-upload) shows a number in its title, for example "0.1.0, number 368". **368 and every number below it are not for Google.** A safety check on 31 December found ways in which they can cost somebody the last good copy of an image. They are being mended (B81). This place will then name the number that you need. A higher number on the page is not enough before that, because it may hold only some of the mends. Have you signed 368 or a lower one already? Do not upload it. Your key stays the same: do parts 2 and 3 again with the new file.

1. Click [first-upload.zip](https://github.com/Priyanka15802/gallery-cleaner/releases/download/first-upload/first-upload.zip). If your browser asks whether to allow downloads from GitHub, allow it.
2. Open the Downloads folder. There should be a folder named `first-upload`. If you see only `first-upload.zip`, double-click it, and the folder appears.
3. Is there an older `first-upload` folder from another day, so that the new one is called `first-upload 2`? Move the older one somewhere else and rename the new one to `first-upload`.

## 3. Sign it

1. Press **Command** and the **space bar** together, type `Terminal`, and press **Return**. A window with a little text opens.
2. Copy this line, click into the window, press **Command V** to paste it, and press **Return**:

   ```
   bash ~/Downloads/first-upload/tool/sign_upload.sh
   ```

3. If the Mac asks whether Terminal may access files in your Downloads folder, click **Allow** (or **OK**).
4. The script first looks at the file: its id, its version, its permissions, and whether GitHub built exactly this file from `main`. It needs the internet for the last one. The file is not sent anywhere.
   - Once the code is private, GitHub answers only you, so the script asks for a token. That is a password that can only look, and only for one day. The window shows the link and three steps. On the page, change nothing but **Repository access**: choose **Only select repositories** and then `gallery-cleaner`. Paste the token into the Terminal window only. You need not save it.
5. The first time, it makes your key and asks for a new password, at least 12 characters. Let your password manager make one and save it there now, under a name such as "Google Play upload key".
   - Paste it with **Command V** and press **Return**. **The window shows nothing while you do that, not even dots.** That is right.
   - It asks for the same password again. Paste it again and press **Return**.
6. It asks a last time, for signing. Paste it once more and press **Return**.
7. When you see **DONE**, a Finder window opens with the finished file selected. Its name ends in `.aab`. Leave that window open.

If it says **STOPPED**, nothing was signed and nothing is broken. The words beside it, or in the line above, say why. See "If something goes wrong" below.

## 4. Put the key in a second safe place (once)

1. Copy this line into the same Terminal window and press **Return**. A Finder window opens:

   ```
   open ~/release-keys
   ```

2. Open the folder in it. The file `upload.jks` is your key.
3. Copy it to a USB stick, or add it as a file to your password manager. Do not mail it, do not send it in a chat, and do not put it on GitHub.

If you ever lose the key or the password, Google can accept a new one, but that takes a request and some waiting.

## 5. Give the file to Google

1. In your browser, open [Play Console](https://play.google.com/console) and click the app.
2. On the left, open **Test and release > Testing > Internal testing**.
3. Near the top right, click **Create new release**.
4. If it asks about Play App Signing, keep the key that Google makes. Yours is only the upload key.
5. Click **Upload**. In the window that opens, go to **Downloads > first-upload > finished**, open the folder in it, choose the file ending in `.aab`, and click **Open**. Or drag the file from the Finder window onto the upload area.
6. Wait until the version appears in the list. This can take some minutes.
7. Under **Release name**, type the version and number from the folder name, for example `0.1.0 (123)`. Only you see it.
8. Under **Release notes**, tell the testers what is new. The box has a pair of marks such as `<en-IN>` and `</en-IN>` for each language of your store page.
   - Open [`release_notes.txt` in English](../../../store/ready/google_play/english/release_notes.txt), copy all of it, and paste it between the two English marks. Leave the marks as they are.
   - [`release_notes.txt` in Hindi](../../../store/ready/google_play/hindi/release_notes.txt) goes between `<hi-IN>` and `</hi-IN>`, once Hindi is one of the languages and somebody who speaks it at home has read the text. Until then, English alone.
   - Is the file empty? Then nothing that a tester sees has changed. Leave the box as it is.
9. Go on with step d in part 6b of [`stores_step_by_step.md`](stores_step_by_step.md): starting the test, yourself as the tester, and Pro.

Then move the folder inside `finished` to a place where you keep it, such as Documents. It makes crash reports from this version readable.

**Later, for the closed test,** do not upload this file again, because Google takes each number only once. Click **Add from library** in the closed test's release and choose the version (step 78). Paste the same release notes as in part 5.

## The next version

Java and the key are there already. Do only parts 2, 3 and 5. It asks for the password once. After each upload, tell Claude the version and number, so that `release_notes.txt` starts empty for the next one. GitHub builds a new file several times a day, and [its page](https://github.com/Priyanka15802/gallery-cleaner/releases/tag/first-upload) shows the version and number. Google takes each number only once, so a second upload needs a file with a higher number. The version in which a search goes on behind other apps is another file: [`second_upload.md`](second_upload.md).

## If something goes wrong

| What it says | What to do |
| --- | --- |
| `No such file or directory` | The folder has another name or place. Type `bash` and a space, drag the file `sign_upload.sh` from the folder `first-upload > tool` into the Terminal window, and press **Return**. |
| `Operation not permitted` | Terminal may not read the Downloads folder. Open **System Settings > Privacy & Security > Files and Folders**, switch on **Downloads Folder** under Terminal, and paste the line again. |
| `Java is missing` or `This Java is too old` | Do part 1, then close the Terminal window, open a new one, and paste the line again. |
| `GitHub could not be reached` | The Mac is not online. |
| `GitHub has been asked too often` | Wait an hour. |
| `GitHub does not know this file` | Download the zip again. A file older than 90 days is not known any more. |
| `The token does not fit` or `That is not a token` | Paste the line again and make a new token. Under **Repository access**, `gallery-cleaner` must be chosen, and under **Permissions**, **Actions** must say **Read-only**. |
| `Is the password right?` | It is the password of the key, not that of your Mac. Paste the line and try again. |
| `The two are different` or `shorter than 12 characters` | No key was made. Paste the line and try again. |
| The Play Store on your phone cannot install the app | The test build from GitHub is still there. It has the same id and another signature. Hold its icon, tap **Uninstall**, and try again (part 6b, g). Your images stay where they are. |
| Google says that the version code was used already | You have uploaded this file before. Click **Add from library** and choose it there. For a newer version, see "The next version". |
| Google says that the file is signed with the wrong key | You have used another key for the first upload. Stop, and ask Track A before you make a new one. |
| Anything else | Copy the text of the window into the project conversation. Your password and the token are not in it. |

**Checked.** Each time GitHub builds this file, it signs it with this script and a key that it throws away, and Google's own `bundletool` has to accept the result before the file goes on the page. It also does parts 1 to 3 on a Mac of its own, whenever one is free. Nobody has walked part 5: that needs your account. The internal test is described in [Set up an open, closed, or internal test](https://support.google.com/googleplay/android-developer/answer/9845334). The names of its buttons are from [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348), and those of the installer from [Adoptium's guide](https://adoptium.net/installation/macOS/) (both read on 27 December 2026).
