# CASE / SHIFT — brief for Claude Code

Godot **4.3** · 2D pixel · RU · jam build must run as **single Win10 `.exe`** (PCK embedded, **GL Compatibility**, no installs, no cloud LLM in runtime).

## Product
**«Минута 22:11»** — fantasy detective. Archivist Vera Sand is dead; the machine **CLS-7** blames technician Elliot at 97 %. One authorized impossibility: the **Chrono-Review** wristwatch (exact floor coordinates + minute). Jam themes = four acts: Жертва, Свидетель, Дешифровка, Алиби. Offline, no cloud LLM, Russian primary.

Truth: 22:11 Clara Orth strikes Vera with a stamp press, sets Vera's watch to 22:17, uses Elliot's badge from outside at 22:17 while Elliot drinks tea in the canteen.

## Shipped game (title → `scenes/case.tscn`)
| What | Where |
|---|---|
| Story, evidence, spots, jumps, interrogation, board, endings | `scripts/case/case_data.gd` |
| Rules, objective chain, save `user://case-murder.save` | `scripts/case/case_state.gd` |
| World, NPCs, past layers, stealth, one-room camera | `scripts/case/case_world.gd`, `vision_cone.gd` |
| HUD, dialogue, cipher, board, notebook, cinematics | `scripts/case/case_ui.gd` |
| Watch (`attempt_fn` hook) | `scripts/ui/chrono_dial.gd` |
| Tests | `tests/case_test.gd`; `-- --case-qa=<dir>` plays the whole game with screenshots |
| Generated cast art | `tools/make_case_cast.py` (Vera, Mara) |
| Room art cleanup | `tools/clean_room_signs.py` (originals in `assets-src/world_en/`) |

Jumps: j1 archive 22:17 · j2 archive 22:05 (leave carbon paper) · j3 canteen 22:17 · j4 archive 22:10 (stop the blow).
Endings: `machine` (sign CLS) · `filed` · `saved`.

## Legacy
`scripts/world/wing_b_2d.gd`, `night_campaign.gd`, `scripts/ui/hud.gd` and `tests/night_campaign_test.gd` are the previous campaign: not reachable from the menu, still used for room constants and `ROOM_COORDS` / `parse_chrono_time`.

## Build / test
```text
tools/godot/Godot_v4.3-stable_win64_console.exe --headless --path . --script res://tests/case_test.gd
tools/godot/Godot_v4.3-stable_win64_console.exe --headless --path . --export-release "WindowsDesktop" "build/release/CASE_SHIFT_1.0.2.exe"
```
Pack folder `build/submit/CASE_SHIFT_windows/` (`CASE_SHIFT.exe` + README + WINDOWS_JURY.txt) → zip. Smoke the **exact** zip contents.

`export_presets.cfg`: `embed_pck=true`, exclude `video/*`, `tools/*`, `assets-src/*`, `archive/*`.

## Do / don't
- Do: ring-first UX, sparse HUD, Russian primary, update `tests/case_test.gd` with the case chain.
- Don't: break Win10 offline; Inter+purple; emoji icons; wall of lore; import `video/node_modules` into Godot; require Vulkan for ship (stay GL Compatibility).

## Human jury pack (optional)
`build/submit/CASE_SHIFT_jury.pdf`, `CASE_SHIFT_jury_film.mp4` — presentation, not the playable build.
