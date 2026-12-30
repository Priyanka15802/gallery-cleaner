/// The words of the place for news, tips and messages (C51). English, Hindi and
/// Hindi in English letters, because the phone's readers know these. Spelling
/// does not matter beyond what `wordsIn` puts right. Each phrase counts once, so
/// an image needs several different ones.
library;

/// What a cutting from a newspaper says: who announced what, prices, weather.
const String newsSigns = '''
news|breaking news|latest news|daily news|times|herald|express|chronicle|tribune|
said|said on|officials said|announced|announced on|has announced|has decided|
according to|government|state government|ministry|department|corporation|
municipal corporation|civic body|police|traffic police|district|districts|state|
city|residents|commuters|farmers|traders|passengers|public|officials|authorities|
crore|lakh|percent|per litre|prices|price|rise|rises|risen|fall|fell|record|
weather|weather department|alert|orange alert|warning|heavy rain|rain|rains|
cold wave|heat wave|fog|monsoon|temperature|temperatures|degrees|
trains|flights|railway|railways|metro|bus service|flyover|bridge|road|roads|
diversion|diversions|repairs|water supply|power|tariff|electricity|
board exams|timetable|website|scheme|project|drive|camp|camps|rules|new rules|
compulsory|fine|helmets|schools|reopened|vacation|market|wholesale|

next month|on monday|on tuesday|on wednesday|on thursday|on friday|on saturday|
on sunday|last week|this week|this year|last year|
खबर|समाचार|ताजा खबर|दैनिक|प्रभात|संदेश|घोषणा|घोषणा की|बताया|कहा|अनुसार|
सरकार|राज्य सरकार|मंत्रालय|विभाग|नगर निगम|निगम|पुलिस|यातायात पुलिस|जिले|जिला|
राज्य|शहर|लोगों|लोगों को|किसानों|व्यापारियों|यात्रियों|अधिकारियों|अधिकारियों ने|
करोड़|लाख|प्रतिशत|प्रति लीटर|दाम|दामों|बढ़ोतरी|रिकॉर्ड|मौसम|मौसम विभाग|
चेतावनी|बारिश|भारी बारिश|ठंड|कोहरे|कोहरा|लू|तापमान|डिग्री|ट्रेनें|रेलवे|मेट्रो|
बसें|पुल|सड़कों|सड़क|मरम्मत|पानी की सप्लाई|बिजली|दरें|बोर्ड|अभियान|
मंडी|थोक|खुदरा|फसल|फैसला|आयोग|उद्योगों|नियम|नए नियम|जुर्माना|वाहनों|स्कूल|हफ्ते|
आम लोग|लोग|
अगले महीने|सोमवार|मंगलवार|बुधवार|गुरुवार|शुक्रवार|शनिवार|रविवार|इस साल|पिछले साल|
''';

/// Tips for health and home.
const String tipSigns = '''
tips|tip|health tips|kitchen tips|home remedies|remedies|remedy|benefits|benefits of|
ways to|how to|habits|simple ways|hacks|kitchen hacks|care|skin care|
health|healthy|heart|digestion|immunity|bones|sleep|better sleep|stress|
drink|drink water|warm water|water|eat|eat right|avoid|daily|every day|a day|
fruits|vegetables|green vegetables|seasonal fruits|walk|walking|exercise|fit|
honey|ginger|lemon|turmeric|milk|curd|buttermilk|coconut water|salt|sugar|
kitchen|cleaning|baking soda|vinegar|fridge|save electricity|save water|save gas|
budget|keep|store|soak|wash|clean|minutes|glasses|cups|tap|taps|bucket|
brushing|children|screen time|play|limit|
सेहत|स्वास्थ्य|स्वस्थ|टिप्स|नुस्खे|घरेलू नुस्खे|घरेलू उपाय|उपाय|फायदे|के फायदे|
तरीके|आसान तरीके|आदतें|देखभाल|पाचन|नींद|अच्छी नींद|तनाव|दिल|हड्डियां|
पिएं|पानी पिएं|गुनगुना पानी|खाएं|बचें|न खाएं|रोज|रोजाना|दिन में|टहलें|चलें|
फल|सब्जियां|हरी सब्जी|शहद|अदरक|नींबू|हल्दी|दूध|दही|छाछ|नारियल पानी|नमक|
रसोई|सफाई|बेकिंग सोडा|सिरका|फ्रिज|बिजली बचाने|पानी बचाएं|गैस बचाने|
रखें|भिगो|धोएं|मिनट|गिलास|नल|बाल्टी|ब्रश|बच्चों|बच्चे|माता पिता|खेलें|
''';

