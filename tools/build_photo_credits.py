#!/usr/bin/env python3
"""Builds assets/data/photo_credits.json from the photo manifests, so the
app can credit every photographer whose licence asks for it.

  python tools/build_photo_credits.py

Sources: docs/image_sources/fruit_photo_manifest.csv (approved rows) and
docs/image_sources/item_photo_manifest.csv (birds and heritage sites).
"""

from __future__ import annotations

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs" / "image_sources"
OUT = ROOT / "assets" / "data" / "photo_credits.json"


def _clean(text: str) -> str:
    return " ".join((text or "").split()) or "Unknown"


def build() -> list[dict]:
    credits = []
    for row in csv.DictReader((DOCS / "fruit_photo_manifest.csv").open(encoding="utf-8")):
        if row["approval_status"] != "approved":
            continue
        credits.append({
            "section": "Fruits", "item_id": row["fruit_id"], "name": row["fruit_name"],
            "creator": _clean(row["photographer_or_creator"]), "license": row["license"],
            "license_url": row["license_url"], "source": row["source_page_url"],
            "platform": row["source_platform"],
        })
    for row in csv.DictReader((DOCS / "item_photo_manifest.csv").open(encoding="utf-8")):
        section = "Birds" if row["item_id"].startswith("bird_") else "Heritage Sites"
        credits.append({
            "section": section, "item_id": row["item_id"], "name": row["name"],
            "creator": _clean(row["creator"]), "license": row["license"],
            "license_url": row["license_url"].replace("http://", "https://"),
            "source": row["source_page_url"], "platform": "Wikimedia Commons",
        })
    order = {"Fruits": 0, "Birds": 1, "Heritage Sites": 2}
    credits.sort(key=lambda c: (order[c["section"]], c["name"].lower()))
    return credits


if __name__ == "__main__":
    data = build()
    OUT.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{len(data)} credits -> {OUT.relative_to(ROOT)}")
