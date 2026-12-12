# Localizing OpenPolis

Press **L** or click the language name at the top right. It works while driving, on foot, in the map, in the controls guide, and while paused. Finish or cancel a chat before switching so you can type the letter L normally.

| Language | Code | In-game preview |
| --- | --- | --- |
| English (first launch) | `en` | [Sunport](screenshots/daylight-en.jpg) |
| 繁體中文 (Traditional Chinese) | `zh_TW` | [日光港](screenshots/daylight-zh-TW.jpg) |
| 日本語 (Japanese) | `ja` | [サンポート](screenshots/daylight-ja.jpg) |

The game saves your choice in Godot's `user://language.cfg`. To test a language without changing that file, pass a session override after the double dash. Changes made with **L** during that session also stay temporary.

```sh
python3 tools/run.py -- --language=en
python3 tools/run.py -- --language=zh_TW
python3 tools/run.py -- --language=ja
```

Regional variants such as `zh-TW` and `ja-JP` are accepted at launch. An unknown language falls back to English.

## Translate an existing string

Keep IDs, control bindings, amounts and coordinates unchanged. Edit the appropriate field in UTF-8, supply all three values, and restart the game. For example, the interaction hint in [strings.json](../data/strings.json) uses a resident's translated name.

```json
{
  "hint.talk": {
    "en": "Talk to %s",
    "zh_TW": "與%s交談",
    "ja": "%sと話す"
  }
}
```

Preserve the order and spelling of formatting tokens such as `%s`, `%d` and `%02d`. Use a short, natural expression in each language. Check the result in the game at a normal window size.

| Text | Source |
| --- | --- |
| HUD, controls, map legend, prompts and notifications | [strings.json](../data/strings.json) |
| Horn control and vehicle damage | [traffic.json](../data/traffic.json) |
| District name, storefronts and vertical signs | [session.json](../data/session.json) and [district.json](../data/district.json) |
| Resident names, greetings and personas | [npcs.json](../data/npcs.json) |
| Delivery titles and directions | [quests.json](../data/quests.json) |
| Shop names and goods, with matching names for goods sold in multiple shops | [shops.json](../data/shops.json) |
| Offline replies, keywords, AI status and model instructions | [director.gd](../game/ai/director.gd) and [tool_protocol.gd](../game/ai/tool_protocol.gd) |

For example, changing the name of a gallery on a storefront should also update any directions that mention it. Keep the game title, model name, license plate, physical key names and standard units consistent across languages.

## Runtime behavior

[Language](../game/core/language.gd) stores one selection. The HUD, name tags and active job read the same language. Existing sign nodes are updated in place. Switching keeps the car, rider, delivery and earnings intact. It cancels pending model requests and clears the previous subtitle so an old reply cannot interrupt a new conversation.

The Japanese view uses Noto Sans JP and the other views use Noto Sans TC. Both fonts ship with the game and provide fallback glyphs for mixed-language input. Optional speech uses an installed voice in the selected language. If no voice is available, the text still appears. [AI setup](AI.md) covers offline dialogue, speech and optional model configuration.

## Verification

Run `python3 tools/check.py`. It tests the catalog, localized content, sign text, NPC behavior, configuration persistence, switching during an active delivery, and startup of the exported game pack in each language. For visual review, check the longest delivery description, the map, the pause menu and the chat prompt. Include a screenshot of the affected view with your pull request.
