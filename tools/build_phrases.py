"""Builds assets/data/phrases.json: everyday phrases in Indian languages.

Six everyday phrases in each of 14 languages, in the language's own script,
written out in English letters, with what they mean. Only languages we're
confident about are included; more can be added once a native speaker has
checked them.

Run: python tools/build_phrases.py
"""

import json
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "data" / "phrases.json"
CHALLENGE = "learn_phrases"

KEYS = [
    ("hello", "Hello"),
    ("thank_you", "Thank you"),
    ("how_are_you", "How are you?"),
    ("your_name", "What is your name?"),
    ("delicious", "Very tasty!"),
    ("see_you", "See you again"),
]

# (id, name, own name, script, where spoken, fact, phrases[key] = (script, said))
LANGUAGES = [
    ("hindi", "Hindi", "हिन्दी", "Devanagari",
     "Across North and Central India",
     "Hindi is spoken by more people in India than any other language.",
     {"hello": ("नमस्ते", "Namaste"),
      "thank_you": ("धन्यवाद", "Dhanyavaad"),
      "how_are_you": ("आप कैसे हैं?", "Aap kaise hain?"),
      "your_name": ("आपका नाम क्या है?", "Aapka naam kya hai?"),
      "delicious": ("बहुत स्वादिष्ट!", "Bahut swaadisht!"),
      "see_you": ("फिर मिलेंगे", "Phir milenge")}),
    ("bengali", "Bengali", "বাংলা", "Bengali",
     "West Bengal, Tripura and Assam's Barak Valley",
     "India's national anthem was written in Bengali, by Rabindranath Tagore.",
     {"hello": ("নমস্কার", "Nomoshkar"),
      "thank_you": ("ধন্যবাদ", "Dhonnobad"),
      "how_are_you": ("কেমন আছেন?", "Kemon achhen?"),
      "your_name": ("আপনার নাম কী?", "Apnar naam ki?"),
      "delicious": ("খুব সুস্বাদু!", "Khub sushadu!"),
      "see_you": ("আবার দেখা হবে", "Abar dekha hobe")}),
    ("marathi", "Marathi", "मराठी", "Devanagari",
     "Maharashtra and Goa",
     "Marathi has one of the oldest written traditions in India, going back over a thousand years.",
     {"hello": ("नमस्कार", "Namaskar"),
      "thank_you": ("धन्यवाद", "Dhanyavaad"),
      "how_are_you": ("तुम्ही कसे आहात?", "Tumhi kase aahat?"),
      "your_name": ("तुमचं नाव काय आहे?", "Tumcha naav kay aahe?"),
      "delicious": ("खूप चविष्ट!", "Khup chavishta!"),
      "see_you": ("पुन्हा भेटू", "Punha bhetu")}),
    ("gujarati", "Gujarati", "ગુજરાતી", "Gujarati",
     "Gujarat, Dadra and Nagar Haveli, and Daman and Diu",
     "Gujarati script has no line along the top, unlike Hindi.",
     {"hello": ("નમસ્તે", "Namaste"),
      "thank_you": ("આભાર", "Aabhaar"),
      "how_are_you": ("કેમ છો?", "Kem chho?"),
      "your_name": ("તમારું નામ શું છે?", "Tamaru naam shu chhe?"),
      "delicious": ("ખૂબ સ્વાદિષ્ટ!", "Khub swaadisht!"),
      "see_you": ("આવજો", "Aavjo")}),
    ("punjabi", "Punjabi", "ਪੰਜਾਬੀ", "Gurmukhi",
     "Punjab, and parts of Haryana, Delhi and Chandigarh",
     "Punjabi is a tonal language: the pitch of a word can change its meaning.",
     {"hello": ("ਸਤ ਸ੍ਰੀ ਅਕਾਲ", "Sat Sri Akal"),
      "thank_you": ("ਧੰਨਵਾਦ", "Dhanvaad"),
      "how_are_you": ("ਤੁਸੀਂ ਕਿਵੇਂ ਹੋ?", "Tusi kiven ho?"),
      "your_name": ("ਤੁਹਾਡਾ ਨਾਮ ਕੀ ਹੈ?", "Tuhada naam ki hai?"),
      "delicious": ("ਬਹੁਤ ਸੁਆਦ!", "Bahut suaad!"),
      "see_you": ("ਫੇਰ ਮਿਲਾਂਗੇ", "Pher milange")}),
    ("tamil", "Tamil", "தமிழ்", "Tamil",
     "Tamil Nadu and Puducherry",
     "Tamil is one of the oldest living languages in the world, with poems over 2,000 years old.",
     {"hello": ("வணக்கம்", "Vanakkam"),
      "thank_you": ("நன்றி", "Nandri"),
      "how_are_you": ("எப்படி இருக்கீங்க?", "Eppadi irukkeenga?"),
      "your_name": ("உங்கள் பெயர் என்ன?", "Ungal peyar enna?"),
      "delicious": ("ரொம்ப சுவையா இருக்கு!", "Romba suvaiya irukku!"),
      "see_you": ("போயிட்டு வரேன்", "Poyittu varen")}),
    ("telugu", "Telugu", "తెలుగు", "Telugu",
     "Andhra Pradesh and Telangana",
     "Because so many of its words end in vowels, Telugu has been called the 'Italian of the East'.",
     {"hello": ("నమస్కారం", "Namaskaram"),
      "thank_you": ("ధన్యవాదాలు", "Dhanyavaadaalu"),
      "how_are_you": ("ఎలా ఉన్నారు?", "Ela unnaru?"),
      "your_name": ("మీ పేరు ఏమిటి?", "Mee peru emiti?"),
      "delicious": ("చాలా రుచిగా ఉంది!", "Chaala ruchiga undi!"),
      "see_you": ("మళ్ళీ కలుద్దాం", "Malli kaluddaam")}),
    ("kannada", "Kannada", "ಕನ್ನಡ", "Kannada",
     "Karnataka",
     "Kannada writers have won more Jnanpith Awards, India's top literary prize, than writers in most languages.",
     {"hello": ("ನಮಸ್ಕಾರ", "Namaskara"),
      "thank_you": ("ಧನ್ಯವಾದಗಳು", "Dhanyavaadagalu"),
      "how_are_you": ("ಹೇಗಿದ್ದೀರಾ?", "Hegiddira?"),
      "your_name": ("ನಿಮ್ಮ ಹೆಸರು ಏನು?", "Nimma hesaru enu?"),
      "delicious": ("ತುಂಬಾ ರುಚಿಯಾಗಿದೆ!", "Tumba ruchiyaagide!"),
      "see_you": ("ಮತ್ತೆ ಸಿಗೋಣ", "Matte sigona")}),
    ("malayalam", "Malayalam", "മലയാളം", "Malayalam",
     "Kerala and Lakshadweep",
     "'Malayalam' reads the same backwards and forwards in English letters.",
     {"hello": ("നമസ്കാരം", "Namaskaram"),
      "thank_you": ("നന്ദി", "Nanni"),
      "how_are_you": ("സുഖമാണോ?", "Sukhamaano?"),
      "your_name": ("നിങ്ങളുടെ പേര് എന്താണ്?", "Ningalude peru enthaanu?"),
      "delicious": ("നല്ല രുചിയുണ്ട്!", "Nalla ruchiyundu!"),
      "see_you": ("പിന്നെ കാണാം", "Pinne kaanaam")}),
    ("odia", "Odia", "ଓଡ଼ିଆ", "Odia",
     "Odisha",
     "Odia letters are round because they were first written on palm leaves, which straight lines would tear.",
     {"hello": ("ନମସ୍କାର", "Namaskar"),
      "thank_you": ("ଧନ୍ୟବାଦ", "Dhanyabaad"),
      "how_are_you": ("ଆପଣ କେମିତି ଅଛନ୍ତି?", "Aapana kemiti achhanti?"),
      "your_name": ("ଆପଣଙ୍କ ନାଁ କଣ?", "Aapananka naa kana?"),
      "delicious": ("ବହୁତ ସ୍ୱାଦିଷ୍ଟ!", "Bahut swaadishta!"),
      "see_you": ("ପୁଣି ଦେଖା ହେବ", "Puni dekha heba")}),
    ("urdu", "Urdu", "اردو", "Perso-Arabic (Nastaliq)",
     "Across India, especially Telangana, Uttar Pradesh, Bihar and Jammu & Kashmir",
     "Urdu is written right to left, and its poetry, like ghazals, is loved across India.",
     {"hello": ("السلام علیکم", "Assalam-o-alaikum"),
      "thank_you": ("شکریہ", "Shukriya"),
      "how_are_you": ("آپ کیسے ہیں؟", "Aap kaise hain?"),
      "your_name": ("آپ کا نام کیا ہے؟", "Aap ka naam kya hai?"),
      "delicious": ("بہت لذیذ!", "Bahut lazeez!"),
      "see_you": ("پھر ملیں گے", "Phir milenge")}),
    ("assamese", "Assamese", "অসমীয়া", "Assamese",
     "Assam",
     "Assamese uses the letter 'x' for a soft 'h' sound, as in 'Axom', its own name for Assam.",
     {"hello": ("নমস্কাৰ", "Nomoskar"),
      "thank_you": ("ধন্যবাদ", "Dhonyobad"),
      "how_are_you": ("আপুনি কেনে আছে?", "Apuni kene ase?"),
      "your_name": ("আপোনাৰ নাম কি?", "Apunar naam ki?"),
      "delicious": ("বৰ সোৱাদী!", "Bor xuadi!"),
      "see_you": ("আকৌ লগ পাম", "Aakou lag paam")}),
    ("nepali", "Nepali", "नेपाली", "Devanagari",
     "Sikkim, and the Darjeeling hills of West Bengal",
     "Nepali is an official language of Sikkim.",
     {"hello": ("नमस्ते", "Namaste"),
      "thank_you": ("धन्यवाद", "Dhanyabaad"),
      "how_are_you": ("तपाईंलाई कस्तो छ?", "Tapailai kasto chha?"),
      "your_name": ("तपाईंको नाम के हो?", "Tapaiko naam ke ho?"),
      "delicious": ("धेरै मीठो!", "Dherai mitho!"),
      "see_you": ("फेरि भेटौँला", "Pheri bhetaula")}),
    ("sanskrit", "Sanskrit", "संस्कृतम्", "Devanagari",
     "Studied across India; spoken in a few villages like Mattur in Karnataka",
     "Many Indian languages took words from Sanskrit, so you'll recognise some already.",
     {"hello": ("नमस्ते", "Namaste"),
      "thank_you": ("धन्यवादः", "Dhanyavaadah"),
      "how_are_you": ("कथम् अस्ति भवान्?", "Katham asti bhavaan?"),
      "your_name": ("भवतः नाम किम्?", "Bhavatah naama kim?"),
      "delicious": ("अतीव स्वादु!", "Ateeva swaadu!"),
      "see_you": ("पुनः मिलामः", "Punah milaamah")}),
]


