# C18: Gujarati, read aloud

25 December 2026

## How I read it

I read all 237 lines of `apps/app/lib/l10n/app_gu.arb`, one by one, next to `app_en.arb`, plus the Gujarati tagline in `brand/brand.json`. I imagined a 55-year-old in Ahmedabad or Rajkot hearing each one read aloud. I counted the 39 festival names in `festivalName` as one line, but read each name. I checked every line against the Never list in `CLAUDE.md` and the words in `docs/PRODUCT.md`. I also checked the terms chosen in `docs/input/languages_b19.md`, and looked at the screen pictures `apps/app/test/pictures/*_gu_1x.png`. I am not a native speaker from Gujarat. Every line below still needs the native reader the app is waiting for.

Overall the Gujarati is good. It is warm and plain, it uses આપ throughout (no તમે anywhere), and it says બિનમાં મૂકો rather than "throw". It never uses કચરો, નકામું or શુદ્ધ. Only the welcome line and "આપની ગેલેરી સાફ છે" use સાફ. The Pro lines already say "આ ખાનાંની તસવીરો પણ બિનમાં મૂકી શકો છો", so the "clean the devotional shelf" mistake from the Hindi and Marathi files is not here. The select buttons already say "પસંદગી હટાવો", so the "don't pick" problem is not here either. Gender agreement is mostly right (તસવીર fem., ફોટો and વીડિયો masc., એપ fem. throughout).

What is wrong, worst first:

- The button that deletes for good still says "free the space now".
- "આપના વીડિયો જોઈ રહ્યા છીએ" means "we are watching your videos".
- Two lines say the opposite of what they mean ("watch these videos", "this image" above a grid).
- "સાચો ફોટો" is used for "real photo".
- A few lines are word-for-word translations ("શું આપ તે જોવા માંગો છો?", "આપના જોવા માટે", "જોવાય છે").

I read the three B17 lines first, as languages_b19.md asks. `permissionNext` is fine. `scanOpenShelf` is fine apart from the open choice of the word for "tap". `reviewProNote` is item 8.

All `{placeholders}` and ICU syntax below are as in the file.

## Lines to change, worst first

