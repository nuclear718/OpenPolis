# Talking to Sunport residents

OpenPolis starts offline. You can take every delivery and invite passengers without a model, account or API key. At the starting point, press **F** to talk to Yun at Coral Cafe. Press **L** outside the chat box to switch between English, Traditional Chinese and Japanese.

The offline dialogue system recognizes keywords in all three languages. You can ask in one language and get the reply in another. Try these lines in chat.

| Action | English | Traditional Chinese | Japanese |
| --- | --- | --- | --- |
| Ask for work | Any work? | 有工作嗎？ | 仕事ある？ |
| Invite a passenger | Want a ride? | 跟我上車吧！ | 車に乗って！ |
| Warn someone | Run away! | 快逃！ | 逃げて！ |
| Report an incident | Call the police! | 請報警！ | 警察を呼んで！ |

Other messages trigger that resident's greeting. Press **Q** to ask for a delivery directly or **G** to invite a passenger. Reporting an incident only affects the game's alert level.

## Optional speech

Run `OPENPOLIS_TTS=1 python3 tools/run.py` in a POSIX shell to enable [system speech](../game/core/sound.gd). Speech works independently of the model connection. If your system has no suitable voice for the selected language, you can still read the subtitles.

## Try a local model

Install [Ollama](https://ollama.com/download) and start its desktop app or run `ollama serve` in another terminal. This example uses [Qwen 2.5 7B](https://ollama.com/library/qwen2.5:7b) and the [OpenAI-compatible endpoint](https://docs.ollama.com/api/openai-compatibility). The first two commands download and warm up the model.

From the project root, run the following commands in a POSIX shell.

```sh
ollama pull qwen2.5:7b
ollama run qwen2.5:7b 'Reply with just the word ready.'
export OPENPOLIS_AI_URL=http://127.0.0.1:11434/v1/chat/completions
export OPENPOLIS_AI_MODEL=qwen2.5:7b
unset OPENPOLIS_AI_KEY
python3 tools/run.py
```

Press **F** and ask Yun what coffee she's brewing. If the status changes to **Fallback**, check that the model is loaded, supports tool calls and can respond within eight seconds. The next conversation retries the request.

## Connect a remote provider

OpenPolis reads environment variables from its process. Launch the game from the same terminal where you set the variables. The launcher does not read `.env` files.

| Variable | Value |
| --- | --- |
| `OPENPOLIS_AI_URL` | Full Chat Completions URL such as `https://gateway.example.com/v1/chat/completions`. The client requires HTTPS except on `127.0.0.1` or `localhost`. |
| `OPENPOLIS_AI_MODEL` | Model name. The endpoint must support `tools`, `tool_choice: required` and non-streaming responses. |
| `OPENPOLIS_AI_KEY` | Optional. The client passes the value in the HTTP Bearer header. Keep it out of JSON files, commits and exported builds. |

When enabled, chat, delivery and ride requests send your selected model name, the resident's localized name and persona, delivery instructions, the event, localized tool descriptions and the current message (up to 240 characters) to that endpoint. The model receives instructions to reply in the selected language. Generated wording and language accuracy depend on the model. A remote service may log messages or charge for usage. Keep private information out of chat.

To return to offline mode, clear the settings and restart.

```sh
unset OPENPOLIS_AI_URL OPENPOLIS_AI_MODEL OPENPOLIS_AI_KEY
python3 tools/run.py
```

## How a tool call changes the game

| Event | Offline action | Tools a model may choose |
| --- | --- | --- |
| `chat` | Match keywords or return a greeting | `say`, `follow`, `offer_quest`, `flee`, `report` |
| `ask_job` | Offer the resident's delivery | `offer_quest` |
| `ask_ride` | Follow the player to the car | `follow` |
| `danger` | Flee immediately | Always handled locally |
| `witness` | Report an incident | Always handled locally |

[The protocol adapter](../game/ai/tool_protocol.gd) accepts exactly one function call in `choices[0].message.tool_calls`. A valid entry looks like this.

```json
{
  "id": "call_01",
  "type": "function",
  "function": {
    "name": "offer_quest",
    "arguments": "{\"say\":\"Could you take this coffee to the lighthouse while it's hot?\"}"
  }
}
```

Only a nonempty `say` string of at most 80 characters is allowed. Extra arguments, unknown actions and multiple tool calls all trigger a local reply in the selected language. [The director](../game/ai/director.gd) resolves the resident's `quest_id` in [npcs.json](../data/npcs.json) against [quests.json](../data/quests.json). The game controls the destination, completion radius and reward.

The director accepts one pending request per resident. A newer request cancels the previous one so a delayed response cannot override a reaction to danger. The client disables redirects, limits response bodies to 16 KiB and falls back on timeouts, service errors and invalid responses.

## Tests

Run `python3 tools/check.py` for the full suite. To test this module in an already imported Godot project, run `godot --headless --path . --script tests/decisions.gd`. The test clears provider settings in its own process and uses a mock HTTP service on a random loopback port. It checks offline replies for every resident, localized prompts, tool restrictions, rejected requests and fallback behavior.
