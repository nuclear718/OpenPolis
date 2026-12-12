# First Brew · Gameplay trailer

Yun has coffee for the lighthouse crew. The Sol 07 has a ramp to clear. This 30-second trailer combines driving footage, a separate drift take and a slow-motion replay from [the Sunport build](https://github.com/nuclear718/OpenPolis/tree/ad12334108848e766bab5840397fa3197d009925).

| Download | Contents |
| --- | --- |
| [4K trailer](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-Sunport-4K60.mp4) | 3840 × 2160, 60 fps, 345 MB |
| [HD preview](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-Sunport-preview.mp4) | 1920 × 1080, 60 fps, 66 MB |
| [Cover](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-Sunport-cover.jpg) | 4K JPEG |
| [Captions and descriptions](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-YouTube.zip) | English, 繁體中文 and 日本語 |
| [Coral Run](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/score.wav) | Original instrumental score, 48 kHz stereo WAV |

## Restore the five files

[GitHub Releases](https://github.com/nuclear718/OpenPolis/releases/tag/media-first-brew-v1) hosts the media separately from the game. Playing or building OpenPolis requires no trailer downloads. From the project root, use Python 3.9 or later to restore approximately 418 MB.

```sh
python3 tools/trailer.py pull
python3 tools/trailer.py verify
```

The first command downloads missing files to `build/trailer/`, including the score at `production/audio/score.wav`. It checks each file against the [SHA-256 list](media-first-brew-v1.sha256) before installing it. A second run skips matching files. Both commands stop on a conflicting file and preserve the local copy. Use `--dir <folder>` to choose another location. Verification works offline.

## Publish a new cut

Keep new exports under the ignored `build/` directory. To collect only the five deliverables and their checksums, use a new staging directory.

```sh
python3 tools/trailer.py prepare --out build/first-brew-v2
```

Review the staging directory. In the [release editor](https://github.com/nuclear718/OpenPolis/releases/new), select the capture commit, create a new media tag such as `media-first-brew-v2`, mark it as a pre-release and attach all six files as binaries. Each file must be [under 2 GiB](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas). Publish after the uploads finish.

Keep previous tags and checksum files. Copy the new `SHA256SUMS.txt` to `docs/media/<tag>.sha256`, update `TAG` in [the helper](../../tools/trailer.py) and refresh the download links and sizes here and in the [project README](../../README.md). Test a fresh download with `pull --dir` before committing those small changes to main.

[Asset terms](../../LICENSE-ASSETS) · [Credits](../../THIRD_PARTY.md) · [Brand policy](../../TRADEMARK.md)
