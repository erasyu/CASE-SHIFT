# Agent Play API

Local driver for critic / QA subagents. Human players ignore this.

## Launch

```
tools\godot\Godot_v4.3-stable_win64_console.exe --path . -- --agent-play
```

Skips title. Listens on `http://127.0.0.1:8765`.

## Endpoints

| Method | Path | Body | Result |
|--------|------|------|--------|
| GET | `/state` | — | chapter, room, ticks, guide, stations_near, dialogue_options, flags |
| GET | `/shot` | — | `{abs}` PNG path under `user://agent/` |
| POST | `/act` | `{"op":"move","dir":"right","frames":20}` | walk |
| POST | `/act` | `{"op":"interact"}` | E |
| POST | `/act` | `{"op":"choose","option_id":"reader"}` | station button |
| POST | `/act` | `{"op":"close"}` | Esc station |
| POST | `/act` | `{"op":"save"}` | save |
| POST | `/teleport` | `{"room":"interview"}` or `{"room":"shift","station":"terminal"}` | QA only; station = interact range |

`--agent-play` resets to a fresh N1 (`begin_new_shift`). Skips howto overlay.

`dir`: `up` `down` `left` `right`.

## Critic rules

1. Play only through this API + screenshots.
2. Do not treat source code as gameplay.
3. Compare frames to `docs/concept/*_LOCK.jpg`.
