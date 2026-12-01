"""Checks each film in assets/data/watch_films.json against Wikidata: that a
film with that title exists, that one of its publication years matches, and
that the director matches. Prints anything that doesn't.

Run: python tools/check_watch_films.py
"""

import json
import sys
import time
import unicodedata
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent.parent
FILMS = ROOT / "assets" / "data" / "watch_films.json"
UA = {"User-Agent": "DataCheckScript/1.0 (python-urllib)", "Accept": "application/sparql-results+json"}
ENDPOINT = "https://query.wikidata.org/sparql"


def norm(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return "".join(ch for ch in s if ch.isalnum())


def query(titles):
    values = " ".join(json.dumps(t) + "@en" for t in titles)
    sparql = f"""
SELECT ?title ?year ?directorLabel WHERE {{
  VALUES ?title {{ {values} }}
  ?film rdfs:label ?title ; wdt:P31/wdt:P279* wd:Q11424 .
  OPTIONAL {{ ?film wdt:P577 ?date . BIND(YEAR(?date) AS ?year) }}
  OPTIONAL {{ ?film wdt:P57 ?director . }}
  SERVICE wikibase:label {{ bd:serviceParam wikibase:language "en". }}
}}"""
    for attempt in range(4):
        try:
            with urlopen(Request(f"{ENDPOINT}?{urlencode({'query': sparql})}", headers=UA), timeout=90) as r:
                return json.load(r)["results"]["bindings"]
        except Exception as exc:  # noqa: BLE001
            print("retry", exc, file=sys.stderr)
            time.sleep(75)
    raise RuntimeError("Wikidata query failed")


def main():
    films = json.loads(FILMS.read_text(encoding="utf-8"))["items"]
    found = {}
    for i in range(0, len(films), 100):
        for row in query([f["name"] for f in films[i:i + 100]]):
            t = row["title"]["value"]
            entry = found.setdefault(t, {"years": set(), "directors": set()})
            if "year" in row:
                entry["years"].add(int(row["year"]["value"]))
            if "directorLabel" in row:
                entry["directors"].add(norm(row["directorLabel"]["value"]))
        time.sleep(2)
    problems = 0
    for f in films:
        year, director = f["film"]["year"], f["film"]["director"]
        got = found.get(f["name"])
        if not got:
            print(f"NOT FOUND  {f['name']}")
            problems += 1
            continue
        year_ok = year in got["years"]
        dir_ok = any(norm(director) in d or d in norm(director) for d in got["directors"])
        if not (year_ok and dir_ok):
            problems += 1
            print(f"CHECK  {f['name']}: ours {year}/{director}; wikidata years {sorted(got['years'])}")
    print(f"{len(films) - problems} of {len(films)} match")


if __name__ == "__main__":
    main()
