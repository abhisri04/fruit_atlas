#!/usr/bin/env python3
"""Find high-quality, freely licensed photos for Birds and Heritage Sites.

Quality first: candidates come from Wikimedia Commons Featured pictures,
Quality images and Valued images (each reviewed by the Commons community for
sharpness, composition and correct identification), plus the lead image of
the matching Wikipedia article. Only CC0, public domain, CC BY and CC BY-SA
files are kept; NC/ND, GFDL-only and "all rights reserved" never are.

  python tools/find_item_photos.py find      # writes the candidate list
  python tools/find_item_photos.py sheets    # contact sheets for review
  python tools/find_item_photos.py finalize  # downloads the picks as WebP

Picks default to the best-scored candidate; override them in
docs/image_sources/item_photo_picks.json ({"bird_x": 2} picks the third).
"""

from __future__ import annotations

import csv
import hashlib
import html
import io
import json
import re
import sys
import time
from datetime import date
from pathlib import Path
from urllib.parse import quote, urlencode
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs" / "image_sources"
CANDIDATES = DOCS / "item_photo_candidates.json"
PICKS = DOCS / "item_photo_picks.json"
MANIFEST = DOCS / "item_photo_manifest.csv"
SHEETS = ROOT / "tool" / "screenshots" / "shots" / "photo_review"
UA = {"User-Agent": "PhotoCurationScript/1.0 (python-urllib; offline asset curation)"}
COMMONS = "https://commons.wikimedia.org/w/api.php"
ENWIKI = "https://en.wikipedia.org/w/api.php"
SETS = {
    "birds": ("assets/data/birds.json", "assets/images/birds"),
    "heritage": ("assets/data/heritage_sites.json", "assets/images/heritage"),
}
TIERS = {
    "Featured pictures on Wikimedia Commons": ("Featured", 30),
    "Quality images": ("Quality", 20),
    "Valued images": ("Valued", 15),
}
# Better search terms for serial or broad heritage listings: a well-known
# component of the listed property.
HERITAGE_TERMS = {
    "heritage_mountain_railways_of_india": "Darjeeling Himalayan Railway",
    "heritage_hill_forts_of_rajasthan": "Amer Fort",
    "heritage_jaipur_city": "Hawa Mahal",
    "heritage_victorian_gothic_and_art_deco_ensembles_of_mumbai": "Rajabai Clock Tower",
    "heritage_great_living_chola_temples": "Brihadisvara Temple, Thanjavur",
    "heritage_sacred_ensembles_of_the_hoysalas": "Hoysaleswara Temple",
    "heritage_maratha_military_landscapes": "Sindhudurg Fort",
    "heritage_historic_city_of_ahmedabad": "Sidi Saiyyed Mosque",
    "heritage_nanda_devi_and_valley_of_flowers": "Valley of Flowers National Park",
    "heritage_moidams_of_the_ahom_dynasty": "Charaideo Moidams",
    "heritage_capitol_complex_chandigarh": "Palace of Assembly, Chandigarh",
    "heritage_champaner_pavagadh_archaeological_park": "Jami Masjid, Champaner",
    "heritage_group_of_monuments_at_mahabalipuram": "Shore Temple",
    "heritage_khajuraho_group_of_monuments": "Kandariya Mahadeva Temple",
    "heritage_buddhist_monuments_at_sanchi": "Sanchi Stupa",
    "heritage_group_of_monuments_at_hampi": "Hampi",
    "heritage_qutb_minar_and_its_monuments": "Qutb Minar",
    "heritage_sun_temple_konark": "Konark Sun Temple",
    "heritage_mahabodhi_temple_complex": "Mahabodhi Temple",
    "heritage_rock_shelters_of_bhimbetka": "Bhimbetka rock shelters",
    "heritage_red_fort_complex": "Red Fort",
    "heritage_jantar_mantar_jaipur": "Jantar Mantar, Jaipur",
    "heritage_nalanda_mahavihara": "Nalanda",
    "heritage_ramappa_temple": "Ramappa Temple",
    "heritage_sundarbans_national_park": "Sundarbans National Park",
    "heritage_manas_wildlife_sanctuary": "Manas National Park",
}


