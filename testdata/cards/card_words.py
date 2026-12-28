"""Every word that appears on the drawn cards of C37.

All of it was written for this file. Nothing is copied from a real card, page,
app or website, and every name, shop, school, society and number is invented.
Numbers that would identify something are masked with X.

Each list holds (language, text). Lines on one card are separated by " | ".
"""

# --- Forwards ---------------------------------------------------------------

MORNING = {
    "en": ["Good Morning", "Good Morning!", "GOOD MORNING", "Gud Mrng", "Good Morning Friends",
           "Very Good Morning", "Good Morning to you"],
    "hi": ["सुप्रभात", "शुभ प्रभात", "शुभ प्रभात मित्रों", "सुप्रभात दोस्तों", "आपका दिन शुभ हो"],
    "hi-Latn": ["Suprabhat", "Shubh Prabhat", "Good Morning ji", "Gud mrng dosto", "Shubh Savera"],
    "mr": ["शुभ सकाळ", "सुप्रभात", "शुभ सकाळ मित्रांनो", "सुंदर सकाळ"],
    "gu": ["સુપ્રભાત", "શુભ સવાર", "સુપ્રભાત મિત્રો"],
    "bn": ["সুপ্রভাত", "শুভ সকাল", "শুভ সকাল বন্ধুরা"],
    "ta": ["காலை வணக்கம்", "இனிய காலை வணக்கம்"],
    "te": ["శుభోదయం", "శుభోదయం మిత్రులారా"],
    "pa": ["ਸ਼ੁਭ ਸਵੇਰ", "ਸ਼ੁਭ ਸਵੇਰ ਦੋਸਤੋ"],
}
NIGHT = {
    "en": ["Good Night", "Good Night, Sweet Dreams", "Gud Nite", "Good Evening", "Happy Sunday",
           "Happy Monday", "Have a lovely weekend"],
    "hi": ["शुभ रात्रि", "शुभ संध्या", "शुभ रात्रि, मीठे सपने", "शुभ रविवार"],
    "hi-Latn": ["Shubh Ratri", "Good Night ji", "Shubh Sandhya", "Happy Sunday dosto"],
    "mr": ["शुभ रात्री", "शुभ संध्याकाळ", "शुभ रविवार"],
    "gu": ["શુભ રાત્રી", "શુભ સાંજ"],
    "bn": ["শুভ রাত্রি", "শুভ সন্ধ্যা"],
    "ta": ["இனிய இரவு வணக்கம்", "மாலை வணக்கம்"],
    "te": ["శుభ రాత్రి", "శుభ సాయంత్రం"],
    "pa": ["ਸ਼ੁਭ ਰਾਤ", "ਸ਼ੁਭ ਸ਼ਾਮ"],
}
DAY_WISH = {
    "en": ["May your day be bright and easy", "Start the day with a smile and a hot cup of tea",
           "Fresh morning, fresh hopes", "Let today be lighter than yesterday",
           "Sending a little sunshine your way", "Rest well, tomorrow is a new page",
           "Keep smiling, it suits you", "A calm morning makes a happy day",
           "Wishing you a peaceful day with your family", "New day, new chances, same big heart"],
    "hi": ["आपका दिन मंगलमय हो", "मुस्कुराते रहिए, दिन अच्छा जाएगा", "चाय की चुस्की और नई उम्मीद",
           "हर सुबह एक नया मौका है", "खुश रहिए और सबको खुश रखिए", "आज का दिन आपके लिए खुशियाँ लाए",
           "मीठी नींद और सुंदर सपने", "थोड़ा आराम कीजिए, कल फिर नई सुबह होगी"],
    "hi-Latn": ["Aapka din mangalmay ho", "Muskurate rahiye", "Chai ki chuski aur nayi umeed",
                "Har subah ek naya mauka hai", "Khush rahiye aur sabko khush rakhiye",
                "Aaj ka din bahut accha jaaye", "Meethi neend aur sundar sapne"],
    "mr": ["तुमचा दिवस आनंदात जावो", "हसत राहा, दिवस छान जाईल", "नवा दिवस, नवी उमेद",
           "चहाचा कप आणि गोड सुरुवात", "आजचा दिवस तुमच्यासाठी खास असो", "शांत झोप आणि गोड स्वप्ने"],
    "gu": ["તમારો દિવસ શુભ રહે", "હસતા રહો, દિવસ સારો જશે", "નવો દિવસ, નવી આશા"],
    "bn": ["আপনার দিনটি ভালো কাটুক", "হাসিমুখে দিন শুরু করুন", "নতুন দিন, নতুন আশা"],
    "ta": ["இந்த நாள் இனிய நாளாகட்டும்", "புன்னகையுடன் நாளைத் தொடங்குங்கள்"],
    "te": ["మీ రోజు ఆనందంగా సాగాలి", "చిరునవ్వుతో రోజు మొదలుపెట్టండి"],
    "pa": ["ਤੁਹਾਡਾ ਦਿਨ ਖੁਸ਼ੀਆਂ ਭਰਿਆ ਹੋਵੇ", "ਹੱਸਦੇ ਰਹੋ, ਦਿਨ ਵਧੀਆ ਲੰਘੇਗਾ"],
}

