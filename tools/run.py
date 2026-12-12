"""Launch from a fresh checkout. Only the first run needs a download."""
import hashlib
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.6.3-stable"
DOWNLOADS = {
    "macos.universal": "30630f3e9b11e10b35c1f90ba8814185dcec43fae1a48345159be7552c64bfe8",
    "linux.x86_64": "d0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3",
    "linux.arm64": "90c70382eee1542904bf507b9bdc6e62a230ac73fd214bf3887a9e0a4d85aeed",
    "win64.exe": "e39986a178d585ce7ac198fb8de6ea436366dc0cc00e594810c2e3e104c04b90",
}


def godot():
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    arch = platform.machine().lower()
    if sys.platform == "darwin":
        target = "macos.universal"
    elif sys.platform == "win32" and arch in ("amd64", "x86_64"):
        target = "win64.exe"
    elif sys.platform.startswith("linux") and arch in ("arm64", "aarch64", "x86_64"):
        target = "linux.x86_64" if arch == "x86_64" else "linux.arm64"
    else:
        raise SystemExit("Set GODOT to your Godot 4.6.3 executable.")
    stem = f"Godot_v{VERSION}_{target}"
    cache = Path.home() / ".cache" / "openpolis" / VERSION / target
    exe = cache / ("Godot.app/Contents/MacOS/Godot" if target.startswith("macos") else stem)
    if exe.is_file():
        return str(exe)
    url = f"https://github.com/godotengine/godot/releases/download/{VERSION}/{stem}.zip"
    cache.parent.mkdir(parents=True, exist_ok=True)
    print("Downloading Godot from", url, flush=True)
    with tempfile.TemporaryDirectory(dir=cache.parent) as temp:
        archive = Path(temp) / "godot.zip"
        dest = Path(temp) / "bin"
        with urllib.request.urlopen(url, timeout=120) as response, archive.open("wb") as out:
            shutil.copyfileobj(response, out)
        if hashlib.sha256(archive.read_bytes()).hexdigest() != DOWNLOADS[target]:
            raise SystemExit("Godot checksum mismatch. Stopping before extraction.")
        if sys.platform == "darwin":
            subprocess.run(["ditto", "-x", "-k", str(archive), str(dest)], check=True)
        else:
            with zipfile.ZipFile(archive) as bundle:
                bundle.extractall(dest)
            (dest / stem).chmod(0o755)
        dest.rename(cache)
    return str(exe)


def execute(engine, *args, timeout=150):
    # A parser error during editor import can still produce a zero exit status.
    command = [engine, "--headless", "--path", str(ROOT), *args]
    print("+", " ".join(command), flush=True)
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=timeout)
    log = result.stdout.decode("utf-8", errors="replace")
    if result.returncode or "ERROR:" in log:
        print(log)
        raise SystemExit(result.returncode or 1)
    for line in log.splitlines():
        if line.strip() and "\033[" not in line and not line.startswith("Godot Engine"):
            print(line)


if __name__ == "__main__":
    engine = godot()
    execute(engine, "--import")
    sys.exit(subprocess.call([engine, "--path", str(ROOT), *sys.argv[1:]], cwd=ROOT))
