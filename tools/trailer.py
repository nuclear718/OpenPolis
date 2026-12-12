"""Prepare, restore or verify OpenPolis trailer files outside Git history."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
TAG = "media-first-brew-v1"
CHECKSUMS = ROOT / "docs" / "media" / (TAG + ".sha256")
BASE = f"https://github.com/nuclear718/OpenPolis/releases/download/{TAG}/"
FILES = (
    "OpenPolis-Sunport-4K60.mp4",
    "OpenPolis-Sunport-cover.jpg",
    "OpenPolis-Sunport-preview.mp4",
    "OpenPolis-YouTube.zip",
    "production/audio/score.wav",
)


def digest(path):
    sha = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            sha.update(chunk)
    return sha.hexdigest()


def prepare(folder, output):
    """Copy only the deliverables, then hash the exact files being uploaded."""
    sources = [folder / name for name in FILES]
    for path in sources:
        if not path.is_file() or path.is_symlink() or not 0 < path.stat().st_size < 2**31:
            raise ValueError(f"Expected a regular, nonempty file under 2 GiB: {path}")
    output.mkdir(parents=True, exist_ok=False)
    lines = []
    for path in sources:
        copy = output / path.name
        shutil.copyfile(path, copy)
        lines.append(f"{digest(copy)}  {path.name}\n")
    (output / "SHA256SUMS.txt").write_bytes("".join(lines).encode("ascii"))
    print(f"Prepared {output}. Review before publishing.")


def restore(folder, download):
    checks = {}
    for line in CHECKSUMS.read_text(encoding="ascii").splitlines():
        sha, name = line.split("  ", 1)
        if name in checks or len(sha) != 64 or not all(c in "0123456789abcdef" for c in sha):
            raise ValueError(f"Invalid checksum entry for {name}")
        checks[name] = sha
    if set(checks) != {Path(name).name for name in FILES}:
        raise ValueError("The checksum list does not match the trailer files")
    for name in FILES:
        path = folder / name
        expected = checks[path.name]
        if path.is_symlink() or not path.resolve().is_relative_to(folder.resolve()):
            raise ValueError(f"Unsafe destination: {path}")
        if path.exists():
            if digest(path) != expected:
                raise ValueError(f"Different local file, kept untouched: {path}. Choose another --dir.")
        elif download:
            path.parent.mkdir(parents=True, exist_ok=True)
            print(f"Downloading {path.name}", flush=True)
            with tempfile.TemporaryDirectory(dir=path.parent) as temp:
                part = Path(temp) / path.name
                with urllib.request.urlopen(BASE + path.name, timeout=120) as source, part.open("wb") as dest:
                    shutil.copyfileobj(source, dest, length=1024 * 1024)
                if digest(part) != expected:
                    raise ValueError(f"Download failed SHA-256 verification: {path.name}")
                # An exclusive link also protects files created while the download ran.
                os.link(part, path)
        else:
            raise ValueError(f"Missing file: {path}")
        print(f"OK  {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["pull", "verify", "prepare"])
    parser.add_argument("--dir", type=Path, default=ROOT / "build" / "trailer",
                        help="local trailer directory (default: build/trailer)")
    parser.add_argument("--out", type=Path, help="new upload folder for prepare")
    args = parser.parse_args()
    try:
        if args.action == "prepare":
            if not args.out:
                parser.error("prepare needs --out pointing to a new directory")
            prepare(args.dir, args.out)
        else:
            if args.out:
                parser.error("--out only applies to prepare")
            restore(args.dir, args.action == "pull")
    except (OSError, ValueError) as error:
        raise SystemExit(str(error)) from error


if __name__ == "__main__":
    main()
