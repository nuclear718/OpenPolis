"""Run the same import, asset, gameplay and export gates as GitHub Actions."""
import json
import os
import shutil
import tempfile
from pathlib import Path

from run import ROOT, execute, godot


def check_assets():
    entries = json.loads((ROOT / "assets/manifest.json").read_text(encoding="utf-8"))
    seen = set()
    for entry in entries:
        for field in ("source", "author", "changes", "license"):
            if not entry.get(field, "").strip():
                raise SystemExit(f"Missing {field} in {entry}")
        license_id = entry["license"]
        if license_id not in ("CC0-1.0", "CC-BY-4.0", "OFL-1.1"):
            raise SystemExit(f"Unsupported license {license_id}")
        if license_id != "CC0-1.0" and not (ROOT / entry.get("notice", "")).is_file():
            raise SystemExit(f"Missing attribution notice for {entry['files']}")
        for path in entry["files"]:
            if path in seen or not (ROOT / path).is_file():
                raise SystemExit(f"Duplicate or missing asset {path}")
            seen.add(path)
    suffixes = {".png", ".svg", ".jpg", ".jpeg", ".webp", ".hdr", ".glb", ".gltf", ".bin",
                ".wav", ".ogg", ".mp3", ".ttf", ".otf", ".json", ".blend", ".fbx"}
    for folder in ("assets", "data", "game", "docs"):
        for path in (ROOT / folder).rglob("*"):
            name = path.relative_to(ROOT).as_posix()
            if name == "assets/manifest.json" or path.suffix.lower() not in suffixes:
                continue
            if name not in seen:
                raise SystemExit(f"Missing asset provenance: {name}")
    print(f"Provenance: {len(seen)} files")


if __name__ == "__main__":
    check_assets()
    for var in ("OPENPOLIS_AI_URL", "OPENPOLIS_AI_KEY", "OPENPOLIS_AI_MODEL", "OPENPOLIS_TTS"):
        os.environ.pop(var, None)
    engine = os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4") or godot()
    execute(engine, "--import")
    execute(engine, "--quit-after", "30")
    for path in sorted((ROOT / "tests").glob("*.gd")):
        # Unbounded fixed-FPS simulation can outrun Jolt workers on small CI hosts.
        # Drive at real time there. The playthrough keeps a deterministic tick clock.
        if path.stem in ("driving", "decisions"):
            flags = ["--max-fps", "120"]
        else:
            flags = ["--fixed-fps", "60"]
        execute(engine, *flags, "--script", str(path.relative_to(ROOT)), timeout=90)
    with tempfile.TemporaryDirectory() as temp:
        pack = Path(temp) / "OpenPolis.pck"
        execute(engine, "--export-pack", "Linux", str(pack))
        if not pack.is_file() or pack.stat().st_size == 0:
            raise SystemExit("No pack generated")
        for code in ("en", "zh_TW", "ja"):
            execute(engine, "--main-pack", str(pack), "--quit-after", "20",
                    "--", f"--language={code}")
