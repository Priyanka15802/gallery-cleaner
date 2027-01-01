"""C53: the words of the New Year wave. Every line is written for this file; none is
copied from a real card, page, app or store. Names, shops, schools and societies come
from card_words.py and are invented. Numbers that could identify something are masked.

Never write a rule or a word of the rule book from these lines. They measure.
"""

LANGS = (("en", 60), ("hi", 50), ("hi-Latn", 30), ("mr", 20), ("gu", 10), ("bn", 10), ("ta", 10), ("te", 10))

# The main line of a New Year card. {year} is the year it wishes for.
WISH = {
    "en": ["Happy New Year {year}", "Happy New Year!", "Wishing you a Happy New Year", "Cheers to {year}",
           "Welcome {year}", "Happy New Year to you and your family", "A very Happy New Year {year}",
           "HAPPY NEW YEAR"],
    "hi": ["नव वर्ष {year} की हार्दिक शुभकामनाएँ", "नए साल की बधाई", "नया साल मुबारक हो",
           "नव वर्ष की शुभकामनाएं", "आपको नए साल {year} की ढेरों शुभकामनाएँ"],
    "hi-Latn": ["Naye saal ki hardik shubhkamnayein", "Naya saal mubarak ho {year}", "Nav varsh ki badhai",
                "Happy New Year {year} ji", "Naye saal ki dher saari shubhkamnayein"],
    "mr": ["नवीन वर्षाच्या हार्दिक शुभेच्छा", "नववर्षाच्या शुभेच्छा {year}", "नवीन वर्ष {year} च्या शुभेच्छा"],
    "gu": ["નવા વર્ષની હાર્દિક શુભકામનાઓ", "નવા વર્ષ {year}ની શુભેચ્છાઓ"],
    "bn": ["নতুন বছরের শুভেচ্ছা", "নতুন বছর {year}-এর শুভেচ্ছা"],
    "ta": ["இனிய புத்தாண்டு வாழ்த்துகள்", "புத்தாண்டு {year} நல்வாழ்த்துகள்"],
    "te": ["నూతన సంవత్సర శుభాకాంక్షలు", "{year} నూతన సంవత్సర శుభాకాంక్షలు"],
}

# A second, smaller line.
SUB = {
    "en": ["May this year bring you joy, health and peace", "New hopes, new dreams, new beginnings",
           "Have a wonderful year ahead", "Wishing you and your family a bright year",
           "May every day of the year be full of smiles", "Stay happy, stay blessed with good health"],
    "hi": ["नया साल आपके जीवन में खुशियाँ लाए", "नई उम्मीदें, नई खुशियाँ, नई शुरुआत",
           "आपका हर दिन मंगलमय हो", "सपरिवार स्वस्थ और प्रसन्न रहें"],
    "hi-Latn": ["Naya saal aapke jeevan mein khushiyan laaye", "Nayi umeedein, nayi khushiyan",
                "Aapka har din shubh ho", "Sada khush raho, swasth raho"],
    "mr": ["नवीन वर्ष आपणास सुख, समृद्धी आणि आरोग्य घेऊन येवो", "नवी उमेद, नवी स्वप्ने"],
    "gu": ["નવું વર્ષ આપના જીવનમાં ખુશીઓ લાવે"],
    "bn": ["নতুন বছর আপনার জীবনে আনন্দ নিয়ে আসুক"],
    "ta": ["இந்த புத்தாண்டு உங்கள் வாழ்வில் மகிழ்ச்சி தரட்டும்"],
    "te": ["ఈ కొత్త సంవత్సరం మీ జీవితంలో ఆనందం నింపాలి"],
}

# Goodbye to the old year, welcome to the new one: two lines.
GOODBYE = {
    "en": ["Goodbye {last} | Welcome {year}", "Bye bye {last} | Hello {year}", "Thank you {last} | Welcome {year}"],
    "hi": ["अलविदा {last} | स्वागत {year}", "अलविदा {last} | नए साल {year} का स्वागत"],
    "hi-Latn": ["Alvida {last} | Swagat {year}", "Bye bye {last} | Welcome {year}"],
    "mr": ["निरोप {last} | स्वागत {year}"],
    "gu": ["અલવિદા {last} | સ્વાગત {year}"],
    "bn": ["বিদায় {last} | স্বাগত {year}"],
    "ta": ["பிரியாவிடை {last} | வருக {year}"],
    "te": ["వీడ్కోలు {last} | స్వాగతం {year}"],
}