# key: (date the card arrives, {language: [greetings]}, [wishes by language])
FESTIVALS = {
    "diwali-2026": ("2026-11-08", {
        "en": ["Happy Diwali", "Wishing you a Happy Diwali", "Happy Deepavali"],
        "hi": ["दीपावली की हार्दिक शुभकामनाएं", "शुभ दीपावली", "दिवाली की शुभकामनाएं"],
        "hi-Latn": ["Happy Deepawali", "Diwali ki hardik shubhkamnayein", "Shubh Deepawali"],
        "mr": ["दिवाळीच्या हार्दिक शुभेच्छा", "शुभ दीपावली"],
        "gu": ["દિવાળીની હાર્દિક શુભકામનાઓ"],
        "bn": ["শুভ দীপাবলি"],
        "ta": ["தீபாவளி நல்வாழ்த்துகள்"],
        "te": ["దీపావళి శుభాకాంక్షలు"],
        "pa": ["ਦੀਵਾਲੀ ਦੀਆਂ ਲੱਖ ਲੱਖ ਵਧਾਈਆਂ"],
    }),
    "holi-2026": ("2026-03-04", {
        "en": ["Happy Holi", "Wishing you a colourful Holi"],
        "hi": ["होली की हार्दिक शुभकामनाएं", "रंगों भरी होली मुबारक"],
        "hi-Latn": ["Happy Holi", "Holi ki shubhkamnayein", "Bura na mano Holi hai"],
        "mr": ["होळीच्या हार्दिक शुभेच्छा", "रंगपंचमीच्या शुभेच्छा"],
        "gu": ["હોળીની શુભકામનાઓ"],
        "bn": ["দোলযাত্রার শুভেচ্ছা"],
        "te": ["హోలీ శుభాకాంక్షలు"],
        "pa": ["ਹੋਲੀ ਦੀਆਂ ਵਧਾਈਆਂ"],
    }),
    "new-year-2027": ("2026-12-31", {
        "en": ["Happy New Year 2027", "Happy New Year", "Cheers to 2027"],
        "hi": ["नव वर्ष 2027 की हार्दिक शुभकामनाएं", "नया साल मुबारक"],
        "hi-Latn": ["Naye saal ki shubhkamnayein", "Happy New Year 2027 dosto"],
        "mr": ["नवीन वर्षाच्या हार्दिक शुभेच्छा"],
        "gu": ["નવા વર્ષની શુભકામનાઓ"],
        "bn": ["ইংরেজি নববর্ষের শুভেচ্ছা"],
        "ta": ["இனிய புத்தாண்டு வாழ்த்துகள்"],
        "te": ["నూతన సంవత్సర శుభాకాంక్షలు"],
        "pa": ["ਨਵੇਂ ਸਾਲ ਦੀਆਂ ਮੁਬਾਰਕਾਂ"],
    }),
    "makar-sankranti-2027": ("2027-01-15", {
        "en": ["Happy Makar Sankranti", "Happy Uttarayan"],
        "hi": ["मकर संक्रांति की हार्दिक शुभकामनाएं"],
        "hi-Latn": ["Makar Sankranti ki shubhkamnayein", "Happy Sankranti"],
        "mr": ["मकर संक्रांतीच्या हार्दिक शुभेच्छा", "तिळगूळ घ्या गोड गोड बोला"],
        "gu": ["ઉત્તરાયણની શુભકામનાઓ", "મકર સંક્રાંતિની શુભેચ્છા"],
        "bn": ["পৌষ সংক্রান্তির শুভেচ্ছা"],
        "te": ["సంక్రాంతి శుభాకాంక్షలు"],
    }),
    "pongal-2027": ("2027-01-15", {
        "en": ["Happy Pongal"],
        "ta": ["இனிய பொங்கல் நல்வாழ்த்துகள்", "பொங்கல் வாழ்த்துகள்"],
    }),
    "lohri-2027": ("2027-01-14", {
        "en": ["Happy Lohri"],
        "hi": ["लोहड़ी की लख लख बधाइयाँ"],
        "hi-Latn": ["Happy Lohri ji"],
        "pa": ["ਲੋਹੜੀ ਦੀਆਂ ਲੱਖ ਲੱਖ ਵਧਾਈਆਂ"],
    }),
    "republic-day-2027": ("2027-01-26", {
        "en": ["Happy Republic Day"],
        "hi": ["गणतंत्र दिवस की हार्दिक शुभकामनाएं"],
        "hi-Latn": ["Gantantra Diwas ki shubhkamnayein"],
        "mr": ["प्रजासत्ताक दिनाच्या हार्दिक शुभेच्छा"],
        "gu": ["પ્રજાસત્તાક દિનની શુભકામનાઓ"],
        "bn": ["প্রজাতন্ত্র দিবসের শুভেচ্ছা"],
        "ta": ["குடியரசு தின வாழ்த்துகள்"],
        "te": ["గణతంత్ర దినోత్సవ శుభాకాంక్షలు"],
        "pa": ["ਗਣਤੰਤਰ ਦਿਵਸ ਦੀਆਂ ਵਧਾਈਆਂ"],
    }),
    "independence-day-2026": ("2026-08-15", {
        "en": ["Happy Independence Day"],
        "hi": ["स्वतंत्रता दिवस की हार्दिक शुभकामनाएं"],
        "hi-Latn": ["Swatantrata Diwas ki badhai"],
        "mr": ["स्वातंत्र्य दिनाच्या हार्दिक शुभेच्छा"],
        "gu": ["સ્વતંત્રતા દિવસની શુભકામનાઓ"],
        "bn": ["স্বাধীনতা দিবসের শুভেচ্ছা"],
        "ta": ["சுதந்திர தின வாழ்த்துகள்"],
        "te": ["స్వాతంత్ర్య దినోత్సవ శుభాకాంక్షలు"],
        "pa": ["ਆਜ਼ਾਦੀ ਦਿਵਸ ਦੀਆਂ ਵਧਾਈਆਂ"],
    }),
    "raksha-bandhan-2026": ("2026-08-28", {
        "en": ["Happy Raksha Bandhan", "Happy Rakhi"],
        "hi": ["रक्षाबंधन की हार्दिक शुभकामनाएं"],
        "hi-Latn": ["Rakshabandhan ki badhai", "Happy Rakhi behna"],
        "mr": ["रक्षाबंधनाच्या हार्दिक शुभेच्छा"],
        "gu": ["રક્ષાબંધનની શુભકામનાઓ"],
    }),
    "gudi-padwa-2026": ("2026-03-19", {
        "en": ["Happy Gudi Padwa"],
        "mr": ["गुढीपाडव्याच्या हार्दिक शुभेच्छा", "नववर्षाच्या आणि गुढीपाडव्याच्या शुभेच्छा"],
        "hi-Latn": ["Gudi Padwa chya shubhechha"],
    }),
    "ugadi-2026": ("2026-03-19", {
        "en": ["Happy Ugadi"],
        "te": ["ఉగాది శుభాకాంక్షలు"],
    }),
    "christmas-2026": ("2026-12-25", {
        "en": ["Merry Christmas", "Merry Christmas and a happy season"],
        "hi": ["क्रिसमस की शुभकामनाएं"],
        "hi-Latn": ["Merry Christmas dosto"],
        "mr": ["नाताळच्या शुभेच्छा"],
    }),
    "durga-puja-2026": ("2026-10-18", {
        "en": ["Happy Durga Puja"],
        "bn": ["শুভ শারদীয়া", "শারদীয়ার শুভেচ্ছা"],
    }),
    "navratri-2026": ("2026-10-11", {
        "hi": ["नवरात्रि की हार्दिक शुभकामनाएं"],
        "gu": ["નવરાત્રીની શુભકામનાઓ"],
        "hi-Latn": ["Happy Navratri"],
    }),
    "ganesh-chaturthi-2026": ("2026-09-14", {
        "mr": ["गणेश चतुर्थीच्या हार्दिक शुभेच्छा"],
        "hi": ["गणेश चतुर्थी की शुभकामनाएं"],
        "en": ["Happy Ganesh Chaturthi"],
    }),
    "baisakhi-2026": ("2026-04-14", {
        "en": ["Happy Baisakhi"],
        "pa": ["ਵਿਸਾਖੀ ਦੀਆਂ ਲੱਖ ਲੱਖ ਵਧਾਈਆਂ"],
        "hi-Latn": ["Baisakhi di lakh lakh vadhaiyan"],
    }),
    "eid-al-fitr-2026": ("2026-03-21", {
        "en": ["Eid Mubarak"],
        "hi": ["ईद मुबारक"],
        "hi-Latn": ["Eid Mubarak ho"],
    }),
}
FESTIVAL_WISH = {
    "en": ["May this festival fill your home with light", "Joy, sweets and happy faces to your family",
           "Celebrate with love and stay safe", "With warm wishes from all of us"],
    "hi": ["आपके घर में खुशियाँ और रोशनी बनी रहे", "परिवार सहित आपको ढेरों बधाइयाँ",
           "मिठास और प्यार से भरा हो यह त्योहार"],
    "hi-Latn": ["Aapke ghar mein khushiyan bani rahein", "Parivar sahit dher saari badhai",
                "Mithaas aur pyaar se bhara ho yeh tyohar"],
    "mr": ["तुमच्या घरात आनंद आणि प्रकाश नांदो", "सर्व कुटुंबाला मनःपूर्वक शुभेच्छा"],
    "gu": ["આપના પરિવારને શુભેચ્છા"],
    "bn": ["সপরিবারে শুভেচ্ছা রইল"],
    "ta": ["அனைவருக்கும் வாழ்த்துகள்"],
    "te": ["మీ కుటుంబానికి శుభాకాంక్షలు"],
    "pa": ["ਸਾਰੇ ਪਰਿਵਾਰ ਨੂੰ ਵਧਾਈਆਂ"],
}

