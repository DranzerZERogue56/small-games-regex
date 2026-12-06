"""Builds prototype/game.html (self-contained, sprites embedded) from the template, manifest and level data.

Run from the repo root after make_assets.py:   python tools/prototype/build.py
The prototype is a throwaway spike for testing the first 5 minutes; it is not the game.
"""
import base64
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
office = ROOT / "assets" / "office"
manifest = json.loads((office / "manifest.json").read_text(encoding="utf-8"))
level = json.loads((ROOT / "levels" / "level_01.json").read_text(encoding="utf-8"))


def b64(p):
    return "data:image/png;base64," + base64.b64encode(p.read_bytes()).decode()


data = {k: b64(office / v["file"]) for k, v in manifest["files"].items()}
portrait = b64(ROOT / "assets" / "characters" / "dispatcher_portrait.png")

html = (ROOT / "prototype" / "game.template.html").read_text(encoding="utf-8")
html = (html.replace("__MANIFEST__", json.dumps(manifest))
            .replace("__DATA__", json.dumps(data))
            .replace("__LEVEL__", json.dumps(level))
            .replace("__PORTRAIT__", portrait))
out = ROOT / "prototype" / "game.html"
out.write_text(html, encoding="utf-8")
print(f"wrote {out} ({out.stat().st_size // 1024} KB)")
