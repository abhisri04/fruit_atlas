"""Builds assets/data/night_sky.json: things to see in the night sky from India.

Sights (the Moon, planets, bright stars, constellations, star clusters,
meteor showers, the space station), when and where to look, how easy they
are, and their Indian names. The sky calendar only uses events that repeat
every year (meteor shower peaks, solstices, equinoxes), so it never goes
out of date. Seasons are for the evening sky, around 9 pm, from India.

Run: python tools/build_night_sky.py
"""

import json
import re
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "data" / "night_sky.json"
CHALLENGE = "night_sky"

MOON, PLANET, STAR, CONST, DEEP, SHOWER, MADE = (
    "Moon", "Planets", "Bright stars", "Constellations", "Clusters & galaxies",
    "Meteor showers", "Made by people")
KINDS = [MOON, PLANET, STAR, CONST, DEEP, SHOWER, MADE]
CITY, DARK, BINO, SCOPE = ("From a city", "Needs a dark sky", "Binoculars help",
                           "Needs a telescope")
EASE = [CITY, DARK, BINO, SCOPE]
ALL = list(range(1, 13))


def S(name, local, kind, ease, months, where, about, tip, fact, shower=None):
    return dict(name=name, local=local, kind=kind, ease=ease, months=months,
                where=where, about=about, tip=tip, fact=fact, shower=shower)


def SH(month, day, rate, parent, radiant):
    return dict(month=month, day=day, rate=rate, parent=parent, radiant=radiant)