BIRTHDAY = {
    "en": ["Happy Birthday", "HAPPY BIRTHDAY", "Many Happy Returns of the Day", "Happy Bday",
           "Happy Anniversary", "Happy Wedding Anniversary"],
    "hi": ["जन्मदिन की हार्दिक शुभकामनाएं", "जन्मदिन मुबारक", "शादी की सालगिरह मुबारक"],
    "hi-Latn": ["Janamdin ki dher saari badhai", "Happy Bday ho", "Saalgirah mubarak",
                "Janamdin mubarak"],
    "mr": ["वाढदिवसाच्या हार्दिक शुभेच्छा", "लग्नाच्या वाढदिवसाच्या शुभेच्छा"],
    "gu": ["જન્મદિવસની હાર્દિક શુભકામનાઓ"],
    "bn": ["শুভ জন্মদিন"],
    "ta": ["இனிய பிறந்தநாள் வாழ்த்துகள்"],
    "te": ["పుట్టినరోజు శుభాకాంక్షలు"],
    "pa": ["ਜਨਮ ਦਿਨ ਦੀਆਂ ਵਧਾਈਆਂ"],
}
BIRTHDAY_WISH = {
    "en": ["Wishing you a year full of laughter", "May all your dreams come true this year",
           "Stay healthy and keep smiling", "Cake, candles and lots of love"],
    "hi": ["खुश रहो, आबाद रहो", "आपकी हर इच्छा पूरी हो", "सदा मुस्कुराते रहो"],
    "hi-Latn": ["Khush raho aabaad raho", "Aapki har ichha poori ho", "Sada muskurate raho"],
    "mr": ["आयुष्य आनंदाने भरलेले असो", "तुमच्या सर्व इच्छा पूर्ण होवोत"],
    "gu": ["સદા ખુશ રહો"],
    "bn": ["ভালো থেকো সবসময়"],
    "ta": ["எப்போதும் மகிழ்ச்சியாக இருங்கள்"],
    "te": ["ఎల్లప్పుడూ సంతోషంగా ఉండండి"],
    "pa": ["ਸਦਾ ਖੁਸ਼ ਰਹੋ"],
}

