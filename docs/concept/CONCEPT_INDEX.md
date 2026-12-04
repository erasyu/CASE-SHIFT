# Concept pack — Halden Review Complex

Art bible: `/DESIGN.md`  
Style lock: faceted low-poly (EDC body read) + dossier plates (Black Border faces)  
Brand lock: **Halden only** — never stamp Easy Delivery Co on in-world props/UI

## Locked plates (use these for 3D)

| ID | File | Status | Notes for 3D |
|---|---|---|---|
| Elliot | `CA_char_elliot_LOCK.jpg` | LOCK candidate | Navy jacket, visitor badge, faceted face; keep Halden footer |
| Clara | `CA_char_clara_LOCK.jpg` | LOCK candidate | Mauve cardigan, downcast eyes, archive badge |
| Owen | `CA_char_owen_LOCK.jpg` | LOCK candidate | Rolled sleeves, coffee, clearance B; no EDCO logos |
| Shift Floor | `CA_space_shiftfloor_LOCK.jpg` | LOCK candidate | Two desks, CRT, dead plant, broken cooler, printer OOS |
| Interview 2 | `CA_space_interview2_LOCK.jpg` | LOCK candidate | Lamp cone, two chairs, INTERVIEW 2 door light; add recorder prop in model |
| Archive+CLS | `CA_space_archive_cls_LOCK.jpg` | LOCK candidate | Alibi board + decrypt CRT + CAM shelf + CLS-7 door |

## Reject / do not model from
- Any plate with **Easy Delivery Co / EDCO** in-world branding (v1 Owen, v1 Elliot logo, v1 archive mug/desk)
- Photoreal Unreal passes
- Neon / purple cyber office

## Design decisions encoded
1. Faceted shading = mesh language for Godot (flat/toon-adjacent, readable silhouettes)
2. Dossier chrome around faces = dialogue UI language later
3. Spaces already show interactables: terminals, alibi wall, CLS door, carriers
4. One warm light pocket in Interview; Archive stays cool cyan CRT

## Your approve checklist
Reply per row: **OK** / **FIX \<what\>**

1. Elliot  
2. Clara  
3. Owen  
4. Shift Floor  
5. Interview 2  
6. Archive+CLS  

After OK → turnarounds / Blockbench from LOCK files only.

---

## Turnaround / ortho pack (for 3D)

### Characters — T-pose, 6 views each
| Char | File | Views |
|---|---|---|
| Elliot | `CA_turn_elliot.jpg` | FRONT · BACK · LEFT · RIGHT · TOP · 3/4 |
| Clara | `CA_turn_clara.jpg` | FRONT · BACK · LEFT · RIGHT · TOP · 3/4 |
| Owen | `CA_turn_owen.jpg` | FRONT · BACK · LEFT · RIGHT · TOP · 3/4 |

### Rooms — plan + 4 elevations + iso
| Room | File | Panels |
|---|---|---|
| Shift Floor | `CA_room_shiftfloor_ortho.jpg` | TOP PLAN · N · S · E · W · ISO 3/4 |
| Interview 2 | `CA_room_interview2_ortho.jpg` | TOP PLAN · N · S · E · W · ISO 3/4 |
| Archive+CLS | `CA_room_archive_cls_ortho.jpg` | TOP PLAN · N · S · E · W · ISO 3/4 |

### 3D modeling order (recommended)
1. Block room shells from TOP PLAN + wall elevations  
2. Place hero props (desks, CLS door, alibi board) from ISO  
3. Characters from T-pose FRONT/SIDE first, then BACK details  
4. Badge/lanyard as separate meshes

---

## Current 3D models

The six standalone, metre-scale GLBs live in `assets/models`. The three
characters start in T-pose with a shared 18-joint naming scheme. Their ID cards
are separate skinned meshes. No animation clips or facial blend shapes are included.

- `elliot_vane.glb`, `clara_orth.glb`, `owen_pike.glb`: editable `.blend`
  files of the same names in `assets-src`. Rebuild their packed colour plates
  with `python assets-src/cast_plates.py` (Pillow, NumPy, OpenCV, SciPy), then run Blender in background mode
  with `-P assets-src/cast_build.py`. `cast_review.py` poses a clean import
  for review without changing the shipped T-pose.
- `interview2.glb`: room, recorder, timer, access light and articulated wall
  lamp. Source: `assets-src/build_interview2.py`.
- `shiftfloor.glb`: two workstations, cooler, plant, radio and printer.
  Source: `assets-src/shiftfloor.py`.
- `archive_cls.glb`: physical alibi timeline, CAM storage, decrypt station
  and CLS-7 validation bezel. Source: `assets-src/archive_cls.py`.

`interview2.glb` has ten mesh nodes with Godot's `-col` import suffix:
the floor, five wall sections, door, tabletop and two chairs. The shift floor
and archive have no such markers. None of the rooms includes interaction scripts.
Preview lighting/cameras are not required to import them.

## Historical blockout v1 (superseded)

Pair 1 done in Blender:

| Asset | Source blend | GLB | Tris | Notes |
|---|---|---|---|---|
| **Interview 2** | `assets-src/halden_interview2_elliot.blend` | `assets/models/interview2.glb` | ~516 | Door cut, table, 2 chairs, lamp, timer, recorder, poster |
| **Elliot Vane** | same blend | `assets/models/elliot_vane.glb` | ~276 | T-pose blockout, navy jacket, badge; polish face next |

The original two-model milestone is retained here for comparison only.