/// "Share this with everyone": warnings and advice that are passed on.
const String shareSigns = '''
share|please share|share with|share with everyone|share with all|share this|
share in all groups|forward|forward to|forward this|please forward|forward to all|
all groups|all your groups|your groups|everyone|everyone you know|all your|
with all|to all|message|important message|a message|please read|must read|
beware|beware of|be careful|alert|helpline|fraud|fake|scam|safety|advisory|
do not|never|always|tell your|your family|loved ones|
शेयर|शेयर करें|जरूर शेयर करें|आगे भेजें|भेजें|सभी को|सबको|सबके साथ|
सभी ग्रुप|ग्रुप में|सभी ग्रुप में|संदेश|जरूरी सूचना|जरूरी|जरूर|पढ़ें|सावधान|
सावधानियां|ठगी|फर्जी|हेल्पलाइन|सुरक्षा|सलाह|न करें|कभी|हमेशा|बताएं|परिवार को|
अपनों|
''';

/// Jokes with much writing.
const String jokeSigns = '''
joke|jokes|joke of the day|funny|funny joke|laugh|laugh out loud|laughed|smile|
smile please|ha ha|ha ha ha|lol|today s joke|joke time|funny story|
teacher|student|students|class|husband|wife|pappu|doctor|patient|waiter|customer|
interviewer|candidate|shopkeeper|son|papa|friend|grandfather|grandson|man|
asked|said|replied|
चुटकुला|आज का चुटकुला|चुटकुले|जोक|मजेदार|मजेदार चुटकुला|हंसी|हंसते|हंसते रहिए|
हंसिए|ठहाका|मुस्कुराइए|हा हा|हा हा हा|टीचर|छात्र|पति|पत्नी|पप्पू|डॉक्टर|मरीज|
वेटर|ग्राहक|दुकानदार|बेटा|पापा|मम्मी|दोस्त|आदमी|पूछा|बोला|कहा|
''';

/// Of the signs above, at least one has to say what kind of message it is. A
/// saying about health is full of the others: "eat on time, walk a little".
const String namingSigns = '''
news|times|herald|express|chronicle|tribune|daily|post|daily news|said|announced|
officials|officials said|government|ministry|department|corporation|police|alert|
warning|prices|per litre|crore|lakh|percent|weather|heavy rain|cold wave|heat wave|
fog|trains|flights|traffic|new rules|compulsory|
tips|tip|health tips|kitchen tips|home remedies|remedies|remedy|benefits|
benefits of|ways to|how to|habits|simple ways|hacks|kitchen hacks|skin care|
eat right|drink|avoid|save water|save electricity|save gas|
share|please share|share with|share this|forward|forward to|please forward|
message|important message|please read|must read|beware|beware of|helpline|
advisory|joke|jokes|joke of the day|funny|funny joke|laugh|laugh out loud|
smile please|ha ha|joke time|funny story|
खबर|समाचार|दैनिक|घोषणा|बताया|अधिकारियों|सरकार|विभाग|पुलिस|चेतावनी|दाम|
बढ़ोतरी|कोहरे|ट्रेनें|बारिश|भारी बारिश|नियम|जुर्माना|यात्रियों|करोड़|लाख|प्रतिशत|
मौसम|
टिप्स|नुस्खे|उपाय|फायदे|के फायदे|तरीके|आसान तरीके|आदतें|देखभाल|सावधानियां|
क्या खाएं|पिएं|खाएं|बचें|पानी बचाएं|बिजली बचाने|गैस बचाने|
शेयर|शेयर करें|आगे भेजें|भेजें|संदेश|जरूरी सूचना|सावधान|हेल्पलाइन|सलाह|
चुटकुला|आज का चुटकुला|जोक|मजेदार|हंसी|हंसते रहिए|हंसिए|ठहाका|मुस्कुराइए|हा हा|
''';