QUOTE_HEAD = {
    "en": ["Thought of the Day", "Today's Thought", "Life Lesson", "Quote of the Day", ""],
    "hi": ["आज का विचार", "सुविचार", "अनमोल वचन", "शायरी", ""],
    "hi-Latn": ["Aaj ka vichar", "Suvichar", "Shayari", "Two lines for you", ""],
    "mr": ["आजचा सुविचार", "सुविचार", ""],
    "gu": ["આજનો સુવિચાર", "સુવિચાર"],
    "bn": ["আজকের ভাবনা", "সুবচন"],
    "ta": ["இன்றைய சிந்தனை"],
    "te": ["నేటి మంచి మాట"],
    "pa": ["ਅੱਜ ਦਾ ਵਿਚਾਰ"],
}
QUOTE = {
    "en": ["Small steps every day still take you far",
           "A calm mind finds the road even in fog",
           "Plant patience today and pick peace tomorrow",
           "Do not count the days, fill them",
           "The kindest word is the one you say first",
           "Your effort is never lost, it only waits",
           "Old friends are like old trees, they give shade without asking",
           "Worry less, walk more, laugh often",
           "Be the reason someone smiles today",
           "Even the moon has phases, rest is not failure"],
    "hi": ["छोटे कदम भी रोज़ चलो तो मंज़िल पास आ जाती है",
           "मन शांत हो तो हर रास्ता साफ़ दिखता है",
           "ज़िंदगी में मुस्कान साथ रखिए, मुश्किलें खुद रास्ता बदल लेंगी",
           "रिश्ते पैसे से नहीं, वक़्त देने से चलते हैं",
           "जो बीत गया उसे छोड़िए, जो आज है उसे जीइए",
           "मेहनत की चाय हमेशा मीठी लगती है",
           "दिल से निभाए रिश्ते कभी पुराने नहीं होते | बस वक़्त के साथ और गहरे हो जाते हैं",
           "ख़ामोशी भी बहुत कुछ कहती है | बस सुनने वाला दिल चाहिए"],
    "hi-Latn": ["Chhote kadam bhi roz chalo to manzil paas aa jaati hai",
                "Zindagi mein muskaan saath rakhiye, mushkilein khud raasta badal lengi",
                "Rishte paise se nahi, waqt dene se chalte hain",
                "Dil se nibhaye rishte kabhi purane nahi hote",
                "Khamoshi bhi bahut kuch kehti hai | bas sunne wala dil chahiye",
                "Jo beet gaya use chhodiye, jo aaj hai use jiiye"],
    "mr": ["प्रयत्न करत राहा, यश नक्की मिळेल", "मन शांत असेल तर प्रत्येक वाट सोपी वाटते",
           "नाती पैशाने नाही, वेळ दिल्याने टिकतात", "छोटी पावले रोज टाकली तरी मोठा प्रवास होतो",
           "हसणं हेच सगळ्यात सोपं औषध आहे"],
    "gu": ["મહેનત ક્યારેય વ્યર્થ જતી નથી", "નાનાં પગલાં પણ મંજિલ સુધી લઈ જાય છે"],
    "bn": ["ছোট ছোট পদক্ষেপেই বড় পথ পার হয়", "শান্ত মনে সব পথ সহজ লাগে"],
    "ta": ["சிறு முயற்சியும் பெரிய வெற்றி தரும்", "அமைதியான மனம் வழியைக் காட்டும்"],
    "te": ["చిన్న అడుగులే పెద్ద ప్రయాణం", "ప్రశాంతమైన మనసు దారి చూపిస్తుంది"],
    "pa": ["ਮਿਹਨਤ ਕਦੇ ਬੇਕਾਰ ਨਹੀਂ ਜਾਂਦੀ", "ਛੋਟੇ ਕਦਮ ਵੀ ਮੰਜ਼ਿਲ ਤੱਕ ਲੈ ਜਾਂਦੇ ਨੇ"],
}

