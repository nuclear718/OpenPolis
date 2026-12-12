# Contributing to OpenPolis

## Legal and licensing requirements

OpenPolis is source-available. LiberaNt LLC manages the official project and commercial licensing. Review the [source license](LICENSE), [asset license](LICENSE-ASSETS), [brand policy](TRADEMARK.md) and [earlier grants and external licenses](THIRD_PARTY.md). Forks for development must be clearly unofficial. Do not distribute builds containing restricted assets without permission.

**Sign the [Contributor License Agreement](CLA.md) on every pull request.** The PR opener and all commit authors and co-authors must each post the exact [signature comment](docs/CLA-CHECK.md) from their own accounts. A checkbox or the PR description cannot sign for you. A passing **OpenPolis CLA** status and human rights review are required before merge.

You retain ownership of your original work and grant LiberaNt LLC broad, perpetual, irrevocable, royalty-free, non-exclusive rights, including commercial distribution, closed-source releases and sublicensing. New contributions are offered for inclusion under the applicable public project terms too. No payment, revenue share or acceptance is promised. Only a [separately signed assignment](docs/ASSIGNMENT.md) transfers title. If another person or employer owns rights, obtain written authorization first. Contact [LiberaNt LLC](mailto:contact@liber-ant.com) privately about permissions.

### Ideas and feedback

Submit only non-confidential feedback you are entitled to share. By intentionally offering ideas, suggestions or design feedback under these terms, you grant LiberaNt LLC a worldwide, perpetual, irrevocable, non-exclusive, transferable, royalty-free license to use, copy, adapt, publish, distribute, commercialize and sublicense that feedback without compensation or required credit to the extent permitted by law. See [CLA section 5](CLA.md#5-feedback). This applies to feedback intentionally offered through issues, discussions and project channels with notice of these terms. It does not assign your work or replace a signed CLA for code, text or assets. Remove secrets, identifying information and private conversations from reports.

## From a first playtest to a pull request

1. Read the [code of conduct](CODE_OF_CONDUCT.md), [architecture](ARCHITECTURE.md) and [playtest plan](docs/PLAYTEST.md). For a new feature, search the issues and [open a proposal](https://github.com/nuclear718/OpenPolis/issues/new?template=01-feature.yml) if needed. Get explicit maintainer agreement on scope and acceptance criteria **before coding**. Link the comment in your PR. Documentation corrections can go straight to a PR.
2. Use a personal fork and target the official `main`. Keep the patch focused. For a bug, provide the shortest reproduction, expected and actual results and a regression test where practical. Check language changes in English, Traditional Chinese and Japanese.
3. Run `python3 tools/check.py` at the repository root. You can set `GODOT` to the Godot 4.6.3 executable. Play through behavior changes yourself. Include your setup, commands, results, limitations and any before-and-after screenshots, recordings or measurements for graphics and handling.
4. Review the entire diff, disclose AI assistance and remove credentials, caches, exported builds and private files. Open the PR, sign it and ask co-authors to sign. Maintainers review scope, tests, provenance and the CLA before merging.

## Clean-room development

Write independent implementations. We reject ripped models, textures or audio, leaked or decompiled source, copied commercial game content and derivatives made from unauthorized inputs. This includes AI transformations of those materials. Never pass off external work as original or commit content with unknown rights.

For original contributions, describe how you made them. For external material, [propose it first](https://github.com/nuclear718/OpenPolis/issues/new?template=03-asset.yml) with author, original link, license text, modifications and attribution. Obtain permission for identifiable voices and likenesses. Share sensitive evidence privately. Keep third-party notices intact.

| Material | Submission requirements |
| --- | --- |
| Original code, tools, shaders and documentation | [PolyForm Noncommercial 1.0.0](LICENSE) and the CLA |
| Original artwork, world data, audio and creative additions | [OpenPolis Asset License](LICENSE-ASSETS) and the CLA |
| Third-party game assets | Prior review, CC0 1.0 or CC BY 4.0 and all applicable notices |
| Third-party fonts | SIL OFL 1.1 with original copyright and full license |

Record each asset in [assets/manifest.json](assets/manifest.json). For new project assets use `LicenseRef-OpenPolis-Assets` and `notice` set to `LICENSE-ASSETS`. If you edit a legacy file, split it from its old group and state what was inherited and what you added. Apply the new license only to eligible additions. Preserve the [frozen inventory](licenses/legacy-assets.json). Include new external notices in [desktop packaging](tools/package.py) and [export presets](export_presets.cfg).

## AI disclosure

State “None” if you used no AI. Otherwise list the tools, affected files or lines, generated portions, sources and rights for inputs, human edits and tests. Confirm that the terms allow the proposed use and commercial sublicensing of your contribution. Be ready to explain your implementation. We reject unreviewed or untested submissions. Disclose uncertainty about rights before uploading. Do not include confidential prompts or credentials.