1. **`binEmptyNow`**: "હમણાં જગ્યા ખાલી કરો" → "બિન ખાલી કરો". Why: this button deletes the images for good, and "free up space now" makes it sound harmless (the Bengali and Tamil files already name the real action). 12 characters instead of 20. **Native speaker to decide** (languages_b19.md item 8).
2. **`binStepsEmptyTitle`**: "હમણાં જગ્યા ખાલી કરવા માટે" → "બિન હમણાં ખાલી કરવા માટે". Why: this is the heading of the iPhone steps that end in Delete, so it should not sound harmless either. 24 characters instead of 26.
3. **`videosLooking`**: "આપના વીડિયો જોઈ રહ્યા છીએ" → "એપ આપના વીડિયો તપાસી રહી છે". Why: "we are watching your videos" sounds as if people are watching someone's private videos.
4. **`videosUseSelected`**: "આ જ વીડિયો જુઓ" → "આ જ વીડિયોમાં શોધો". Why: it reads as "watch these videos", not "go on with only these". The new line matches `permissionUseSelected` ("આ જ ફોટામાં શોધો").
5. **`reviewHintProtected`**: "અમે આ તસવીર કેમ સલામત રાખી છે, તે જાણવા તેને અડકો." → "કોઈ તસવીર કેમ સલામત રાખી છે, તે જાણવા તેને અડકો." Why: this hint sits above a whole grid, so "this image" points at nothing.
6. **`guardFaceInPhoto`**: "આ સાચો ફોટો છે, એમાં કોઈનો ચહેરો છે." → "આ અસલી ફોટો છે, એમાં કોઈનો ચહેરો છે." Why: સાચો means "true" or "correct", so "સાચો ફોટો" sounds like "the right photo". અસલી (or અસલ) means "real". **Native speaker to decide** between અસલી and અસલ.
7. **`howSafe`**: "કેમેરાથી લીધેલા ફોટા, મનપસંદ, ચહેરાવાળા સાચા ફોટા, …" → "કેમેરાથી લીધેલા ફોટા, મનપસંદ, કોઈના ચહેરાવાળા અસલી ફોટા, દસ્તાવેજ, બિલ, ટિકિટ અને દવાખાનાના કાગળ અલગ રાખવામાં આવે છે. કોઈ પણ એપ દરેક તસવીરને સાચી ઓળખી શકતી નથી, એટલે કંઈ પણ હટાવતાં પહેલાં એક વાર જરૂર જોઈ લો." Why: the same problem as 6.
8. **`reviewProNote`** (B17): "અહીં બધું જોવું મફત છે. તેને બિનમાં મૂકવાનું પ્રોમાં મળે છે." → "અહીં બધું મફતમાં જોઈ શકો છો. બિનમાં મૂકવાની સુવિધા પ્રોમાં છે." Why: "તેને બિનમાં મૂકવાનું પ્રોમાં મળે છે" is word-for-word English, and તેને has nothing clear to point to.
9. **`scanPicked`**: "{count, plural, =1{તસવીર આપના જોવા માટે પસંદ કરી છે, {size}} other{તસવીરો આપના જોવા માટે પસંદ કરી છે, {size}}}" → "{count, plural, =1{તસવીર પસંદ કરી છે, આપ જોઈ લો, {size}} other{તસવીરો પસંદ કરી છે, આપ જોઈ લો, {size}}}". Why: "આપના જોવા માટે" copies the Hindi "आपके देखने के लिए" and sounds stiff under the big number. "આપને જોવા માટે" is no better, because it can be heard as "in order to see you". The new line is 36 characters instead of 40 with "75 MB". Avoid "આપે … પસંદ કરી", which would say that he picked them (the Marathi mistake). **Native speaker to decide** (languages_b19.md item 10).
10. **`binUnconfirmed`**: "કદાચ આમાંથી કેટલાંક બિનમાં ગયાનું ફોને જણાવ્યું ન હોય." → "આમાંથી અમુક બિનમાં ગયાં, એની ખાતરી ફોને આપી ન હતી." Why: કેટલાંક is neuter while the images are feminine, and "ગયાનું … જણાવ્યું ન હોય" is a knot that is hard to untie when heard. અમુક fits both images and videos.
11. **`swipeSeeAll`**: "બધી સાથે જુઓ" → "બધી એકસાથે જુઓ". Why: "બધી સાથે" means "along with all of them". "All together" is એકસાથે. 14 characters instead of 12.
12. **`reminderNotice`**: "ચેટ એપમાં {count} નવી તસવીરો આવી છે. શું આપ તે જોવા માંગો છો?" → "ચેટ એપમાં {count} નવી તસવીરો આવી છે. એક વાર જોઈ લેશો?" Why: "શું આપ … જોવા માંગો છો?" is a translated "Would you like…?" and sounds like a survey. Also, the standard spelling is માગો.
13. **`reminderNoticePlain`**: "કદાચ નવા ફોરવર્ડ આવ્યા હોય. શું આપ તે જોવા માંગો છો?" → "કદાચ નવા ફોરવર્ડ આવ્યા હશે. એક વાર જોઈ લેશો?" Why: the same as 12.
14. **`remindersDetail`**: "તહેવાર પછી એક શાંત સૂચના, મહિનામાં વધુમાં વધુ બે." → "તહેવાર પછી ફક્ત એક સૂચના, મહિનામાં વધુમાં વધુ બે." Why: "શાંત સૂચના" is a literal "quiet notice" and can be heard as "a silent notification". That is a promise nobody has checked on either phone, which is why Track B left "no sound" out of the Marathi line.
15. **`binEmptyNote`**: "બિન ખાલી કરતાં આ તસવીરો કાયમ માટે ભૂંસાઈ જશે, પછી પાછી નહીં આવે." → "બિન ખાલી કરશો એટલે આ તસવીરો કાયમ માટે ભૂંસાઈ જશે, પછી પાછી નહીં આવે." Why: "ખાલી કરતાં" is also "than emptying". This warning must be understood at the first hearing.
16. **`binEmptyNoteVideos`**: "બિન ખાલી કરતાં આ બધું કાયમ માટે ભૂંસાઈ જશે, પછી પાછું નહીં આવે." → "બિન ખાલી કરશો એટલે આ બધું કાયમ માટે ભૂંસાઈ જશે, પછી પાછું નહીં આવે." Why: the same as 15.
17. **`festivalName`, `chhath`**: "છઠ" → "છઠ પૂજા". Why: in Gujarati છઠ on its own is just "the sixth day", so a group title like "છઠ 2026" means nothing. The other names are in the list at the end.
18. **`scanOrder`**: "ચેટમાંથી આવેલી તસવીરો પહેલાં જોવાય છે, સૌથી નવીથી શરૂ કરીને. હજારો ફોટા હોય, તો થોડો સમય લાગે છે." → "એપ પહેલાં ચેટમાં આવેલી તસવીરો જુએ છે, સૌથી નવી પહેલાં. હજારો ફોટા હોય, તો થોડી વાર લાગે." Why: the passive "જોવાય છે" leaves open who is looking (the Hindi review's point), and "સૌથી નવીથી શરૂ કરીને" is a translation.
19. **`sourceTitle`**: "આવતા પહેલાં જ રોકો" → "ગેલેરીમાં આવતા રોકો". Why: "stop it before it comes" has no object, so it reads like a riddle as a title. The Marathi file now says "गॅलरीत येण्याआधी थांबवा". 19 characters instead of 18.
20. **`sourceGroup`**: "એ ગ્રુપની નવી તસવીરો આપની ગેલેરીમાં નહીં દેખાય. જો WhatsApp તેને તો પણ ડાઉનલોડ કરે, તો તે WhatsApp માં જગ્યા રોકતી રહેશે." → "એ ગ્રુપની નવી તસવીરો આપની ગેલેરીમાં નહીં દેખાય. છતાં WhatsApp એને ડાઉનલોડ કરે, તો એ WhatsApp માં જગ્યા રોકશે." Why: "જો … તો પણ … તો" stacks two તો and is hard to follow aloud.
21. **`eraseWhat`**: "એપે જે કંઈ શોધ્યું હતું તે બધું એપ ભૂલી જશે, અને આપે અહીં પસંદ કરેલી ભાષા, અક્ષરોનું કદ અને યાદ અપાવવાનું પણ. આપના ફોટા જેમ છે તેમ જ રહેશે." → "એપે જે કંઈ શોધ્યું હતું, તે બધું એ ભૂલી જશે. આપે અહીં પસંદ કરેલી ભાષા, અક્ષરોનું કદ અને તહેવાર પછીની સૂચના પણ એ ભૂલી જશે. આપના ફોટા જેમ છે તેમ જ રહેશે." Why: it says એપ twice and hangs the settings after the verb. On an "erase" screen, "યાદ … ભૂલી જશે" next to the tagline's યાદો can sound for a moment like memories being erased.
22. **`permissionNoInternet`**: "તેની પાસે તો ઇન્ટરનેટ વાપરવાની પરવાનગી જ નથી." → "આ એપ પાસે તો ઇન્ટરનેટ વાપરવાની પરવાનગી જ નથી." Why: this line stands on its own (Android only), and તેની can be heard as "his/her". Naming the app is clearer and makes the promise plain.
23. **`protectedNote`**: "આ જરૂરી લાગે છે, એટલે અમે એને હાથ લગાડતા નથી." → "આ તસવીરો જરૂરી લાગે છે, એટલે અમે એને હાથ પણ લગાડતા નથી." Why: without a noun, "આ" heard aloud could mean a single thing.
24. **`reviewEnlarge`**: "મોટી જુઓ" → "મોટી કરીને જુઓ". Why: "મોટી જુઓ" sounds like "look at the big one". 14 characters instead of 8. Keep the old line if the button has no room.
25. **`whyNotSure`**: "આના વિશે અમને પાકી ખાતરી નથી, એટલે આપ જ નક્કી કરો." → "આના વિશે અમને પાકી ખાતરી નથી, એટલે કૃપા કરીને આપ નક્કી કરો." Why: "આપ જ નક્કી કરો" can sound like handing the job back ("decide it yourself, then"). The English says "please".
26. **`whyVideoNotSure`**: "વીડિયોમાં શું છે તે એપ જોતી નથી, એટલે આપ જ નક્કી કરો." → "વીડિયોમાં શું છે તે એપ જોતી નથી, એટલે કૃપા કરીને આપ નક્કી કરો." Why: the same as 25.
27. **`videosNote`**: "ફક્ત એકસરખા વીડિયોની બીજી કોપી જ પસંદ કરી છે. બાકીનું આપ જ નક્કી કરો." → "ફક્ત એકસરખા વીડિયોની વધારાની કોપી જ પસંદ કરી છે. બાકીના વીડિયો આપ ઇચ્છો તો પસંદ કરો." Why: "બીજી કોપી" says "the second copy", but there may be a third (the English says "extra copies"), and "આપ જ નક્કી કરો" is curt, as in 25.
28. **`videosWhy`**: "સૌથી મોટા વીડિયો અને એકથી વધુ વાર રહેલા વીડિયો બતાવવા માટે …" → "સૌથી મોટા વીડિયો અને ફોનમાં એકથી વધુ વાર હોય એવા વીડિયો બતાવવા માટે આ એપને આપના વીડિયો જોવા પડશે. આપના ફોનમાંથી કંઈ પણ બહાર જતું નથી." Why: "એકથી વધુ વાર રહેલા" is a translated participle.
29. **`sourceIntro`**: "… આ આપ WhatsApp માં જઈને બદલી શકો છો. …" → "WhatsApp આપને પૂછ્યા વગર તસવીરો સેવ કરી શકે છે. આ સેટિંગ આપ WhatsApp માં જઈને બદલી શકો છો. આ એપ આપના માટે એ કરી શકતી નથી." Why: "આ આપ" back to back trips the tongue when read aloud.
30. **`scanStopped`**: "આપે શોધ રોકી દીધી. જ્યાં અટકી હતી ત્યાંથી જ તે આગળ ચાલી શકે છે." → "આપે શોધ રોકી દીધી. જ્યાં અટકી હતી ત્યાંથી એ ફરી ચાલુ થઈ શકે છે." Why: "આગળ ચાલી શકે છે" sounds like "it can walk on".
31. **`proPending`**: "આપનું પેમેન્ટ હજી પૂરું થયું નથી. પૂરું થતાં જ પ્રો ખૂલી જશે." → "આપનું પેમેન્ટ હજી પૂરું થયું નથી. પૂરું થતાં જ પ્રો ચાલુ થઈ જશે." Why: "ખૂલી જશે" is a literal "opens". ચાલુ થશે is how people speak of something they paid for.
32. **Tagline, `brand/brand.json` `taglineGu`**: "ફોરવર્ડ સાફ, યાદો સાથે." → "ફોરવર્ડ સાફ, યાદો સલામત." Why: "યાદો સાથે" reads like "with memories", half a sentence. "યાદો સલામત" ("memories safe") is a whole thought and echoes the "Kept safe" shelf. 24 characters instead of 23. **Native speaker to decide**, and so must the owner, because C7 left open whether the tagline may use સાફ about forwards.

## Lines that are too long on screen

languages_b19.md names two Gujarati lines. At 1x on a 360-wide screen, every Gujarati picture I looked at fits. Gujarati has not been checked at double text size, and has not had the sideways check that found the Tamil problem (`random_use_message_sideways_test.dart` runs only once a language is in `languages`). So the numbers below count characters and do not measure widths.

- **`howTitle`** "કેવી રીતે કામ કરે છે" (20 characters, already shortened once). Shorter: "કઈ રીતે ચાલે છે" (15). Both are natural. ચાલે is how people talk about a phone or an app working.
- **`festivalName`, `eid_al_adha`** "ઈદ-ઉલ-અઝહા (બકરી ઈદ)" (20 characters, then a year after it). Shorter: "બકરી ઈદ" (7), the everyday name in Gujarat, or "ઈદ-ઉલ-અઝહા" (10), the formal one some families prefer on cards. **Native speaker to decide**, ideally someone who sends these cards.
- Two of my changes also save room: `binEmptyNow` (20 → 12) and `binStepsEmptyTitle` (26 → 24). Three get slightly longer: `swipeSeeAll` (12 → 14), `reviewEnlarge` (8 → 14) and `sourceTitle` (18 → 19). The pictures should be drawn again after the change.

## Native speaker to decide

Terms used in many lines:

1. **બિન** (`binTitle`, `reviewMove`, `swipeBin` and every line with બિન). On its own, બિન is also the prefix "non-" (બિનજરૂરી), and it looks like બિલ in `guardBill` and `howSafe`. What does a Gujarati Android phone's own gallery call its bin? Samsung's Gallery uses "Recycle bin", and "રિસાઇકલ બિન" (11 characters) is a possible longer word. Never કચરાપેટી, which calls the images rubbish.
2. **The word for a tap: અડકો** (`scanOpenShelf`, `reviewHint`, `reviewHintProtected`, `binHintPick`, `howChoose`, `videosHint`, `sourceAllTitle`, `sourceAll`). A 55-year-old may say "ટચ કરો" or "દબાવો" for a phone. અડકો is correct but can sound like talking to a child. Pick one word for every line. Buttons already use દબાવો.
3. **ખાનું or શેલ્ફ** for a shelf (languages_b19.md item 2).
4. **The gender of એપ.** It is feminine throughout (શકતી, રહી). My lines 3 and 26 keep it feminine. Check that it shouldn't be neuter.
5. **Pro and money** (`proBadge`, `proOnce`, `proRestore`, `proBuy`, `doneProBody`, `doneProBodyVideos`). Is પ્રો clear on its own, or should it be "પ્રો વર્ઝન"? ખરીદેલું treats it as neuter. Does "ફક્ત એક જ વાર પૈસા" sound natural, or does "પૈસા ફક્ત એક જ વાર ભરવાના" or "એક જ વાર ચુકવણી" sound better? Keep "કોઈ સબ્સ્ક્રિપ્શન નહીં" in any case.
6. **`shelfCopies` "એકસરખી કોપી".** In Gujarati કોપી is also a school notebook. Does it read as "copies", or would "એકસરખી તસવીરો" be better?
7. **Festival names** (`festivalName`):
   - **New Year.** `new_year` "ન્યૂ યર" for 1 January. નવું વર્ષ / બેસતું વર્ષ is the Gujarati New Year after Diwali. That day is not in the festival list, but "નૂતન વર્ષાભિનંદન" cards fill Gujarati galleries, so the owner has to decide (languages_b19.md item 3).
   - **Makar Sankranti.** `makar_sankranti` "ઉત્તરાયણ". Should it be "ઉત્તરાયણ (મકરસંક્રાંતિ)"?
   - **Spelling.** `lohri` "લોહરી" or "લોહડી". `navratri` "નવરાત્રિ" or "નવરાત્રી".
   - **Eid.** `eid_al_fitr` "ઈદ-ઉલ-ફિત્ર" or the everyday "રમઝાન ઈદ" (8). `eid_al_adha`: see above.
   - **Christmas.** `christmas` "નાતાલ" or "ક્રિસમસ".
   - **Local names.** `mahavir_jayanti` "મહાવીર જયંતી": many Jain families in Gujarat write "મહાવીર જન્મ કલ્યાણક". `janmashtami` "જન્માષ્ટમી": many in Saurashtra say "ગોકુળ આઠમ". `holi` "હોળી": cards in Gujarat often say "હોળી-ધુળેટી".
   - **Devotional words.** These are names of faith, so someone of each faith should read its own name.
8. **`shelfDevotional` "ભક્તિ" and `reasonDevotionalText` "ભક્તિના શબ્દો".** These are right in my reading. Confirm that ભક્તિ covers images of every faith, not only Hindu ones, and does not sound like a judgement.
9. **`shareLine` "…મારી ગેલેરીમાંથી હટાવી"** (languages_b19.md item 9). It goes to the relatives who sent the forwards. હટાવી is mild and does not claim a permanent delete. Check that it reads well after the number.
10. **`swipeUndo` "પહેલાં જેવું કરો".** It is kept apart from પાછી લાવો, which is right. Gujarati Android uses "પૂર્વવત્ કરો" (12 characters instead of 16), which is shorter but bookish.
11. **iPhone steps** (`binStepOpen`, `binStepFind`, `binStepSelect`, `binStepDelete`, `binStepRecover`). Check them against Apple's Gujarati labels on a real iPhone (languages_b19.md item 7).
12. **WhatsApp labels** (`sourceUntick`, `sourceGroupAndroid`, `sourceGroupIphone` and the other `source*` lines). Check them against WhatsApp in Gujarati. The lines write "WhatsApp માં" and "WhatsApp નાં" with a space, while the rest of the file joins the ending to the word ("{total}માંથી", "{date}ની"). Choose one way.
13. **`privacyTitle` "પ્રાઇવસી પૉલિસી".** This is what people say. Google's Gujarati pages say "ગોપનીયતા નીતિ". Pick the one the store listing will use.
14. **Items 6, 9, 32 and the two too-long festival names above** are marked in place.

## Count

Lines read: 238 (the 237 lines of `app_gu.arb`, with the 39 festival names read one by one, and the Gujarati tagline).

Lines listed: 63.

- 32 lines with a better line (31 app lines and the tagline).
- 1 line listed only for length (`howTitle`).
- 30 lines listed only for a native speaker to decide: `binTitle`, `reviewMove`, `swipeBin`, `scanOpenShelf`, `reviewHint`, `binHintPick`, `howChoose`, `videosHint`, `sourceAllTitle`, `sourceAll`, `proBadge`, `proOnce`, `proRestore`, `proBuy`, `doneProBody`, `doneProBodyVideos`, `shelfCopies`, `shelfDevotional`, `reasonDevotionalText`, `shareLine`, `swipeUndo`, the five `binStep*` lines, `sourceUntick`, `sourceGroupAndroid`, `sourceGroupIphone` and `privacyTitle`.

The other 175 read well as they are.

## What Track B did (B30, 25 December 2026)

Checked against the app after B29.

- **Changed as suggested:** 2 to 5, 8, 10 to 17 and 19 to 31, and the shorter `howTitle`. Item 5 keeps "અડકો", because the word for a tap is open.
- **No longer in the app:** 18. B29 took `scanOrder` out.
- **Waiting for a native speaker:** 1, 6, 9, 32, the short name for `eid_al_adha`, and everything under "Native speaker to decide". Item 7 waits too, because it is the same word as 6.
- **Not read by Track C:** the lines that came with B22b and B29: `scanCharging`, `scanStill`, `firstWaiting`, `firstReady`, `firstSee` and `doneGoesOn`.
- **Screen check:** passes at normal size, and at double text size on a phone 320 wide and on phones on their side (740 by 360 and 568 by 320).

## C22, 26 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Gujarati, and every change below should be read by one before Gujarati is offered.

I read the lines that came with B22b, B29 and B29b, the two "did not confirm" lines and `binUnconfirmed`, the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the heading of the first-win card at 1.7×, as the code clamps it), in the room each line really has: 248 points inside the first-win card, 200 on its button, 280 elsewhere. `scanOrder` is no longer on main: B29 took it out, so there is nothing to read. There is no Gujarati privacy policy yet (`apps/app/assets/privacy/` has only en, hi and mr), so the privacy screen shows the English sentence and there is nothing to read there either. Placeholders are unchanged.
No Gujarati word is wider than its space.