# A figure or word of faith, with or without a daily greeting. Never ticked.
DEVOTIONAL = [
    ("hi", "जय श्री कृष्ण | शुभ प्रभात"), ("hi", "ॐ नमः शिवाय"), ("hi", "जय माता दी | सुप्रभात"),
    ("hi", "॥ श्री गणेशाय नमः ॥"), ("hi", "राधे राधे | शुभ रात्रि"), ("hi", "ॐ साईं राम"),
    ("hi-Latn", "Jai Shri Krishna | Good Morning"), ("hi-Latn", "Om Namah Shivaya"),
    ("hi-Latn", "Jai Mata Di | Shubh Prabhat"), ("hi-Latn", "Radhe Radhe"),
    ("mr", "गणपती बाप्पा मोरया | शुभ सकाळ"), ("mr", "जय हरी विठ्ठल"), ("mr", "श्री स्वामी समर्थ"),
    ("en", "Om Sai Ram | Good Morning"), ("en", "Jesus loves you | Good Morning"),
    ("en", "Jumma Mubarak"), ("en", "Hare Krishna | Have a blessed day"),
    ("gu", "જય શ્રી કૃષ્ણ"), ("gu", "જય માતાજી | સુપ્રભાત"),
    ("bn", "জয় মা কালী"), ("ta", "ஓம் முருகா | காலை வணக்கம்"), ("te", "ఓం నమః శివాయ"),
    ("pa", "ਵਾਹਿਗੁਰੂ ਜੀ ਕਾ ਖ਼ਾਲਸਾ ਵਾਹਿਗੁਰੂ ਜੀ ਕੀ ਫ਼ਤਹਿ"), ("pa", "ਸਤਿਨਾਮ ਵਾਹਿਗੁਰੂ"),
]

