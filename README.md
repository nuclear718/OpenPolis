# ![OpenPolis](docs/screenshots/openpolis.jpg)

<p align="center">
  <a href="#play"><strong>Download a build</strong></a> &nbsp;·&nbsp;
  <a href="https://github.com/nuclear718/OpenPolis/releases/tag/media-first-brew-v1">Gameplay trailer</a> &nbsp;·&nbsp;
  <a href="#run-from-source">Run from source</a> &nbsp;·&nbsp;
  <a href="#meet-the-locals">Meet&nbsp;the&nbsp;locals</a> &nbsp;·&nbsp;
  <a href="#trade-in-sunport">Visit the shops</a> &nbsp;·&nbsp;
  <a href="#repaint-the-sol-07">Repaint&nbsp;the&nbsp;car</a> &nbsp;·&nbsp;
  <a href="#contribute"><strong>Contribute</strong></a>
</p>

> **Source-available · LiberaNt LLC**<br>
> Free for personal, noncommercial play. [Source license](LICENSE) · [Game assets](LICENSE-ASSETS) · [Brand policy](TRADEMARK.md) · [Contributor agreement](CLA.md)<br>
> For commercial releases, paid hosting or publishing, contact [contact@liber-ant.com](mailto:contact@liber-ant.com).

**The lighthouse crew is waiting for coffee. Someone put a three-metre ramp in your lane.**

Welcome to Sunport, the first 16 blocks of **OpenPolis**, a source-available driving game built with Godot 4 and Jolt Physics. You start outside Coral Cafe in a red Sol 07. Take Yun along for the delivery, slide around the corner by Tide Market, or get out and walk the waterfront.

![The red Sol 07 beside Tide Market, with a glass skywalk above the road to the lighthouse.](docs/screenshots/skywalk.jpg)

**Sunport in afternoon light.** Look up from the crossing to see the planted terraces, bronze fins and glass towers. The five skywalks carry signs for the blocks on either side of the road. The bridges are scenery. The trailer and gallery below show the earlier waterfront.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/screenshots/airborne.jpg">
  <img src="docs/screenshots/first-brew.webp" width="100%" alt="The Sol 07 accelerates up the yellow arrows, clears the ramp and lands on the road to the lighthouse.">
</picture>

