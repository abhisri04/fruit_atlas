"""Builds the Watch section's data.

assets/data/watch_live.json   Watch Live: performances, festivals and
                              ceremonies, sport and nature, across India.
assets/data/watch_films.json  Indian Cinema Classics: films in many Indian
                              languages, with year, language and director.

Rules: facts only (no ratings, no rankings, no streaming services, no
posters, no prices, no spoilers). Live events only where they recur every
year or every day, so the list never goes out of date. Film years and
directors are checked against Wikidata (tools/check_watch_films.py).

Run: python tools/build_watch.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIVE_OUT = ROOT / "assets" / "data" / "watch_live.json"
FILMS_OUT = ROOT / "assets" / "data" / "watch_films.json"

DANCE, MUSIC, FEST, SPORT, NATURE = (
    "Dance & theatre", "Music", "Festivals & ceremonies", "Sport", "Nature")
LIVE_KINDS = [DANCE, MUSIC, FEST, SPORT, NATURE]


def L(name, kind, place, states, when, about, tip):
    return dict(name=name, kind=kind, place=place, states=states, when=when,
                about=about, tip=tip)


LIVE = [
    # Dance & theatre
    L("Kathakali", DANCE, "Kochi, Kerala", ["KL"], "All year",
      "Classical dance-drama from Kerala, with painted green faces and huge skirts.",
      "Arrive early: many shows in Kochi let you watch the make-up being applied."),
    L("Koodiyattam", DANCE, "Kerala", ["KL"], "All year",
      "One of the oldest living forms of Sanskrit theatre, recognised by UNESCO.",
      "Look for a short performance at a cultural centre if a temple night is too long."),
    L("Theyyam", DANCE, "Kannur and Kasaragod, Kerala", ["KL"], "Winter to early summer",
      "A ritual performance where a dancer in towering costume becomes a deity.",
      "Shows often run through the night in village shrines; dress modestly and keep a respectful distance."),
    L("Mohiniyattam", DANCE, "Kerala", ["KL"], "All year",
      "A graceful classical dance of Kerala, performed in white and gold.",
      "Watch the hands and eyes: the story is told through them."),
    L("Bharatanatyam", DANCE, "Chennai, Tamil Nadu", ["TN"], "December is the peak",
      "Tamil Nadu's classical dance, precise and full of storytelling.",
      "Chennai's December music and dance season packs in hundreds of performances."),
    L("Kuchipudi", DANCE, "Andhra Pradesh", ["AP"], "All year",
      "A classical dance-drama from Andhra Pradesh, quick and expressive.",
      "Look out for a dancer balancing on the rim of a brass plate."),
    L("Odissi", DANCE, "Konark, Odisha", ["OD"], "December",
      "Odisha's classical dance, with sculptural poses like temple carvings.",
      "The Konark Dance Festival is held each December by the Sun Temple."),
    L("Kathak", DANCE, "Lucknow, Jaipur or Varanasi", ["UP", "RJ"], "All year",
      "North India's classical dance of fast spins and ringing ankle bells.",
      "The Khajuraho Dance Festival each February stages classical dance by the temples."),
    L("Manipuri dance", DANCE, "Imphal, Manipur", ["MN"], "All year",
      "A gentle, flowing classical dance from Manipur, often about Krishna.",
      "Look for a Ras Lila performance around the full-moon festivals."),
    L("Sattriya", DANCE, "Majuli, Assam", ["AS"], "All year",
      "A classical dance born in Assam's Vaishnava monasteries, the satras.",
      "The satras on Majuli island are the place to see it in its home."),
    L("Yakshagana", DANCE, "Coastal Karnataka", ["KA"], "Winter to early summer",
      "Coastal Karnataka's dance-drama of epic stories, often through the night.",
      "Open-air village shows are part of the experience: bring a shawl."),
    L("Chhau", DANCE, "Purulia, Seraikela or Mayurbhanj", ["WB", "JH", "OD"], "Spring festivals",
      "A martial dance of eastern India; in Purulia and Seraikela it is danced in masks.",
      "The Chaitra Parva festival in spring is the traditional season."),
    L("Bihu dance", DANCE, "Assam", ["AS"], "Mid-April",
      "Joyful, fast dancing that marks the Assamese new year, Rongali Bihu.",
      "Every town has stages and village fields fill with dancers and drummers."),
    L("Ghoomar", DANCE, "Rajasthan", ["RJ"], "Festivals and weddings",
      "Rajasthan's twirling dance in swirling, mirror-worked skirts.",
      "Teej and Gangaur festivals are good times to catch it."),
    L("Lavani", DANCE, "Maharashtra", ["MH"], "All year",
      "Maharashtra's fast, powerful song-and-dance to the beat of the dholki.",
      "Traditional Lavani theatres in Pune keep the form alive."),
    L("Garba night", DANCE, "Gujarat", ["GJ"], "Navratri (September or October)",
      "Nine nights of circle dances for Navratri, with whole cities joining in.",
      "Even if you don't dance, the sound and colour are worth watching."),
    L("Ramlila", DANCE, "Across North India", ["UP", "DL"], "Before Dussehra",
      "The story of Rama performed on open stages over many nights.",
      "Ramnagar near Varanasi stages one that lasts about a month, across the town."),
    L("Jatra", DANCE, "West Bengal", ["WB"], "Autumn and winter",
      "Bengal's travelling folk theatre: loud, musical and full of drama.",
      "Shows start late and run long, much like a festival in themselves."),
    L("Kathputli puppet show", DANCE, "Rajasthan", ["RJ"], "All year",
      "Rajasthan's string puppets act out folk tales to live music.",
      "Small shows in Jaipur and Udaipur are good with children."),
    L("A play at a theatre", DANCE, "Any city", [], "All year",
      "Watch actors live on stage, a few metres away.",
      "Pick something in your own language, or a short play to start."),
    # Music
    L("Hindustani classical concert", MUSIC, "Any city", [], "Winter is festival season",
      "Raga music of the north: a slow start that builds to a fast finish.",
      "Pune's Sawai Gandharva festival each December runs late into the night."),
    L("Carnatic music concert", MUSIC, "Chennai, Tamil Nadu", ["TN"], "December is the peak",
      "South India's classical music, rich in rhythm and devotional songs.",
      "During the December season, morning concerts are short and easy to drop into."),
    L("Qawwali at Nizamuddin", MUSIC, "Delhi", ["DL"], "Thursday evenings",
      "Sufi devotional singing at the dargah of Hazrat Nizamuddin.",
      "Cover your head, leave shoes outside, and go before sunset to find a place."),
    L("Baul singers", MUSIC, "West Bengal", ["WB"], "January",
      "Wandering mystic singers of Bengal with the one-stringed ektara.",
      "The Joydev Kenduli fair in January gathers Bauls from across Bengal."),
    L("Tyagaraja Aradhana", MUSIC, "Thiruvaiyaru, Tamil Nadu", ["TN"], "January",
      "Musicians gather by the Kaveri to sing the saint-composer Tyagaraja's songs together.",
      "The massed group singing on the main day is unforgettable."),
    L("Ziro Music Festival", MUSIC, "Ziro, Arunachal Pradesh", ["AR"], "September",
      "An outdoor music festival in the rice fields of the Ziro valley.",
      "Pack for rain and cold nights; it's in the hills."),
    L("A live concert", MUSIC, "Any city", [], "All year",
      "Any music you love, played live in front of you.",
      "A small venue can feel more special than a stadium."),
    # Festivals & ceremonies
    L("Ganga Aarti in Varanasi", FEST, "Dashashwamedh Ghat, Varanasi", ["UP"], "Every evening",
      "Priests swing great flaming lamps by the river as bells ring at dusk.",
      "Watch from a boat on the river for the best view."),
    L("Ganga Aarti in Haridwar", FEST, "Har Ki Pauri, Haridwar", ["UK"], "Every evening",
      "Hundreds of floating lamps set off on the Ganga at sunset.",
      "Arrive early; the ghat fills up well before it starts."),
    L("Beating Retreat at Attari–Wagah", FEST, "Attari, Punjab", ["PB"], "Every evening",
      "The high-kicking flag-lowering ceremony at the India–Pakistan border.",
      "Carry ID and reach a couple of hours early; bags are usually not allowed."),
    L("Republic Day Parade", FEST, "Kartavya Path, New Delhi", ["DL"], "26 January",
      "India's grand parade of the armed forces and state tableaux.",
      "Passes are needed; the full dress rehearsal a few days before is another chance."),
    L("Beating Retreat at Vijay Chowk", FEST, "New Delhi", ["DL"], "29 January",
      "Military bands close the Republic Day celebrations at sunset.",
      "It ends with Raisina Hill lit up as the bands march away."),
    L("Hornbill Festival", FEST, "Kisama, near Kohima, Nagaland", ["NL"], "1 to 10 December",
      "Nagaland's tribes share their dances, songs, games and food in one place.",
      "Each day has different events; mornings are best for the dances."),
    L("Durga Puja pandals", FEST, "Kolkata, West Bengal", ["WB"], "September or October",
      "Kolkata turns into a city of art installations for the goddess Durga.",
      "Go late at night or early morning to avoid the biggest crowds."),
    L("Ganesh Chaturthi immersion", FEST, "Mumbai, Maharashtra", ["MH"], "August or September",
      "Giant Ganesh idols are carried to the sea with drums and dancing.",
      "The last day, Anant Chaturdashi, has the biggest processions."),
    L("Pushkar Camel Fair", FEST, "Pushkar, Rajasthan", ["RJ"], "October or November",
      "Thousands of camels, traders and pilgrims gather by Pushkar's lake.",
      "The first days are for the livestock trading; the full moon brings the pilgrims."),
    L("Hemis Festival", FEST, "Hemis Monastery, Ladakh", ["LA"], "June or July",
      "Masked cham dances in the courtyard of Ladakh's largest monastery.",
      "Bring sun protection: you'll be outdoors at high altitude for hours."),
    L("Rath Yatra", FEST, "Puri, Odisha", ["OD"], "June or July",
      "Huge wooden chariots of Jagannath are pulled through Puri's streets.",
      "Find a raised spot early: the crowds are enormous."),
    L("Thrissur Pooram", FEST, "Thrissur, Kerala", ["KL"], "April or May",
      "Caparisoned elephants, parasol displays and drumming before a temple.",
      "The 'Kudamattam' parasol exchange in the evening is the highlight."),
    L("Nehru Trophy Boat Race", FEST, "Punnamada Lake, Alappuzha, Kerala", ["KL"], "August",
      "Long snake boats with over a hundred rowers race on the backwaters.",
      "Book a seat in a stand by the finish to see the end of each race."),
    L("Dev Deepawali", FEST, "Varanasi, Uttar Pradesh", ["UP"], "Kartik Purnima (November)",
      "The ghats of Varanasi glow with countless clay lamps.",
      "Watch from a boat to see the whole riverfront lit up."),
    L("Lathmar Holi", FEST, "Barsana, Uttar Pradesh", ["UP"], "Days before Holi",
      "A playful Holi where women chase the men with sticks.",
      "Wear old clothes and protect your phone: you will get coloured."),
    L("Kite festival on Uttarayan", FEST, "Ahmedabad, Gujarat", ["GJ"], "14 January",
      "The whole sky over Ahmedabad fills with kites from every rooftop.",
      "Find a rooftop: that's where the festival really is."),
    L("Palki Sahib at the Golden Temple", FEST, "Amritsar, Punjab", ["PB"], "Every night",
      "The Guru Granth Sahib is carried in a palanquin to its resting place at night.",
      "Cover your head, and stay for the reflection of the lit temple in the pool."),
    L("Rann Utsav under a full moon", FEST, "White Rann, Kutch, Gujarat", ["GJ"], "November to February",
      "The white salt desert of Kutch turns silver under the full moon.",
      "Plan around a full-moon night for the brightest view."),
    # Sport
    L("A cricket match in a stadium", SPORT, "Any big city", [], "Season varies",
      "The roar of a full stadium is something TV can't give you.",
      "A domestic match is easier to get into and still great to watch."),
    L("A kabaddi match", SPORT, "Any city or village", [], "All year",
      "India's fast contact sport of raids and tackles.",
      "Village matches during festivals are full of energy."),
    L("Polo in Imphal", SPORT, "Imphal, Manipur", ["MN"], "Winter",
      "Manipur, where modern polo grew from, still plays on small, quick ponies.",
      "Look for matches at the Mapal Kangjeibung ground, one of the oldest polo grounds."),
    L("Kambala buffalo race", SPORT, "Coastal Karnataka", ["KA"], "November to March",
      "Pairs of buffaloes race through flooded paddy-field tracks.",
      "Weekends in the season usually have a race somewhere in the region."),
    L("A football derby in Kolkata", SPORT, "Kolkata, West Bengal", [], "Season varies",
      "Kolkata's big football derbies fill the stands with noise and colour.",
      "Wear neutral colours if you haven't picked a side yet."),
    L("Mallakhamb display", SPORT, "Maharashtra or Madhya Pradesh", ["MH", "MP"], "All year",
      "Gymnasts perform yoga-like feats on a wooden pole or rope.",
      "Schools and akharas often hold displays on festival days."),
    # Nature
    L("Sunrise over Kanchenjunga", NATURE, "Tiger Hill, Darjeeling", ["WB"], "October to March",
      "The first light turns the world's third-highest mountain pink and gold.",
      "Leave before 4 am and wear warm layers; clear mornings are best in autumn and winter."),
    L("Sunset at Kanyakumari", NATURE, "Kanyakumari, Tamil Nadu", ["TN"], "All year",
      "At India's southern tip you can watch the sun both rise and set over the sea.",
      "Come for sunset and stay for sunrise the next morning."),
    L("Flamingos in the Rann of Kutch", NATURE, "Kutch, Gujarat", ["GJ"], "Winter",
      "Thousands of pink flamingos gather on the salt flats.",
      "Binoculars help, and keep a quiet distance so the birds stay."),
    L("Fireflies before the monsoon", NATURE, "Purushwadi, Maharashtra", ["MH"], "May to June",
      "Trees light up with flashing fireflies just before the rains.",
      "Go on a dark night after sunset and switch off torches."),
    L("Olive ridley turtle nesting", NATURE, "Rushikulya or Gahirmatha, Odisha", ["OD"], "February to March",
      "Thousands of sea turtles come ashore together to lay their eggs.",
      "Go only with local guides and never shine lights at the turtles."),
    L("Dudhsagar Falls in the monsoon", NATURE, "Goa–Karnataka border", ["GA"], "June to September",
      "A four-tiered waterfall pouring white down the Western Ghats.",
      "Check access before you go: routes close in very heavy rain."),
    L("Valley of Flowers in bloom", NATURE, "Chamoli, Uttarakhand", ["UK"], "July to August",
      "A high Himalayan valley carpeted with wildflowers.",
      "It's a full-day trek from Ghangaria; start early to be back before dark."),
    L("A tiger in the wild", NATURE, "India's tiger reserves", [], "October to June",
      "Seeing a wild tiger walk past is a moment people never forget.",
      "Book a safari early and be patient: many trips see only pugmarks."),
    L("A night of shooting stars", NATURE, "Anywhere dark", [], "Mid-December",
      "The Geminids are the year's richest meteor shower.",
      "Lie back away from city lights; see Night Sky for other showers."),
]


def F(title, year, language, director, mood, about, family=False):
    return dict(title=title, year=year, language=language, director=director,
                mood=mood, about=about, family=family)


CLASSIC, COMEDY, ROMANCE, THRILLER, ACTION, MUSICAL, SPORTY = (
    "Classic drama", "Comedy", "Romance", "Thriller", "Action", "Music", "Sport")

FILMS = [
    F("Pather Panchali", 1955, "Bengali", "Satyajit Ray", CLASSIC,
      "A boy's childhood in a poor Bengal village; the first film of Ray's Apu Trilogy.", True),
    F("Jalsaghar", 1958, "Bengali", "Satyajit Ray", MUSICAL,
      "An ageing zamindar holds on to his music room and his pride."),
    F("Meghe Dhaka Tara", 1960, "Bengali", "Ritwik Ghatak", CLASSIC,
      "A young woman supports her refugee family in Calcutta after Partition."),
    F("Charulata", 1964, "Bengali", "Satyajit Ray", CLASSIC,
      "A lonely, gifted young wife in old Calcutta, from a story by Rabindranath Tagore."),
    F("Do Bigha Zamin", 1953, "Hindi", "Bimal Roy", CLASSIC,
      "A farmer goes to Calcutta to earn enough to save his small piece of land."),
    F("Pyaasa", 1957, "Hindi", "Guru Dutt", CLASSIC,
      "A struggling poet searches for recognition in a world that ignores him."),
    F("Mother India", 1957, "Hindi", "Mehboob Khan", CLASSIC,
      "A village mother's lifelong fight to raise her sons and keep her land."),
    F("Mughal-e-Azam", 1960, "Hindi", "K. Asif", ROMANCE,
      "Prince Salim's love for the court dancer Anarkali, on a grand Mughal scale."),
    F("Guide", 1965, "Hindi", "Vijay Anand", CLASSIC,
      "A tour guide's unlikely journey, from R. K. Narayan's novel The Guide."),
    F("Bhuvan Shome", 1969, "Hindi", "Mrinal Sen", COMEDY,
      "A strict railway officer softens on a bird-hunting trip in Gujarat."),
    F("Anand", 1971, "Hindi", "Hrishikesh Mukherjee", CLASSIC,
      "A doctor befriends a patient who is determined to live every day fully."),
    F("Pakeezah", 1972, "Hindi", "Kamal Amrohi", MUSICAL,
      "A courtesan's longing for love and respect, remembered for its songs."),
    F("Garm Hava", 1973, "Hindi", "M. S. Sathyu", CLASSIC,
      "A family in Agra decides whether to stay in India after Partition."),
    F("Ankur", 1974, "Hindi", "Shyam Benegal", CLASSIC,
      "A landlord's son and a village woman, in Shyam Benegal's first feature film."),
    F("Sholay", 1975, "Hindi", "Ramesh Sippy", ACTION,
      "A retired policeman hires two small-time crooks to catch a feared bandit."),
    F("Chupke Chupke", 1975, "Hindi", "Hrishikesh Mukherjee", COMEDY,
      "A newly married professor plays a long prank on his wife's family.", True),
    F("Manthan", 1976, "Hindi", "Shyam Benegal", CLASSIC,
      "Villagers start a milk cooperative; the film was funded by Gujarat's dairy farmers."),
    F("Gol Maal", 1979, "Hindi", "Hrishikesh Mukherjee", COMEDY,
      "A young man invents a twin brother to keep his job.", True),
    F("Jaane Bhi Do Yaaro", 1983, "Hindi", "Kundan Shah", COMEDY,
      "Two photographers stumble into a city's corruption, in a cult satire."),
    F("Ardh Satya", 1983, "Hindi", "Govind Nihalani", CLASSIC,
      "An honest police officer struggles with violence and corruption."),
    F("Mr. India", 1987, "Hindi", "Shekhar Kapur", COMEDY,
      "A kind man who looks after orphans finds a gadget that makes him invisible.", True),
    F("Salaam Bombay!", 1988, "Hindi", "Mira Nair", CLASSIC,
      "A young boy's life on the streets of Bombay."),
    F("Andaz Apna Apna", 1994, "Hindi", "Rajkumar Santoshi", COMEDY,
      "Two slackers compete to win an heiress, in a much-quoted comedy.", True),
    F("Dilwale Dulhania Le Jayenge", 1995, "Hindi", "Aditya Chopra", ROMANCE,
      "Two young Indians meet on a trip across Europe and fall in love."),
    F("Lagaan", 2001, "Hindi", "Ashutosh Gowariker", SPORTY,
      "Villagers in 1890s India take on British officers in a cricket match.", True),
    F("Dil Chahta Hai", 2001, "Hindi", "Farhan Akhtar", COMEDY,
      "Three close friends grow up and drift apart after college."),
    F("Swades", 2004, "Hindi", "Ashutosh Gowariker", CLASSIC,
      "A scientist working abroad returns to an Indian village."),
    F("Iqbal", 2005, "Hindi", "Nagesh Kukunoor", SPORTY,
      "A deaf and mute village boy dreams of playing cricket for India.", True),
    F("Rang De Basanti", 2006, "Hindi", "Rakeysh Omprakash Mehra", CLASSIC,
      "College friends acting in a film about freedom fighters find a cause of their own."),
    F("Taare Zameen Par", 2007, "Hindi", "Aamir Khan", CLASSIC,
      "An art teacher helps a boy with dyslexia find his way.", True),
    F("3 Idiots", 2009, "Hindi", "Rajkumar Hirani", COMEDY,
      "Three engineering students, and a friend who questions how they're taught.", True),
    F("The Lunchbox", 2013, "Hindi", "Ritesh Batra", ROMANCE,
      "A mistaken lunchbox delivery starts letters between two strangers in Mumbai."),
    F("Masaan", 2015, "Hindi", "Neeraj Ghaywan", CLASSIC,
      "Two young people's stories by the ghats of Varanasi."),
    F("Gully Boy", 2019, "Hindi", "Zoya Akhtar", MUSICAL,
      "A young man from Mumbai's Dharavi finds his voice in rap."),
    F("Nayakan", 1987, "Tamil", "Mani Ratnam", CLASSIC,
      "A boy from Tamil Nadu rises to power in Bombay's underworld."),
    F("Roja", 1992, "Tamil", "Mani Ratnam", ROMANCE,
      "A village woman fights to free her husband after he is kidnapped in Kashmir."),
    F("Bombay", 1995, "Tamil", "Mani Ratnam", ROMANCE,
      "A Hindu–Muslim couple and their family during the Bombay riots."),
    F("Anbe Sivam", 2003, "Tamil", "Sundar C.", CLASSIC,
      "Two very different men share a long, life-changing journey."),
    F("Kaaka Muttai", 2014, "Tamil", "M. Manikandan", COMEDY,
      "Two boys from a Chennai slum set out to taste a pizza.", True),
    F("Chemmeen", 1965, "Malayalam", "Ramu Kariat", ROMANCE,
      "A fisherman's daughter and a forbidden love on the Kerala coast."),
    F("Elippathayam", 1981, "Malayalam", "Adoor Gopalakrishnan", CLASSIC,
      "A landowner clings to an old way of life as the world changes around him."),
    F("Kireedam", 1989, "Malayalam", "Sibi Malayil", CLASSIC,
      "A young man's dream of joining the police is derailed by one fight."),
    F("Manichitrathazhu", 1993, "Malayalam", "Fazil", THRILLER,
      "A psychiatrist untangles a ghost story in an old ancestral home."),
    F("Drishyam", 2013, "Malayalam", "Jeethu Joseph", THRILLER,
      "A cable TV operator goes to any lengths to protect his family."),
    F("Kumbalangi Nights", 2019, "Malayalam", "Madhu C. Narayanan", CLASSIC,
      "Four brothers in a fishing village learn to be a family."),
    F("Mayabazar", 1957, "Telugu", "K. V. Reddy", MUSICAL,
      "A Mahabharata tale of love and magic, a landmark of Telugu cinema.", True),
    F("Sankarabharanam", 1980, "Telugu", "K. Viswanath", MUSICAL,
      "A classical singer's lifelong devotion to Carnatic music."),
    F("Baahubali: The Beginning", 2015, "Telugu", "S. S. Rajamouli", ACTION,
      "A young man discovers his royal past in an epic kingdom."),
    F("Samskara", 1970, "Kannada", "Pattabhirama Reddy", CLASSIC,
      "A village's priests argue over who should cremate a man who broke their rules."),
    F("Ghatashraddha", 1977, "Kannada", "Girish Kasaravalli", CLASSIC,
      "A young boy at a Vedic school witnesses a widow cast out by the village."),
    F("Sairat", 2016, "Marathi", "Nagraj Manjule", ROMANCE,
      "Young love across caste lines in a Maharashtra village."),
    F("Court", 2014, "Marathi", "Chaitanya Tamhane", CLASSIC,
      "A folk singer's trial, watched with calm, patient detail."),
    F("Village Rockstars", 2017, "Assamese", "Rima Das", CLASSIC,
      "A girl in an Assam village dreams of starting her own band.", True),
]


def slug(text):
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


def live_json():
    items = []
    for x in LIVE:
        items.append({
            "id": f"watch_{slug(x['name'])}",
            "challenge_id": "watch_live",
            "name": x["name"],
            "category": f"{x['place']} · {x['when']}",
            "filter_group": x["kind"],
            "about": x["about"],
            "aliases": [],
            "howToSteps": [x["tip"]],
            "tags": ["watch", "live"],
            "keywords": sorted({x["name"].lower(), x["kind"].lower(), "watch", "live",
                                *[w.lower() for w in re.findall(r"[A-Za-z]+", x["place"]) if len(w) > 3]}),
            "metadata": {"Type": x["kind"], "Where": x["place"], "When": x["when"]},
            "watch": {"kind": x["kind"], "states": x["states"]},
        })
    return {"challenge_id": "watch_live", "version": 1, "kinds": LIVE_KINDS,
            "source_note": "Yearly or daily events and performances only; dates are the usual season.",
            "items": items}


def films_json():
    items = []
    for x in FILMS:
        meta = {"Year": str(x["year"]), "Language": x["language"],
                "Director": x["director"], "Mood": x["mood"]}
        if x["family"]:
            meta["Good for"] = "Family movie night"
        items.append({
            "id": f"film_{slug(x['title'])}_{x['year']}",
            "challenge_id": "watch_films",
            "name": x["title"],
            "category": f"{x['year']} · {x['language']} · {x['director']}",
            "filter_group": x["language"],
            "about": x["about"],
            "aliases": [],
            "howToSteps": [],
            "tags": ["watch", "film"] + (["family"] if x["family"] else []),
            "keywords": sorted({x["title"].lower(), x["language"].lower(),
                                x["director"].lower(), x["mood"].lower(), "film", "movie",
                                "cinema", str(x["year"])}),
            "metadata": meta,
            "film": {"year": x["year"], "language": x["language"],
                     "director": x["director"], "mood": x["mood"], "family": x["family"]},
        })
    items.sort(key=lambda i: (i["film"]["year"], i["name"]))
    return {"challenge_id": "watch_films", "version": 1,
            "source_note": "Years and directors checked against Wikidata. Facts only: no scores, posters or streaming services.",
            "items": items}


if __name__ == "__main__":
    for path, data in ((LIVE_OUT, live_json()), (FILMS_OUT, films_json())):
        ids = [i["id"] for i in data["items"]]
        assert len(ids) == len(set(ids)), "duplicate ids"
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"{len(ids)} items -> {path.relative_to(ROOT)}")
