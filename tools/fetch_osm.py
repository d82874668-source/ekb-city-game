#!/usr/bin/env python3
"""Fetch a compact real OpenStreetMap extract for central Yekaterinburg."""
import json
import os
import time
import urllib.parse
import urllib.request

# A downtown starter area, not the whole city. Expand the bbox in later map tiles.
SOUTH, WEST, NORTH, EAST = 56.817, 60.565, 56.862, 60.655
query = f"""[out:json][timeout:120];
(
  way["highway"]({SOUTH},{WEST},{NORTH},{EAST});
  way["building"]({SOUTH},{WEST},{NORTH},{EAST});
  node["shop"]({SOUTH},{WEST},{NORTH},{EAST});
  node["amenity"~"fuel|restaurant|cafe|bank|pharmacy|fast_food|supermarket"]({SOUTH},{WEST},{NORTH},{EAST});
);
(._;>;);
out body;"""
body = urllib.parse.urlencode({"data": query}).encode()
request = urllib.request.Request(
    "https://overpass-api.de/api/interpreter",
    data=body,
    headers={"User-Agent": "EKB-City-Game/0.1 (educational game prototype)"},
)
os.makedirs("data", exist_ok=True)
last_error = None
for attempt in range(3):
    try:
        with urllib.request.urlopen(request, timeout=180) as response:
            payload = response.read()
        data = json.loads(payload)
        with open("data/ekb_osm.json", "w", encoding="utf-8") as output:
            json.dump(data, output, ensure_ascii=False, separators=(",", ":"))
        print(f"Downloaded {len(data.get('elements', []))} OSM elements.")
        break
    except Exception as exc:
        last_error = exc
        print(f"OSM download attempt {attempt + 1} failed: {exc}")
        time.sleep(8 * (attempt + 1))
else:
    raise SystemExit(f"Could not download OSM data: {last_error}")
