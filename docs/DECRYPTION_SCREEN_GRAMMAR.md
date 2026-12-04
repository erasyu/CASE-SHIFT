# Decryption Screen Grammar — Case / Shift

Engine: Godot 4  
Station: Review Archive → Decryption desk  
Goal: руки + визуал, не стена текста. Детализация = читаемые состояния каждого куска.

---

## Layout (one screen)

```
┌──────────────────────────────────────────────────────────┐
│ SOURCE: Clara Orth / CAM-B14 / Gate Log B     SHIFT: 04 │
├────────────────────────────┬─────────────────────────────┤
│                            │  FRAGMENT INSPECTOR         │
│   TIMELINE STRIP           │  - waveform / static frame  │
│   [■■][  ][■■][?][■■]      │  - timecode                 │
│    ↑ playhead              │  - tags: clean/lie/noise/   │
│                            │          dirty/gap          │
│                            │  - buttons: CUT STITCH      │
│                            │            ANCHOR MARK      │
│                            │            BURN EXPORT      │
├────────────────────────────┴─────────────────────────────┤
│ POCKET (held scraps)  [ ][ ][ ]     EXPORT → ALIBI BOARD │
└──────────────────────────────────────────────────────────┘
```

Camera in world: 3rd person stays behind player at desk; **this UI is fullscreen SubViewport overlay** (EDC-terminal feel). ESC / back = leave station (asks if unsaved export).

---

## Fragment states (must look different)

| State | Look | Can go to alibi? |
|---|---|---|
| **raw** | noisy edges, grey hash | no (must process) |
| **clean** | solid, sharp timecode | yes |
| **lie** | yellow hatch | yes, but weak weight / may conflict |
| **noise** | static snow | no until cleaned or burned |
| **dirty** | red tick mark | yes → raises CLS flag on submit |
| **gap** | empty slot with duration | explains holes; not evidence |
| **burned** | ash slot, gone forever | no |

Detail rule: каждый state = свой цвет + иконка + короткий SFX on enter.

---

## Verbs (buttons + hotkeys)

| Verb | Input | Effect |
|---|---|---|
| **Select** | click fragment | opens inspector |
| **CUT** | C | split at playhead → 2 fragments |
| **STITCH** | V | merge 2 adjacent selected if timecodes abut |
| **ANCHOR** | T | lock fragment to absolute minute (needed for alibi) |
| **MARK** | M cycle | lie / noise / dirty / clear mark |
| **BURN** | hold X | destroy fragment; free pocket / remove poison |
| **EXPORT** | E | send clean/lie/dirty anchored piece to Alibi Board |
| **POCKET** | Q | stash without export (risk later) |
| **SCRUB** | mouse drag / arrows | move playhead; hear audio bed |

Illegal actions show **reason toast** (no silent fail):  
`Cannot stitch: timecode gap 00:00:04`  
`Cannot export: missing anchor`

---

## Source-specific detail

### Clara Orth (human)
- More **lie** and emotional noise
- Voice bed under scrub
- Hard interview earlier → extra fragments unlocked, more lies mixed in

### CAM-B14
- Visual frames, little voice
- Built-in **gap** of ~40s already present
- Dirty export tempting to fake-fill gap

### Gate Log B
- Text/log ticks as blocks
- Precise anchors
- Some blocks pre-redacted (locked until flag/branch)

---

## Difficulty knobs (detail without spaghetti)

- **Shift cost:** entering decryption free; each BURN or failed STITCH can cost 0–1 shift tick (Case 0: only BURN costs 1)
- **Contamination:** exporting dirty raises `profile_flag` on CLS submit
- **Irreversible:** BURN and some MARKS persist in save

---

## Godot implementation sketch

- `DecryptionUI.tscn` (Control) over gameplay
- `FragmentData` Resource: `id, source, t0, t1, state, weight, text_or_frame_ref`
- `TimelineStrip` HBox/custom draw
- Audio: `scrub_loop`, `cut`, `stitch_ok`, `stitch_fail`, `burn`, `export`

---

## Feel check

Player must say: «я реально режу запись», не «я кликаю меню».  
Если куски не отличить глазом — детализация провалена.