def build():
    items = []
    for lid, name, own, script, where, fact, phrases in LANGUAGES:
        assert set(phrases) == {k for k, _ in KEYS}, lid
        subs = []
        for key, english in KEYS:
            text, said = phrases[key]
            subs.append({
                "id": f"phrase_{lid}__{key}",
                "name": f"{english} in {name}",
                "description": f"{said} ({text})",
                "key": key,
                "english": english,
                "script_text": text,
                "said": said,
            })
        items.append({
            "id": f"phrase_{lid}",
            "challenge_id": CHALLENGE,
            "name": name,
            "category": script,
            "filter_group": "Language",
            "about": fact,
            "aliases": [own],
            "howToSteps": [f"{s['english']}: {s['said']}" for s in subs],
            "keywords": [name.lower(), "language", "phrase", "hello", "thank you"],
            "metadata": {"Script": script, "Spoken in": where},
            "sub_items": [{"id": s["id"], "name": s["name"], "description": s["description"]}
                          for s in subs],
            "language": {
                "own_name": own, "script": script, "where": where, "fact": fact,
                "phrases": [{k: s[k] for k in ("id", "key", "english", "script_text", "said")}
                            for s in subs],
            },
        })
    OUT.write_text(json.dumps({
        "challenge_id": CHALLENGE, "version": 1,
        "phrase_keys": [{"key": k, "english": e} for k, e in KEYS],
        "items": items,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(OUT.name, len(items), "languages,", len(items) * len(KEYS), "phrases")


if __name__ == "__main__":
    build()