**First Brew · 30-second gameplay trailer**<br>
[Download 4K60 (345 MB)](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-Sunport-4K60.mp4) · [1080p60 (66 MB)](https://github.com/nuclear718/OpenPolis/releases/download/media-first-brew-v1/OpenPolis-Sunport-preview.mp4) · [Captions, artwork and music](docs/media/README.md) · [Full-size still](docs/screenshots/airborne.jpg)

*Captured in Godot with a tracking camera and slow-motion replay. The original score is “Coral Run”.*

In this **early single-player build**, you share a 500 × 500 m district with [26 other vehicles](#share-the-road), 18 pedestrians and four neighbours with deliveries. The Sol 07 is yours to drive. Every delivery works offline. The cars, streets and stories live in [editable JSON files](data), so you can try your first change before you learn GDScript.

**Help shape the next block.** [Tell us how the Sol handles](#contribute) on your favourite corner. [Write a delivery](#more-ways-to-experiment) for a local. Or [propose a street detail](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml) from your part of the world that you'd like to build in Sunport.

## Play

**[Find the latest successful build on main](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml?query=branch%3Amain)**

Sign in to GitHub, open a run with a green check and download **OpenPolis-desktop** under **Artifacts**. Unzip it, then extract the archive for your platform. Test builds expire after 14 days.

| Platform | Launch |
| --- | --- |
| Windows x64 | Run `OpenPolis.exe`. The executable is unsigned. |
| macOS, Apple silicon or Intel | Open `OpenPolis.app`. The app is ad hoc signed and unnotarized. |
| Linux x86-64 | Run `./OpenPolis.x86_64` with `OpenPolis.pck` in the same directory. |

If a build has expired or your operating system blocks it, [run from source](#run-from-source).

**Preview the game in [English](docs/screenshots/daylight-en.jpg) · [繁體中文](docs/screenshots/daylight-zh-TW.jpg) · [日本語](docs/screenshots/daylight-ja.jpg)**

The game starts in English. Press **L** or click the language name in the upper right to switch mid-delivery, even while paused. Your choice carries over to your next session.

### Run from source

With Git and Python 3.9 or later installed, run these commands in a terminal. On Windows, use `py -3 tools/run.py` for the last line.

```sh
git clone https://github.com/nuclear718/OpenPolis.git
cd OpenPolis
python3 tools/run.py
```

The [launcher](tools/run.py) downloads Godot 4.6.3, verifies its SHA-256 checksum and caches it in `~/.cache/openpolis`. It also supports Linux ARM64.

Already have [Godot 4.6.3 Standard](https://godotengine.org/download/archive/4.6.3-stable/)? Import [project.godot](project.godot) and press **F5**, or set `GODOT` to the executable path.

To try a language for one session, run `python3 tools/run.py -- --language=ja`. Use `en`, `zh_TW` or `ja`.

## Your first delivery

1. **Pick up the order.** Press **Q** at the starting point to accept *First Brew*. Press **G** if you want company. Wait for Yun to walk over and get in.
2. **Take the jump.** Check the crossing for people and traffic. When it's clear, hold **W** straight through the intersection. The yellow arrows line up with your lane. Keep the wheels straight as you land.
3. **Find the gold ring.** Brake with **S** as you approach the waterfront. Enter the ring opposite the lighthouse to earn **$120**.

<p align="center">
  <a href="docs/screenshots/approach.jpg"><img src="docs/screenshots/approach.jpg" width="49%" alt="The chase camera shows Yun on board, the active order and the ramp ahead at 87 km/h."></a>
  <a href="docs/screenshots/arrival.jpg"><img src="docs/screenshots/arrival.jpg" width="49%" alt="The gold delivery ring on the north quay, directly in front of the lighthouse."></a>
</p>

**Try a second run.** Press **R** to return to the cafe with your progress intact. This time, turn at Tide Market and tap **Space** to break traction. How soon can you straighten out without touching the curb?

<details>
<summary><strong>Keyboard and mouse controls</strong></summary>

| Input | Action |
| --- | --- |
| WASD or arrow keys | Drive or walk. Hold S to brake, then reverse. |
| Space | Apply the handbrake while turning to start a drift |
| B | Honk to ask a driver ahead to pull over |
| E / Shift | Enter or exit a stopped car / sprint on foot |
| Right mouse drag / C | Look around / look behind |
| Mouse wheel | Zoom while stopped in the car |
| F / Enter / Esc | Talk to a nearby resident / send / cancel |
| F inside a shop | Open or close the trading menu. At Apex Tuning you can stay in the parked car. |
| V / T at Apex Tuning | Inspect the garage / talk to Kai |
| J inside Dusk Bar | Play Harbor Lights, switch to Boardwalk, then stop |
| W / S, A / D in the menu | Select an item, buy / sell one. Click a price to trade or press Esc to leave. |
| Q / G | Ask for a delivery / invite or dismiss a passenger |
| Tab / H | Toggle the map / controls guide |
| F2 / F3 | Toggle the HUD / switch graphics quality on Forward+ |
| L | Cycle languages outside the chat box |
| Esc / R | Pause or resume / return to the start |

</details>

## Trade in Sunport

Press **Tab** to find ten shop entrances around Sunport. Stop, press **E** and walk through the central doorway. Press **F** inside to see the shop's stock, your bag and both prices. Shops share your delivery wallet. Each shop has its own stock.

| Shop | Entrance | Stock |
| --- | --- | --- |
| Coral Cafe | East of the starting intersection, facing north | Coral mug, cold brew, coffee beans |
| Tide Market | West of the intersection, facing south | Sea salt, coffee beans, shop towel |
| Harbor Works | North of the intersection, facing west, under Sol Hotel | Car wax, shop towel, cold brew |
| Apex Tuning | West along the starting cross street, facing north | Turbo kit, sport tires, lagoon paint |
| Dusk Bar | Northeast of the start, facing south | Sunset fizz, fresh lime, Harbor vinyl |
| Pier Records | Northwest corner of town, facing east | Harbor vinyl, mixtape, headphones |
| Bay Camera | East end of the starting cross street, facing south | 35mm film, film camera, photo album |
| Petal & Fern | Southwest of the start, facing south | Rose bouquet, potted fern, ceramic vase |
| Sunrise Bakery | One block south of Coral Cafe, facing north | Sourdough, lemon tart, coffee beans |
| South Pier Surf | Southeast of the start, facing north | Surfboard, swim goggles, shop towel |

**Try your first sale.** You start with one item to sell at each of the nine retail shops. Sell the mug at Coral Cafe for $14, buy a cold brew for $12 and take it to Harbor Works. Sell it there for $18 to finish with $20. Edit the [shop catalogue](data/shops.json) to tune the prices or stock.

**Tune your Sol 07.** Find the teal wheel on the map. Drive between the glass panels at Apex Tuning, stop between the lift posts and press **F**. Use **W / S** to select, **A** to fit and **D** to remove and sell. The $50 turbo adds 25% acceleration. The $35 tires add 20% grip in normal driving. The $20 lagoon paint keeps the ivory stripes. Your first $120 coffee delivery covers all three.

**Meet Kai at the counter.** Press **T** to ask the owner what to fit next, how to handle the harbor bends, or how he got started. Click a question or use **W / S** and **Enter**. Kai checks your budget and fitted parts before quoting a price. Press **T** again to return to the parts list.

**Look around the garage.** Walk in or park inside and press **V**. Press it again to cycle views, click a camera tab or use the number row. **1–3** show the front, rear and wheel of a car parked inside. **4–7** show the lift bay, tire rack, workbench and counter. Drag with the right mouse button to change the angle and scroll to zoom. **F2** hides the interface and centers the shot. **F** or **Esc** restores the regular camera.

**Take a record to Dusk Bar.** Buy Harbor vinyl at Pier Records for $16. Look for the pink glass on the map and sell the record there for $24. Press **J** to play either of two original tracks, including while trading. The jukebox goes quiet when you leave.

**Watch the storefronts.** Impacts can crack the glass, break through the windows, tear down the awning, topple shelves or close the shop. Strong hits can skip stages. A closed shop stays accessible on foot. **R** keeps your upgrades, inventory, money, stock and damage intact. Restarting the game restores the district, stock car and starting bag.

## Share the road

![A yellow cab passes the Sol Hotel while a city bus waits for a pedestrian to cross.](docs/screenshots/traffic.jpg)

Stay at the cafe for one light cycle. A yellow cab rolls through the first green. Across the junction, a bus waits behind the stripes. When the lights change, watch the queue start moving from the front. Sedans, taxis, delivery vans and buses follow six circuits through Sunport. Listen for the tyres on the asphalt as they pass.

**Try the horn.** Get behind a van on a straight stretch and tap **B**. Look for its right indicator as the driver slows and makes room. Block a lane for a few seconds and a driver may honk back. Buses also pull in for short stops along their route.

<p align="center">
  <a href="docs/screenshots/traffic-front.jpg"><img src="docs/screenshots/traffic-front.jpg" width="49%" alt="A glancing front impact buckled the taxi's left fender, bent the wheel and broke a headlamp."></a>
  <a href="docs/screenshots/traffic-side.jpg"><img src="docs/screenshots/traffic-side.jpg" width="49%" alt="The same model hit from the side has crushed doors and cracked side windows."></a>
</p>

**Same taxi, two impacts.** These are separate collisions staged in Godot. A hit to the front corner folds the hood over one wheel. A side impact pushes in the doors and cracks the glass. Each traffic vehicle tracks six damage zones. Scrapes accumulate, a badly damaged vehicle loses speed, and a wreck stays where it comes to rest. Other drivers try to pass it if there's room on their side of the road.

Press **R** to recover the Sol 07. Damage to traffic persists until you restart. The Sol can spin, roll and take an impact, but the bodywork damage shown here applies to NPC vehicles only.

## Watch the crosswalks

![A pedestrian crosses by Wave Radio while a runner and a walker pass in the next street.](docs/screenshots/crosswalk.jpg)

Pause at the first intersection. A runner cuts across the wet stripes by Wave Radio while the morning foot traffic makes its way to Tide Market. These pedestrians follow sidewalks and marked crossings offline. The four neighbours with coloured map pins are the ones you can talk to and invite into the car.

Give people room to cross. A collision can knock someone down and leave them limping. A fatal impact leaves them motionless on the ground for the rest of the session. Resetting the car preserves their condition. For a quiet test run, set `count` to zero in [crowd.json](data/crowd.json) and `routes` to `[]` in [traffic.json](data/traffic.json).

## Meet the locals

Stop by Coral Cafe and press **F** to talk to Yun. Look for the two pens tucked into her apron. Close the chat with **Esc**. When you offer her a lift with **G**, you can follow the same leather straps and brass fasteners from the sidewalk to the passenger seat.

Press **Tab** to find the other residents. Each has one delivery for you. You can carry one order at a time and earn **$440** by finishing all four. Each pays once per session. Quitting resets jobs and earnings.

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/screenshots/yun.jpg" alt="Yun wears gold hoops and a canvas apron beside the red Sol 07."><br>
      <strong>Yun · First Brew</strong><br>
      Coral Cafe opens before dawn. Yun always saves a pot for the early shift at the docks. Take it north to the lighthouse for <strong>$120</strong>.
    </td>
    <td width="50%" valign="top">
      <img src="docs/screenshots/bo.jpg" alt="Bo carries a film camera on a dark neck strap near Tide Market."><br>
      <strong>Bo · Opening Day</strong><br>
      Between shifts selling fish at Tide Market, Bo photographs the old docks on film. His prints go on display today. Take them west to Port Gallery for <strong>$80</strong>.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="docs/screenshots/sora.jpg" alt="Sora in a pink cap and running jacket, with the waterfront road behind her."><br>
      <strong>Sora · Catch the Wind</strong><br>
      Sora teaches at the Kite Club and can read the breeze in the clouds. Bring a spool of kite string east to the club for <strong>$140</strong>.
    </td>
    <td width="50%" valign="top">
      <img src="docs/screenshots/tai.jpg" alt="Tai wears blue over-ear headphones beside the radio station."><br>
      <strong>Tai · Fan Mail</strong><br>
      Last night's song requests came from across the sea. Tai hosts the late show on Wave Radio and writes back by hand. Deliver the letters south to Palm Post for <strong>$100</strong>.
    </td>
  </tr>
</table>

*Captured in Godot with the HUD hidden and camera angles chosen for each portrait.* The [character guide](docs/CHARACTERS.md) shows how to change an outfit, fit a new face and test the result in the street and the car.

### Give someone a lift

Park beside someone whose delivery you haven't done yet. If Yun is still on board, press **G** to let her out. Press **F**, type **Any work?** and press **Enter**. Open the chat again and ask **Want a ride?** Watch your passenger walk to the car.

Offline dialogue recognizes keywords in all three languages. Residents can also react to your driving. Pass too close at speed and someone may run away. A witness can report a crash, raising your alert level. This build has no police pursuits.

[Connect a local model or an OpenAI-compatible service](docs/AI.md) for improvised replies, or enable system speech with `OPENPOLIS_TTS=1`. A model can choose `say`, `follow`, `offer_quest`, `flee` or `report`. The game validates the action and owns the destination and payout. Chat stays on your device unless you configure a remote service.

## A closer look at Sunport

<p align="center">
  <a href="docs/screenshots/sunport-aerial.jpg"><img src="docs/screenshots/sunport-aerial.jpg" width="49%" alt="The street grid seen from above the lighthouse, with the waterfront in the foreground."></a>
  <a href="docs/screenshots/north-quay.jpg"><img src="docs/screenshots/north-quay.jpg" width="49%" alt="The red and white lighthouse, hotel and sailboats seen from the water."></a>
</p>

**From above the bay.** Trace the road inland from the lighthouse to find the jump. The full district is four blocks across. The mountains and towers on the far shore form the backdrop.

<p align="center">
  <a href="docs/screenshots/on-foot.jpg"><img src="docs/screenshots/on-foot.jpg" width="49%" alt="The driver steps out to meet Yun across the street from Wave Radio."></a>
  <a href="docs/screenshots/split-spoke.jpg"><img src="docs/screenshots/split-spoke.jpg" width="49%" alt="Sunlight catches the milled edges of the split spokes, with a drilled brake disc and red caliper behind them."></a>
</p>

**At street level.** Park by the cafe and press **E** to explore on foot. Back in the car, press **F2** to hide the HUD, scroll up and drag with the right mouse button. Watch the shop windows slide across the paint and the polished edges of the wheels. Pull away to return to the chase camera.

[Wet asphalt at Tide Market](docs/screenshots/sunport.png) · [Front wheel detail](docs/screenshots/alloy.png) · [First Brew in flight](docs/screenshots/airborne.jpg)

<details>
<summary><strong>How the reflections work and how to run on lighter hardware</strong></summary>

The screenshots use Godot's **Forward+** renderer on **High quality**. We used a separate camera for the cinematic views. The two delivery screenshots show the standard chase camera and HUD.

High quality uses SDFGI for indirect sunlight, screen-space lighting and ambient occlusion for nearby details, and volumetric fog for the view down each street. The renderer combines screen-space reflections with a [reflection shader](game/world/street_ray.gdshaderinc) that traces a single bounce against simplified nearby buildings. A shop outside the camera view can still appear in the paint, glass, wheels and polished patches of asphalt. This approximation runs without hardware ray tracing. All ten shops marked on the map have walkable interiors.

Press **F3** to switch between **High quality** and **Performance** for the session, even while paused. Performance retains the sky, textured surfaces and shorter-range shadows.

- Start in Performance with `python3 tools/run.py -- --graphics=performance`.
- Use the lighter Mobile renderer with `python3 tools/run.py --rendering-method mobile`. It always runs in Performance.

</details>

## Repaint the Sol 07

What would you drive to the lighthouse? Try a fresh coat of paint on the Sol.

<p align="center">
  <a href="docs/screenshots/sol-vermilion.jpg"><img width="49%" src="docs/screenshots/sol-vermilion.jpg" alt="Stock vermilion Sol 07 with an ivory stripe outside Coral Cafe."></a>
  <a href="docs/screenshots/sol-teal.jpg"><img width="49%" src="docs/screenshots/sol-teal.jpg" alt="The same Sol 07 in teal after editing only the paint field."></a>
</p>

Both shots use the same car, camera and light. In a [source checkout](#run-from-source), open [data/vehicle.json](data/vehicle.json), replace the original paint value with the teal one below, save and restart the game.

```diff
-  "paint": "#fa522b",
+  "paint": "#118c88",
```

### More ways to experiment

The game checks the data before building the district. Restart after each edit to see what changed.

| Try this | Where to look |
| --- | --- |
| Take the same corner at the same speed with `steering.slide_grip` set to `3.1`, then `2.6`. Compare how far the tail swings out. | [Vehicle tuning](data/vehicle.json) |
| Change `signals.green` from 10 to 15 seconds and count how many vehicles clear the crossing. | [Traffic routes, vehicle profiles and lights](data/traffic.json) |
| Give one storefront a new sign or facade color. Check the view from the opposite sidewalk. | [District](data/district.json) |
| Write a new delivery for Bo. Keep the quest ID linked to Bo and test the destination on foot and by car. | [Residents](data/npcs.json) · [Deliveries](data/quests.json) · [Session settings](data/session.json) |
| Rewrite a greeting. Press **F** nearby and send **Hello** offline. Press **L** outside chat and repeat to check the wording and fit. | [Resident greetings](data/npcs.json) · [Localization guide](docs/LOCALIZATION.md) |

## Contribute

**Your first contribution can be a playtest.** Pick a corner, take it twice and tell us where the car stopped doing what you expected. A short clip with the speedometer visible helps someone else repeat the turn.

[Share a playtest](https://github.com/nuclear718/OpenPolis/issues/new?template=04-playtest.yml) · [Report a bug](https://github.com/nuclear718/OpenPolis/issues/new?template=02-bug.yml) · [Propose a feature](https://github.com/nuclear718/OpenPolis/issues/new?template=01-feature.yml) · [Submit an asset](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml)

Read the [feedback terms](CONTRIBUTING.md#ideas-and-feedback) before sharing ideas. LiberaNt LLC may use submitted feedback commercially without payment or required credit. Keep private information out of issues.

### Open a pull request

**Each contributor must [sign the CLA](docs/CLA-CHECK.md) on every PR.** You keep ownership of your work and grant LiberaNt LLC a perpetual, non-exclusive license that includes commercial use, closed-source releases and sublicensing. [Read the agreement](CLA.md) before submitting.

1. **Choose one change.** For a new feature, [search the issues](https://github.com/nuclear718/OpenPolis/issues) and get explicit design approval from a maintainer in an issue before coding. Link that comment in your pull request. Documentation fixes can go straight to a pull request.
2. **Test it.** Run `python3 tools/check.py` from the project root. It verifies asset sources, imports the game, runs the tests and launches an exported pack in all three languages. [One test drives the whole coffee run](tests/playthrough.gd) and checks the landing and payout. No API key is needed.
3. **Show the result.** Include your setup, steps, results and anything you couldn't test. Play through behavior changes yourself. Add before-and-after captures or measurements for graphics and handling changes. Disclose AI assistance and personally review every change.

Read the [contributing guide](CONTRIBUTING.md) in English. The [code of conduct](CODE_OF_CONDUCT.md), [architecture overview](ARCHITECTURE.md), and [playtest plan](docs/PLAYTEST.md) are in Traditional Chinese.

## License and commercial use

LiberaNt LLC manages OpenPolis and reserves commercial rights in the material it controls. The project is **source-available**. Different parts have different permissions.

- **Code and documentation** follow the [PolyForm Noncommercial License 1.0.0](LICENSE). Its permitted purposes include noncommercial use and use by the organizations it lists.
- **Covered creative assets and world data** are reserved for individual noncommercial play, testing, learning and contributions under the [asset license](LICENSE-ASSETS). Republishing builds or asset packs containing restricted material requires permission.
- **Names, logos and official world branding** follow the [trademark policy](TRADEMARK.md). Identify development forks as unofficial.
- **Earlier releases and external components** retain their existing terms. Prior MIT and CC0 grants remain in effect for the material previously released. See the [distribution notice](NOTICE), [third-party credits](THIRD_PARTY.md) and [asset manifest](assets/manifest.json).

For commercial distribution, paid services, console or store publishing, ports and proprietary builds, write to **[LiberaNt LLC](mailto:contact@liber-ant.com)** at **contact@liber-ant.com**. Include your intended use, platforms and business model.

[![Verify and package](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml/badge.svg)](https://github.com/nuclear718/OpenPolis/actions/workflows/verify.yml)
[![Godot 4.6.3](https://img.shields.io/badge/Godot-4.6.3-346c93)](https://godotengine.org/download/archive/4.6.3-stable/)
