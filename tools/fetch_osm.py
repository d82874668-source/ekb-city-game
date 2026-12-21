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
# Try several documented public Overpass instances. The primary endpoint may
# be temporarily unreachable from a hosted CI region.
endpoints = [
    "https://overpass.private.coffee/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass-api.de/api/interpreter",
]
headers = {"User-Agent": "EKB-City-Game/0.1 (educational game prototype)"}
os.makedirs("data", exist_ok=True)
last_error = None
for endpoint in endpoints:
    for attempt in range(2):
        try:
            request = urllib.request.Request(endpoint, data=body, headers=headers)
            with urllib.request.urlopen(request, timeout=180) as response:
                payload = response.read()
            data = json.loads(payload)
            elements = data.get("elements", [])
            roads = sum(1 for x in elements if x.get("type") == "way" and "highway" in x.get("tags", {}))
            buildings = sum(1 for x in elements if x.get("type") == "way" and "building" in x.get("tags", {}))
            if roads < 50 or buildings < 100:
                raise ValueError(f"incomplete extract: {roads} roads, {buildings} buildings")
            with open("data/ekb_osm.json", "w", encoding="utf-8") as output:
                json.dump(data, output, ensure_ascii=False, separators=(",", ":"))
            print(f"Downloaded {len(elements)} OSM elements from {endpoint}; {roads} roads and {buildings} buildings.")
            raise SystemExit(0)
        except Exception as exc:
            last_error = exc
            print(f"{endpoint} attempt {attempt + 1} failed: {exc}")
            time.sleep(5 * (attempt + 1))
raise SystemExit(f"Could not download a verified OSM extract from any endpoint: {last_error}")
