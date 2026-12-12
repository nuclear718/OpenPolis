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

## Fonts

- The Barlow Project Authors created Barlow Condensed Bold Italic, included unmodified under the [SIL Open Font License 1.1](assets/fonts/Barlow-OFL.txt).
- Adobe's Noto Sans TC and Noto Sans JP are included under the [SIL Open Font License 1.1](assets/fonts/Noto-OFL.txt). OpenPolis uses static weight-600 instances made from the variable fonts. The manifest records the source files and conversion method.

## Optional services

System speech voices and optional model services are supplied separately. No model weights, external 3D models, third-party sound recordings or external map datasets are bundled.