The worst problem is the count under the heading. The heading says "આપના ફોટામાં ફોરવર્ડ શોધી રહ્યા છીએ", so "કુલ 12,000 તસવીરો" right under it sounds like 12,000 forwards were found. The number is everything in the gallery.

1. **`scanCharging`**: fine.
2. **`scanStill`**: fine.
3. **`firstWaiting`**: fine.
4. **`firstReady`**: "આપની પહેલી {number} તસવીરો તૈયાર છે" → "પહેલી {number} તસવીરો મળી ગઈ". Why: "આપની પહેલી તસવીરો" sounds like his earliest pictures, and "તૈયાર" sounds like something was made; "મળી ગઈ" says the app found them. One line shorter at double size. **Native speaker to decide:** "મળી ગઈ" or "જોવા માટે તૈયાર છે".
5. **`firstSee`**: fine.
6. **`firstInAll`**: "કુલ {number} તસવીરો." → "ફોનમાં કુલ {number} તસવીરો છે." Why: under a heading about finding forwards, the bare count sounds like forwards found; "ફોનમાં" makes it the whole gallery. Same length on screen.
7. **`firstFromChats`**: "કુલ {number} તસવીરો, એમાંથી {chats} ચેટમાંથી." → "ફોનમાં કુલ {number} તસવીરો, એમાંથી {chats} ચેટમાંથી આવેલી." Why: the same as 6, and "ચેટમાંથી" alone needs "આવેલી" to be heard as "came from chats". One line longer (4 at double size), which can make the first-win card one line taller. **Native speaker to decide:** when a person let the app see only some photos, "ફોનમાં" says too much; "એપને કુલ {number} તસવીરો જોવાની છે" is exact in both cases.
8. **`doneGoesOn`**: fine. Read together with `scanCharging`, as the Done screen shows them, it is fine too.
9. **`someFailed`**: fine.
10. **`videosNotMoved`**: fine.
11. **`binUnconfirmed`**: fine.

