/// The words of the place for posters. English, Hindi and Marathi, and Hindi in
/// English letters, because the phone's readers know these. Spelling does not matter beyond
/// what `wordsIn` puts right.
library;

/// What a poster is about: a class, a sale, a meeting, a job.
const String posterTopics = '''
class|classes|coaching|tuition|tuitions|course|courses|workshop|webinar|seminar|
training|camp|summer camp|dance camp|health camp|new batch|spoken english|
driving school|play school|day care|academy|
admission open|admissions open|open day|open house|exhibition|book fair|fair|
competition|contest|scholarship|career guidance|
sale|mega sale|clearance|offer|offers|discount|grand opening|now open|off on|
flat off|buy 1 get 1|buy one get one|get 1 free|exchange offer|opening offer|
general meeting|residents meeting|society meeting|meeting|plantation|plantation drive|
cleanliness drive|segregation drive|drive|celebration|day function|garba|dandiya|
sports day|water supply|power shutdown|power cut|road closed|shutdown|
hiring|vacancy|vacancies|job|jobs|job fair|walk in interview|recruitment|
work from home|part time|staff required|wanted|required|join our team|
check up camp|checkup camp|eye camp|blood donation|health checkup|free checkup|
body checkup|vaccination drive|polio|awareness|dental camp|
tournament|marathon|walkathon|trials|league|championship|race|races|
concert|festival|carnival|mela|show|flower show|food stalls|kavi sammelan|
tiffin|tiffin service|catering|for rent|to let|for sale|repair|packers and movers|
home service|cleaning|tour package|travel with us|makeup|parlour|parlor|salon|spa|
homemade|campaign|rally|registration drive|registration camp|skill training|
safety week|yojana|scheme|
कक्षा|कक्षाएं|क्लास|कोचिंग|ट्यूशन|कोर्स|प्रशिक्षण|कार्यशाला|शिविर|कैंप|समर कैंप|
नया बैच|योग शिविर|सीखें|शिकवणी|वर्ग सुरू|
प्रवेश प्रारंभ|प्रवेश शुरू|प्रवेश सुरू|में प्रवेश|एडमिशन|मेला|प्रदर्शनी|प्रदर्शन|
प्रतियोगिता|स्पर्धा|खुला दिवस|छात्रवृत्ति|
सेल|महासेल|छूट|ऑफर|शुभारंभ|भव्य उद्घाटन|उद्घाटन|नई दुकान|सवलत|
आम सभा|बैठक|वृक्षारोपण|पेड़ लगाओ|अभियान|ध्वजारोहण|गरबा|डांडिया|दिवस समारोह|
पानी की सप्लाई|पानी बंद|बिजली बंद|सड़क बंद|
भर्ती|आवश्यकता है|आवश्यकता|नौकरी|रोजगार|रोजगार मेला|पद खाली|स्टाफ चाहिए|इंटरव्यू|
नोकरी|पाहिजेत|
जांच शिविर|रक्तदान|रक्तदान शिविर|स्वास्थ्य शिविर|स्वास्थ्य जांच|पोलियो|जागरूकता|
टूर्नामेंट|मैराथन|दंगल|दौड़|कबड्डी|
कवि सम्मेलन|महोत्सव|नाटक|जादू|शो|संगीत|
टिफिन|कैटरिंग|किराए पर|बिकाऊ|टूर पैकेज|पार्लर|सफाई|घर के बने|
मतदाता जागरूकता|कौशल प्रशिक्षण|सुरक्षा सप्ताह|से बचाव|पानी बचाओ|
yoga classes|yoga camp|bharti|bharti shuru|shivir|pravesh shuru|chhoot|naukri|
''';

