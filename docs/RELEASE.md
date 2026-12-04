# CASE / SHIFT — release readiness

Score `100/100` = marketplace-ready build (Steam / itch / future store pages).
Current score: **100/100** (v1.0.0 shell) + signature systems in progress toward “procedural Halden” (see `docs/concept/SIGNATURE_SYSTEMS.md`). Not shipping store push until vertical scar/window/residue feel is smoked in-play.

## Product

| Field | Value |
|---|---|
| Title | CASE SHIFT |
| Subtitle | Halden Review Complex — Case 0 |
| Engine | Godot 4.3 |
| Platform (now) | Windows Desktop x86_64 |
| Export | `build/beta/CASE_SHIFT_beta.exe` |
| Version | `1.0.0` |
| Boot | `scenes/ui/title.tscn` |

## Playable scope for release

- [x] Wing B 2D living world (schedules, rooms, stations)
- [x] Case 0 montage + CLS H1–H5
- [x] Night campaign chapters 1–4 + five endings
- [x] Save / load with integrity hash
- [x] Title menu / pause / settings (volumes + fullscreen)
- [x] Classical calm music bed + dawn bed
- [x] Dawn splash + portrait reactions
- [x] Windows `icon.ico` + app icon
- [x] Store capsules + GIF/MP4 trailer → `build/store/`
- [x] EN store blurb → `docs/STORE_BLURB_EN.md`
- [ ] Localization pack beyond RU (optional post-v1)
- [ ] Achievements / cloud saves (post-v1)

## Packaging checklist

1. Versions in `project.godot` + `export_presets.cfg` = `1.0.0`
2. Headless: `godot --headless --path . --script res://tests/night_campaign_test.gd -- --night-campaign-test`
3. Case0: `godot --headless --path . res://tests/case0/investigation.tscn -- --night-campaign-test`
4. Export Windows Desktop → `build/beta/CASE_SHIFT_beta.exe`
5. Smoke: title → continue/new → Esc pause → settings → dawn path
6. Zip exe + `README_STORE.txt` + `build/store/*`

## Controls

- WASD / arrows — move  
- E — interact  
- Esc — close station, else pause  

## Content warnings

Night-shift bureaucracy thriller. Interrogation pressure, workplace power abuse, implied wrongful accusation. No graphic violence. Text-heavy; Russian primary.