Count: 3 of 11 changed (`firstReady`, `firstInAll`, `firstFromChats`).

**Track B, 26 December 2026:** every change above is in the app. When a person shares only some photos, the first card says no number, so "in the phone" is never too much. New and waiting for a native speaker: `reviewKeep`.

## C30, 27 December 2026: the new lines

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Gujarati, and every change below should be read by one before it ships.

I read the 59 lines that B40 to B48 added or changed in `app_en.arb` since 7508672 (`videosDetail` went away, so there is nothing to read there), the way a 55-year-old would hear them read aloud, against `app_en.arb` and the screen each one stands on. Widths were measured with the test fonts on a 320-wide phone at double text size (the year page's title at 1.7×, as the code clamps it), in the room I estimated for each line from the code: 280 points for a line across the screen, 248 inside a card, 224 in a row with an icon, 220 beside a switch, 240 for a button with an icon, 200 for the button beside a year, and 184 for the sentence on the year page, beside its drawing. The notice's own lines (`noticeChannel`, `noticeTitle`, `noticeBody`, `noticeBodyNone`) are drawn by the phone, so their width is not ours; `reviewTimes` and the lines on the shared picture shrink to fit by design. Placeholders are unchanged. There is no Gujarati privacy policy (`apps/app/assets/privacy/` has only en, hi and mr), so there is nothing to read there.

Nothing is wider than its space. The worst problem is the year's title, which keeps English word order. Next, "એપ આને ક્યારેય અડતી નથી" under the camera's photos is untrue since the app shows one of them after a clean (finding 6 in `safety3.md`), and in `whyScreenshot` "આને" is heard as "this one".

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
13. **`yearTitle`**: "ફોરવર્ડમાં આપનું {year}" → "{year}માં આપને આવેલા ફોરવર્ડ". Why: "ફોરવર્ડમાં આપનું 2026" is English word order and sounds translated; the new title says what is counted. Widest word 157 of 280 at 1.7×. **Native speaker to decide.**
14. **`yearTitleSoFar`**: "ફોરવર્ડમાં આપનું {year}, અત્યાર સુધી" → "{year}માં અત્યાર સુધી આપને આવેલા ફોરવર્ડ". The same.
15. **`yearMine`**: "ફોરવર્ડમાં મારું {year}" → "{year}માં મને આવેલા ફોરવર્ડ". On the shared picture. "My forwards" would sound like forwards I sent, and many of our people send them themselves; "came to me" says what is counted.
16. **`yearMineSoFar`**: "ફોરવર્ડમાં મારું {year}, અત્યાર સુધી" → "{year}માં અત્યાર સુધી મને આવેલા ફોરવર્ડ". The same.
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
34. **`whyScreenshot`**: "આ સ્ક્રીનશોટ છે. આને અમે ક્યારેય જાતે પસંદ કરતા નથી, કારણ કે કયો હજી કામનો છે એ આપ જ જાણો છો." → "આ સ્ક્રીનશોટ છે. આવા સ્ક્રીનશોટ અમે ક્યારેય જાતે પસંદ કરતા નથી, કારણ કે કયો હજી કામનો છે એ આપ જ જાણો છો.". Why: "આને" is heard as "this one", as if only this screenshot is never picked; the rule is for all of them.
35. **`firstFromChatsSize`**: fine.
36. **`spaceTitle`**: fine.
37. **`spaceIntro`**: fine.
38. **`spaceChats`**: fine.
39. **`spaceChatVideos`**: fine.
40. **`spaceScreenshots`**: fine.
41. **`spaceDownloads`**: fine.
42. **`spaceCamera`**: fine.
43. **`spaceCameraNote`**: "એપ આને ક્યારેય અડતી નથી." → "એપ આને ક્યારેય પસંદ કરતી નથી કે ખસેડતી નથી.". Why: since B44 the app looks at a few camera photos and shows one on Done (finding 6 in `docs/input/safety3.md`), so "never touches" is untrue; what stays true is that it never ticks or moves them.
44. **`spaceOther`**: fine.
45. **`spaceImages`**: fine.
46. **`spacePhotos`**: fine.
47. **`spaceVideos`**: fine.
48. **`reviewTimes`**: fine.
49. **`keptTitle`**: "આ ફોટો આપે રાખ્યો" → "આ ફોટો આપે સાચવીને રાખ્યો". Why: "આ ફોટો આપે રાખ્યો" reads as a plain fact; "સાચવીને" (with care) carries the warmth of "You kept this one". Two lines at double size, as now. **Native speaker to decide.**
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

Count: 7 of 59 app lines changed.

## C30 part 2, 27 December 2026

This reading does not replace a native speaker. It was done by Claude, not by someone who grew up speaking Gujarati, and every change below should be read by one before it ships.

New since 638f528 in this language: one line, `screenshotsNote`, at the top of the Screenshots page (B43, changed in #188 so that it says what the engine leaves out). Read aloud against `app_en.arb` ("We leave out payments, tickets, papers, chats and anything we are not sure about. We can still miss one, so please look before you choose."). Widths were not measured this time: the line wraps freely on its page and has no word longer than those already there. No placeholders.

1. **`screenshotsNote`**: "છતાં અમારાથી કોઈ રહી જાય, એટલે પસંદ કરતાં પહેલાં જોઈ લો." → "છતાં અમારાથી કોઈ રહી જઈ શકે, એટલે પસંદ કરતાં પહેલાં જોઈ લો." Why: without "શકે" the half sentence sounds like an unfinished "if one is left", not "one may still be missed". The first sentence is fine.

Count: 1 of 1 changed.
