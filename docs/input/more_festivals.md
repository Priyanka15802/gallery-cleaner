# C33 Days without a name of their own

Date: 27 December 2026. For the first update after the launch. Nothing here changes the app yet.

Files read: `CLAUDE.md`, `docs/PRODUCT.md`, `packages/engine/assets/rules/words.csv` (all 109 `other_day` rows), `festivals.csv`, `festival_dates.csv`, `packages/engine/lib/src/rules/normalise.dart` and `decision_rules.dart` (the parts on `other_day`), `docs/input/festivals_check.md`, `festivals.csv`, `festival_words.csv`, `words_notes.md`, `market.md`, and `apps/app/lib/l10n/app_*.arb` (`festivalName`).

## Short answer

- **The 20 days, in my order of how much they fill family groups:** Gandhi Jayanti, Children's Day, Akshaya Tritiya, Poila Baishakh (Bengali New Year), Tamil New Year (Puthandu), Ambedkar Jayanti, Vasant Panchami / Saraswati Puja, Gujarati New Year (Bestu Varas), Teej (Hariyali and Hartalika), Kali Puja, Sharad Purnima / Kojagiri / Kojagori Lakshmi Puja, Shivaji Jayanti, Mahalaya, Nag Panchami, Karthigai Deepam, Bathukamma, Maharashtra Day, Varalakshmi Vratam, Yoga Day, Valentine's Day.
- **Not in the word list at all:** Kali Puja, Karthigai Deepam, Bathukamma, Varalakshmi Vratam and Maharashtra Day. "Saraswati Puja" as a phrase is missing too. Only `saraswati`, `maa saraswati`, `सरस्वती`, `vasant panchami`, `basant panchami` and `बसंत पंचमी` are there, all under `devotional`. So those cards go to Devotional and are never ticked in advance.
- **Bhogi is not missing.** `bhogi`, `bhogi pongal` and `भोगी` are Pongal words in `festivals.csv`, and Pongal's window starts 5 days early, so Bhogi cards already land under Pongal.
- **Dates where the two sources disagree:**
  - Gujarati New Year 2026: 10 Nov per Drik (Ahmedabad) and the Gujarat list, 9 Nov per prokerala.
  - Poila Baishakh 2028: 14 Apr per Drik (Kolkata), 15 Apr per prokerala.
  - Bathukamma 2026, last day (Saddula): 18 Oct per the Telangana list, 19 Oct per Drik's Durgashtami.
  - Bathukamma 2027, first day: 29 Sep per Drik (Mahalaya Amavasya), 30 Sep per prokerala.
  - Varalakshmi Vratam 2026: 28 Aug per Drik and prokerala, 21 Aug per the Telangana list.

  Each of these rows below covers both dates. Three dates have only one outside source: Tamil New Year 2028, Bathukamma 2028's last day and Maharashtra Day 2028 (a fixed date).

## What the engine does with these days today

- `other_day` is the weakest topic. It is tried only after devotional, festival, birthday, good morning/night, a festival on the wrong day, quote and `god` (`decision_rules.dart`, around line 388). It sends the card to the Quotes shelf with `clear: false`, so the card is never sure enough to be ticked in advance. The app shows such a day as "Other festivals" because it has no `festivalKey`.
- The engine reads only Latin letters and Devanagari: `_word` in `normalise.dart` line 21 is `[a-z0-9|]+|[\u0900-\u0963\u0966-\u097f]+`. Bengali, Gujarati, Tamil and Telugu script on a card is invisible to it. A card that says only শুভ নববর্ষ or இனிய தமிழ்ப் புத்தாண்டு is not read at all. The spellings below are therefore split: Latin and Devanagari ones that work today, and other-script ones for when text recognition and `_word` cover those scripts.
- Giving a day its own row in `festivals.csv` and `festival_dates.csv` is what moves it out of "Other festivals". It then also needs a `festivalName` entry in the seven `app_*.arb` files (Track B).

## How I chose the 20, and how thin the evidence is

