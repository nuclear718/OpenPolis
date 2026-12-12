"""Export desktop builds using the official Godot 4.6.3 export templates."""
import shutil
import tarfile
from zipfile import ZipFile, ZIP_DEFLATED

from run import ROOT, execute, godot

BUILD = ROOT / "build"
# Also used by check.py. Only approved public files belong in downloadable builds.
NOTICES = (
    "LICENSE", "LICENSE-ASSETS", "NOTICE", "TRADEMARK.md", "THIRD_PARTY.md",
    "licenses/POLYFORM-NONCOMMERCIAL-1.0.0.txt", "licenses/LEGACY-MIT.txt",
    "licenses/LEGACY-CC0.txt", "licenses/legacy-assets.json",
    "licenses/GODOT-LICENSE.txt", "licenses/GODOT-COPYRIGHT.txt",
    "assets/fonts/Barlow-OFL.txt", "assets/fonts/Noto-OFL.txt", "assets/manifest.json",
)


def package():
    engine = godot()
    BUILD.mkdir(exist_ok=True)
    execute(engine, "--import")
    for preset in ("Linux", "Windows", "macOS"):
        execute(engine, "--export-release", preset, timeout=240)
    linux = BUILD / "OpenPolis.x86_64"
    linux.chmod(0o755)
    with tarfile.open(BUILD / "OpenPolis-Linux-x86_64.tar.gz", "w:gz") as bundle:
        bundle.add(linux, linux.name)
        bundle.add(BUILD / "OpenPolis.pck", "OpenPolis.pck")
        for name in NOTICES:
            bundle.add(ROOT / name, name)
    with ZipFile(BUILD / "OpenPolis-Windows-x86_64.zip", "w", ZIP_DEFLATED) as bundle:
        bundle.write(BUILD / "OpenPolis.exe", "OpenPolis.exe")
        for name in NOTICES:
            bundle.write(ROOT / name, name)
    mac = BUILD / "OpenPolis-macOS-universal.zip"
    shutil.move(str(BUILD / "OpenPolis.zip"), str(mac))
    with ZipFile(mac, "a", ZIP_DEFLATED) as bundle:
        for name in NOTICES:
            bundle.write(ROOT / name, name)
    print("Desktop packages ready in build/")


if __name__ == "__main__":
    package()