/// What only a paper or a message for one person, a family, a school, a bank
/// or an office says. One of these and it stays where it is.
const String neverInNews = '''
dear|respected|mr|mrs|ms|smt|shrimati|kumari|dr|
regards|sincerely|yours|faithfully|principal|class teacher|secretary|manager|
branch manager|hr|hr department|hr manager|team lead|employees|to all employees|
circular|circular no|office order|offer letter|salary slip|
your ward|your child|your son|your daughter|your fee|your leave|your loan|
your order|your booking|your card|your flat|account ending|
account no|account number|ending with|a c|kyc|branch|loan|emi|fixed deposit|
invoice|receipt|received with thanks|amount due|amount payable|payable|due date|
due on|consumer no|consumer number|units used|paid by|net pay|credited|refund|
booking number|booking id|order id|reference|pnr|coach|seat|gate|boarding|
boarding pass|flight|e ticket|movie ticket|bus ticket|passenger|show|
report|reports|reported by|lab report|report card|result|results|marks|marks card|
prescription|clinic|test|patient name|vaccination card|date of birth|blood group|
identity card|id card|employee id|
our son|our daughter|our family|our home|our house|our new|our little|our beloved|
our dear|my son|my daughter|family trip|family update|family meeting|new address|
blessings|prayers|thank you all|thank you everyone|proud moment|congratulations|
wedding of|wedding invitation|wedding card|invite|invited|invitation|you are invited|birthday|first birthday|
house warming|housewarming|griha pravesh|in loving memory|passing|sorrow|
prayer meeting|condolence|condolences|love|confirmed|delivered|delivered to|
booking done|booked|valid for|valid till|for login|
parent teacher|diary|admission|
प्रिय|आदरणीय|श्रीमान|श्रीमती|श्री|कुमारी|महोदय|डॉ|प्रधानाचार्य|अभिभावक|
कक्षा अध्यापक|प्रबंधक|सचिव|कर्मचारियों|सभी कर्मचारियों|कार्यालय|कार्यालय आदेश|
आपके बच्चे|आपका बच्चा|आपका खाता|शाखा|शाखा प्रबंधक|ऋण|किस्त|सावधि जमा|
रसीद|बिल|देय राशि|उपभोक्ता|उपभोक्ता संख्या|अंतिम तारीख|प्राप्त हुए|ऑर्डर|
ऑर्डर संख्या|टिकट|सीट|यात्री|पर्चा|रिपोर्ट|जांच रिपोर्ट|परिणाम|अंक|उत्तीर्ण|
पहचान पत्र|पिता का नाम|जन्म तिथि|
हमारे परिवार|हमारी बेटी|हमारे बेटे|हमारा बेटा|हमारे बच्चे|परिवार की बैठक|
आशीर्वाद|दुआओं|दुआ|धन्यवाद|खुशखबरी|विवाह|शुभ विवाह|आमंत्रित|सपरिवार|निवेदक|
निधन|शोक|शोक सभा|श्रद्धांजलि|छुट्टी|
''';

/// Our lists of papers know these as signs of one, but news and tips are full
/// of them too. Any other such sign keeps the image where it is.
const String alsoInNews = '''
municipal corporation|vaccination|dengue|blood sugar|blood pressure|ration card|
राशन कार्ड|ब्लड प्रेशर|doctor|doctors|hospital|medicine|antibiotics|डॉक्टर|
डॉक्टरों|दवा|भुगतान|payment|zomato|swiggy|twice a day|three times a day|
दिन में दो बार|otp|ओटीपी|do not share|patient|मरीज|
''';
