"""Run the same import, asset, gameplay and export gates as GitHub Actions."""
import hashlib
import json
import os
import shutil
import tempfile
from pathlib import Path

from package import NOTICES
from run import ROOT, execute, godot

PROJECT_ASSETS = "LicenseRef-OpenPolis-Assets"
LEGACY_SHA256 = "c90f0841262902e883a103513a88b3438cd98847a7daa5fcfdd69af8f5b1be3d"


LEGACY_LICENSES = {
    "licenses/LEGACY-MIT.txt": "e26e34c9114fe82ed779e1c912033ba4f2ba141cf6b733ed4dbf213209d31f25",
    "licenses/LEGACY-CC0.txt": "a2010f343487d3f7618affe54f789f5487602331c0a8d03f49e9a7c547cf0499",
}


def previous_licenses():
    # The inventory survives shallow checkouts and repository migrations.
    raw = (ROOT / "licenses/legacy-assets.json").read_bytes()
    if hashlib.sha256(raw).hexdigest() != LEGACY_SHA256:
        raise SystemExit("The pre-transition asset inventory must stay unchanged")
    return {digest: license_id
            for license_id, paths in json.loads(raw)["sha256"].items()
            for versions in paths.values() for digest in versions}


def check_licenses():
    # The public preface must never silently replace or edit the official terms.
    terms = (ROOT / "licenses/POLYFORM-NONCOMMERCIAL-1.0.0.txt").read_bytes()
    digest = "ffcca38841adb694b6f380647e15f17c446a4d1656fed51a1e2041d064c94cc8"
    if hashlib.sha256(terms).hexdigest() != digest or not (ROOT / "LICENSE").read_bytes().endswith(terms):
        raise SystemExit("PolyForm Noncommercial 1.0.0 text has changed")
    for path, expected in LEGACY_LICENSES.items():
        if hashlib.sha256((ROOT / path).read_bytes()).hexdigest() != expected:
            raise SystemExit(f"Preserve the original text in {path}")


def check_assets():
    for name in NOTICES:
        file = ROOT / name
        if file.is_symlink() or not file.is_file() or not file.stat().st_size:
            raise SystemExit(f"Missing or invalid distribution notice: {name}")
    previous = previous_licenses()
    entries = json.loads((ROOT / "assets/manifest.json").read_text(encoding="utf-8"))
    seen = set()
    for entry in entries:
        for field in ("source", "author", "changes", "license"):
            if not entry.get(field, "").strip():
                raise SystemExit(f"Missing {field} in {entry}")
        license_id = entry["license"]
        if license_id not in (PROJECT_ASSETS, "CC0-1.0", "CC-BY-4.0", "OFL-1.1"):
            raise SystemExit(f"Unsupported license {license_id}")
        notice = entry.get("notice")
        if (license_id != "CC0-1.0" or notice) and notice not in NOTICES:
            raise SystemExit(f"Missing packaged notice for {entry['files']}")
        if (license_id == PROJECT_ASSETS) != (notice == "LICENSE-ASSETS"):
            raise SystemExit(f"Asset license and notice disagree for {entry['files']}")
        for path in entry["files"]:
            if path in seen or not (ROOT / path).is_file():
                raise SystemExit(f"Duplicate or missing asset {path}")
            digest = hashlib.sha256((ROOT / path).read_bytes()).hexdigest()
            prior = previous.get(digest)
            if prior and prior != license_id:
                raise SystemExit(f"{path} already appeared under {prior} and must retain it")
            if notice == "licenses/LEGACY-CC0.txt" and prior != "CC0-1.0":
                raise SystemExit(f"Review new material in {path} and update assets/manifest.json")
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
    check_licenses()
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
