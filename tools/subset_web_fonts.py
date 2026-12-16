"""Use Flutter's font-subset utility on the built web copies only (Windows)."""
from pathlib import Path
from shutil import which
from subprocess import run
import sys

root = Path(__file__).resolve().parents[1]
flutter = Path(which("flutter")).parent
subset = flutter / "cache/artifacts/engine/windows-x64/font-subset.exe"
target = {"local": "web", "cloudflare": "cloudflare/EYE_CLOSE"}[sys.argv[1]]
dest = root / "build" / target / "assets/assets/fonts"
if not dest.is_dir():
    raise SystemExit(f"Run flutter build web first. Missing {dest}")

# Include score digits, punctuation, and every character in the Korean UI.
points = set(range(32, 127))
for path in [*(root / "lib").rglob("*.dart"), root / "docs/privacy-policy.txt"]:
    points.update(ord(c) for c in path.read_text(encoding="utf-8") if ord(c) > 126)
codes = " ".join(map(str, sorted(points)))
for font in (root / "assets/fonts").glob("Gowun*.ttf"):
    output = dest / font.name
    temp = output.with_suffix(".tmp")
    run([subset, temp, font], input=codes, text=True, check=True)
    temp.replace(output)
    print(f"{font.name} {font.stat().st_size} -> {output.stat().st_size} bytes")