SIGHTS = [
    # Moon
    S("The Moon", "Chandra", MOON, CITY, ALL,
      "Anywhere it's up: it rises about 50 minutes later each night.",
      "Our nearest neighbour, and the easiest thing in the sky to see.",
      "Look along the line between light and dark: the craters stand out best there.",
      "The same side of the Moon always faces Earth."),
    S("Crescent Moon with earthshine", "Chandra", MOON, CITY, ALL,
      "Low in the west just after sunset, a few days after new moon.",
      "A thin crescent with the rest of the Moon glowing faintly grey.",
      "Go out 30 to 45 minutes after sunset, 2 to 4 days after Amavasya.",
      "The faint glow is sunlight bounced off Earth onto the Moon."),
    S("Craters of the Moon", "Chandra ke gaddhe", MOON, BINO, ALL,
      "On the Moon, best near first quarter.",
      "Mountains, craters and dark 'seas' of old lava.",
      "Rest your elbows on a wall to hold binoculars steady.",
      "The dark patches people see as a rabbit are old lava plains."),
    # Planets
    S("Venus", "Shukra", PLANET, CITY, ALL,
      "Low in the west after sunset, or in the east before sunrise, depending on the month.",
      "The brightest thing in the sky after the Sun and Moon: the 'evening star'.",
      "It doesn't twinkle like stars do. It's never up in the middle of the night.",
      "Venus spins backwards, so the Sun there rises in the west."),
    S("Jupiter", "Brihaspati", PLANET, CITY, ALL,
      "Along the band of the zodiac; visible for most of the year.",
      "A very bright, steady, creamy-white point.",
      "Check where it is this month: it moves slowly through the zodiac.",
      "Jupiter is so big that all the other planets could fit inside it."),
    S("Jupiter's moons", "Guru ke chandrama", PLANET, BINO, ALL,
      "Beside Jupiter, in a line.",
      "Up to four tiny points of light lined up next to Jupiter.",
      "Look again an hour later: they'll have moved.",
      "Galileo saw these moons in 1610 and proved not everything circles Earth."),
    S("Saturn's rings", "Shani", PLANET, SCOPE, ALL,
      "Along the zodiac, when Saturn is up.",
      "A golden planet with rings around it: unforgettable in any small telescope.",
      "Ask a local astronomy club: they often hold free viewing nights.",
      "The rings are wide but very thin, mostly ice."),
    S("Mars", "Mangal", PLANET, CITY, ALL,
      "Along the zodiac; brightest every two years or so.",
      "A reddish-orange point of light.",
      "Its brightness changes a lot from year to year.",
      "Mars is red because its soil is full of rust."),
    S("Mercury", "Budh", PLANET, DARK, ALL,
      "Very low in the west after sunset or in the east before sunrise, only a few weeks a year.",
      "The hardest of the bright planets to catch.",
      "You need a clear, flat horizon and good timing.",
      "A year on Mercury lasts just 88 days."),
    # Bright stars
    S("Sirius", "Lubdhaka", STAR, CITY, [12, 1, 2, 3, 4],
      "In the south-east, below and left of Orion.",
      "The brightest star in the night sky, flickering with colours near the horizon.",
      "Follow the three stars of Orion's belt down and left.",
      "It's one of the closest stars to us, under 9 light years away."),
    S("Polaris", "Dhruva Tara", STAR, CITY, ALL,
      "Due north, as high above the horizon as your latitude.",
      "The Pole Star, which stays still while the sky turns around it.",
      "Follow the two end stars of the Saptarishi's bowl.",
      "From Kanyakumari it sits very low; from Ladakh it's much higher."),
    S("Betelgeuse", "Ardra", STAR, CITY, [12, 1, 2, 3],
      "Orion's top-left shoulder.",
      "A huge orange-red star, near the end of its life.",
      "Compare its colour with blue-white Rigel at Orion's foot.",
      "One day Betelgeuse will explode as a supernova, though perhaps not for 100,000 years."),
    S("Rigel", "", STAR, CITY, [12, 1, 2, 3],
      "Orion's bottom-right foot.",
      "A brilliant blue-white star.",
      "It's on the opposite corner of Orion from Betelgeuse.",
      "Rigel gives off tens of thousands of times more light than the Sun."),
    S("Arcturus", "Swati", STAR, CITY, [4, 5, 6, 7],
      "High in the east in the evening.",
      "A bright orange star.",
      "Follow the curve of the Saptarishi's handle: 'arc to Arcturus'.",
      "It is one of the brightest stars visible from India."),
    S("Vega", "Abhijit", STAR, CITY, [6, 7, 8, 9, 10],
      "High in the north-east to overhead.",
      "A brilliant blue-white star.",
      "It's one corner of the large 'summer triangle' of three bright stars.",
      "In about 12,000 years Vega will be the pole star."),
    S("Canopus", "Agastya", STAR, CITY, [1, 2, 3],
      "Low in the south.",
      "The second-brightest star in the sky, best seen from south and central India.",
      "Look below Sirius, close to the southern horizon.",
      "It's named after the sage Agastya, who is said to have travelled south."),
    S("Antares", "Jyeshtha", STAR, CITY, [5, 6, 7, 8],
      "In the south, the red heart of Scorpius.",
      "A red giant star glowing at the scorpion's heart.",
      "Its red colour is easy to see even from cities.",
      "Its name means 'rival of Mars' for its red colour."),
    S("Aldebaran", "Rohini", STAR, CITY, [11, 12, 1, 2],
      "In the east, near the Pleiades.",
      "An orange star forming the eye of Taurus.",
      "Look between Orion's belt and the Pleiades.",
      "Rohini is one of the 27 nakshatras of Indian astronomy."),
    S("Spica", "Chitra", STAR, CITY, [4, 5, 6],
      "In the south-east.",
      "A blue-white star in Virgo.",
      "Continue from Arcturus: 'speed on to Spica'.",
      "Chitra marks the middle of the zodiac in Indian astronomy."),
    # Constellations
    S("Orion", "Mriga", CONST, CITY, [12, 1, 2, 3],
      "High in the east to south in the evening.",
      "The hunter: four bright corners and a belt of three stars in a row.",
      "The belt is the easiest pattern in the winter sky.",
      "In Indian tradition the belt is an arrow fired at the deer, Mriga."),
    S("Saptarishi", "Saptarishi", CONST, CITY, [3, 4, 5, 6],
      "Low in the north in the evening.",
      "Seven bright stars shaped like a ladle: the Big Dipper.",
      "Look north after dark; it looks like a big question mark.",
      "The seven stars are named after seven great sages."),
    S("Scorpius", "Vrishchika", CONST, CITY, [5, 6, 7, 8],
      "In the south.",
      "A scorpion of stars with a curved tail and a red heart.",
      "From India it climbs high: one of the best constellations to see here.",
      "It really does look like a scorpion, unlike many constellations."),
    S("Cassiopeia", "Sharmishtha", CONST, CITY, [10, 11, 12, 1],
      "Low in the north.",
      "Five stars in a 'W' or 'M' shape.",
      "It's on the other side of the Pole Star from the Saptarishi.",
      "It's named after a vain queen in Greek myths."),
    S("Leo", "Simha", CONST, CITY, [3, 4, 5],
      "In the east to south.",
      "A lion, with a backwards question mark for its head.",
      "The bright star Regulus sits at the bottom of the question mark.",
      "The Leonid meteors seem to come from Leo's head."),
    S("Southern Cross", "Trishanku", CONST, DARK, [4, 5],
      "Very low on the southern horizon, from south and central India.",
      "A small kite of four stars.",
      "You need a clear southern horizon, best from Kerala or Tamil Nadu.",
      "It's named after King Trishanku, who was left hanging between heaven and earth."),
    S("Gemini", "Mithuna", CONST, CITY, [1, 2, 3, 4],
      "High in the east, left of Orion.",
      "Two bright twin stars, Castor and Pollux, at the top of two lines.",
      "Find the two bright stars side by side above Orion.",
      "The Geminid meteors seem to come from here each December."),
    S("Sagittarius", "Dhanu", CONST, DARK, [6, 7, 8, 9],
      "In the south.",
      "A teapot of stars, with the Milky Way rising like steam.",
      "From a dark place the Milky Way looks thickest here.",
      "The centre of our galaxy lies in this direction."),
    # Clusters & galaxies
    S("The Milky Way", "Akash Ganga", DEEP, DARK, [4, 5, 6, 7, 8, 9],
      "Arching across the sky from south to north.",
      "Our own galaxy: a river of faint light made of billions of stars.",
      "Go somewhere with no streetlights on a moonless night; let your eyes adjust for 20 minutes.",
      "Its bright centre is best from March to October, between monsoon clouds."),
    S("The Pleiades", "Krittika", DEEP, CITY, [10, 11, 12, 1, 2],
      "In the east in the evening.",
      "A tiny, misty cluster of six or seven stars.",
      "Look slightly to one side of it: you'll see more stars.",
      "The month of Kartik is named after this cluster."),
    S("Orion Nebula", "", DEEP, BINO, [12, 1, 2, 3],
      "Below Orion's belt, in his sword.",
      "A glowing cloud of gas where new stars are being born.",
      "The middle 'star' of the sword looks fuzzy: that's the nebula.",
      "It's about 1,300 light years away."),
    S("Andromeda Galaxy", "", DEEP, DARK, [10, 11, 12],
      "In the north-east, near Cassiopeia.",
      "A faint smudge of light: another galaxy like our own.",
      "From a dark site you can see it with your eyes alone.",
      "Its light left it about 2.5 million years ago: the farthest thing you can see without help."),
    # Meteor showers
    S("Quadrantids", "", SHOWER, DARK, [1],
      "Anywhere in the sky; best before dawn.",
      "A short, strong shower with a sharp peak.",
      "The peak lasts only a few hours, so go out on the peak night before dawn.",
      "They come from dust left by an asteroid.",
      SH(1, 3, 110, "asteroid 2003 EH1", "Boötes, in the north-east")),
    S("Lyrids", "", SHOWER, DARK, [4],
      "Anywhere; best after midnight.",
      "One of the oldest recorded showers, with the odd bright fireball.",
      "Lie back and look up, not just at one spot.",
      "People have recorded the Lyrids for about 2,700 years.",
      SH(4, 22, 18, "Comet Thatcher", "Lyra, near Vega")),
    S("Eta Aquariids", "", SHOWER, DARK, [5],
      "In the east in the hour before dawn.",
      "Fast meteors that are better from India than from Europe.",
      "Go out an hour or two before sunrise.",
      "They are dust from Halley's Comet.",
      SH(5, 6, 50, "Halley's Comet", "Aquarius, low in the east")),
    S("Perseids", "", SHOWER, DARK, [8],
      "Anywhere; best after midnight.",
      "The most famous shower, with many bright meteors.",
      "In India it's often cloudy in August, so look out for a break in the monsoon.",
      "They're dust from Comet Swift-Tuttle.",
      SH(8, 12, 100, "Comet Swift-Tuttle", "Perseus, in the north-east")),
    S("Orionids", "", SHOWER, DARK, [10],
      "Anywhere; best after midnight.",
      "Fast meteors that seem to come from Orion.",
      "After midnight Orion rises in the east.",
      "Like the Eta Aquariids, they're dust from Halley's Comet.",
      SH(10, 21, 20, "Halley's Comet", "Orion")),
    S("Leonids", "", SHOWER, DARK, [11],
      "Anywhere; best before dawn.",
      "Fast meteors, famous for great storms every 33 years or so.",
      "Look up after about 2 am.",
      "In 1833 and 1966 people saw thousands of Leonids an hour.",
      SH(11, 17, 15, "Comet Tempel-Tuttle", "Leo, in the east")),
    S("Geminids", "", SHOWER, CITY, [12],
      "Anywhere; good from about 10 pm.",
      "The best shower of the year: bright, slow, and often coloured meteors.",
      "Even from a town you'll see some; from a dark place, many.",
      "They come from an asteroid, 3200 Phaethon, not a comet.",
      SH(12, 14, 150, "asteroid 3200 Phaethon", "Gemini, high in the east")),
    # Made by people
    S("International Space Station", "Antariksh station", MADE, CITY, ALL,
      "Crossing the sky in about 5 minutes, shortly after dusk or before dawn.",
      "A bright, steady light gliding across the sky, with people living on board.",
      "Space agencies and astronomy apps list exact pass times for your town.",
      "It goes around Earth about 16 times a day."),
    S("A passing satellite", "Upagrah", MADE, DARK, ALL,
      "Anywhere, in the first hours after sunset.",
      "A faint star that slowly moves across the sky.",
      "Watch any patch of sky for 10 minutes on a dark night.",
      "Thousands of satellites now circle Earth."),
]