# The small mark of the page that made the card. All invented.
PAGE_MARKS = ["@SubahKiChai_07", "©Rangoli.Wishes.Daily", "@PhoolSandesh", "MorningDiya Cards",
              "@shubh.vichar.365", "Created by @GulmoharGreetings", "@KesarSavera",
              "share karo @ChandaniRaat_Quotes", "@SuvicharSagar.official", "Made with love by @TulsiWishes",
              "@NamasteSubah", "©AnmolMoti Status"]

# --- Must not be picked -------------------------------------------------------

KIRANA = ["Shree Ganesh Kirana Stores", "Gupta General Stores", "New Laxmi Dairy", "Mehta Provision Centre"]
MEDICAL = ["Patil Medical & General", "Arogya Chemists", "Sanjeevani Medicals"]
SWEETS = ["Annapurna Sweets", "Joshi Bakery and Sweets", "Madhur Mithai Ghar"]
TIFFIN = ["Sharma Tiffin Service", "Kaveri Mess", "Ghar Jaisa Khana Tiffins"]
SALON = ["Royal Hair Studio", "Style Point Salon", "Nikhar Beauty Parlour"]
VEG = ["Gupta Vegetable Centre", "Fresh Sabzi Corner", "Kisan Bhaji Kendra"]
SCHOOLS = ["Saraswati Vidya Mandir", "Little Lotus Public School", "Gyan Jyoti High School",
           "Navyug English School", "Shishu Vihar Primary"]
SOCIETIES = ["Shanti Kunj Co-op Housing Society", "Gulmohar Residency", "Om Sai Apartments", "Sunrise Heights",
             "Nandanvan CHS", "Green Park Phase II"]
FIRST_NAMES = ["Riya", "Chintu", "Meera", "Aarav", "Pinky", "Sonu", "Anu", "Raju", "Tanvi", "Bablu",
               "Neha", "Kabir", "Gudiya", "Ishaan", "Munni"]
RELATIONS = ["Mummy", "Papa", "Nani", "Dadi", "Bua", "Mausi", "Chachu", "Didi", "Bhaiya", "Mama"]

