#!/usr/bin/env python3
"""Batch-generate painted game assets through the AnyModel API.

The API key is read from $AM_KEY or /tmp/opencode/am/key and is never stored
in the repository. Existing raw files are skipped, so the script can resume.

Usage: python3 art/gen_assets.py [name ...]
"""

import base64
import json
import os
import pathlib
import subprocess
import sys
import time

API = "https://anymodel.org/v1/images/generations"
MODEL = "am/flux.2-klein-4b"
OUT = pathlib.Path(__file__).resolve().parent

STYLE = ("painted 2D game asset, fantasy tower defense art, rich shading, "
         "clean dark outlines, warm medieval palette, full body, centered composition, no text")
BG = "isolated on a flat solid magenta background"

ASSETS = {
    # towers
    "cannon": "a squat medieval stone cannon tower with a bronze cannon barrel sticking out of an embrasure, stone battlements",
    "frost": "a tall ice tower made of pale blue crystal and grey stone, glowing frozen runes, hanging icicles",
    "mage": "a slender arcane mage tower with a pointed roof and a glowing cyan orb floating above the spire",
    "tavern": "a cozy medieval tavern house with dark timber framing, a red shingle roof and a hanging wooden sign",
    "ballista": "a wooden siege platform holding a giant ballista crossbow, coiled rope and a stack of bolts",
    "poison": "an alchemist tower with a bubbling green cauldron on top, glass flasks and creeping vines",
    "lightning": "a storm tower with a copper lightning rod and crackling yellow electricity around the tip",
    "flame": "a fire tower with a burning brazier on top, orange flames and embers, dark stonework",
    "holy": "a small stone chapel with a bell tower, a golden cross and warm glowing windows",
    # enemies
    "goblin": "a small sneaky green goblin with big ears, a rusty dagger and leather scraps",
    "orc": "a bulky green orc warrior with a heavy axe, iron shoulder armour and tusks",
    "slime": "a cute glossy green slime blob with big dark eyes",
    "wolf": "a fierce grey wolf running with bared teeth",
    "skeleton": "a skeleton warrior with a rusty sword, cracked bones and a tattered shield",
    "bat": "a dark brown bat with spread wings and glowing eyes",
    "troll": "a huge mossy troll with a wooden club and hunched shoulders",
    "shaman": "a tribal shaman in green and brown robes holding a staff topped with a glowing crystal",
    "knight": "a dark knight in blackened plate armour with a red plume and a longsword",
    "ogre": "a massive ogre chieftain with a giant spiked club, a bone necklace and a crude crown",
    "dragon": "a fierce red dragon with spread wings and glowing embers in its mouth",
    "lich": "an undead lich king in tattered teal robes with a skull face and a bone staff",
    "demon": "a fiery red demon with curved horns, claws and burning eyes",
}


def read_key() -> str:
    key = os.environ.get("AM_KEY", "")
    if not key and pathlib.Path("/tmp/opencode/am/key").exists():
        key = pathlib.Path("/tmp/opencode/am/key").read_text().strip()
    if not key:
        sys.exit("no API key: set AM_KEY or /tmp/opencode/am/key")
    return key


def generate(key: str, name: str, subject: str, retries: int = 2) -> bool:
    dest = OUT / f"raw_{name}.jpg"
    if dest.exists() and dest.stat().st_size > 1000:
        print(f"[skip] {name}", flush=True)
        return True
    prompt = f"{subject}, {STYLE}, {BG}"
    payload = {"model": MODEL, "prompt": prompt, "n": 1, "size": "1024x1024"}
    for attempt in range(retries + 1):
        r = subprocess.run(
            ["curl", "-s", "--max-time", "180", "-X", "POST", API,
             "-H", f"Authorization: Bearer {key}",
             "-H", "Content-Type: application/json",
             "-d", json.dumps(payload)],
            capture_output=True, text=True)
        try:
            data = json.loads(r.stdout)
            b64 = data["data"][0]["b64_json"]
            dest.write_bytes(base64.b64decode(b64))
            print(f"[ok]   {name} -> {dest.name} ({dest.stat().st_size} bytes)", flush=True)
            return True
        except Exception as exc:  # noqa: BLE001 - report and retry
            print(f"[retry {attempt + 1}] {name}: {exc}", flush=True)
            time.sleep(2)
    print(f"[FAIL] {name}", flush=True)
    return False


def main() -> None:
    key = read_key()
    wanted = sys.argv[1:] or list(ASSETS)
    failed = [n for n in wanted if not generate(key, n, ASSETS[n])]
    print("FAILED:", failed if failed else "none", flush=True)


if __name__ == "__main__":
    main()
