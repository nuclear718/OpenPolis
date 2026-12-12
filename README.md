# OpenPolis

[![Verify and package](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml/badge.svg)](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml)
[![Godot 4.6.3](https://img.shields.io/badge/Godot-4.6.3-346c93)](https://godotengine.org/download/archive/4.6.3-stable/)

**OpenPolis is an open-source driving sandbox built with Godot 4 and Jolt Physics.** The morning crew at Sunport Lighthouse is waiting for coffee. Take the coastal road, or aim the Sol 07 at the yellow arrows and fly over the intersection.

Explore a 500 × 500 m coastal district on foot or by car. Pick up passengers and take deliveries from four residents across 16 blocks. This single-player slice works offline.

**English · Traditional Chinese · Japanese**

Press **L** or click the language name in the upper right to switch languages during play or while paused. The game starts in English and remembers your choice.

![The Sol 07 and its reflection on the wet asphalt outside Tide Market](docs/screenshots/sunport.png)

## Play

**Download a desktop build.** Sign in to GitHub, open the latest successful [main branch build](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml?query=branch%3Amain), and download **OpenPolis-desktop** under Artifacts. Unzip it, then extract the archive for your platform. Builds expire after 14 days.

| Platform | Launch |
| --- | --- |
| macOS, Apple silicon or Intel | Open `OpenPolis.app`. The app is ad hoc signed and unnotarized. |
| Windows x64 | Run `OpenPolis.exe`. The executable is unsigned. |
| Linux x86-64 | Run `./OpenPolis.x86_64` with `OpenPolis.pck` in the same directory. |

If your operating system blocks a test build, you can run from source.

### Run from source

Requires Git and Python 3.9 or later.

```sh
git clone https://github.com/nuclear718/OpenPolis.git
cd OpenPolis
python3 tools/run.py
```

On Windows, use `py -3 tools/run.py`. The launcher downloads Godot 4.6.3, verifies its SHA-256 checksum, and caches it in `~/.cache/openpolis`. It also supports Linux ARM64.

Already have [Godot 4.6.3 Standard](https://godotengine.org/download/archive/4.6.3-stable/)? Import [project.godot](project.godot) and press **F5**, or set the `GODOT` environment variable to your executable.

To choose a language for one session, run `python3 tools/run.py -- --language=ja`. Supported codes are `en`, `zh_TW`, and `ja`.

### Graphics

Park at the first intersection and press **F2** to hide the HUD. Scroll up to zoom in, then drag with the right mouse button to watch the storefronts move across the paintwork. Drive away to return to the chase camera. [See a close-up of the split-spoke wheels](docs/screenshots/alloy.png).

The default **High quality** mode uses Godot Forward+ with soft shadows, volumetric fog, screen-space reflections and indirect lighting. A shader traces single reflections against nearby building shapes for the bodywork, wheels, glass and puddles. It approximates off-screen buildings and does not require hardware ray tracing. Store interiors are decorative.

Press **F3** to switch between **High quality** and **Performance** for this session, even while paused. Performance keeps the sky, textured surfaces and shorter-range shadows. To start in this mode, run `python3 tools/run.py -- --graphics=performance`. For the lighter Mobile renderer, use `python3 tools/run.py --rendering-method mobile`. That renderer always uses Performance.

## Your first delivery

1. Press **Q** at the starting point to accept Yun's *First Brew* delivery. To bring her along, press **G** and wait for her to board.
2. Hold **W** to drive north. Line up with the ramp, then brake as you approach the lighthouse. Enter the gold ring to earn $120.
3. Press **Tab** to find the next resident. Each delivery pays once per session. Complete all four to earn $440.

![Driver's view with the map, speedometer, nearby resident and available actions](docs/screenshots/drive.png)

| Control | Action |
| --- | --- |
| WASD or arrow keys | Drive or walk. Hold S to brake, then reverse. |
| Space | Tap the handbrake while turning to start a drift. |
| E / Shift | Enter or exit a stopped car / sprint on foot |
| Right mouse drag / C | Look around / look behind |
| Mouse wheel | Zoom the camera while stopped in the car |
| F3 | Switch graphics mode on Forward+ |
| F / Enter / Esc | Talk to a nearby resident / send / cancel |
| Q / G | Accept a delivery / invite or dismiss a passenger |
| Tab / H / F2 | Toggle map / controls / HUD |
| L | Cycle through the three languages |
| Esc / R | Pause or resume / return to the start with progress intact |

Quitting resets deliveries and earnings.

## Residents and optional AI

Try asking “Any work?” or “Want a ride?” in chat. Offline dialogue uses keywords in all three languages. Residents can flee from a speeding car or report a crash. Reports raise the alert level. This version has no police pursuits.

For improvised dialogue, follow the [AI setup guide](docs/AI.md) to connect Ollama or an OpenAI-compatible service. The model can choose from a small set of actions. The game controls destinations and payouts. Chat stays on your device unless you configure a remote provider.

## Make a change

Edit the JSON files in a source checkout and restart the game. The loader checks field types and references before it builds the district.

- **Tune a drift.** Lower `steering.slide_grip` in [vehicle.json](data/vehicle.json) and try the same corner at the same speed.
- **Redesign a block.** Change a shop sign, floor count, or facade color in [district.json](data/district.json).
- **Add a resident.** Give them a unique ID in [npcs.json](data/npcs.json) and link their `quest_id` to a delivery in [quests.json](data/quests.json). Spawn and interaction settings live in [session.json](data/session.json).
- **Translate a line.** See the [localization guide](docs/LOCALIZATION.md) for the `en`, `zh_TW`, and `ja` fields used by names, dialogue, signs, and quests.

## Contribute

[Report a bug](https://github.com/nuclear718/OpenPolis/issues/new?template=02-bug.yml) · [Propose a feature](https://github.com/nuclear718/OpenPolis/issues/new?template=01-feature.yml) · [Submit an asset](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml)

**Open an issue and agree on the design with a maintainer before starting a new feature.** Translation fixes, driving feedback, and regression tests are welcome. For bugs, include steps to reproduce the problem.

Run `python3 tools/check.py` before opening a pull request. It checks asset provenance, imports the project, runs the tests, and verifies that an exported game pack starts. No model or API key is required. Share what you tested, disclose AI assistance, and personally review every change.

Read the [architecture](ARCHITECTURE.md), [playtest plan](docs/PLAYTEST.md), [contributing guide](CONTRIBUTING.md), and [code of conduct](CODE_OF_CONDUCT.md) in Traditional Chinese.

## Licenses

Code and documentation use the [MIT License](LICENSE). Original game data, art, and audio use [CC0 1.0](LICENSE-ASSETS). See [third-party notices](THIRD_PARTY.md) for the engine, fonts, Poly Haven surfaces and HDR sky.

Record sources, authors, licenses, and modifications in the [asset manifest](assets/manifest.json). We reject ripped assets, leaked code, and material without clear redistribution rights.