def get(url: str, params: dict) -> dict:
    for attempt in range(6):
        time.sleep(1.5)  # stay well inside Wikimedia's rate limits
        try:
            with urlopen(Request(f"{url}?{urlencode(params)}", headers=UA), timeout=40) as r:
                return json.load(r)
        except Exception:  # noqa: BLE001 - retry rate limits and network errors
            time.sleep(30 * (attempt + 1))
    raise RuntimeError(f"failed: {url} {params}")


def fetch(url: str) -> bytes:
    for attempt in range(6):
        time.sleep(1)
        try:
            with urlopen(Request(url, headers=UA), timeout=60) as r:
                return r.read()
        except Exception:  # noqa: BLE001
            time.sleep(30 * (attempt + 1))
    raise RuntimeError(f"failed: {url}")


def strip(text: str) -> str:
    return html.unescape(re.sub(r"<[^>]+>", "", text or "")).strip()


# Not a picture of the living bird or the place itself.
NOT_THE_THING = re.compile(
    r"egg|eggs|MHNT|museum|specimen|skelet|skull|taxiderm|stamp|map|"
    r"map|drawing|illustration|plate|feather", re.I)


def usable(cand: dict) -> bool:
    return not NOT_THE_THING.search(cand["title"])


def default_pick(entry: dict) -> int:
    for i, cand in enumerate(entry["candidates"]):
        if usable(cand):
            return i
    return 0


def licence_ok(short: str) -> bool:
    s = short.lower()
    if re.search(r"\bnc\b|\bnd\b|non-?commercial|no ?deriv|all rights", s):
        return False
    return bool(re.search(r"cc0|public domain|^pd|cc[ -]by", s))


def search_titles(query: str, limit: int = 12) -> list[str]:
    data = get(COMMONS, {
        "action": "query", "format": "json", "list": "search", "srnamespace": 6,
        "srlimit": limit, "srsearch": query,
    })
    return [h["title"] for h in data.get("query", {}).get("search", [])]


def lead_image(title: str) -> str | None:
    data = get(ENWIKI, {
        "action": "query", "format": "json", "prop": "pageimages",
        "piprop": "name", "pilicense": "free", "redirects": 1, "titles": title,
    })
    for page in data.get("query", {}).get("pages", {}).values():
        if page.get("pageimage"):
            return "File:" + page["pageimage"]
    return None


def info(titles: list[str]) -> dict[str, dict]:
    out = {}
    for i in range(0, len(titles), 20):
        data = get(COMMONS, {
            "action": "query", "format": "json", "prop": "imageinfo",
            "iiprop": "url|size|extmetadata|mime", "iiurlwidth": 1400,
            "titles": "|".join(titles[i:i + 20]),
        })
        for page in data.get("query", {}).get("pages", {}).values():
            ii = (page.get("imageinfo") or [None])[0]
            if ii:
                out[page["title"]] = ii
    return out