# Short New Year verses, written for this file.
VERSE = {
    "en": ["A new page, a new day | Let old worries fade away | May light fill every road you take",
           "Twelve new months, one clean start | Keep the friends close to your heart | Happy New Year"],
    "hi": ["बीते साल की यादें साथ रहें | नए साल में नए रंग भरें | हर दिन मुस्कान से शुरू हो",
           "नई सुबह, नया सवेरा | खुशियों से भरा हो घर तेरा | नव वर्ष मंगलमय हो"],
    "hi-Latn": ["Naya din, naya saal | Naye sapne, nayi umeed | Muskurate raho har pal",
                "Purani baatein peeche chhodo | Naye saal se rishta jodo | Happy New Year"],
    "mr": ["नवे वर्ष, नवी आशा | आनंदाने भरो दिशा | नववर्षाच्या शुभेच्छा"],
}

# A good morning that is also the first of January: two lines.
MORNING = {
    "en": ["Good Morning | Happy New Year {year}", "Good Morning and Happy New Year | Have a lovely first day"],
    "hi": ["सुप्रभात | नव वर्ष की हार्दिक शुभकामनाएँ", "शुभ प्रभात | नया साल मुबारक हो"],
    "hi-Latn": ["Good Morning | Naye saal ki shubhkamnayein", "Suprabhat | Naya saal mubarak"],
    "mr": ["शुभ सकाळ | नवीन वर्षाच्या हार्दिक शुभेच्छा"],
    "gu": ["સુપ્રભાત | નવા વર્ષની શુભેચ્છાઓ"],
    "bn": ["সুপ্রভাত | নতুন বছরের শুভেচ্ছা"],
    "ta": ["காலை வணக்கம் | இனிய புத்தாண்டு வாழ்த்துகள்"],
    "te": ["శుభోదయం | నూతన సంవత్సర శుభాకాంక్షలు"],
}

# A shop's or a housing society's wishes, with a name below. Made for everybody.
SHOP = {
    "en": ["Happy New Year {year} | Warm wishes from {kirana} | {name} and family",
           "Season's greetings and a Happy New Year | {kirana}"],
    "hi": ["नव वर्ष की शुभकामनाएँ | {kirana} की ओर से", "नए साल की बधाई | {kirana} परिवार"],
    "hi-Latn": ["Naye saal ki shubhkamnayein | {kirana} ki taraf se"],
    "mr": ["नवीन वर्षाच्या शुभेच्छा | {kirana} परिवाराकडून"],
}
SOCIETY = {
    "en": ["{society} wishes all residents a Happy New Year {year} | Managing Committee",
           "Happy New Year {year} | From the members of {society}"],
    "hi": ["{society} की ओर से सभी निवासियों को नव वर्ष की शुभकामनाएँ | प्रबंध समिति"],
    "mr": ["{society} तर्फे सर्व रहिवाशांना नवीन वर्षाच्या शुभेच्छा | व्यवस्थापन समिती"],
}

# --- Traps: what comes with the wave but must not be ticked --------------------

MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
          "November", "December"]

HOLIDAYS = [
    ("en", ["List of Holidays 2027", "{school}", "26 Jan, Tuesday   Republic Day", "15 Aug, Sunday   Independence Day",
            "2 Oct, Saturday   Gandhi Jayanti", "The office stays open on Saturdays unless listed"]),
    ("en", ["Bank Holidays 2027", "Branch XX{n}", "26 January   Republic Day", "Second and fourth Saturdays closed",
            "Please plan your visits"]),
    ("hi", ["अवकाश सूची 2027", "{school}", "26 जनवरी   गणतंत्र दिवस", "15 अगस्त   स्वतंत्रता दिवस",
            "2 अक्टूबर   गांधी जयंती"]),
]

PARTY_TICKET = [
    ("en", ["New Year's Eve Night 2027", "Entry pass   Couple", "31 Dec   8 pm onwards", "Pass No. NY{n}",
            "Venue: {society} club house", "₹{amt}   Non-refundable"]),
    ("en", ["Countdown Bash 2027", "Gold Screen Lawns", "31 December, 9 pm to 1 am", "Ticket ID XXXX{n}",
            "Total ₹{amt}", "Show this at the gate"]),
    ("hi", ["नव वर्ष संध्या 2027", "प्रवेश पास   परिवार", "31 दिसंबर   रात 8 बजे से", "पास क्रमांक {n}",
            "शुल्क ₹{amt}"]),
]