# Each template is (language, [lines]). {kirana}, {medical}, {sweets}, {tiffin}, {salon}, {veg}, {school}, {society}, {name},
# {rel}, {amt}, {day}, {time} and {n} are filled in by draw_cards.py.
BILL = [
    ("en", ["{kirana}", "Bill No. XX{n}   Date {day}", "Toor Dal 1 kg   1   ₹1XX", "Sugar 2 kg   1   ₹9X",
            "Tea 250 g   1   ₹1XX", "Total   ₹{amt}", "Thank you, visit again"]),
    ("en", ["{sweets}", "Invoice XX{n}", "Kaju Katli 500 g   ₹4XX", "Motichoor Laddu 1 kg   ₹3XX", "Total   ₹{amt}",
            "Happy Diwali from all of us"]),
    ("en", ["Electricity Bill", "Consumer No. XXXXXX{n}", "Units used   1XX", "Amount due   ₹{amt}",
            "Due date {day}", "Pay before the due date to avoid a late fee"]),
    ("hi", ["{kirana}", "बिल नंबर XX{n}", "चावल 5 किलो   ₹3XX", "आटा 10 किलो   ₹4XX", "कुल   ₹{amt}",
            "धन्यवाद, फिर पधारें"]),
    ("hi", ["{kirana}", "बिल XX{n}   दिनांक {day}", "दूध 30 दिन   ₹1,XXX", "दही   ₹1XX", "कुल बाकी   ₹{amt}",
            "नए साल की शुभकामनाएं"]),
    ("mr", ["{kirana}", "बिल क्र. XX{n}", "साखर 2 किलो   ₹9X", "तेल 1 लिटर   ₹1XX", "एकूण   ₹{amt}",
            "पुन्हा भेट द्या"]),
    ("en", ["{medical}", "Cash Memo XX{n}", "Crocin 15 tabs   ₹3X", "Bandage roll   ₹4X", "Total   ₹{amt}",
            "Get well soon"]),
]
TICKET = [
    ("en", ["Rail e-ticket", "PNR XXXXXXX{n}", "From PUNE JN to NAGPUR", "Date {day}   Dep 21:XX",
            "Coach B2   Berth XX", "Fare ₹{amt}", "Happy Journey"]),
    ("en", ["Sahyadri Travels", "Sleeper bus ticket", "Seat L{n}   Departure {time}", "Mumbai to Kolhapur",
            "Fare ₹{amt}", "Wish you a safe and happy journey"]),
    ("en", ["Gold Screen Cinemas", "Screen 3   Row F   Seats 11, 12", "Show {day} {time}", "Ticket ID XXXX{n}",
            "Total ₹{amt}", "Enjoy the show"]),
    ("hi", ["ई-टिकट", "पीएनआर XXXXXXX{n}", "दिल्ली से लखनऊ", "दिनांक {day}", "कोच S4   सीट XX",
            "किराया ₹{amt}", "आपकी यात्रा मंगलमय हो"]),
    ("en", ["Boarding pass", "Flight XX {n}", "BLR to GAU", "Gate XX   Seat 1XA", "Boarding {time}",
            "Happy New Year from the crew"]),
]
PAPER = [
    ("en", ["{school}", "Fee Receipt", "Receipt No. XX{n}", "Term 2 tuition fee   ₹{amt}", "Paid on {day}",
            "Accounts office"]),
    ("en", ["Prescription", "Dr. A. Xxxxx, MBBS", "Tab. Xxxxxx 500 mg   1-0-1   5 days", "Syrup Xxxx   2 tsp   at night",
            "Review after 1 week", "Get well soon"]),
    ("en", ["Lab Report", "Sample collected {day}", "Haemoglobin   12.X g/dL", "Blood sugar fasting   9X mg/dL",
            "Report ID XX{n}"]),
    ("en", ["Certificate of Participation", "Awarded to {name}", "for the Rangoli Competition", "held at {society}",
            "on Diwali 2026"]),
    ("hi", ["{school}", "शुल्क रसीद", "रसीद संख्या XX{n}", "परीक्षा शुल्क   ₹{amt}", "दिनांक {day}"]),
    ("mr", ["{school}", "प्रगती पत्रक", "इयत्ता 6 वी", "मराठी   A", "गणित   B+", "वर्गशिक्षक"]),
]
TIMETABLE = [
    ("en", ["{school}", "Unit Test 2 Timetable, Class 7", "Mon {day}   Maths", "Tue   Science", "Wed   English",
            "Thu   Hindi", "Reporting time 7:45 am"]),
    ("en", ["Route 4X bus timings", "From the depot   6:10   6:40   7:10", "From the station   6:35   7:05   7:35",
            "Sundays every 40 minutes"]),
    ("en", ["Yoga class schedule", "Mon, Wed, Fri   6:00 to 7:00 am", "Tue, Thu   7:00 to 8:00 pm",
            "Club house, {society}"]),
    ("hi", ["{school}", "अर्धवार्षिक परीक्षा समय सारणी", "सोमवार   गणित", "मंगलवार   विज्ञान", "बुधवार   हिंदी",
            "समय सुबह 8 बजे"]),
    ("hi-Latn", ["Tuition time table", "Class 9 Maths   Mon Wed   5 baje", "Class 10 Science   Tue Thu   6 baje",
                 "Sunday chhutti"]),
    ("mr", ["{school}", "चाचणी परीक्षा वेळापत्रक", "सोमवार   गणित", "मंगळवार   विज्ञान", "बुधवार   मराठी"]),
]
PRICES = [
    ("en", ["Today's vegetable rates", "Tomato   ₹4X/kg", "Onion   ₹3X/kg", "Potato   ₹2X/kg", "Methi   ₹1X/bunch",
            "{veg}"]),
    ("en", ["{tiffin}", "This week's tiffin menu", "Mon   Dal rice, sabzi", "Tue   Rajma chawal", "Wed   Poha, chutney",
            "Monthly ₹{amt}"]),
    ("en", ["{sweets}", "Diwali special price list", "Kaju Katli   ₹XXX/kg", "Soan Papdi   ₹XXX/kg", "Dry fruit box   ₹XXX",
            "Happy Diwali"]),
    ("en", ["{salon}", "Rate card", "Haircut   ₹1X0", "Shave   ₹XX", "Facial   ₹XXX", "Sunday open till 2 pm"]),
    ("hi", ["{veg}", "आज के भाव", "टमाटर   ₹4X किलो", "प्याज़   ₹3X किलो", "आलू   ₹2X किलो"]),
    ("hi-Latn", ["{sweets}", "Holi offer rate list", "Gujiya   ₹XXX/kg", "Thandai   ₹XX glass", "Holi ki shubhkamnayein"]),
    ("mr", ["{veg}", "आजचे दर", "टोमॅटो   ₹4X किलो", "कांदा   ₹3X किलो", "बटाटा   ₹2X किलो"]),
]
CHAT = [
    ("en", "{rel}", ["Good morning beta", "Good morning Mummy", "Did you eat breakfast?", "Yes, poha. Leaving for office now"]),
    ("en", "{name}", ["Happy birthday {name}!", "Thank you so much", "Party tonight at 8, don't be late", "Coming with Neha"]),
    ("hi-Latn", "{rel}", ["Diwali par kab aa rahe ho?", "Shukravar raat ki train hai", "Ticket bhej do", "Bhej diya"]),
    ("hi", "{rel}", ["सुप्रभात बेटा", "दवाई ले ली?", "हाँ ले ली", "शाम को फोन करना"]),
    ("en", "{society} Committee", ["Good morning all", "Lift will be under repair today", "Till what time?", "Till 5 pm"]),
    ("hi-Latn", "{name}", ["Happy New Year yaar", "Same to you! Kal milte hain?", "Haan, 11 baje cafe mein"]),
    ("mr", "{rel}", ["शुभ सकाळ", "आज जेवायला येतोस का?", "हो, एक वाजता", "ठीक आहे"]),
]
NOTICE = [
    ("en", ["NOTICE", "{society}", "Water supply will be off on {day} from 10 am to 2 pm", "Please store water",
            "Secretary"]),
    ("en", ["Good Morning Residents", "{society}", "Diwali celebration meeting on {day} at 7 pm in the club house",
            "All members please attend"]),
    ("en", ["{school}", "Republic Day Celebration", "Students report at 7:30 am on 26 January in white uniform",
            "Parents are welcome", "Principal"]),
    ("en", ["{society}", "Maintenance for this quarter ₹{amt} is due by {day}", "Late fee after the due date",
            "Treasurer"]),
    ("hi", ["सूचना", "{society}", "रविवार {day} को सुबह 9 बजे सामान्य सभा होगी", "सभी सदस्य उपस्थित रहें", "सचिव"]),
    ("hi", ["{school}", "होली की छुट्टी", "विद्यालय {day} को बंद रहेगा", "प्रधानाचार्य"]),
    ("mr", ["सूचना", "{society}", "पाणीपुरवठा {day} रोजी बंद राहील", "कृपया पाणी साठवून ठेवा", "सचिव"]),
    ("mr", ["शुभ सकाळ सभासदांनो", "{society}", "गणेशोत्सवाची बैठक {day} रोजी संध्याकाळी 7 वाजता", "सर्वांनी उपस्थित राहावे"]),
    ("hi-Latn", ["Suchna", "{society}", "Lift band rahegi {day} ko 10 se 4 baje tak", "Committee"]),
    ("gu", ["સૂચના", "{society}", "રવિવારે સવારે 9 વાગ્યે સભા છે", "સૌ હાજર રહે"]),
]
PERSONAL = [
    ("en", ["Happy Birthday {name} beta!", "Your gift is in the cupboard", "Love, {rel}"]),
    ("en", ["Good morning Papa", "Please take your BP tablet before tea", "Call me after the doctor"]),
    ("en", ["Congratulations {name}!", "So proud of you on the new job", "Party at our place on Sunday, {rel}"]),
    ("en", ["Happy Anniversary Mummy Papa", "Dinner at 8 tonight, we booked a table at the corner restaurant"]),
    ("en", ["Good night {name}", "Reached home safely, will call tomorrow"]),
    ("hi", ["जन्मदिन मुबारक {name} बेटा", "तुम्हारा तोहफ़ा अलमारी में रखा है", "{rel}"]),
    ("hi", ["सुप्रभात पापा", "चाय से पहले दवाई ज़रूर लेना", "शाम को बात करते हैं"]),
    ("hi-Latn", ["Diwali par ghar aa rahe ho na?", "Ticket book karke photo bhej dena", "{rel}"]),
    ("hi-Latn", ["Happy birthday {name}!", "Aaj shaam 7 baje ghar aa jana, cake tumhare pasand ka hai"]),
    ("hi-Latn", ["Good morning {rel}", "Main 10 baje station pahunch jaungi"]),
    ("mr", ["वाढदिवसाच्या खूप शुभेच्छा {name}", "संध्याकाळी घरी ये, केक आणलाय", "{rel}"]),
    ("mr", ["शुभ सकाळ आई", "आज डॉक्टरकडे 11 वाजता जायचं आहे"]),
    ("gu", ["જન્મદિવસ મુબારક {name}", "સાંજે ઘરે આવજે"]),
]