def find() -> None:
    result = json.loads(CANDIDATES.read_text(encoding="utf-8")) if CANDIDATES.exists() else {}
    for kind, (data_path, _) in SETS.items():
        items = json.loads((ROOT / data_path).read_text(encoding="utf-8"))["items"]
        for item in items:
            if item["id"] in result:
                continue
            if kind == "birds":
                term = item["scientific_name"]
                must = [term.lower(), item["name"].lower()]
                wiki = term
            else:
                term = HERITAGE_TERMS.get(item["id"], item["name"])
                must = []
                wiki = term
            titles: dict[str, str] = {}
            lead = lead_image(wiki)
            if lead:
                titles[lead.replace("_", " ")] = "Lead image"
            for cat, label in (("Featured_pictures_on_Wikimedia_Commons", "Featured"),
                               ("Quality_images", "Quality"), ("Valued_images", "Valued")):
                for t in search_titles(f'"{term}" incategory:{cat}'):
                    titles[t] = titles[t] + " + " + label if t in titles else label
            meta = info(list(titles))
            cands = []
            for title, ii in meta.items():
                em = ii.get("extmetadata", {})
                lic = em.get("LicenseShortName", {}).get("value", "")
                if not licence_ok(lic) or ii.get("mime") not in ("image/jpeg", "image/png", "image/webp", "image/tiff"):
                    continue
                cats = em.get("Categories", {}).get("value", "").replace("|", " | ")
                blob = (title + " " + cats + " " + strip(em.get("ImageDescription", {}).get("value", ""))).lower()
                found = titles.get(title, "")
                lead_hit = "Lead image" in found
                if must and not any(m in blob for m in must) and not lead_hit:
                    continue  # probably another species
                tier, bonus = "", 0
                for cat_name, (label, b) in TIERS.items():
                    if (label in found or cat_name.lower() in cats.lower()) and b > bonus:
                        tier, bonus = label, b
                if lead_hit:
                    bonus += 12
                    tier = (tier + " + lead").strip(" +")
                w, h = ii["width"], ii["height"]
                ratio = w / h
                shape = 10 if 1.2 <= ratio <= 1.9 else (0 if ratio > 1.9 or ratio >= 1 else -15)
                if min(w, h) < 700:
                    continue
                score = bonus + shape + min(w, 4000) / 400 + (3 if "sa" not in lic.lower() else 0)
                cands.append({
                    "title": title, "page": ii["descriptionurl"], "thumb": ii.get("thumburl", ii["url"]),
                    "original": ii["url"], "width": w, "height": h, "license": lic,
                    "license_url": em.get("LicenseUrl", {}).get("value", ""),
                    "artist": strip(em.get("Artist", {}).get("value", ""))[:120] or "Unknown",
                    "tier": tier or "Other", "score": round(score, 1),
                })
            cands.sort(key=lambda c: -c["score"])
            result[item["id"]] = {"set": kind, "name": item["name"], "term": term, "candidates": cands[:6]}
            print(f"{item['id']}: {len(cands)} ({cands[0]['tier'] if cands else 'NONE'})", flush=True)
            CANDIDATES.write_text(json.dumps(result, indent=1, ensure_ascii=False), encoding="utf-8")


def sheets() -> None:
    from PIL import Image, ImageDraw

    data = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    SHEETS.mkdir(parents=True, exist_ok=True)
    ids = list(data)
    per = 10
    for n in range(0, len(ids), per):
        rows = ids[n:n + per]
        sheet = Image.new("RGB", (4 * 260 + 220, len(rows) * 200), "white")
        d = ImageDraw.Draw(sheet)
        for r, item_id in enumerate(rows):
            entry = data[item_id]
            d.text((6, r * 200 + 80), f"{entry['name'][:30]}", fill="black")
            for c, cand in enumerate(entry["candidates"][:4]):
                thumb = re.sub(r"/\d+px-", "/320px-", cand["thumb"])
                try:
                    im = Image.open(io.BytesIO(fetch(thumb))).convert("RGB")
                except Exception:  # noqa: BLE001
                    continue
                im = cover(im, 250, 188)
                sheet.paste(im, (220 + c * 260, r * 200 + 6))
                d.text((224 + c * 260, r * 200 + 8), f"{c} {cand['tier'][:14]}", fill="yellow")
        out = SHEETS / f"sheet_{n // per:02d}.jpg"
        sheet.save(out, quality=80)
        print(out)


