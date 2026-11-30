#!/usr/bin/env python3
"""Find better photos for specific fruits (missing, wrong or weak ones).

Reuses the quality-first search in find_item_photos.py: Commons Featured /
Quality / Valued images and the Wikipedia lead image first, then a wider
search for "<scientific name> fruit". Only free licences (CC0, PD, CC BY,
CC BY-SA). Picks are reviewed by eye before anything is written.

  python tools/find_fruit_photos.py find FR005 FR064 ...
  python tools/find_fruit_photos.py finalize [FR...]  # picks in fruit_photo_picks_v2.json
"""

from __future__ import annotations

import csv
import hashlib
import io
import json
import re
import sys
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import find_item_photos as f  # noqa: E402

ROOT = f.ROOT
SEED = ROOT / "assets/data/fruit_atlas_seed.json"
CANDIDATES = f.DOCS / "fruit_photo_candidates_v2.json"
PICKS = f.DOCS / "fruit_photo_picks_v2.json"
MANIFEST = f.DOCS / "fruit_photo_manifest.csv"
CC0_URL = "https://creativecommons.org/publicdomain/zero/1.0/"


def _cands(titles: dict[str, str], must: list[str]) -> list[dict]:
    out = []
    for title, ii in f.info(list(titles)).items():
        em = ii.get("extmetadata", {})
        lic = em.get("LicenseShortName", {}).get("value", "")
        if not f.licence_ok(lic) or ii.get("mime") not in ("image/jpeg", "image/png", "image/webp"):
            continue
        if f.NOT_THE_THING.search(title) or "flower" in title.lower():
            continue
        cats = em.get("Categories", {}).get("value", "")
        blob = (title + " " + cats + " " + f.strip(em.get("ImageDescription", {}).get("value", ""))).lower()
        found = titles.get(title, "")
        if not any(m in blob for m in must) and "Lead image" not in found:
            continue
        w, h = ii["width"], ii["height"]
        if min(w, h) < 600:
            continue
        tier, bonus = "Other", 0
        for label, b in (("Featured", 30), ("Quality", 20), ("Valued", 15)):
            if label in found and b > bonus:
                tier, bonus = label, b
        if "Lead image" in found:
            bonus += 12
            tier = tier + " + lead" if tier != "Other" else "lead"
        if "fruit" in blob:
            bonus += 8
        ratio = w / h
        shape = 8 if 1.1 <= ratio <= 1.9 else (0 if ratio >= 0.9 else -8)
        out.append({
            "title": title, "page": ii["descriptionurl"], "thumb": ii.get("thumburl", ii["url"]),
            "original": ii["url"], "width": w, "height": h, "license": lic,
            "license_url": em.get("LicenseUrl", {}).get("value", ""),
            "artist": f.strip(em.get("Artist", {}).get("value", ""))[:120] or "Unknown",
            "tier": tier, "score": round(bonus + shape + min(w, 4000) / 400, 1),
        })
    out.sort(key=lambda c: -c["score"])
    return out


def find(ids: list[str]) -> None:
    fruits = {x["id"]: x for x in json.loads(SEED.read_text(encoding="utf-8"))["fruits"]}
    result = json.loads(CANDIDATES.read_text(encoding="utf-8")) if CANDIDATES.exists() else {}
    for fid in ids:
        fruit = fruits[fid]
        sci = fruit["scientificName"].replace("×", "").replace("  ", " ").split("/")[0].strip()
        must = [sci.lower(), fruit["name"].lower()]
        titles: dict[str, str] = {}
        for wiki in (sci, fruit["name"]):
            lead = f.lead_image(wiki)
            if lead:
                titles[lead.replace("_", " ")] = "Lead image"
        for cat, label in (("Featured_pictures_on_Wikimedia_Commons", "Featured"),
                           ("Quality_images", "Quality"), ("Valued_images", "Valued")):
            for t in f.search_titles(f'"{sci}" incategory:{cat}'):
                titles[t] = titles[t] + " + " + label if t in titles else label
        for t in f.search_titles(f"{sci} fruit", 25):
            titles.setdefault(t, "search")
        cands = _cands(titles, must)
        result[fid] = {"name": fruit["name"], "scientific": sci, "candidates": cands[:10]}
        print(f"{fid} {fruit['name']}: {len(cands)}", flush=True)
        CANDIDATES.write_text(json.dumps(result, indent=1, ensure_ascii=False), encoding="utf-8")


INAT = "https://api.inaturalist.org/v1/observations"
INAT_LICENCES = {"cc0": ("CC0", CC0_URL),
                 "cc-by": ("CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"),
                 "cc-by-sa": ("CC BY-SA 4.0", "https://creativecommons.org/licenses/by-sa/4.0/")}