EVENTS = [
    ("December solstice", 12, 21, "The longest night of the year in India."),
    ("March equinox", 3, 20, "Day and night are about the same length."),
    ("June solstice", 6, 21, "The shortest night of the year in India."),
    ("September equinox", 9, 22, "Day and night are about the same length again."),
]

PLACES = [
    ("Hanle", "ladakh", "Ladakh", "India's first Dark Sky Reserve, high on the Changthang plateau, with an observatory.",
     "October to May, when the skies are driest."),
    ("Spiti Valley", "himachal_pradesh", "Himachal Pradesh", "High, dry valleys with very dark skies and village homestays.",
     "May to October."),
    ("Rann of Kutch", "gujarat", "Gujarat", "Flat white salt desert with a wide horizon in every direction.",
     "November to February."),
    ("Jaisalmer desert", "rajasthan", "Rajasthan", "Desert camps away from city lights.",
     "October to March."),
    ("Nainital and Devasthal", "uttarakhand", "Uttarakhand", "Hill town near some of India's big research telescopes.",
     "October to May."),
    ("Pench", "maharashtra", "Maharashtra", "A tiger reserve recognised for its dark skies.",
     "October to May."),
]


def slug(text):
    return re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")


def build():
    items = []
    for s in SIGHTS:
        name = s["name"]
        assert s["kind"] in KINDS and s["ease"] in EASE, name
        assert s["months"] and all(1 <= m <= 12 for m in s["months"]), name
        assert (s["shower"] is not None) == (s["kind"] == SHOWER), name
        meta = {
            "Indian name": s["local"],
            "Type": s["kind"],
            "How easy": s["ease"],
            "Where to look": s["where"],
        }
        items.append({
            "id": f"sky_{slug(name)}",
            "challenge_id": CHALLENGE,
            "name": name,
            "category": s["kind"],
            "filter_group": s["ease"],
            "about": s["about"],
            "aliases": [s["local"]] if s["local"] and s["local"] != name else [],
            "howToSteps": [s["where"], s["tip"]],
            "keywords": [name.lower(), s["kind"].lower(), "night sky", "stargazing"]
                        + ([s["local"].lower()] if s["local"] else []),
            "metadata": {k: v for k, v in meta.items() if v},
            "sky": {
                "local": s["local"],
                "kind": s["kind"],
                "ease": s["ease"],
                "months": s["months"],
                "where": s["where"],
                "tip": s["tip"],
                "fact": s["fact"],
                "shower": s["shower"],
            },
        })
    ids = [i["id"] for i in items]
    assert len(ids) == len(set(ids)), ids
    OUT.write_text(json.dumps({
        "challenge_id": CHALLENGE, "version": 1, "kinds": KINDS, "ease": EASE,
        "events": [{"name": n, "month": m, "day": d, "about": a} for n, m, d, a in EVENTS],
        "places": [{"name": n, "state": st, "state_name": sn, "about": a, "season": se}
                   for n, st, sn, a, se in PLACES],
        "items": items,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(OUT.name, len(items), "sights,", len(EVENTS), "events,", len(PLACES), "places")


if __name__ == "__main__":
    build()