There is no public count of greeting images per day. The only published WhatsApp volumes are for New Year's Eve. For example, Indian users sent 20 billion messages on New Year's Eve 2017 ([YourStory](https://yourstory.com/2018/01/indian-whatsapp-20-bn-messages-new-year)). Google Trends cannot be read without a browser session that signs in, and Google's Year in Search India lists people and events, not greeting days. So the order is my judgement from three proxies. Treat it as a ranking of likelihood, not a measurement.

1. **The day is a holiday in a state or central list.** A day off means families have time to forward, and it signals that the day matters in that state. I used these lists:
   - West Bengal 2026 ([4188-F(P2)](https://wbxpress.com/holiday-list-west-bengal-government-employees-2026/)): Saraswati Puja, Bengali New Year, Ambedkar's birthday, Mahalaya, Lakshmi Puja and Kali Puja.
   - Telangana 2026 ([Siasat copy](https://www.siasat.com/list-of-general-optional-holidays-in-telangana-for-2026-3310481)) and 2027 ([Telangana Today](https://telanganatoday.com/here-is-the-government-holiday-list-for-2027)): Saddula Bathukamma (general holiday), Varalakshmi Vratham (optional), Ambedkar Jayanti and Gandhi Jayanti.
   - Gujarat 2026 ([Sakshi Post copy](https://www.sakshipost.com/news/education/gujarat-public-holidays-2026-state-governments-full-list-optional-public-holidays)): Vikram Samvat New Year on 10 Nov.
   - Maharashtra 2026 ([OneIndia copy](https://www.oneindia.com/mumbai/maharashtra-holiday-list-2026-a-total-of-24-holidays-in-the-year-7954886.html)): Shivaji Maharaj Jayanti, Ambedkar Jayanti, Maharashtra Din and Bali Pratipada.
   - Central restricted list 2027 ([DoPT, Dept of Posts copy](https://utilities.cept.gov.in/dop/pdfbind.ashx?id=15435)): Basant Panchami, Shivaji Jayanti, Meshadi (Tamil New Year), Vaisakhadi (Bengal) and Govardhan Puja.
2. **National and regional news sites publish yearly "wishes, images, WhatsApp status" pages for the day.** They write them because people search for them. I checked three of these:
   - Akshaya Tritiya 2026: [Free Press Journal](https://www.freepressjournal.in/lifestyle/happy-akshaya-tritiya-2026-25-wishes-messages-greetings-more-to-share-with-your-loved-ones).
   - Poila Baishakh 2026: [India TV](https://www.indiatvnews.com/lifestyle/events/poila-baisakh-wishes-images-messages-quotes-whatsapp-status-bengali-new-year-shubho-noboborsho-2026-2026-04-15-1037568).
   - Bathukamma: [LatestLY](https://www.latestly.com/lifestyle/festivals-events/happy-bathukamma-2024-wishes-and-hd-images-for-free-download-online-send-whatsapp-messages-wallpapers-and-greetings-to-celebrate-the-flower-festival-6305877.html) and [Telangana Today, 18 Oct 2026](https://telanganatoday.com/ktr-and-harish-rao-extend-saddula-bathukamma-greetings-to-telangana).

   For the other 17 I did not open such a page. Their place in the order rests on proxies 1 and 3.
3. **The word list already holds the day.** Earlier Track C work added most `other_day` rows after seeing such cards (`words_notes.md`). That says the cards exist, not how many there are.

Days I considered and left out are listed at the end.

## The 20 days

| # | key | region where it fills groups | holiday or other signal | in the engine today |
|---|---|---|---|---|
| 1 | `gandhi-jayanti` | All India | Gazetted everywhere | `other_day` (en, hi) |
| 2 | `childrens-day` | All India, through school parents' groups | School day | `other_day` (en, hi, hinglish) |
| 3 | `akshaya-tritiya` | North and West India, Odisha, Bengal; the gold-buying day in the South | Wishes pages every year | `other_day` (en, hi) |
| 4 | `poila-baishakh` | West Bengal, Tripura, Assam; Bengalis everywhere | West Bengal public holiday | `other_day` (en only) |
| 5 | `tamil-new-year` | Tamil Nadu, Puducherry | Tamil Nadu holiday (as listed by prokerala); central restricted (DoPT 2027) | `other_day` (en only) |
| 6 | `ambedkar-jayanti` | Maharashtra above all; nationwide | Holiday in all four state lists read | `other_day` (en, hi) |
| 7 | `vasant-panchami` | North India (Basant Panchami); Bengal, Bihar, Odisha, Assam (Saraswati Puja) | West Bengal holiday; central restricted | `devotional` only |
| 8 | `gujarati-new-year` | Gujarat; Gujaratis in Mumbai and everywhere | Gujarat holiday | `other_day` (en); its sayings sit under `new-year` |
| 9 | `teej` | Rajasthan, Haryana, UP, Bihar, MP (Hariyali); UP, Bihar, Jharkhand, Maharashtra (Hartalika) | Regional | `other_day` (en, hi) |
| 10 | `kali-puja` | West Bengal, Assam, Tripura, Odisha | West Bengal holiday | **missing** |
| 11 | `sharad-purnima` | Maharashtra (Kojagiri), Gujarat (Sharad Poonam), Bengal and Odisha (Lakshmi Puja) | West Bengal holiday (Lakshmi Puja) | `other_day` (en, hi) |
| 12 | `shivaji-jayanti` | Maharashtra | Maharashtra holiday; central restricted | `other_day` (en, hi) |
| 13 | `mahalaya` | West Bengal, Tripura, Assam | West Bengal holiday | `other_day` (`subho mahalaya` only) |
| 14 | `nag-panchami` | Maharashtra, Karnataka, UP, Bihar, MP | Regional | `other_day` (en, hi) |
| 15 | `karthigai-deepam` | Tamil Nadu (Karthika Deepam in Andhra Pradesh and Telangana) | Regional | **missing** |
| 16 | `bathukamma` | Telangana | Telangana general holiday | **missing** |
| 17 | `maharashtra-day` | Maharashtra (Gujarat Day is the same date) | Maharashtra holiday | **missing** |
| 18 | `varalakshmi-vratam` | Andhra Pradesh, Telangana, Karnataka, Tamil Nadu | Telangana optional holiday | **missing** |
| 19 | `yoga-day` | All India, through offices and schools | Government event | `other_day` (en, hi) |
| 20 | `valentines-day` | Urban, all regions; more friends' groups than family groups | None | `other_day` (en, hi) |

## Names in the app's seven languages

These are names for `festivalName` in `apps/app/lib/l10n/app_*.arb` (Track B). The key there is the festival key with `_` instead of `-`. The `hi` column is also `name_hi` in `festivals.csv`.

- I wrote the en, hi and mr names with confidence.
- The gu, bn, ta and te names should be checked by the language reviewers who wrote `gujarati.md`, `bengali.md`, `tamil.md` and `telugu.md`, especially for days that region does not celebrate (Teej in Tamil, Bathukamma in Bengali). There I transliterated the name rather than translating it.
- For `teej`, Marathi uses हरतालिका because Hartalika is the Teej that Maharashtra keeps.
- For `vasant-panchami`, Bengali uses সরস্বতী পূজা because that is what Bengali families call the day.

| # | key | en | hi | mr | gu | bn | ta | te |
|---|---|---|---|---|---|---|---|---|
| 1 | `gandhi-jayanti` | Gandhi Jayanti | गांधी जयंती | गांधी जयंती | ગાંધી જયંતી | গান্ধী জয়ন্তী | காந்தி ஜெயந்தி | గాంధీ జయంతి |
| 2 | `childrens-day` | Children's Day | बाल दिवस | बालदिन | બાળ દિવસ | শিশু দিবস | குழந்தைகள் தினம் | బాలల దినోత్సవం |
| 3 | `akshaya-tritiya` | Akshaya Tritiya | अक्षय तृतीया | अक्षय्य तृतीया | અખાત્રીજ | অক্ষয় তৃতীয়া | அட்சய திருதியை | అక్షయ తృతీయ |
| 4 | `poila-baishakh` | Bengali New Year | बंगाली नव वर्ष | बंगाली नववर्ष | બંગાળી નવું વર્ષ | পয়লা বৈশাখ | வங்காளப் புத்தாண்டு | బెంగాలీ నూతన సంవత్సరం |
| 5 | `tamil-new-year` | Tamil New Year | तमिल नव वर्ष | तमिळ नववर्ष | તમિલ નવું વર્ષ | তামিল নববর্ষ | தமிழ்ப் புத்தாண்டு | తమిళ నూతన సంవత్సరం |
| 6 | `ambedkar-jayanti` | Ambedkar Jayanti | अंबेडकर जयंती | आंबेडकर जयंती | આંબેડકર જયંતી | আম্বেদকর জয়ন্তী | அம்பேத்கர் ஜெயந்தி | అంబేద్కర్ జయంతి |
| 7 | `vasant-panchami` | Vasant Panchami | वसंत पंचमी | वसंत पंचमी | વસંત પંચમી | সরস্বতী পূজা | வசந்த பஞ்சமி | వసంత పంచమి |
| 8 | `gujarati-new-year` | Gujarati New Year | गुजराती नव वर्ष | गुजराती नववर्ष | બેસતું વર્ષ | গুজরাটি নববর্ষ | குஜராத்தி புத்தாண்டு | గుజరాతీ నూతన సంవత్సరం |
| 9 | `teej` | Teej | तीज | हरतालिका | તીજ | তীজ | தீஜ் | తీజ్ |
| 10 | `kali-puja` | Kali Puja | काली पूजा | काली पूजा | કાળી પૂજા | কালীপূজা | காளி பூஜை | కాళీ పూజ |
| 11 | `sharad-purnima` | Sharad Purnima | शरद पूर्णिमा | कोजागिरी पौर्णिमा | શરદ પૂનમ | কোজাগরী লক্ষ্মীপূজা | சரத் பூர்ணிமா | శరద్ పూర్ణిమ |
| 12 | `shivaji-jayanti` | Shivaji Jayanti | शिवाजी जयंती | शिवजयंती | શિવાજી જયંતી | শিবাজী জয়ন্তী | சிவாஜி ஜெயந்தி | శివాజీ జయంతి |
| 13 | `mahalaya` | Mahalaya | महालया | महालया | મહાલયા | মহালয়া | மகாளய அமாவாசை | మహాలయ అమావాస్య |
| 14 | `nag-panchami` | Nag Panchami | नाग पंचमी | नागपंचमी | નાગ પાંચમ | নাগ পঞ্চমী | நாக பஞ்சமி | నాగ పంచమి |
| 15 | `karthigai-deepam` | Karthigai Deepam | कार्तिगई दीपम | कार्तिगई दीपम | કાર્તિગઈ દીપમ | কার্তিগাই দীপম | கார்த்திகை தீபம் | కార్తీక దీపం |
| 16 | `bathukamma` | Bathukamma | बतुकम्मा | बतुकम्मा | બતુકમ્મા | বাতুকাম্মা | பதுகம்மா | బతుకమ్మ |
| 17 | `maharashtra-day` | Maharashtra Day | महाराष्ट्र दिवस | महाराष्ट्र दिन | મહારાષ્ટ્ર દિન | মহারাষ্ট্র দিবস | மகாராஷ்டிரா தினம் | మహారాష్ట్ర దినోత్సవం |
| 18 | `varalakshmi-vratam` | Varalakshmi Vratam | वरलक्ष्मी व्रत | वरलक्ष्मी व्रत | વરલક્ષ્મી વ્રત | বরলক্ষ্মী ব্রত | வரலட்சுமி விரதம் | వరలక్ష్మీ వ్రతం |
| 19 | `yoga-day` | Yoga Day | योग दिवस | योग दिन | યોગ દિવસ | যোগ দিবস | யோகா தினம் | యోగా దినోత్సవం |
| 20 | `valentines-day` | Valentine's Day | वैलेंटाइन डे | व्हॅलेंटाईन डे | વેલેન્ટાઇન ડે | ভ্যালেন্টাইনস ডে | காதலர் தினம் | ప్రేమికుల దినోత్సవం |

## How people write them on cards

The third column is what Track A can add now: words that are in neither `words.csv` nor `festivals.csv` for that day. The fourth column shows which spellings the engine already has and where. The last column shows how the day is written in the other scripts. The engine cannot read those yet. The `festivals.csv` row further down says which spellings are words, which are sayings and which are hints.

Typos and variants I included because they are common on cards:

- Missing or doubled letters: `bathukama`, `bathukkamma`, `akshaya tritya`, `nag panchmi`.
- Roman spellings of Bengali vowels: `noboborsho`, `nababarsha` and `nobo borsho` for নববর্ষ.
- Tamil `zh`, `z` and `l` for ழ: `vazhthukkal`, `vazthukal`, `valthukal`.
- Gujarati `bestu`, `besatu`, `varas` and `varsh`.

| # | key | Latin and Devanagari spellings (engine can read these) | already in the engine | other scripts on cards (engine cannot read yet) |
|---|---|---|---|---|
| 1 | `gandhi-jayanti` | gandhi jayanthi, mahatma gandhi jayanti, bapu jayanti, महात्मा गांधी जयंती, गांधी जयंती की, गांधी जयंतीच्या, 2 october, 2nd october, bapu, बापू, shastri jayanti, शास्त्री जयंती | gandhi jayanti (words.csv: other_day); गांधी जयंती (words.csv: other_day) | গান্ধী জয়ন্তীর শুভেচ্ছা; காந்தி ஜெயந்தி வாழ்த்துக்கள் |
| 2 | `childrens-day` | happy childrens day, baal diwas, bal din, baldin, बालदिन, बाल दिन, chacha nehru, चाचा नेहरू | childrens day (words.csv: other_day); children day (words.csv: other_day); bal diwas (words.csv: other_day); bal divas (words.csv: other_day); बाल दिवस (words.csv: other_day) | শিশু দিবসের শুভেচ্ছা; குழந்தைகள் தின வாழ்த்துக்கள்; బాలల దినోత్సవ శుభాకాంక్షలు |
| 3 | `akshaya-tritiya` | akshay tritiya, akshaya tritya, akshay tritiya ki, akha teej, akha trij, akshaya thiruthiyai, akshaya tritiyai, अक्षय्य तृतीया, अक्षय्य तृतीयेच्या, अक्षय तृतीया की, आखा तीज | akshaya tritiya (words.csv: other_day); अक्षय तृतीया (words.csv: other_day) | অক্ষয় তৃতীয়ার শুভেচ্ছা; અખાત્રીજની શુભકામના; அட்சய திருதியை வாழ்த்துக்கள்; అక్షయ తృతీయ శుభాకాంక్షలు |
| 4 | `poila-baishakh` | pohela baishakh, poila baisakh, poyla boishakh, subho nababarsha, shubho nababarsha, subho nobo borsho, shubho nobo borsho, bangla noboborsho, पोइला बैसाख, पोइला बोइशाख, बंगाली नव वर्ष, बंगाली नववर्ष, boishakh, baishakh | poila baishakh (words.csv: other_day); poila boishakh (words.csv: other_day); pohela boishakh (words.csv: other_day); subho noboborsho (words.csv: other_day); shubho noboborsho (words.csv: other_day); bengali new year (words.csv: other_day); noboborsho (festivals.csv: new-year hints); nababarsha (festivals.csv: new-year hints) | শুভ নববর্ষ; শুভ নববর্ষ ১৪৩৩; পয়লা বৈশাখের শুভেচ্ছা; Subho Noboborsho 1433 |
| 5 | `tamil-new-year` | tamil puthandu, puthandu vazhthukkal, puthandu vazthukal, puthandu valthukal, iniya tamil puthandu, varusha pirappu, chithirai thirunal, तमिल नव वर्ष, तमिल नववर्ष, पुथांडु, chithirai | tamil new year (words.csv: other_day); puthandu (words.csv: other_day, festivals.csv: new-year hints) | இனிய தமிழ்ப் புத்தாண்டு நல்வாழ்த்துக்கள்; தமிழ் புத்தாண்டு வாழ்த்துக்கள்; சித்திரை திருநாள் வாழ்த்துக்கள் |
| 6 | `ambedkar-jayanti` | ambedkar jayanthi, bhim jayanti, babasaheb ambedkar jayanti, dr ambedkar jayanti, भीम जयंती, आंबेडकर जयंतीच्या, भीमजयंती, jai bhim, जय भीम, babasaheb, बाबासाहेब | ambedkar jayanti (words.csv: other_day); अंबेडकर जयंती (words.csv: other_day); आंबेडकर जयंती (words.csv: other_day) | জয় ভীম; ஜெய் பீம்; జై భీమ్ |
| 7 | `vasant-panchami` | basant panchmi, vasant panchmi, saraswati puja, saraswati pooja, saraswati pujo, sarswati puja, sri panchami, shree panchami, वसंत पंचमी, सरस्वती पूजा, श्री पंचमी | vasant panchami (words.csv: devotional); basant panchami (words.csv: devotional); बसंत पंचमी (words.csv: devotional) | শুভ সরস্বতী পূজা; সরস্বতী পূজার শুভেচ্ছা; వసంత పంచమి శుభాకాంక్షలు |
| 8 | `gujarati-new-year` | bestu varsh, besatu varsh, besatu varas, nutan varsh abhinandan, गुजराती नव वर्ष, labh pancham | gujarati new year (words.csv: other_day); bestu varas (words.csv: other_day); nutan varshabhinandan (festivals.csv: new-year sayings); saal mubarak (festivals.csv: new-year sayings); sal mubarak (festivals.csv: new-year sayings); नूतन वर्षाभिनंदन (festivals.csv: new-year sayings) | નૂતન વર્ષાભિનંદન; સાલ મુબારક; બેસતું વર્ષ; નવા વર્ષની શુભકામનાઓ; વિક્રમ સંવત ૨૦૮૩ |
| 9 | `teej` | haritalika teej, kajri teej, sawan teej, hartalika, haritalika, हरतालिका तीज, हरितालिका तीज, सावन तीज, हरतालिका, हरतालिकेच्या, sindhara, सिंधारा | teej (words.csv: other_day); hariyali teej (words.csv: other_day); hartalika teej (words.csv: other_day); kajari teej (words.csv: other_day); तीज (words.csv: other_day); हरियाली तीज (words.csv: other_day); कजरी तीज (words.csv: other_day) | हरियाली तीज की हार्दिक शुभकामनाएं; हरतालिकेच्या हार्दिक शुभेच्छा |
| 10 | `kali-puja` | kali puja, kali pujo, kalipuja, kali pooja, shyama puja, shyama pujo, subho kali puja, shubho kali puja, काली पूजा, श्यामा पूजा | nothing | শুভ কালীপূজা; শুভ দীপাবলি; কালীপূজা ও দীপাবলির শুভেচ্ছা |
| 11 | `sharad-purnima` | sharad poornima, sharad poonam, sharad pournima, kojagiri purnima, kojagiri pournima, kojagari, kojagori lakshmi puja, kojagori laxmi puja, kojagari lakshmi puja, lokkhi puja, kumar purnima, शरद पूनम, कोजागिरी, कोजागिरी पौर्णिमा, कोजागिरी पौर्णिमेच्या, कोजागरी | sharad purnima (words.csv: other_day); kojagiri (words.csv: other_day); शरद पूर्णिमा (words.csv: other_day) | শুভ কোজাগরী লক্ষ্মীপূজা; লক্ষ্মীপূজার শুভেচ্ছা; શરદ પૂનમની શુભકામના |
| 12 | `shivaji-jayanti` | shiv jayanti, shivjayanti, shivaji maharaj jayanti, chhatrapati shivaji maharaj jayanti, shivaji jayanthi, शिवजयंती, शिव जयंती, शिवजयंतीच्या, शिवाजी महाराज जयंती, छत्रपती शिवाजी महाराज जयंती, jai bhavani jai shivaji, जय भवानी जय शिवाजी, shivray, शिवराय | shivaji jayanti (words.csv: other_day); शिवाजी जयंती (words.csv: other_day) | शिवजयंतीच्या हार्दिक शुभेच्छा; जय भवानी जय शिवाजी |
| 13 | `mahalaya` | mahalaya, shubho mahalaya, mohalaya, subho mohalaya, mahalaya amavasya, महालया, devi paksha, debipokkho | subho mahalaya (words.csv: other_day) | শুভ মহালয়া; মহালয়ার শুভেচ্ছা; যা দেবী সর্বভূতেষু |
| 14 | `nag-panchami` | naag panchami, nagpanchami, nag panchmi, nag pancham, garuda panchami, नागपंचमी, नागपंचमीच्या | nag panchami (words.csv: other_day); नाग पंचमी (words.csv: other_day) | નાગ પાંચમની શુભકામના; నాగ పంచమి శుభాకాంక్షలు |
| 15 | `karthigai-deepam` | karthigai deepam, karthikai deepam, karthigai deepam vazhthukkal, karthigai deepa, karthigai dheepam, kartigai deepam, thiruvannamalai deepam, कार्तिगई दीपम | nothing | கார்த்திகை தீபம் வாழ்த்துக்கள்; இனிய கார்த்திகை தீபத் திருநாள் நல்வாழ்த்துக்கள் |
| 16 | `bathukamma` | bathukamma, batukamma, bathukkamma, bathukama, saddula bathukamma, engili pula bathukamma, engili poola bathukamma, बतुकम्मा, बथुकम्मा, gauramma | nothing | బతుకమ్మ శుభాకాంక్షలు; సద్దుల బతుకమ్మ శుభాకాంక్షలు; ఎంగిలి పూల బతుకమ్మ |
| 17 | `maharashtra-day` | maharashtra din, maharashtra day, maharashtra divas, maharashtra diwas, maharashtra dinachya, महाराष्ट्र दिन, महाराष्ट्र दिनाच्या, महाराष्ट्र दिवस, महाराष्ट्र स्थापना दिवस, जय जय महाराष्ट्र माझा, jai jai maharashtra maza | nothing | महाराष्ट्र दिनाच्या हार्दिक शुभेच्छा; જય જય ગરવી ગુજરાત (for Gujarat Day) |
| 18 | `varalakshmi-vratam` | varalakshmi vratham, varalakshmi vratam, varalakshmi vrat, varalakshmi pooja, varalakshmi puja, varalaxmi vratham, vara lakshmi vratham, varamahalakshmi, vara mahalakshmi, वरलक्ष्मी व्रत, sravana sukravaram, shravana shukravara | nothing | వరలక్ష్మీ వ్రతం శుభాకాంక్షలు; வரலட்சுமி விரதம் வாழ்த்துக்கள் |
| 19 | `yoga-day` | international yoga day, international day of yoga, world yoga day, yog diwas, yog divas, yoga diwas, अंतरराष्ट्रीय योग दिवस, योग दिन, आंतरराष्ट्रीय योग दिन | yoga day (words.csv: other_day); योग दिवस (words.csv: other_day) | আন্তর্জাতিক যোগ দিবস; சர்வதேச யோகா தினம் |
| 20 | `valentines-day` | happy valentines day, valentine week, hug day, kiss day, वैलेंटाइन डे, वैलेंटाइन्स डे | valentines day (words.csv: other_day); valentine day (words.csv: other_day); rose day (words.csv: other_day); propose day (words.csv: other_day); chocolate day (words.csv: other_day); teddy day (words.csv: other_day); promise day (words.csv: other_day); वेलेंटाइन डे (words.csv: other_day) | காதலர் தின வாழ்த்துக்கள்; ప్రేమికుల దినోత్సవ శుభాకాంక్షలు |

Notes on the spellings:

- **`saal mubarak`, `sal mubarak`, `nutan varshabhinandan` and `नूतन वर्षाभिनंदन` are sayings of `new-year` today.** On Bestu Varas in November, a Gujarati card that says only "Saal Mubarak" is read as New Year on the wrong day. These phrases belong to the Gujarati New Year: "Saal Mubarak" is also said on Parsi Navroz, but almost never on 1 January. **Recommendation:** move them from `new-year` to `gujarati-new-year`. Keep `nutan varsh` and `nav varsh` under `new-year`, because Hindi cards use them on 1 January too. I left `vikram samvat` out, because it is already a `gudi-padwa` word.
- **`puthandu`, `noboborsho` and `nababarsha` are hints of `new-year` today.** I give them as hints of the regional new years too. "Iniya puthandu nalvazhthukkal" is used on both 1 January and 14 April, so `puthandu` alone should stay a hint, never a word. `tamil puthandu`, `varusha pirappu` and `chithirai thirunal` are safe words.
- **`lakshmi puja` and `laxmi puja` on their own are left out on purpose.** In the North, Lakshmi Puja is Diwali night, so the plain phrase would pull Diwali cards to Sharad Purnima. Only `kojagori lakshmi puja`, `kojagari lakshmi puja` and `lokkhi puja` are given.
- **Bengali Diwali cards say "Shubho Dipaboli" (শুভ দীপাবলি).** That is a Diwali spelling, not a Kali Puja one. `dipaboli`, `subho dipaboli` and `dipanwita` should go to `diwali` (not in the rows below).
- **For `vasant-panchami` to become a festival, `vasant panchami`, `basant panchami` and `बसंत पंचमी` must leave `devotional`.** While they are `devotional`, the card is guarded and the festival topic never runs. `saraswati`, `maa saraswati` and `सरस्वती` should stay devotional. Whether "Saraswati Puja" is a festival or devotional is a product choice. The PRODUCT.md rule never to tick a devotional item in advance still holds for images of the goddess herself.
- **`jai bhim` and `jai bhavani jai shivaji` are given as sayings.** "Jai" followed by an unknown word reads as a holy name (`words_notes.md`), so these must be in a list.
- **Every new word of 6 letters or more changes what ordinary words get repaired into** (`words_notes.md`, "Repair"). I could not run the engine here. Track A should run `flutter test` in `packages/engine`, and the repair check, after adding these rows.

## Dates 2026 to 2028, two sources each

How I read the sources:

- Drik Panchang pages were read in a browser with the city set (New Delhi, Kolkata, Chennai or Ahmedabad). The plain page fetcher got Drik pages set to Lancaster, California, which shifted several lunar dates by a day, so I did not use those.
- prokerala.com festival pages each have a 2020–2029 table (Chennai for Karthigai Deepam).
- timeanddate.com was read in a browser.
- The government lists are linked above.

The task asked for 2026 to 2028. The existing keys in `festival_dates.csv` go back to 2023 so that old images get a year, so Track A will want 2023 to 2025 for these keys too. I did not check those years.

As in C2, a date counts as checked only when two outside sources give the same day. Fixed-date days count "fixed date" as one source, as `festival_dates.csv` already does for Christmas.

| key | year | start | end | source 1 | source 2 | note |
|---|---|---|---|---|---|---|
| `gandhi-jayanti` | 2026 | 2026-10-02 | 2026-10-02 | fixed date | West Bengal, Gujarat, Telangana, Maharashtra lists 2026 |  |
| `gandhi-jayanti` | 2027 | 2027-10-02 | 2027-10-02 | fixed date | DoPT 2027 list |  |
| `gandhi-jayanti` | 2028 | 2028-10-02 | 2028-10-02 | fixed date | timeanddate.com |  |
| `childrens-day` | 2026 | 2026-11-14 | 2026-11-14 | fixed date | NCPCR letter on pib.gov.in |  |
| `childrens-day` | 2027 | 2027-11-14 | 2027-11-14 | fixed date | NCPCR letter on pib.gov.in |  |
| `childrens-day` | 2028 | 2028-11-14 | 2028-11-14 | fixed date | NCPCR letter on pib.gov.in |  |
| `akshaya-tritiya` | 2026 | 2026-04-19 | 2026-04-19 | drikpanchang.com | prokerala.com |  |
| `akshaya-tritiya` | 2027 | 2027-05-09 | 2027-05-09 | drikpanchang.com | prokerala.com |  |
| `akshaya-tritiya` | 2028 | 2028-04-27 | 2028-04-27 | drikpanchang.com | prokerala.com |  |
| `poila-baishakh` | 2026 | 2026-04-15 | 2026-04-15 | drikpanchang.com, Kolkata | West Bengal list 4188-F(P2) | prokerala.com agrees |
| `poila-baishakh` | 2027 | 2027-04-15 | 2027-04-15 | drikpanchang.com, Kolkata | prokerala.com | DoPT 2027 list (Vaisakhadi, Bengal) agrees |
| `poila-baishakh` | 2028 | 2028-04-14 | 2028-04-15 | drikpanchang.com, Kolkata | prokerala.com | sources disagree: Drik 14 Apr, prokerala 15 Apr; span covers both |
| `tamil-new-year` | 2026 | 2026-04-14 | 2026-04-14 | prokerala.com, Tamil Nadu | drikpanchang.com (Mesha Sankranti) |  |
| `tamil-new-year` | 2027 | 2027-04-14 | 2027-04-14 | drikpanchang.com, Chennai | prokerala.com, Tamil Nadu | DoPT 2027 list (Meshadi) agrees |
| `tamil-new-year` | 2028 | 2028-04-14 | 2028-04-14 | drikpanchang.com, Chennai | — | one source only; Drik New Delhi has Mesha Sankranti on 13 Apr, so check again in 2027 |
| `ambedkar-jayanti` | 2026 | 2026-04-14 | 2026-04-14 | fixed date | West Bengal, Gujarat, Telangana, Maharashtra lists 2026 |  |
| `ambedkar-jayanti` | 2027 | 2027-04-14 | 2027-04-14 | fixed date | Telangana list 2027 |  |
| `ambedkar-jayanti` | 2028 | 2028-04-14 | 2028-04-14 | fixed date | timeanddate.com |  |
| `vasant-panchami` | 2026 | 2026-01-23 | 2026-01-23 | drikpanchang.com | timeanddate.com | West Bengal list (Saraswati Puja) agrees |
| `vasant-panchami` | 2027 | 2027-02-11 | 2027-02-11 | drikpanchang.com | timeanddate.com | DoPT 2027 list agrees |
| `vasant-panchami` | 2028 | 2028-01-31 | 2028-01-31 | drikpanchang.com | timeanddate.com |  |
| `gujarati-new-year` | 2026 | 2026-11-10 | 2026-11-10 | drikpanchang.com, Ahmedabad | Gujarat list 2026 | prokerala.com says 2026-11-09 |
| `gujarati-new-year` | 2027 | 2027-10-30 | 2027-10-30 | drikpanchang.com (Govardhan Puja, New Delhi) | prokerala.com | DoPT 2027 list (Govardhan Puja) agrees |
| `gujarati-new-year` | 2028 | 2028-10-18 | 2028-10-18 | drikpanchang.com (Govardhan Puja, New Delhi) | prokerala.com |  |
| `teej` | 2026 | 2026-08-15 | 2026-08-15 | drikpanchang.com | prokerala.com | Hariyali Teej |
| `teej` | 2026 | 2026-09-14 | 2026-09-14 | drikpanchang.com | prokerala.com | Hartalika Teej |
| `teej` | 2027 | 2027-08-04 | 2027-08-04 | drikpanchang.com | prokerala.com | Hariyali Teej |
| `teej` | 2027 | 2027-09-03 | 2027-09-03 | drikpanchang.com | prokerala.com | Hartalika Teej |
| `teej` | 2028 | 2028-07-24 | 2028-07-24 | drikpanchang.com | prokerala.com | Hariyali Teej |
| `teej` | 2028 | 2028-08-22 | 2028-08-22 | drikpanchang.com | prokerala.com | Hartalika Teej |
| `kali-puja` | 2026 | 2026-11-08 | 2026-11-08 | drikpanchang.com, Kolkata | prokerala.com | West Bengal list agrees |
| `kali-puja` | 2027 | 2027-10-28 | 2027-10-28 | drikpanchang.com, Kolkata | prokerala.com | one day before Diwali (29 Oct) this year |
| `kali-puja` | 2028 | 2028-10-17 | 2028-10-17 | drikpanchang.com, Kolkata | prokerala.com |  |
| `sharad-purnima` | 2026 | 2026-10-25 | 2026-10-25 | drikpanchang.com | prokerala.com | West Bengal list (Lakshmi Puja) agrees |
| `sharad-purnima` | 2027 | 2027-10-14 | 2027-10-14 | drikpanchang.com | prokerala.com |  |
| `sharad-purnima` | 2028 | 2028-10-02 | 2028-10-02 | drikpanchang.com | prokerala.com | same day as Gandhi Jayanti |
| `shivaji-jayanti` | 2026 | 2026-02-19 | 2026-02-19 | fixed date | Maharashtra list 2026 | many families also keep the tithi date (2026-03-06 on Drik) |
| `shivaji-jayanti` | 2027 | 2027-02-19 | 2027-02-19 | fixed date | DoPT 2027 list |  |
| `shivaji-jayanti` | 2028 | 2028-02-19 | 2028-02-19 | fixed date | timeanddate.com |  |
| `mahalaya` | 2026 | 2026-10-10 | 2026-10-10 | drikpanchang.com, Kolkata | prokerala.com | West Bengal list agrees |
| `mahalaya` | 2027 | 2027-09-29 | 2027-09-29 | drikpanchang.com, Kolkata | prokerala.com |  |
| `mahalaya` | 2028 | 2028-09-18 | 2028-09-18 | drikpanchang.com, Kolkata | prokerala.com |  |
| `nag-panchami` | 2026 | 2026-08-17 | 2026-08-17 | drikpanchang.com | prokerala.com | Gujarat Nag Pancham 2026-09-01 (Drik, one source) |
| `nag-panchami` | 2027 | 2027-08-06 | 2027-08-06 | drikpanchang.com | prokerala.com | Gujarat Nag Pancham 2027-08-22 (Drik, one source) |
| `nag-panchami` | 2028 | 2028-07-26 | 2028-07-26 | drikpanchang.com | prokerala.com | Gujarat Nag Pancham 2028-08-10 (Drik, one source) |
| `karthigai-deepam` | 2026 | 2026-11-24 | 2026-11-24 | drikpanchang.com, Chennai | prokerala.com, Chennai |  |
| `karthigai-deepam` | 2027 | 2027-12-11 | 2027-12-11 | drikpanchang.com, Chennai | prokerala.com, Chennai | not Kartika Purnima this year (14 Nov) |
| `karthigai-deepam` | 2028 | 2028-12-01 | 2028-12-01 | drikpanchang.com, Chennai | prokerala.com, Chennai |  |
| `bathukamma` | 2026 | 2026-10-10 | 2026-10-18 | prokerala.com (start) and Telangana list 2026 (end) | drikpanchang.com (Mahalaya, Durgashtami) | end disagrees: Telangana says Saddula 18 Oct, Drik Durgashtami 19 Oct (New Delhi) |
| `bathukamma` | 2027 | 2027-09-29 | 2027-10-07 | drikpanchang.com (Mahalaya, Durgashtami) | Telangana list 2027 (end) | start disagrees: prokerala.com says 30 Sep |
| `bathukamma` | 2028 | 2028-09-18 | 2028-09-26 | drikpanchang.com (Mahalaya, Durgashtami) | prokerala.com (start) | end from one source only |
| `maharashtra-day` | 2026 | 2026-05-01 | 2026-05-01 | fixed date | Maharashtra list 2026 |  |
| `maharashtra-day` | 2027 | 2027-05-01 | 2027-05-01 | fixed date | Maharashtra notice of 21 Dec 2026 (names the day) |  |
| `maharashtra-day` | 2028 | 2028-05-01 | 2028-05-01 | fixed date | — | fixed date only |
| `varalakshmi-vratam` | 2026 | 2026-08-21 | 2026-08-28 | Telangana list 2026 (21 Aug) | drikpanchang.com, prokerala.com (28 Aug) | sources disagree; span covers both Fridays |
| `varalakshmi-vratam` | 2027 | 2027-08-13 | 2027-08-13 | drikpanchang.com | prokerala.com | Telangana list 2027 agrees |
| `varalakshmi-vratam` | 2028 | 2028-08-04 | 2028-08-04 | drikpanchang.com | prokerala.com |  |
| `yoga-day` | 2026 | 2026-06-21 | 2026-06-21 | fixed date | drikpanchang.com (Indian calendar) | UN resolution 69/131 sets 21 June |
| `yoga-day` | 2027 | 2027-06-21 | 2027-06-21 | fixed date | UN (un.org observances) |  |
| `yoga-day` | 2028 | 2028-06-21 | 2028-06-21 | fixed date | UN (un.org observances) |  |
| `valentines-day` | 2026 | 2026-02-14 | 2026-02-14 | fixed date | drikpanchang.com (Indian calendar) |  |
| `valentines-day` | 2027 | 2027-02-14 | 2027-02-14 | fixed date | timeanddate.com |  |
| `valentines-day` | 2028 | 2028-02-14 | 2028-02-14 | fixed date | timeanddate.com |  |

What each key's start and end mean:

| key | start and end |
|---|---|
| `bathukamma` | Engili Pula (Mahalaya Amavasya) to Saddula Bathukamma (Durgashtami) |
| `teej` | Two rows a year, like `navratri`: Hariyali, then Hartalika. Kajari Teej (Drik: 2026-08-31, 2027-08-20, 2028-08-08) is left out because only one source gives it. |
| `nag-panchami` | The Shravan Shukla Panchami date kept in most states. Gujarat and Bengal keep Nag Pancham 15 days later (the note gives Drik's date). |
| `gujarati-new-year` | Kartak Sud Padvo, the day after Diwali night (sometimes two days after) |
| `kali-puja` | The night of Kartik Amavasya in Kolkata. In 2027 it is a day before Delhi's Diwali. |
| `varalakshmi-vratam` 2026 | A span from 21 to 28 August, because the sources pick different Fridays |

## Rows to paste

### `festival_dates.csv`

```csv
festival,start,end,source_1,source_2,note
akshaya-tritiya,2026-04-19,2026-04-19,drikpanchang.com,prokerala.com,
akshaya-tritiya,2027-05-09,2027-05-09,drikpanchang.com,prokerala.com,
akshaya-tritiya,2028-04-27,2028-04-27,drikpanchang.com,prokerala.com,
ambedkar-jayanti,2026-04-14,2026-04-14,fixed date,"West Bengal, Gujarat, Telangana, Maharashtra lists 2026",
ambedkar-jayanti,2027-04-14,2027-04-14,fixed date,Telangana list 2027,
ambedkar-jayanti,2028-04-14,2028-04-14,fixed date,timeanddate.com,
bathukamma,2026-10-10,2026-10-18,prokerala.com (start) and Telangana list 2026 (end),"drikpanchang.com (Mahalaya, Durgashtami)","end disagrees: Telangana says Saddula 18 Oct, Drik Durgashtami 19 Oct (New Delhi)"
bathukamma,2027-09-29,2027-10-07,"drikpanchang.com (Mahalaya, Durgashtami)",Telangana list 2027 (end),start disagrees: prokerala.com says 30 Sep
bathukamma,2028-09-18,2028-09-26,"drikpanchang.com (Mahalaya, Durgashtami)",prokerala.com (start),end from one source only
childrens-day,2026-11-14,2026-11-14,fixed date,NCPCR letter on pib.gov.in,
childrens-day,2027-11-14,2027-11-14,fixed date,NCPCR letter on pib.gov.in,
childrens-day,2028-11-14,2028-11-14,fixed date,NCPCR letter on pib.gov.in,
gandhi-jayanti,2026-10-02,2026-10-02,fixed date,"West Bengal, Gujarat, Telangana, Maharashtra lists 2026",
gandhi-jayanti,2027-10-02,2027-10-02,fixed date,DoPT 2027 list,
gandhi-jayanti,2028-10-02,2028-10-02,fixed date,timeanddate.com,
gujarati-new-year,2026-11-10,2026-11-10,"drikpanchang.com, Ahmedabad",Gujarat list 2026,prokerala.com says 2026-11-09
gujarati-new-year,2027-10-30,2027-10-30,"drikpanchang.com (Govardhan Puja, New Delhi)",prokerala.com,DoPT 2027 list (Govardhan Puja) agrees
gujarati-new-year,2028-10-18,2028-10-18,"drikpanchang.com (Govardhan Puja, New Delhi)",prokerala.com,
kali-puja,2026-11-08,2026-11-08,"drikpanchang.com, Kolkata",prokerala.com,West Bengal list agrees
kali-puja,2027-10-28,2027-10-28,"drikpanchang.com, Kolkata",prokerala.com,one day before Diwali (29 Oct) this year
kali-puja,2028-10-17,2028-10-17,"drikpanchang.com, Kolkata",prokerala.com,
karthigai-deepam,2026-11-24,2026-11-24,"drikpanchang.com, Chennai","prokerala.com, Chennai",
karthigai-deepam,2027-12-11,2027-12-11,"drikpanchang.com, Chennai","prokerala.com, Chennai",not Kartika Purnima this year (14 Nov)
karthigai-deepam,2028-12-01,2028-12-01,"drikpanchang.com, Chennai","prokerala.com, Chennai",
mahalaya,2026-10-10,2026-10-10,"drikpanchang.com, Kolkata",prokerala.com,West Bengal list agrees
mahalaya,2027-09-29,2027-09-29,"drikpanchang.com, Kolkata",prokerala.com,
mahalaya,2028-09-18,2028-09-18,"drikpanchang.com, Kolkata",prokerala.com,
maharashtra-day,2026-05-01,2026-05-01,fixed date,Maharashtra list 2026,
maharashtra-day,2027-05-01,2027-05-01,fixed date,Maharashtra notice of 21 Dec 2026 (names the day),
maharashtra-day,2028-05-01,2028-05-01,fixed date,,fixed date only
nag-panchami,2026-08-17,2026-08-17,drikpanchang.com,prokerala.com,"Gujarat Nag Pancham 2026-09-01 (Drik, one source)"
nag-panchami,2027-08-06,2027-08-06,drikpanchang.com,prokerala.com,"Gujarat Nag Pancham 2027-08-22 (Drik, one source)"
nag-panchami,2028-07-26,2028-07-26,drikpanchang.com,prokerala.com,"Gujarat Nag Pancham 2028-08-10 (Drik, one source)"
poila-baishakh,2026-04-15,2026-04-15,"drikpanchang.com, Kolkata",West Bengal list 4188-F(P2),prokerala.com agrees
poila-baishakh,2027-04-15,2027-04-15,"drikpanchang.com, Kolkata",prokerala.com,"DoPT 2027 list (Vaisakhadi, Bengal) agrees"
poila-baishakh,2028-04-14,2028-04-15,"drikpanchang.com, Kolkata",prokerala.com,"sources disagree: Drik 14 Apr, prokerala 15 Apr; span covers both"
sharad-purnima,2026-10-25,2026-10-25,drikpanchang.com,prokerala.com,West Bengal list (Lakshmi Puja) agrees
sharad-purnima,2027-10-14,2027-10-14,drikpanchang.com,prokerala.com,
sharad-purnima,2028-10-02,2028-10-02,drikpanchang.com,prokerala.com,same day as Gandhi Jayanti
shivaji-jayanti,2026-02-19,2026-02-19,fixed date,Maharashtra list 2026,many families also keep the tithi date (2026-03-06 on Drik)
shivaji-jayanti,2027-02-19,2027-02-19,fixed date,DoPT 2027 list,
shivaji-jayanti,2028-02-19,2028-02-19,fixed date,timeanddate.com,
tamil-new-year,2026-04-14,2026-04-14,"prokerala.com, Tamil Nadu",drikpanchang.com (Mesha Sankranti),
tamil-new-year,2027-04-14,2027-04-14,"drikpanchang.com, Chennai","prokerala.com, Tamil Nadu",DoPT 2027 list (Meshadi) agrees
tamil-new-year,2028-04-14,2028-04-14,"drikpanchang.com, Chennai",,"one source only; Drik New Delhi has Mesha Sankranti on 13 Apr, so check again in 2027"
teej,2026-08-15,2026-08-15,drikpanchang.com,prokerala.com,Hariyali Teej
teej,2026-09-14,2026-09-14,drikpanchang.com,prokerala.com,Hartalika Teej
teej,2027-08-04,2027-08-04,drikpanchang.com,prokerala.com,Hariyali Teej
teej,2027-09-03,2027-09-03,drikpanchang.com,prokerala.com,Hartalika Teej
teej,2028-07-24,2028-07-24,drikpanchang.com,prokerala.com,Hariyali Teej
teej,2028-08-22,2028-08-22,drikpanchang.com,prokerala.com,Hartalika Teej
valentines-day,2026-02-14,2026-02-14,fixed date,drikpanchang.com (Indian calendar),
valentines-day,2027-02-14,2027-02-14,fixed date,timeanddate.com,
valentines-day,2028-02-14,2028-02-14,fixed date,timeanddate.com,
varalakshmi-vratam,2026-08-21,2026-08-28,Telangana list 2026 (21 Aug),"drikpanchang.com, prokerala.com (28 Aug)",sources disagree; span covers both Fridays
varalakshmi-vratam,2027-08-13,2027-08-13,drikpanchang.com,prokerala.com,Telangana list 2027 agrees
varalakshmi-vratam,2028-08-04,2028-08-04,drikpanchang.com,prokerala.com,
vasant-panchami,2026-01-23,2026-01-23,drikpanchang.com,timeanddate.com,West Bengal list (Saraswati Puja) agrees
vasant-panchami,2027-02-11,2027-02-11,drikpanchang.com,timeanddate.com,DoPT 2027 list agrees
vasant-panchami,2028-01-31,2028-01-31,drikpanchang.com,timeanddate.com,
yoga-day,2026-06-21,2026-06-21,fixed date,drikpanchang.com (Indian calendar),UN resolution 69/131 sets 21 June
yoga-day,2027-06-21,2027-06-21,fixed date,UN (un.org observances),
yoga-day,2028-06-21,2028-06-21,fixed date,UN (un.org observances),
```

### `festivals.csv`

The `days_before` and `days_after` values follow the existing small days (Dhanteras 4/2, Karwa Chauth 4/3). Valentine's Day starts 7 days early, because Rose Day, Propose Day and the rest come in the week before.

```csv
festival,name_en,name_hi,days_before,days_after,words,sayings,hints
gandhi-jayanti,Gandhi Jayanti,गांधी जयंती,2,1,gandhi jayanti|gandhi jayanthi|mahatma gandhi jayanti|bapu jayanti|गांधी जयंती|महात्मा गांधी जयंती|गांधी जयंती की|गांधी जयंतीच्या,,2 october|2nd october|bapu|बापू|shastri jayanti|शास्त्री जयंती
childrens-day,Children's Day,बाल दिवस,2,1,childrens day|children day|happy childrens day|bal diwas|bal divas|baal diwas|bal din|baldin|बाल दिवस|बालदिन|बाल दिन,,chacha nehru|चाचा नेहरू
akshaya-tritiya,Akshaya Tritiya,अक्षय तृतीया,3,2,akshaya tritiya|akshay tritiya|akshaya tritya|akshay tritiya ki|akha teej|akha trij|akshaya thiruthiyai|akshaya tritiyai|अक्षय तृतीया|अक्षय्य तृतीया|अक्षय्य तृतीयेच्या|अक्षय तृतीया की|आखा तीज,,
poila-baishakh,Bengali New Year,बंगाली नव वर्ष,4,3,poila baishakh|poila boishakh|pohela boishakh|pohela baishakh|poila baisakh|poyla boishakh|subho noboborsho|shubho noboborsho|subho nababarsha|shubho nababarsha|subho nobo borsho|shubho nobo borsho|bengali new year|bangla noboborsho|पोइला बैसाख|पोइला बोइशाख|बंगाली नव वर्ष|बंगाली नववर्ष,,noboborsho|nababarsha|boishakh|baishakh
tamil-new-year,Tamil New Year,तमिल नव वर्ष,4,3,tamil new year|tamil puthandu|puthandu vazhthukkal|puthandu vazthukal|puthandu valthukal|iniya tamil puthandu|varusha pirappu|chithirai thirunal|तमिल नव वर्ष|तमिल नववर्ष|पुथांडु,,puthandu|chithirai
ambedkar-jayanti,Ambedkar Jayanti,अंबेडकर जयंती,2,1,ambedkar jayanti|ambedkar jayanthi|bhim jayanti|babasaheb ambedkar jayanti|dr ambedkar jayanti|अंबेडकर जयंती|आंबेडकर जयंती|भीम जयंती|आंबेडकर जयंतीच्या|भीमजयंती,jai bhim|जय भीम,babasaheb|बाबासाहेब
vasant-panchami,Vasant Panchami,वसंत पंचमी,3,2,vasant panchami|basant panchami|basant panchmi|vasant panchmi|saraswati puja|saraswati pooja|saraswati pujo|sarswati puja|sri panchami|shree panchami|वसंत पंचमी|बसंत पंचमी|सरस्वती पूजा|श्री पंचमी,,
gujarati-new-year,Gujarati New Year,गुजराती नव वर्ष,2,4,gujarati new year|bestu varas|bestu varsh|besatu varsh|besatu varas|nutan varsh abhinandan|nutan varshabhinandan|saal mubarak|sal mubarak|गुजराती नव वर्ष|नूतन वर्षाभिनंदन,,labh pancham
teej,Teej,तीज,3,2,teej|hariyali teej|hartalika teej|haritalika teej|kajari teej|kajri teej|sawan teej|hartalika|haritalika|तीज|हरियाली तीज|हरतालिका तीज|हरितालिका तीज|कजरी तीज|सावन तीज|हरतालिका|हरतालिकेच्या,,sindhara|सिंधारा
kali-puja,Kali Puja,काली पूजा,3,2,kali puja|kali pujo|kalipuja|kali pooja|shyama puja|shyama pujo|subho kali puja|shubho kali puja|काली पूजा|श्यामा पूजा,,
sharad-purnima,Sharad Purnima,शरद पूर्णिमा,2,2,sharad purnima|sharad poornima|sharad poonam|sharad pournima|kojagiri|kojagiri purnima|kojagiri pournima|kojagari|kojagori lakshmi puja|kojagori laxmi puja|kojagari lakshmi puja|lokkhi puja|kumar purnima|शरद पूर्णिमा|शरद पूनम|कोजागिरी|कोजागिरी पौर्णिमा|कोजागिरी पौर्णिमेच्या|कोजागरी,,
shivaji-jayanti,Shivaji Jayanti,शिवाजी जयंती,2,1,shivaji jayanti|shiv jayanti|shivjayanti|shivaji maharaj jayanti|chhatrapati shivaji maharaj jayanti|shivaji jayanthi|शिवाजी जयंती|शिवजयंती|शिव जयंती|शिवजयंतीच्या|शिवाजी महाराज जयंती|छत्रपती शिवाजी महाराज जयंती,jai bhavani jai shivaji|जय भवानी जय शिवाजी,shivray|शिवराय
mahalaya,Mahalaya,महालया,2,1,mahalaya|subho mahalaya|shubho mahalaya|mohalaya|subho mohalaya|mahalaya amavasya|महालया,,devi paksha|debipokkho
nag-panchami,Nag Panchami,नाग पंचमी,2,1,nag panchami|naag panchami|nagpanchami|nag panchmi|nag pancham|garuda panchami|नाग पंचमी|नागपंचमी|नागपंचमीच्या,,
karthigai-deepam,Karthigai Deepam,कार्तिगई दीपम,3,2,karthigai deepam|karthikai deepam|karthigai deepam vazhthukkal|karthigai deepa|karthigai dheepam|kartigai deepam|thiruvannamalai deepam|कार्तिगई दीपम,,
bathukamma,Bathukamma,बतुकम्मा,2,2,bathukamma|batukamma|bathukkamma|bathukama|saddula bathukamma|engili pula bathukamma|engili poola bathukamma|बतुकम्मा|बथुकम्मा,,gauramma
maharashtra-day,Maharashtra Day,महाराष्ट्र दिवस,2,1,maharashtra din|maharashtra day|maharashtra divas|maharashtra diwas|maharashtra dinachya|महाराष्ट्र दिन|महाराष्ट्र दिनाच्या|महाराष्ट्र दिवस|महाराष्ट्र स्थापना दिवस,जय जय महाराष्ट्र माझा|jai jai maharashtra maza,
varalakshmi-vratam,Varalakshmi Vratam,वरलक्ष्मी व्रत,2,1,varalakshmi vratham|varalakshmi vratam|varalakshmi vrat|varalakshmi pooja|varalakshmi puja|varalaxmi vratham|vara lakshmi vratham|varamahalakshmi|vara mahalakshmi|वरलक्ष्मी व्रत,,sravana sukravaram|shravana shukravara
yoga-day,Yoga Day,योग दिवस,2,1,yoga day|international yoga day|international day of yoga|world yoga day|yog diwas|yog divas|yoga diwas|योग दिवस|अंतरराष्ट्रीय योग दिवस|योग दिन|आंतरराष्ट्रीय योग दिन,,
valentines-day,Valentine's Day,वैलेंटाइन डे,7,1,valentines day|valentine day|happy valentines day|valentine week|rose day|propose day|chocolate day|teddy day|promise day|hug day|kiss day|वेलेंटाइन डे|वैलेंटाइन डे|वैलेंटाइन्स डे,,
```

When a day is promoted like this, its `other_day` rows in `words.csv` should go, so that the same phrase is not in two lists. These are the 47 rows: `gandhi jayanti`, `गांधी जयंती`, `childrens day`, `children day`, `bal diwas`, `bal divas`, `बाल दिवस`, `akshaya tritiya`, `अक्षय तृतीया`, `poila baishakh`, `poila boishakh`, `pohela boishakh`, `subho noboborsho`, `shubho noboborsho`, `bengali new year`, `tamil new year`, `puthandu`, `ambedkar jayanti`, `अंबेडकर जयंती`, `आंबेडकर जयंती`, `gujarati new year`, `bestu varas`, `teej`, `hariyali teej`, `hartalika teej`, `kajari teej`, `तीज`, `हरियाली तीज`, `कजरी तीज`, `sharad purnima`, `kojagiri`, `शरद पूर्णिमा`, `shivaji jayanti`, `शिवाजी जयंती`, `subho mahalaya`, `nag panchami`, `नाग पंचमी`, `yoga day`, `योग दिवस`, `valentines day`, `valentine day`, `rose day`, `propose day`, `chocolate day`, `teddy day`, `promise day`, `वेलेंटाइन डे`

### `words.csv`, if a day stays under "Other festivals" for now

If Track A adds only words first, these 184 rows are every new spelling above that is in no list yet. They have the same columns as `words.csv` and the heading `other_day`.

- Latin transliterations of Indian languages use `hinglish`, as `words_notes.md` does.
- Marathi forms use `mr`.
- The note says which day each row is for.

```csv
heading,language,phrase,note
other_day,hinglish,gandhi jayanthi,C33 gandhi-jayanti
other_day,hinglish,mahatma gandhi jayanti,C33 gandhi-jayanti
other_day,hinglish,bapu jayanti,C33 gandhi-jayanti
other_day,hi,महात्मा गांधी जयंती,C33 gandhi-jayanti
other_day,hi,गांधी जयंती की,C33 gandhi-jayanti
other_day,mr,गांधी जयंतीच्या,C33 gandhi-jayanti
other_day,en,happy childrens day,C33 childrens-day
other_day,hinglish,baal diwas,C33 childrens-day
other_day,hinglish,bal din,C33 childrens-day
other_day,hinglish,baldin,C33 childrens-day
other_day,mr,बालदिन,C33 childrens-day
other_day,mr,बाल दिन,C33 childrens-day
other_day,hinglish,akshay tritiya,C33 akshaya-tritiya
other_day,hinglish,akshaya tritya,C33 akshaya-tritiya
other_day,hinglish,akshay tritiya ki,C33 akshaya-tritiya
other_day,hinglish,akha teej,C33 akshaya-tritiya
other_day,hinglish,akha trij,C33 akshaya-tritiya
other_day,hinglish,akshaya thiruthiyai,C33 akshaya-tritiya
other_day,hinglish,akshaya tritiyai,C33 akshaya-tritiya
other_day,mr,अक्षय्य तृतीया,C33 akshaya-tritiya
other_day,mr,अक्षय्य तृतीयेच्या,C33 akshaya-tritiya
other_day,hi,अक्षय तृतीया की,C33 akshaya-tritiya
other_day,hi,आखा तीज,C33 akshaya-tritiya
other_day,hinglish,pohela baishakh,C33 poila-baishakh
other_day,hinglish,poila baisakh,C33 poila-baishakh
other_day,hinglish,poyla boishakh,C33 poila-baishakh
other_day,hinglish,subho nababarsha,C33 poila-baishakh
other_day,hinglish,shubho nababarsha,C33 poila-baishakh
other_day,hinglish,subho nobo borsho,C33 poila-baishakh
other_day,hinglish,shubho nobo borsho,C33 poila-baishakh
other_day,hinglish,bangla noboborsho,C33 poila-baishakh
other_day,hi,पोइला बैसाख,C33 poila-baishakh
other_day,hi,पोइला बोइशाख,C33 poila-baishakh
other_day,hi,बंगाली नव वर्ष,C33 poila-baishakh
other_day,mr,बंगाली नववर्ष,C33 poila-baishakh
other_day,hinglish,tamil puthandu,C33 tamil-new-year
other_day,hinglish,puthandu vazhthukkal,C33 tamil-new-year
other_day,hinglish,puthandu vazthukal,C33 tamil-new-year
other_day,hinglish,puthandu valthukal,C33 tamil-new-year
other_day,hinglish,iniya tamil puthandu,C33 tamil-new-year
other_day,hinglish,varusha pirappu,C33 tamil-new-year
other_day,hinglish,chithirai thirunal,C33 tamil-new-year
other_day,hi,तमिल नव वर्ष,C33 tamil-new-year
other_day,hi,तमिल नववर्ष,C33 tamil-new-year
other_day,hi,पुथांडु,C33 tamil-new-year
other_day,hinglish,ambedkar jayanthi,C33 ambedkar-jayanti
other_day,hinglish,bhim jayanti,C33 ambedkar-jayanti
other_day,hinglish,babasaheb ambedkar jayanti,C33 ambedkar-jayanti
other_day,hinglish,dr ambedkar jayanti,C33 ambedkar-jayanti
other_day,hi,भीम जयंती,C33 ambedkar-jayanti
other_day,mr,आंबेडकर जयंतीच्या,C33 ambedkar-jayanti
other_day,hi,भीमजयंती,C33 ambedkar-jayanti
other_day,hinglish,jai bhim,C33 ambedkar-jayanti
other_day,hi,जय भीम,C33 ambedkar-jayanti
other_day,hinglish,basant panchmi,C33 vasant-panchami
other_day,hinglish,vasant panchmi,C33 vasant-panchami
other_day,hinglish,saraswati puja,C33 vasant-panchami
other_day,hinglish,saraswati pooja,C33 vasant-panchami
other_day,hinglish,saraswati pujo,C33 vasant-panchami
other_day,hinglish,sarswati puja,C33 vasant-panchami
other_day,hinglish,sri panchami,C33 vasant-panchami
other_day,hinglish,shree panchami,C33 vasant-panchami
other_day,hi,वसंत पंचमी,C33 vasant-panchami
other_day,hi,सरस्वती पूजा,C33 vasant-panchami
other_day,hi,श्री पंचमी,C33 vasant-panchami
other_day,hinglish,bestu varsh,C33 gujarati-new-year
other_day,hinglish,besatu varsh,C33 gujarati-new-year
other_day,hinglish,besatu varas,C33 gujarati-new-year
other_day,hinglish,nutan varsh abhinandan,C33 gujarati-new-year
other_day,hi,गुजराती नव वर्ष,C33 gujarati-new-year
other_day,hinglish,haritalika teej,C33 teej
other_day,hinglish,kajri teej,C33 teej
other_day,hinglish,sawan teej,C33 teej
other_day,hinglish,hartalika,C33 teej
other_day,hinglish,haritalika,C33 teej
other_day,hi,हरतालिका तीज,C33 teej
other_day,hi,हरितालिका तीज,C33 teej
other_day,hi,सावन तीज,C33 teej
other_day,hi,हरतालिका,C33 teej
other_day,mr,हरतालिकेच्या,C33 teej
other_day,hinglish,kali puja,C33 kali-puja
other_day,hinglish,kali pujo,C33 kali-puja
other_day,hinglish,kalipuja,C33 kali-puja
other_day,hinglish,kali pooja,C33 kali-puja
other_day,hinglish,shyama puja,C33 kali-puja
other_day,hinglish,shyama pujo,C33 kali-puja
other_day,hinglish,subho kali puja,C33 kali-puja
other_day,hinglish,shubho kali puja,C33 kali-puja
other_day,hi,काली पूजा,C33 kali-puja
other_day,hi,श्यामा पूजा,C33 kali-puja
other_day,hinglish,sharad poornima,C33 sharad-purnima
other_day,hinglish,sharad poonam,C33 sharad-purnima
other_day,hinglish,sharad pournima,C33 sharad-purnima
other_day,hinglish,kojagiri purnima,C33 sharad-purnima
other_day,hinglish,kojagiri pournima,C33 sharad-purnima
other_day,hinglish,kojagari,C33 sharad-purnima
other_day,hinglish,kojagori lakshmi puja,C33 sharad-purnima
other_day,hinglish,kojagori laxmi puja,C33 sharad-purnima
other_day,hinglish,kojagari lakshmi puja,C33 sharad-purnima
other_day,hinglish,lokkhi puja,C33 sharad-purnima
other_day,hinglish,kumar purnima,C33 sharad-purnima
other_day,hi,शरद पूनम,C33 sharad-purnima
other_day,hi,कोजागिरी,C33 sharad-purnima
other_day,mr,कोजागिरी पौर्णिमा,C33 sharad-purnima
other_day,mr,कोजागिरी पौर्णिमेच्या,C33 sharad-purnima
other_day,hi,कोजागरी,C33 sharad-purnima
other_day,hinglish,shiv jayanti,C33 shivaji-jayanti
other_day,hinglish,shivjayanti,C33 shivaji-jayanti
other_day,hinglish,shivaji maharaj jayanti,C33 shivaji-jayanti
other_day,hinglish,chhatrapati shivaji maharaj jayanti,C33 shivaji-jayanti
other_day,hinglish,shivaji jayanthi,C33 shivaji-jayanti
other_day,hi,शिवजयंती,C33 shivaji-jayanti
other_day,hi,शिव जयंती,C33 shivaji-jayanti
other_day,mr,शिवजयंतीच्या,C33 shivaji-jayanti
other_day,hi,शिवाजी महाराज जयंती,C33 shivaji-jayanti
other_day,hi,छत्रपती शिवाजी महाराज जयंती,C33 shivaji-jayanti
other_day,hinglish,jai bhavani jai shivaji,C33 shivaji-jayanti
other_day,hi,जय भवानी जय शिवाजी,C33 shivaji-jayanti
other_day,hinglish,mahalaya,C33 mahalaya
other_day,hinglish,shubho mahalaya,C33 mahalaya
other_day,hinglish,mohalaya,C33 mahalaya
other_day,hinglish,subho mohalaya,C33 mahalaya
other_day,hinglish,mahalaya amavasya,C33 mahalaya
other_day,hi,महालया,C33 mahalaya
other_day,hinglish,naag panchami,C33 nag-panchami
other_day,hinglish,nagpanchami,C33 nag-panchami
other_day,hinglish,nag panchmi,C33 nag-panchami
other_day,hinglish,nag pancham,C33 nag-panchami
other_day,hinglish,garuda panchami,C33 nag-panchami
other_day,hi,नागपंचमी,C33 nag-panchami
other_day,mr,नागपंचमीच्या,C33 nag-panchami
other_day,hinglish,karthigai deepam,C33 karthigai-deepam
other_day,hinglish,karthikai deepam,C33 karthigai-deepam
other_day,hinglish,karthigai deepam vazhthukkal,C33 karthigai-deepam
other_day,hinglish,karthigai deepa,C33 karthigai-deepam
other_day,hinglish,karthigai dheepam,C33 karthigai-deepam
other_day,hinglish,kartigai deepam,C33 karthigai-deepam
other_day,en,thiruvannamalai deepam,C33 karthigai-deepam
other_day,hi,कार्तिगई दीपम,C33 karthigai-deepam
other_day,hinglish,bathukamma,C33 bathukamma
other_day,hinglish,batukamma,C33 bathukamma
other_day,hinglish,bathukkamma,C33 bathukamma
other_day,hinglish,bathukama,C33 bathukamma
other_day,hinglish,saddula bathukamma,C33 bathukamma
other_day,hinglish,engili pula bathukamma,C33 bathukamma
other_day,hinglish,engili poola bathukamma,C33 bathukamma
other_day,hi,बतुकम्मा,C33 bathukamma
other_day,hi,बथुकम्मा,C33 bathukamma
other_day,hinglish,maharashtra din,C33 maharashtra-day
other_day,en,maharashtra day,C33 maharashtra-day
other_day,hinglish,maharashtra divas,C33 maharashtra-day
other_day,hinglish,maharashtra diwas,C33 maharashtra-day
other_day,hinglish,maharashtra dinachya,C33 maharashtra-day
other_day,mr,महाराष्ट्र दिन,C33 maharashtra-day
other_day,mr,महाराष्ट्र दिनाच्या,C33 maharashtra-day
other_day,hi,महाराष्ट्र दिवस,C33 maharashtra-day
other_day,hi,महाराष्ट्र स्थापना दिवस,C33 maharashtra-day
other_day,mr,जय जय महाराष्ट्र माझा,C33 maharashtra-day
other_day,hinglish,jai jai maharashtra maza,C33 maharashtra-day
other_day,hinglish,varalakshmi vratham,C33 varalakshmi-vratam
other_day,hinglish,varalakshmi vratam,C33 varalakshmi-vratam
other_day,hinglish,varalakshmi vrat,C33 varalakshmi-vratam
other_day,hinglish,varalakshmi pooja,C33 varalakshmi-vratam
other_day,hinglish,varalakshmi puja,C33 varalakshmi-vratam
other_day,hinglish,varalaxmi vratham,C33 varalakshmi-vratam
other_day,hinglish,vara lakshmi vratham,C33 varalakshmi-vratam
other_day,hinglish,varamahalakshmi,C33 varalakshmi-vratam
other_day,hinglish,vara mahalakshmi,C33 varalakshmi-vratam
other_day,hi,वरलक्ष्मी व्रत,C33 varalakshmi-vratam
other_day,en,international yoga day,C33 yoga-day
other_day,en,international day of yoga,C33 yoga-day
other_day,en,world yoga day,C33 yoga-day
other_day,hinglish,yog diwas,C33 yoga-day
other_day,hinglish,yog divas,C33 yoga-day
other_day,hinglish,yoga diwas,C33 yoga-day
other_day,hi,अंतरराष्ट्रीय योग दिवस,C33 yoga-day
other_day,mr,योग दिन,C33 yoga-day
other_day,mr,आंतरराष्ट्रीय योग दिन,C33 yoga-day
other_day,en,happy valentines day,C33 valentines-day
other_day,en,valentine week,C33 valentines-day
other_day,en,hug day,C33 valentines-day
other_day,en,kiss day,C33 valentines-day
other_day,hi,वैलेंटाइन डे,C33 valentines-day
other_day,hi,वैलेंटाइन्स डे,C33 valentines-day
```

## Where the new days overlap existing festival windows

This matters only when a card names no day and the engine guesses from the date, or when one phrase sits in two lists:

| key | overlaps |
|---|---|
| `poila-baishakh`, `tamil-new-year`, `ambedkar-jayanti` | All three fall on 14 or 15 April, inside the Baisakhi, Vishu and Bihu windows |
| `gujarati-new-year`, `kali-puja` | Inside Diwali's window every year |
| `bathukamma` | Inside Navratri, Durga Puja and Dussehra every year |
| `mahalaya` | The day before Navratri starts |
| Hartalika (`teej`) | The day before Ganesh Chaturthi |
| `varalakshmi-vratam` | Inside or next to Raksha Bandhan's window |
| `karthigai-deepam` 2026 | Inside Guru Nanak Jayanti's window (both on Kartika Purnima). In 2027 and 2028 it falls in December. |
| `sharad-purnima` 2028 | The same day as Gandhi Jayanti (2 Oct) |
| `yoga-day` | Next to Father's Day every year |

## Considered and left out

- **Guru Purnima, Hanuman Jayanti, Rath Yatra, Milad-un-Nabi, Guru Gobind Singh Jayanti, Ekadashi (incl. Ashadhi Ekadashi) and Paryushan/Micchami Dukkadam.** All are big in family groups, but they are `devotional` in `words.csv` today, so their cards are guarded and never reach "Other festivals". Promoting them is a product decision about devotional images, not a word-list fix. Note that "Eid Milad Mubarak" contains `eid mubarak`, an Eid al-Fitr word. Today the devotional `milad un nabi` wins, but Track A should keep that in mind.
- **Vat Savitri / Vat Purnima.** North India keeps the Amavasya (Drik: 2026-05-16) and Maharashtra and Gujarat the Purnima (2026-06-29), so one key would need two dates a year. It could be number 21.
- **Jamai Shashthi, Vishwakarma Puja, Lakshmi Puja on Diwali night, Gujarat Day, Hindi Diwas, Guru Ravidas Jayanti, Bonalu, Raja Parba and Nuakhai.** All are real, but smaller or outside the seven languages. Gujarat Day could share `maharashtra-day`'s date with its own key.

## Sources

Sources for dates:

- Drik Panchang, read in a browser on 27 Dec 2026:
  - Hindu calendar, New Delhi: https://www.drikpanchang.com/calendars/hindu/hinducalendar.html?year=2026 (and 2027, 2028 with `&geoname-id=1261481`)
  - Bengali calendar, Kolkata: https://www.drikpanchang.com/bengali/calendar/bengali-calendar.html?year=2026&geoname-id=1275004 (and 2027, 2028)
  - Tamil calendar, Chennai: https://www.drikpanchang.com/tamil/tamil-calendar.html?year=2027&geoname-id=1264527 (and 2028)
  - Karthigai Deepam 2026, Chennai: https://www.drikpanchang.com/festivals/karthigai-deepam/karthigai-deepam-date-time.html?year=2026&geoname-id=1264527
  - Gujarati calendar, Ahmedabad: https://www.drikpanchang.com/gujarati/calendar/gujarati-calendar.html?year=2026&geoname-id=1279233
  - Indian calendar 2026: https://www.drikpanchang.com/calendars/indian/indiancalendar.html?year=2026
- prokerala.com festival tables:
  - [Akshaya Tritiya](https://www.prokerala.com/festivals/akshaya-tritiya.html)
  - [Vasant Panchami](https://www.prokerala.com/festivals/vasant-panchami.html) (up to 2026 only)
  - [Hariyali Teej](https://www.prokerala.com/festivals/hariyali-teej.html)
  - [Hartalika Teej](https://www.prokerala.com/festivals/hartalika-teej.html)
  - [Nag Panchami](https://www.prokerala.com/festivals/nag-panchami.html)
  - [Varalakshmi Vrat](https://www.prokerala.com/festivals/varalakshmi-vratam.html)
  - [Sharad Purnima](https://www.prokerala.com/festivals/sharad-purnima.html)
  - [Kali Puja](https://www.prokerala.com/festivals/kali-puja.html)
  - [Mahalaya Amavasya](https://www.prokerala.com/festivals/mahalaya-amavasya.html)
  - [Karthikai Deepam, Chennai](https://www.prokerala.com/festivals/karthikai-deepam.html?loc=1264527)
  - [Bengali New Year](https://www.prokerala.com/festivals/bengali-new-year.html)
  - [Gujarati New Year](https://www.prokerala.com/festivals/gujarati-new-year.html)
  - [Bathukamma](https://www.prokerala.com/festivals/bathukamma.html)
  - [Bengali calendar 2027](https://www.prokerala.com/calendar/bengalicalendar-2027.html)
  - [Tamil calendar 2026](https://www.prokerala.com/calendar/tamilcalendar-2026.html) and [2027](https://www.prokerala.com/calendar/tamilcalendar-2027.html)
- timeanddate.com, read in a browser:
  - [Vasant Panchami](https://www.timeanddate.com/holidays/india/vasant-panchami)
  - [India 2028](https://www.timeanddate.com/holidays/india/2028)
  - Valentine's Day 2027 is in the "Other holidays in February 2027" box of the Vasant Panchami page.

Government lists:

- [DoPT 2027 list, Dept of Posts copy](https://utilities.cept.gov.in/dop/pdfbind.ashx?id=15435)
- [West Bengal 2026 (4188-F(P2))](https://wbxpress.com/holiday-list-west-bengal-government-employees-2026/)
- Telangana [2026](https://www.siasat.com/list-of-general-optional-holidays-in-telangana-for-2026-3310481) and [2027](https://telanganatoday.com/here-is-the-government-holiday-list-for-2027)
- [Gujarat 2026](https://www.sakshipost.com/news/education/gujarat-public-holidays-2026-state-governments-full-list-optional-public-holidays)
- Maharashtra [2026](https://www.oneindia.com/mumbai/maharashtra-holiday-list-2026-a-total-of-24-holidays-in-the-year-7954886.html) and [2027 notice](https://teamleaseregtech.com/updates/article/62428/govt-of-maharashtra-issued-the-list-of-public-holidays-for-calendar-ye/) (names the days, without dates in the copy I read)

Fixed days:

- [UN, International Day of Yoga](https://www.un.org/en/observances/yoga-day)
- [NCPCR letter on Children's Day, PIB](https://www.pib.gov.in/newsite/PrintRelease.aspx?relid=77155&reg=48&lang=2)

The Varalakshmi Vratam 2026 disagreement: [GoodReturns](https://www.goodreturns.in/news/when-is-varalakshmi-vratham-2026-check-the-correct-date-time-holiday-updates-all-you-need-to-kn-1521573.html) gives 21 Aug, like Telangana.

Evidence on volume: see "How I chose the 20" above.