def inat(ids: list[str]) -> None:
    """Research-grade iNaturalist photos (identity confirmed by the
    community), free licences only, for rare fruits Commons lacks."""
    fruits = {x["id"]: x for x in json.loads(SEED.read_text(encoding="utf-8"))["fruits"]}
    result = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    for fid in ids:
        sci = fruits[fid]["scientificName"].split("/")[0].strip()
        data = f.get(INAT, {"taxon_name": sci, "quality_grade": "research", "photos": "true",
                            "photo_license": "cc0,cc-by,cc-by-sa", "order_by": "votes",
                            "per_page": 30})
        cands = []
        for obs in data.get("results", []):
            if (obs.get("taxon") or {}).get("name", "").lower() != sci.lower():
                continue
            for photo in obs.get("photos", [])[:3]:
                lic = INAT_LICENCES.get(photo.get("license_code") or "")
                if not lic:
                    continue
                url = photo["url"].replace("/square.", "/large.")
                cands.append({
                    "title": f"iNaturalist observation {obs['id']} photo {photo['id']}",
                    "page": f"https://www.inaturalist.org/photos/{photo['id']}",
                    "thumb": url, "original": photo["url"].replace("/square.", "/original."),
                    "width": 0, "height": 0, "license": lic[0], "license_url": lic[1],
                    "artist": re.sub(r"^\(c\)\s*|,.*$", "", photo.get("attribution", "")).strip() or "Unknown",
                    "tier": "iNaturalist research grade", "score": 0, "platform": "iNaturalist",
                })
        result.setdefault(fid, {"name": fruits[fid]["name"], "scientific": sci, "candidates": []})
        known = {c["title"] for c in result[fid]["candidates"]}
        result[fid]["candidates"] = [c for c in cands if c["title"] not in known][:12] + result[fid]["candidates"]
        print(f"{fid} {fruits[fid]['name']}: {len(cands)} iNaturalist", flush=True)
        CANDIDATES.write_text(json.dumps(result, indent=1, ensure_ascii=False), encoding="utf-8")


def finalize(only: list[str]) -> None:
    from PIL import Image

    data = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    picks = json.loads(PICKS.read_text(encoding="utf-8"))
    seed = {x["id"]: x for x in json.loads(SEED.read_text(encoding="utf-8"))["fruits"]}
    rows = list(csv.DictReader(MANIFEST.open(encoding="utf-8")))
    fields = list(rows[0])
    by_id = {r["fruit_id"]: r for r in rows}
    for fid, pick in picks.items():
        if only and fid not in only:
            continue
        cand = data[fid]["candidates"][pick]
        raw = f.fetch(cand["thumb"])
        im = Image.open(io.BytesIO(raw)).convert("RGB")
        im = f.cover(im, 1200, 900)
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=82, method=6)
        asset = f"assets/images/fruits/{fid}.webp"
        (ROOT / asset).write_bytes(buf.getvalue())
        licence = re.sub(r" (us|in|de)$", lambda m: " " + m.group(1).upper(), cand["license"])
        licence_url = (CC0_URL if licence == "CC0"
                       else cand["license_url"].replace("http://", "https://"))
        row = by_id.get(fid) or {k: "" for k in fields}
        row.update({
            "fruit_id": fid, "fruit_name": data[fid]["name"],
            "scientific_name": seed[fid]["scientificName"], "image_asset": asset,
            "source_platform": cand.get("platform", "Wikimedia Commons"), "source_page_url": cand["page"],
            "original_image_url": cand["original"], "photographer_or_creator": cand["artist"],
            "license": licence, "license_url": licence_url,
            "attribution_required": "true" if licence.startswith("CC BY") else "false",
            "attribution_text": f"Photo by {cand['artist']}, via {cand.get('platform', 'Wikimedia Commons')} ({cand['page']}); "
                                f"{licence}. Cropped to 4:3, resized and converted to WebP.",
            "date_accessed": date.today().isoformat(), "commercial_use_verified": "true",
            "modification_allowed": "true",
            "verification_notes": f"Replaced after visual review ({cand['tier']}).",
            "source_file_sha256": hashlib.sha256(raw).hexdigest(), "asset_file_sha256": hashlib.sha256(buf.getvalue()).hexdigest(),
            "approval_status": "approved",
        })
        if fid not in by_id:
            rows.append(row)
        print("ok", asset, flush=True)
    rows.sort(key=lambda r: r["fruit_id"])
    with MANIFEST.open("w", newline="", encoding="utf-8") as out:
        w = csv.DictWriter(out, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    if sys.argv[1] == "find":
        find(sys.argv[2:])
    elif sys.argv[1] == "inat":
        inat(sys.argv[2:])
    else:
        finalize(sys.argv[2:])
