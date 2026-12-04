# Wing B — Paper Map (Case 0)

Engine: Godot 4 · Camera: 3rd person ~45°  
Scale: one readable floor loop (vertical slice). Detail = props + light + usable objects, not huge square meters.

---

## Top-down (north up)

```
                 ┌──────── CLOSET / AV ────────┐
                 │  spare monitors, cables      │
                 └────────────┬─────────────────┘
                              │ door
┌──────── SMOKE BALCONY ──┐   │   ┌──── LIFT HALL ────┐
│ ashtray · heater · Owen │───┼───│ lifts · notices    │
└─────────────────────────┘   │   │ radio repeater     │
                              │   └─────────┬──────────┘
                              │             │
┌────── SHIFT FLOOR ──────────┴─────────────┴──────────────┐
│  your desk+terminal   Owen desk   coffee   printer jam    │
│  dossier tray         plant dead  cooler broken           │
└───────────────┬─────────────────────────────┬────────────┘
                │                             │
        ┌───────┴───────┐             ┌───────┴────────┐
        │ INTERVIEW 2   │             │ REVIEW ARCHIVE │
        │ table·lamp    │             │ alibi wall     │
        │ chair·outlet  │             │ decrypt desk   │
        │ Clara seat    │             │ shelves CAM    │
        └───────────────┘             └───────┬────────┘
                                              │
                                      ┌───────┴────────┐
                                      │ VALIDATION POST│
                                      │ CLS-7 terminal │
                                      │ stamp light    │
                                      └────────────────┘
```

**Player spawn:** Shift Floor at your desk.  
**Soft gate:** Validation Post unlocks after first export attempt (or always open but SUBMIT dead until board has ≥1 event).

---

## Room detail checklist (feel)

### Shift Floor
- Named desks, not clones
- Terminal boots with Case 0 dossier
- Wall clock stuck 1 min slow (lore crumb)
- Printer with paper jam prop (interact later optional)
- Ambient: HVAC + distant typing

### Interview 2
- Hot lamp cone on chair
- Recorder LED
- Door with access light
- Two cups (one lipstick — Clara tells)

### Review Archive
- **Alibi wall** = large physical board + digital overlay when used
- Decrypt desk with CRT / modern dull monitor mix
- Shelf of labeled carriers (CAM-B14 visible)
- Cold air SFX stronger here

### Smoke / Lift
- Owen default hang
- Ashtray fill level changes by day (full game)
- Lift buttons light but Case 0 = same floor only

### Validation Post
- CLS-7 bezel, progress bar, red/green lamp
- Chair nobody sits in
- Camera dome above (watched while submitting)

---

## Navigation rules

- No sprint marathon — wing crossed in **<25 sec** walk
- Doors: open anim + access beep
- Interact prompt: `E` world space, EDC-simple
- Blocking: Interview occupied if Clara not called; Archive free

---

## Lighting / mood (detail pass)

| Zone | Key light | Mood |
|---|---|---|
| Shift Floor | cool overhead | tired office |
| Interview 2 | warm hard lamp | pressure |
| Archive | blue monitor spill | focus |
| Smoke | orange heater | human |
| Validation | red standby / green pass | machine |

---

## Godot greybox first

1. `CSG` / kit blocks for walls  
2. `Marker3D` for interact points  
3. NavMesh optional later (click-free WASD is enough)  
4. Replace blocks room-by-room after feel checklist

---

## Prop budget (slice, detailed not huge)

~40 unique props max for Case 0:  
desks×2, chairs×4, terminals×3, carriers×3, alibi board, lamp, cooler, plant, ashtray, heater, clock, radio, printer, cups×2, shelves, door set×5, camera dome, CLS bezel, notice board, cables box.

Better 40 readable props than 200 mush.