def cover(im, w: int, h: int):
    from PIL import Image

    s = max(w / im.width, h / im.height)
    im = im.resize((max(w, round(im.width * s)), max(h, round(im.height * s))), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def finalize() -> None:
    from PIL import Image

    data = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    picks = json.loads(PICKS.read_text(encoding="utf-8")) if PICKS.exists() else {}
    photos, rows = {}, []
    for item_id, entry in data.items():
        pick = picks.get(item_id, default_pick(entry))
        if pick is None or pick >= len(entry["candidates"]):
            continue
        cand = entry["candidates"][pick]
        image_dir = SETS[entry["set"]][1]
        (ROOT / image_dir).mkdir(parents=True, exist_ok=True)
        im = cover(Image.open(io.BytesIO(fetch(cand["thumb"]))).convert("RGB"), 1000, 750)
        asset = f"{image_dir}/{item_id}.webp"
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=80, method=6)
        (ROOT / asset).write_bytes(buf.getvalue())
        photos[item_id] = {"image": asset, "credit": f"{cand['artist']} · {cand['license']}"}
        rows.append({
            "item_id": item_id, "name": entry["name"], "image_asset": asset,
            "source_page_url": cand["page"], "original_image_url": cand["original"],
            "creator": cand["artist"], "license": cand["license"],
            "license_url": cand["license_url"], "quality_tier": cand["tier"],
            "modification": "Cropped to 4:3, resized to 1000x750, converted to WebP",
            "date_accessed": date.today().isoformat(),
            "asset_file_sha256": hashlib.sha256(buf.getvalue()).hexdigest(),
        })
        print("ok", asset, flush=True)
    (ROOT / "assets/data/item_photos.json").write_text(
        json.dumps(photos, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    with MANIFEST.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)


# Wider searches (any well-sized Commons photo, not only rated ones) for items
# whose rated photos were missing or did not show the thing itself.
WIDER = {
    "bird_malabar_grey_hornbill": "Ocyceros griseus",
    "bird_mangrove_whistler": "Pachycephala cinerea",
    "bird_indian_grey_hornbill": "Ocyceros birostris",
    "bird_western_tragopan": "Tragopan melanocephalus",
    "heritage_ellora_caves": "Ellora Kailasa temple",
    "heritage_qutb_minar_and_its_monuments": "Qutb Minar",
    "heritage_champaner_pavagadh_archaeological_park": "Champaner Jami Masjid",
    "heritage_red_fort_complex": "Red Fort Lahori Gate",
    "heritage_santiniketan": "Santiniketan Upasana Griha",
    "heritage_kaziranga_national_park": "rhinoceros Kaziranga",
    "heritage_keoladeo_national_park": "Keoladeo painted stork",
    "heritage_sundarbans_national_park": "Sundarbans mangrove",
    "heritage_western_ghats": "Western Ghats Munnar",
    "heritage_khangchendzonga_national_park": "Kangchenjunga",
    "heritage_rani_ki_vav": "Rani ki vav",
    "heritage_sun_temple_konark": "Konark Sun Temple",
    "heritage_moidams_of_the_ahom_dynasty": "Charaideo Maidam",
    "heritage_maratha_military_landscapes": "Raigad Fort",
}


def widen() -> None:
    result = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    for item_id, term in WIDER.items():
        entry = result[item_id]
        known = {c["title"] for c in entry["candidates"]}
        titles = [t for t in search_titles(term, 30) if t not in known]
        extra = []
        for title, ii in info(titles).items():
            em = ii.get("extmetadata", {})
            lic = em.get("LicenseShortName", {}).get("value", "")
            w, h = ii["width"], ii["height"]
            if not licence_ok(lic) or min(w, h) < 1200 or not 1.1 <= w / h <= 2.0:
                continue
            if ii.get("mime") not in ("image/jpeg", "image/png", "image/webp"):
                continue
            if NOT_THE_THING.search(title):
                continue
            extra.append({
                "title": title, "page": ii["descriptionurl"], "thumb": ii.get("thumburl", ii["url"]),
                "original": ii["url"], "width": w, "height": h, "license": lic,
                "license_url": em.get("LicenseUrl", {}).get("value", ""),
                "artist": strip(em.get("Artist", {}).get("value", ""))[:120] or "Unknown",
                "tier": "Other", "score": round(min(w, 4000) / 400, 1),
            })
        extra.sort(key=lambda c: -c["score"])
        entry["candidates"] = entry["candidates"][:6] + extra[:8]
        print(item_id, len(extra), flush=True)
        CANDIDATES.write_text(json.dumps(result, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    {"find": find, "widen": widen, "sheets": sheets, "finalize": finalize}[sys.argv[1]]()
