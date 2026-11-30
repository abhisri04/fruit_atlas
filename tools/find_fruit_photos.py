#!/usr/bin/env python3
"""Find better photos for specific fruits (missing, wrong or weak ones).

Reuses the quality-first search in find_item_photos.py: Commons Featured /
Quality / Valued images and the Wikipedia lead image first, then a wider
search for "<scientific name> fruit". Only free licences (CC0, PD, CC BY,
CC BY-SA). Picks are reviewed by eye before anything is written.

  python tools/find_fruit_photos.py find FR005 FR064 ...
  python tools/find_fruit_photos.py finalize   # uses fruit_photo_picks.json
"""

from __future__ import annotations

import csv
import hashlib
import io
import json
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


def finalize() -> None:
    from PIL import Image

    data = json.loads(CANDIDATES.read_text(encoding="utf-8"))
    picks = json.loads(PICKS.read_text(encoding="utf-8"))
    seed = {x["id"]: x for x in json.loads(SEED.read_text(encoding="utf-8"))["fruits"]}
    rows = list(csv.DictReader(MANIFEST.open(encoding="utf-8")))
    fields = list(rows[0])
    by_id = {r["fruit_id"]: r for r in rows}
    for fid, pick in picks.items():
        cand = data[fid]["candidates"][pick]
        raw = f.fetch(cand["thumb"])
        im = Image.open(io.BytesIO(raw)).convert("RGB")
        im = f.cover(im, 1200, 900)
        buf = io.BytesIO()
        im.save(buf, "WEBP", quality=82, method=6)
        asset = f"assets/images/fruits/{fid}.webp"
        (ROOT / asset).write_bytes(buf.getvalue())
        row = by_id.get(fid) or {k: "" for k in fields}
        row.update({
            "fruit_id": fid, "fruit_name": data[fid]["name"],
            "scientific_name": seed[fid]["scientificName"], "image_asset": asset,
            "source_platform": "Wikimedia Commons", "source_page_url": cand["page"],
            "original_image_url": cand["original"], "photographer_or_creator": cand["artist"],
            "license": cand["license"], "license_url": cand["license_url"],
            "attribution_required": str(not cand["license"].lower().startswith(("cc0", "public"))).lower(),
            "attribution_text": f"Photo by {cand['artist']}, via Wikimedia Commons ({cand['page']}); "
                                f"{cand['license']}. Cropped to 4:3, resized and converted to WebP.",
            "date_accessed": date.today().isoformat(), "commercial_use_verified": "true",
            "modification_allowed": "true",
            "verification_notes": f"Replaced after visual review ({cand['tier']}).",
            "source_file_sha256": "", "asset_file_sha256": hashlib.sha256(buf.getvalue()).hexdigest(),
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
    else:
        finalize()