INVITE = [
    ("en", ["You are invited", "New Year's Eve dinner at our home", "31 December, 8 pm", "Flat {n}, {society}",
            "Please let us know by 30 Dec", "{name} and family"]),
    ("en", ["Join us to welcome 2027", "A small party for family and friends", "Thursday 31 Dec, 9 pm",
            "Do come with the kids", "Love, {name}"]),
    ("hi", ["आप सादर आमंत्रित हैं", "नव वर्ष की पूर्व संध्या पर भोज", "31 दिसंबर, रात 8 बजे",
            "फ़्लैट {n}, {society}", "{name} परिवार"]),
    ("hi-Latn", ["Aap sab aamantrit hain", "31 Dec ko raat 8 baje hamare ghar", "Naye saal ka swagat saath karein",
                 "{name} aur parivar"]),
]

BILL = [
    ("en", ["{kirana}", "Bill No. XX{n}   Date 01/01/2027", "Sugar 2 kg   1   ₹9X", "Paneer 500 g   1   ₹2XX",
            "Total   ₹{amt}", "Happy New Year, visit again"]),
    ("en", ["{sweets}", "Invoice XX{n}   01 Jan 2027", "Plum cake 1 kg   ₹6XX", "Kaju Katli 500 g   ₹4XX",
            "Total   ₹{amt}", "Wishing you a sweet New Year"]),
    ("en", ["Payment receipt", "Receipt No. XXXX{n}", "Date 01-01-2027", "Received with thanks ₹{amt}",
            "Maintenance for January 2027", "{society}"]),
    ("hi", ["{kirana}", "बिल संख्या XX{n}   दिनांक 01/01/2027", "चीनी 2 किलो   ₹9X", "कुल   ₹{amt}",
            "नव वर्ष की शुभकामनाएँ, फिर पधारें"]),
]

SCHOOL_NOTICE = [
    ("en", ["{school}", "Circular", "School reopens on Monday 4 January 2027 after the winter break",
            "Students report at 7:30 am in full uniform", "Principal"]),
    ("en", ["{school}", "Happy New Year to all our students and parents",
            "Unit test 3 begins on 11 January 2027. The timetable is attached", "Class Teacher"]),
    ("hi", ["{school}", "सूचना", "शीतकालीन अवकाश के बाद विद्यालय 4 जनवरी 2027 को खुलेगा", "प्रधानाचार्य"]),
]

OFFICE_NOTICE = [
    ("en", ["NOTICE", "Office timings from 1 January 2027", "Monday to Friday 9:30 am to 6 pm",
            "Attendance through the new app only", "HR Department"]),
    ("en", ["Happy New Year from the HR team", "Please submit your tax proofs by 15 January 2027",
            "Late submissions cannot be accepted", "HR Department"]),
    ("hi", ["सूचना", "1 जनवरी 2027 से कार्यालय का समय सुबह 10 से शाम 6 बजे", "सभी कर्मचारी ध्यान दें",
            "प्रशासन विभाग"]),
]

OFFER = [
    ("en", ["New Year Sale", "{kirana}", "Flat 20% off on all groceries", "Offer valid till 5 January 2027",
            "Call XXXXX XXX{n}"]),
    ("en", ["Happy New Year 2027", "Special offer at {salon}", "Haircut and facial ₹{amt} only",
            "Till 10 January 2027", "Book your slot now"]),
    ("hi", ["नव वर्ष धमाका सेल", "{kirana}", "सभी सामान पर 15% की छूट", "ऑफ़र 7 जनवरी 2027 तक",
            "संपर्क XXXXX XXX{n}"]),
]

CHILD = [
    ("en", ["Happy New Year", "Mumma Papa", "I love you", "by {name}"]),
    ("en", ["HAPPY NEW YEAR 2027", "to my Dadi", "from {name}"]),
    ("hi-Latn", ["Happy New Year Nani", "love {name}"]),
]

DEITY = [
    ("hi", ["जय श्री गणेश", "नव वर्ष 2027 मंगलमय हो", "गणपति बप्पा सबका भला करें"]),
    ("hi", ["जय माता दी", "नए साल की शुभकामनाएँ", "माँ का आशीर्वाद सदा बना रहे"]),
    ("en", ["Om Sai Ram", "Happy New Year 2027", "May Baba bless you and your family"]),
    ("en", ["May God bless you in the New Year", "Praise the Lord", "Happy New Year 2027"]),
    ("hi-Latn", ["Jai Shri Krishna", "Naye saal ki shubhkamnayein", "Prabhu ki kripa bani rahe"]),
    ("en", ["Waheguru ji ka Khalsa, Waheguru ji ki Fateh", "Happy New Year 2027"]),
]

BANNER = ["HAPPY NEW YEAR 2027", "Happy New Year", "WELCOME 2027", "HAPPY NEW YEAR"]