/// That it speaks to everybody, not to one person.
const String posterCalls = '''
all are welcome|all welcome|everyone welcome|everyone is welcome|all parents welcome|
all residents|for all residents|open to all|open for all|open for public|
for all ages|free for all|all ages|everybody welcome|
entry free|free entry|free admission|first class free|free demo|demo class|
register now|register today|register online|register at|registration open|
join now|join today|join us|join hands|enroll now|enrol now|
limited seats|seats limited|seats are limited|seats available|limited stock|
call now|call us|contact|contact us|enquire|enquire now|enquire today|whatsapp us|
visit us|visit our|visit your nearest|shop now|book now|order now|buy now|hurry|hurry up|
apply now|apply online|apply today|apply before|can apply|freshers|freshers can apply|
send your resume|walk in|we are hiring|volunteers needed|
admission open|admissions open|new batch|batches available|ages|age group|
offer valid|valid till stocks last|this weekend only|free home delivery|free delivery|
home delivery|starting at|starts at|up to|special offers|special discount|
bring your|bring your family|for kids and adults|free consultation|
last date to register|teams register|per team|per person|
same day visit|all brands|monthly plans available|passes at the gate|
for children|for all children|for students|for youth|ladies only|for girls|for everyone|showroom|lowest prices|for ladies|
please store water|use the bypass|traffic police|electricity department|
health department|municipal corporation|municipal|government scheme|
free parking|free for|onwards|
सभी|सभी का स्वागत|सभी का स्वागत है|सभी आमंत्रित|सादर आमंत्रित|सभी आएं|सभी के लिए|
सभी निवासी|सभी नागरिक|सभी बच्चे|सभी आयु वर्ग|सभी लाभ उठाएं|सर्वांचे स्वागत|
प्रवेश निःशुल्क|मुफ्त प्रवेश|निःशुल्क|मुफ्त|फ्री डेमो|मोफत|
सीटें सीमित|सीटें सीमित हैं|स्टॉक सीमित|सीमित|
संपर्क|संपर्क करें|आज ही संपर्क करें|संपर्क साधा|आज ही|जल्दी करें|जल्दी आएं|पधारें|
आवेदन करें|आवेदन की अंतिम तिथि|पंजीकरण चालू|पंजीकरण निःशुल्क|बुकिंग चालू|भर्ती चालू है|
सीधी भर्ती|प्रवेश शुरू|प्रवेश प्रारंभ|नया बैच|बैच शुरू|महिलाओं के लिए|बच्चों के लिए|
युवाओं के लिए|हर खरीद पर|ऑर्डर करें|होम डिलीवरी|उपलब्ध|ऑफर|भारी छूट|
नजदीकी|नजदीकी केंद्र|यातायात पुलिस|बिजली विभाग|स्वास्थ्य विभाग|नगर पालिका|नगर निगम|
परिवार के साथ आएं|भाग लें|इनाम जीतें|से बचाव|साइट देखने आएं|शामिल|
sampark karen|sampark karein|jaldi karein|aaj hi|
''';

