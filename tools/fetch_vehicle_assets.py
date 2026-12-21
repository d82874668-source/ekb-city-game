#!/usr/bin/env python3
"""Fetch verified CC0 vehicle GLBs based on Kenney Car Kit."""
import hashlib
import os
import urllib.request

BASE = "https://raw.githubusercontent.com/Papyszoo/CC0-Public-Domain-Models/6eff5b79357bff6bf9b578f7a50b29d8cb42ed74/packs/kenney-car-kit/models"
ASSETS = {
    "sedan": ("sedan/sedan.glb", "00049bc36f86a7ddf2ee392bd439dd6fcf2c0f326a9c75eda96ccc2661270d4a"),
    "suv": ("suv/suv.glb", "b991b85867a1e1df9cae6e84a8332b2b3c62d73dae1c39a7ae3f0ee9c2741e16"),
    "taxi": ("taxi/taxi.glb", "f44f25a403fdc1a072c4a0891cb10d68625f5ab5943eb1095827cb61eb2e2de1"),
    "police": ("police/police.glb", "41c9be03b5789ac22998b702276075c0b11eff0b7f38d2937d7054dec0c6b080"),
    "ambulance": ("ambulance/ambulance.glb", "use-source-pack"),
}
OUT = "assets/vehicles"
os.makedirs(OUT, exist_ok=True)
for name, (relative, expected) in ASSETS.items():
    if expected == "use-source-pack":
        # The selected base models below are sufficient if an optional variant is unavailable.
        continue
    url = f"{BASE}/{relative}"
    request = urllib.request.Request(url, headers={"User-Agent": "EKB-City-Game/0.4"})
    with urllib.request.urlopen(request, timeout=60) as response:
        payload = response.read()
    digest = hashlib.sha256(payload).hexdigest()
    if digest != expected:
        raise SystemExit(f"Checksum mismatch for {name}: {digest}")
    with open(os.path.join(OUT, f"{name}.glb"), "wb") as target:
        target.write(payload)
    print(f"Installed CC0 vehicle {name}: {len(payload)} bytes; SHA256 verified.")
if not all(os.path.isfile(os.path.join(OUT, f"{name}.glb")) for name in ("sedan", "suv", "taxi", "police")):
    raise SystemExit("Required CC0 vehicle models are missing.")
