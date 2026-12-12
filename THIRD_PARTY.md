# Third-party notices and earlier releases

Keep this file, the [distribution notice](NOTICE), [asset manifest](assets/manifest.json) and accompanying license texts together with each authorized build.

## Which terms apply?

| Material | Terms |
| --- | --- |
| Covered OpenPolis code, including tools and shader source | [Source license](LICENSE) and [PolyForm Noncommercial 1.0.0](licenses/POLYFORM-NONCOMMERCIAL-1.0.0.txt) |
| New original game assets and creative additions identified by `LicenseRef-OpenPolis-Assets` | [OpenPolis Asset License](LICENSE-ASSETS) |
| OpenPolis names, logos and world branding | [Trademark policy](TRADEMARK.md) |
| Previously published material and third-party components | The original terms below continue to apply. |

### Earlier OpenPolis releases

OpenPolis releases through commit `e4c36e97722b7bdbfcaeae66dc5bade629f72308` offered project code and documentation under [MIT](licenses/LEGACY-MIT.txt) and original game content under [CC0 1.0](licenses/LEGACY-CC0.txt). Those grants remain in effect for the material previously released. This includes the earlier JSON data, icon, captures and original procedurally generated artwork and audio. The [CC0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en) expressly preserves trademark rights.

The [historical inventory](licenses/legacy-assets.json) records SHA-256 hashes of the files in those asset manifests, including earlier versions and third-party files. The current manifest identifies each asset's origin and changes. A new license on an edited file applies only to the covered additions. A different hash alone establishes no new ownership.

## Engine and runtime

Desktop distributions include [Godot Engine 4.6.3](https://godotengine.org/license/) and its integrated Jolt Physics implementation. The [Godot MIT license](licenses/GODOT-LICENSE.txt) and [component notices](licenses/GODOT-COPYRIGHT.txt) accompany the binaries. These texts come from the [4.6.3-stable source tree](https://github.com/godotengine/godot/tree/4.6.3-stable) and include Jolt and other bundled components.

## Surfaces and sky

[Poly Haven](https://polyhaven.com/license) provides the following assets under [CC0 1.0](licenses/LEGACY-CC0.txt). The original JPEG and HDR files are unchanged. OpenPolis applies wetness, markings and sky grading at runtime.

- Rob Tuytel created [Asphalt 02](https://polyhaven.com/a/asphalt_02) and [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02).
- Sergej Majboroda photographed [Evening Road 01 (Pure Sky)](https://polyhaven.com/a/evening_road_01_puresky). Jarod Guest edited the sky.

## Character portraits

The five head meshes in `assets/portraits` derive from the [MakeHuman base mesh](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj) and six [macrodetail targets](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets/macrodetails). The targets combine the `african`, `asian` and `caucasian` prefixes with the `female-young.target` and `male-young.target` suffixes. Data Collection AB, Joel Palmius and Jonas Hauquier released these assets under [CC0](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/LICENSE.md). The target headers also credit Manuel Bastioni. OpenPolis includes adapted geometry only. The MakeHuman application and its code are separate.

Two MakeHuman Community packs supply [CC0](https://creativecommons.org/publicdomain/zero/1.0/) diffuse maps. The [manifest](assets/manifest.json) records each source path and conversion. The original CC0 grants remain intact.

- [Skins 01](https://static.makehumancommunity.org/assets/assetpacks/skins01.html) provides Yun's complexion by OnlyTheGhosts and Sora's freckles by MargaretToigo.
- [Skins 02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html) provides Bo's complexion by Mindfront and the maps for Tai and the courier by MargaretToigo.

## Fonts

- The Barlow Project Authors created Barlow Condensed Bold Italic, included unmodified under the [SIL Open Font License 1.1](assets/fonts/Barlow-OFL.txt).
- Adobe's Noto Sans TC and Noto Sans JP are included under the [SIL Open Font License 1.1](assets/fonts/Noto-OFL.txt). OpenPolis uses static weight-600 instances made from the variable fonts. The manifest records the source files and conversion method.

## Optional services

System speech voices and optional model services are supplied separately. No model weights, third-party sound recordings or external map datasets are bundled.
