#!/usr/bin/env python3
"""Download route geometry and stops for Yekaterinburg bus 74 and tram 1 from OSM."""
import json
import os
import time
import urllib.parse
import urllib.request

# Covers the full published corridors of bus 74 and tram 1.
SOUTH, WEST, NORTH, EAST = 56.70, 60.42, 56.97, 60.83
query = f"""[out:json][timeout:180];
(
  relation["type"="route"]["route"="bus"]["ref"="74"]({SOUTH},{WEST},{NORTH},{EAST});
  relation["type"="route"]["route"="tram"]["ref"="1"]({SOUTH},{WEST},{NORTH},{EAST});
);
(._;>;);
out body;"""
request = urllib.request.Request(
    "https://overpass-api.de/api/interpreter",
    data=urllib.parse.urlencode({"data": query}).encode(),
    headers={"User-Agent": "EKB-City-Game/0.2 (OpenStreetMap transit import)"},
)
os.makedirs("data", exist_ok=True)
last_error = None
for attempt in range(3):
    try:
        with urllib.request.urlopen(request, timeout=220) as response:
            payload = json.loads(response.read())
        elements = payload.get("elements", [])
        nodes = {int(e["id"]): (float(e["lat"]), float(e["lon"]))
                 for e in elements if e.get("type") == "node"}
        ways = {int(e["id"]): e for e in elements if e.get("type") == "way"}
        routes = []
        for relation in (e for e in elements if e.get("type") == "relation"):
            tags = relation.get("tags", {})
            ref = str(tags.get("ref", "")).strip()
            mode = str(tags.get("route", ""))
            if not ((ref == "74" and mode == "bus") or (ref == "1" and mode == "tram")):
                continue
            points = []
            for member in relation.get("members", []):
                if member.get("type") != "way" or int(member.get("ref", -1)) not in ways:
                    continue
                way = ways[int(member["ref"])]
                segment = [nodes[n] for n in way.get("nodes", []) if n in nodes]
                if len(segment) < 2:
                    continue
                if points:
                    # Keep relation member order while orienting each way to its nearest endpoint.
                    if abs(points[-1][0] - segment[-1][0]) + abs(points[-1][1] - segment[-1][1]) < abs(points[-1][0] - segment[0][0]) + abs(points[-1][1] - segment[0][1]):
                        segment.reverse()
                    if abs(points[-1][0] - segment[0][0]) < 0.000002 and abs(points[-1][1] - segment[0][1]) < 0.000002:
                        segment = segment[1:]
                points.extend(segment)
            stops = []
            for member in relation.get("members", []):
                role = str(member.get("role", ""))
                if member.get("type") != "node" or not any(k in role for k in ("stop", "platform")):
                    continue
                node_id = int(member.get("ref", -1))
                if node_id not in nodes:
                    continue
                node = next((e for e in elements if e.get("type") == "node" and int(e["id"]) == node_id), {})
                lat, lon = nodes[node_id]
                stops.append({
                    "name": str(node.get("tags", {}).get("name", "Остановка")),
                    "lat": lat, "lon": lon,
                })
            if len(points) >= 2:
                routes.append({
                    "ref": ref, "mode": mode,
                    "name": str(tags.get("name", f"{mode} {ref}")),
                    "from": str(tags.get("from", "")),
                    "to": str(tags.get("to", "")),
                    "points": points, "stops": stops,
                })
        with open("data/ekb_transit.json", "w", encoding="utf-8") as output:
            json.dump({"routes": routes}, output, ensure_ascii=False, separators=(",", ":"))
        print("Downloaded OSM transit routes:", [(r["ref"], r["mode"], len(r["points"]), len(r["stops"])) for r in routes])
        if not routes:
            raise SystemExit("OSM returned no matching route relations for bus 74 / tram 1.")
        break
    except Exception as exc:
        last_error = exc
        print(f"Transit download attempt {attempt + 1} failed: {exc}")
        time.sleep(8 * (attempt + 1))
else:
    raise SystemExit(f"Could not download transit data: {last_error}")
