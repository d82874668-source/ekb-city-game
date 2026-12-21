#!/usr/bin/env python3
"""Download small CC0 PBR texture sets from ambientCG for the Android build."""
import io
import os
import urllib.request
import zipfile

ASSETS = {
    "Asphalt033": "https://ambientcg.com/get?file=Asphalt033_1K-JPG.zip",
    "Concrete049": "https://ambientcg.com/get?file=Concrete049_1K-JPG.zip",
    "Bricks105": "https://ambientcg.com/get?file=Bricks105_1K-JPG.zip",
}

OUT = "assets/textures"
os.makedirs(OUT, exist_ok=True)
headers = {"User-Agent": "EKB-City-Game/0.3 (CC0 texture asset fetch)"}

for asset, url in ASSETS.items():
    try:
        req = urllib.request.Request(url, headers=headers)
        with urllib.request.urlopen(req, timeout=90) as response:
            payload = response.read()
        with zipfile.ZipFile(io.BytesIO(payload)) as archive:
            names = archive.namelist()
            wanted = {
                "Color": ("_Color.jpg", "_Color.png"),
                "NormalGL": ("_NormalGL.jpg", "_NormalGL.png"),
                "Roughness": ("_Roughness.jpg", "_Roughness.png"),
            }
            for map_name, suffixes in wanted.items():
                match = next((n for n in names if n.lower().endswith(tuple(s.lower() for s in suffixes))), None)
                if match:
                    ext = os.path.splitext(match)[1].lower()
                    destination = os.path.join(OUT, f"{asset}_{map_name}{ext}")
                    with archive.open(match) as src, open(destination, "wb") as dst:
                        dst.write(src.read())
                    print(f"Installed {destination}")
        print(f"Downloaded {asset}: {len(payload)} bytes")
    except Exception as exc:
        print(f"::warning::Could not fetch {asset} from ambientCG: {exc}")

# Do not fail the build if a public asset host is temporarily unavailable.
print("Texture fetch completed; procedural fallback materials remain available.")