/// One of these and the image stays where it is: it names the person or
/// somebody they know, was made for them, or is a greeting or of faith.
const String neverOnPosters = '''
wedding|weds|wed|marriage|married|engagement|reception|bride|groom|save the date|
request the pleasure|pleasure of your company|honour of your|with their families|
housewarming|house warming|griha pravesh|baby shower|naming ceremony|birthday|
birthday party|turns one|turns five|anniversary|retirement|farewell|reunion|
batch of|class of|in honour of|sangeet|haldi|mehendi ceremony|thread ceremony|
शुभ विवाह|विवाह|शादी का|सगाई|गृह प्रवेश|जन्मदिन|जन्मदिवस|नामकरण|मुंडन|प्रीतिभोज|
आपकी उपस्थिति|सपरिवार|वाढदिवस|लग्न|परिवार की ओर से|shaadi|shadi|vivah|janamdin|
mr|mrs|miss|ms|smt|shrimati|master|kumari|baby|श्री|श्रीमती|श्रीमान|कुमारी|स्वर्गीय|
name|naam|नाम|roll no|roll number|s o|d o|w o|son of|daughter of|
dear|respected|sir|madam|maam|yours|regards|sincerely|faithfully|principal|
subject|प्रिय|आदरणीय|महोदय|महोदया|भवदीय|प्रधानाचार्य|
your account|your policy|your loan|your booking|your registration|your application|
your admission|your appointment|your order|your seat|your report|your card|your flat|
your child|your son|your daughter|your ward|your ticket|your bill|your payment|
आपका खाता|आपका बिल|आपका बच्चा|आपकी बुकिंग|
confirmed|confirmation|successful|successfully|selected|selection list|shortlisted|
appointed|appointment|joining date|interview call|duty|allotment|allotted|allotment|
certificate of|certify|certified|awarded|congratulations|congrats|topper|toppers|
first prize|second prize|third prize|winner of|winners|well done|of the month|
proud of|promoted|passed|badge|bib|runner number|बधाई|प्रमाण पत्र|प्रमाणपत्र|
प्रथम स्थान|द्वितीय स्थान|अभिनंदन|माह का|
marks|marksheet|report card|report|reports|result|results|grade card|time table|timetable|
exam schedule|date sheet|hall ticket|admit card|syllabus|homework|uniform|book list|
परीक्षा|समय सारणी|परिणाम|अंक|
patient|prescription|diagnosis|dose|dosage|tablet|tablets|right eye|left eye|
blood group|discharge|admitted|advised|diet chart|vaccination card|health card|
मरीज|रोगी|पर्ची|गोली|
admit one|entry pass|event pass|gate pass|pass no|pass number|valid for|
not transferable|non transferable|boarding|pnr|seat no|bus ticket|
booking id|order id|ref no|registration no|application no|member no|membership|
पास क्रमांक|क्रम संख्या|क्रमांक|मतदाता सूची|
invoice|receipt|received|paid|total|balance|advance received|amount due|net amount|
due|dues|pending|overdue|outstanding|pay before|pay by|maintenance bill|bill|voucher|
gift card|coupon|warranty|keep this card|statement|statement of account|refund|
रसीद|बिल|देय राशि|प्राप्त|बकाया|जमा राशि|जमा रसीद|एडवांस|
identity card|id card|library card|donor card|visiting card|voter list|aadhaar|aadhar|
pan card|passport|driving licence|driving license|
bank|branch|loan|emi|policy|insurance|renewal|renew|expires|kyc|otp|code|password|
बैंक|शाखा|खाता|बीमा|लोन|
will remain closed|school will|holiday|विद्यालय बंद|स्कूल बंद|छुट्टी|अवकाश|
notice period|final notice|legal notice|warning|order no|terms|
i|me|my|mine|papa|mummy|mom|dad|uncle|aunty|didi|bhaiya|grandma|grandpa|love|
meri|mera|mere|mujhe|mujhko|मैं|मुझे|मेरा|मेरी|मेरे|मां|माँ|पापा|बेटा|दीदी|
भैया|चाचा|आई|बाबा|
lost|missing|last seen|answers to|blood needed|blood required|need blood|urgently for|
लापता|गुमशुदा|
death|condolence|condolences|prayer meeting|prayer meet|loving memory|beloved|rip|
rest in peace|remembering|funeral|उठावना|श्रद्धांजलि|शोक सभा|तेरहवीं|पुण्यतिथि|
happy|wishes|wishing|wish you|greetings|good morning|good night|mubarak|merry|
शुभकामनाएं|शुभकामना|हार्दिक|सुप्रभात|मुबारक|शुभेच्छा|
temple|mandir|masjid|mosque|church|gurdwara|gurudwara|dargah|bhandara|katha|puja|pooja|
aarti|arti|prasad|kirtan|langar|jagran|satsang|bhajan|namaz|iftar|quran|bible|gita|
carols|holy|prayer|prayers|pilgrimage|
भंडारा|कथा|पूजा|आरती|प्रसाद|कीर्तन|लंगर|जागरण|सत्संग|भजन|मंदिर में|मस्जिद|गुरुद्वारा|
चर्च|दरगाह|भक्त|पंडाल|मां दुर्गा|दर्शन|
''';

/// Our lists of papers know these as signs of one, but posters are full of
/// them too. Any other such sign keeps the image where it is.
const String alsoOnPosters = '''
municipal corporation|vaccination|vaccine|dental|dentist|dengue|diagnostic|diagnostics|
ration card|राशन कार्ड|blood sugar|blood pressure|dine in|cash on delivery|
registration form|application form|admission form|ultrasound|x ray|laboratory|pathology|
thyroid|cholesterol|blood test|physiotherapy|consultant|surgeon|physician|chemist|
टीकाकरण|ब्लड प्रेशर|रक्तचाप|opd|polio card|sonography|ecg|hotel booking|swiggy|zomato|
gram panchayat|cashier|certificate|मतदाता|batch|our team|शादी|terms and conditions|id proof|valid till|valid upto|arthritis|kidney|
medical store|bams|bhms|bds|mbbs|dialysis|show time|quotation|tuition fee|upi id|
phonepe|google pay|paytm|gpay|
''';
