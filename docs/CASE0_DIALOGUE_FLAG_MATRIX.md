# Case 0 — Dialogue / Flag Matrix

Window 22:14 · Halden Review Complex · Wing B  
Channels: face · radio · phone · terminal  
Rule: every node writes/reads flags. No flavor-only chatter.

---

## 1. Flag dictionary (slice)

| Flag | Type | Meaning |
|---|---|---|
| `shift_ticks` | int 0–6 | remaining visit budget (start 6) |
| `profile_flag` | int 0–3 | integrity heat on you |
| `elliot_trust` | int -2..+2 | accused willingness to help |
| `clara_fear` | int 0–3 | how scared / closed Clara is |
| `clara_hard` | bool | you went hard in interview |
| `owen_view` | enum soft/neutral/hard/rat | how Owen reads you |
| `cam_gap_known` | bool | player knows CAM ~40s hole |
| `silhouette_known` | bool | player knows 2nd body at 22:17 |
| `gate_rupture_known` | bool | player knows log break 22:21 |
| `dirty_export` | bool | dirty fragment on alibi board |
| `phoned_elliot` | bool | illegal/skirting call done |
| `tipped_owen` | bool | shared scrap with Owen |
| `cls_result` | enum none/fail/pass_clean/pass_dirty/pass_system | after SUBMIT |
| `access_archive` | bool | default true Case 0 |
| `access_interview` | bool | true after request / always in slice |
| `radio_anomaly` | bool | HQ noticed odd submit |

---

## 2. Channel grammar

| Channel | When | Length | Detail |
|---|---|---|---|
| **Face** | in room with NPC | 2–5 choices | Black Border portrait plate + short lines |
| **Radio** | anytime / forced beats | 1–3 lines | filtered voice, no long debate |
| **Phone** | booth / desk / pocket risk | 2–4 choices | can set `phoned_elliot`, raise `profile_flag` |
| **Terminal** | desk / CLS / dossier | menus + 1 rare free risk line | stamps flags into case file |

---

## 3. Clara Orth — face (Interview 2)

**Enter cost:** `-1 shift_ticks`  
**Unlock:** interact Interview door / schedule on terminal

### C0 — Open (always)

| ID | Player | Clara | Flags OUT |
|---|---|---|---|
| C0.a | Soft: «Walk me through 22:14.» | Nervous, sticks to protocol | `clara_fear+0` |
| C0.b | Neutral: «Your first statement has a hole.» | Defensive | `clara_fear+1` |
| C0.c | Hard: «Someone else was there. Say it.» | Spills faster, shuts later | `clara_hard=true`, `clara_fear+2`, unlock extra fragments |

### C1 — After soft/neutral (if not hard)

| ID | Req | Player | Clara | Flags OUT |
|---|---|---|---|---|
| C1.a | — | «Did cameras catch it?» | «CAM-B14 glitched. They said so.» | `cam_gap_known=true` |
| C1.b | — | «Was Vane alone?» | Hesitation → «I wrote he was.» | hint only |
| C1.c | `clara_fear<=1` | «I can keep your name light.» | Gives silhouette doubt | `silhouette_known=true`, `elliot_trust+1` |

### C2 — Hard path fallout

| ID | Req | Player | Clara | Flags OUT |
|---|---|---|---|---|
| C2.a | `clara_hard` | Press for silhouette | Names second shape, hates you | `silhouette_known=true`, `owen_view→hard` seed |
| C2.b | `clara_hard` | Ease off | Too late; she gives minimum | fewer clean scraps |

### C3 — Revisit same shift (optional)

| ID | Req | Effect |
|---|---|---|
| C3.a | `clara_hard` | Door talk only: «We're done.» No new scrap |
| C3.b | `!clara_hard` && `silhouette_known` | Confirms she sanitized protocol → cleaner export path |

**Fragment yields (design):**  
- Soft: 2 scraps (1 lie mix)  
- Neutral: 3 scraps  
- Hard: 4 scraps (2 lies) + silhouette lock  

---

## 4. Owen Pike — face (Smoke / Shift Floor)

No shift cost for short smoke talk (max 1 deep talk / half-shift).

### O0 — First contact

| ID | Player | Owen | Flags OUT |
|---|---|---|---|
| O0.a | «Quiet night?» | Small talk, offers coffee tip | `owen_view=neutral` |
| O0.b | «Vane's being framed.» | Eyebrow: careful | `owen_view=soft` |
| O0.c | «Just close the file.» | Approves procedure | `owen_view=hard` |

### O1 — Mid-shift reactions (auto if flags)

| Trigger | Owen line | Flags OUT |
|---|---|---|
| `clara_hard` | «You went hard on Orth.» | `owen_view=hard` if was neutral |
| `phoned_elliot` | «Phone logs aren't blind.» | `owen_view=rat` risk OR soft cover if `owen_view=soft` |
| `dirty_export` | «CLS hates dirt. You know that.» | — |
| `tipped_owen` | «I'll sit on it. Once.» | may clear 1 future radio heat |

### O2 — Player offers scrap

| ID | Req | Player | Result |
|---|---|---|---|
| O2.a | has pocket scrap | Share with Owen | `tipped_owen=true`; he may return Gate Log hint later |
| O2.b | — | Withhold | no change |
| O2.c | `owen_view=hard` | Ask him to lie for you | refuse; `profile_flag` chance +0/1 |

### O3 — Post-CLS

| `cls_result` | Owen |
|---|---|
| pass_clean | «Clean. Rare.» `elliot_trust+0`, respect |
| pass_dirty | «They'll count that.» uneasy |
| pass_system | «Efficient.» antihero nod |
| fail | «Reset and don't make it worse.» |

---

## 5. Elliot Vane — phone / supervised face

### E0 — Supervised booth face (optional, costs 1 tick)

| ID | Player | Elliot | Flags OUT |
|---|---|---|---|
| E0.a | «I'm trying to pull you out.» | Guarded thanks | `elliot_trust+1` |
| E0.b | «Give me something usable.» | Points at Gate Log rupture | `gate_rupture_known=true` |
| E0.c | «If you're guilty, say how.» | Anger / silence | `elliot_trust-1` |

### E1 — Desk phone (risk)

| ID | Req | Effect |
|---|---|---|
| E1.a | `elliot_trust>=0` | Same as E0.b faster; `phoned_elliot=true`; 50% → `radio_anomaly` seed |
| E1.b | `elliot_trust<0` | He hangs; `phoned_elliot=true`; no intel |
| E1.c | anytime | Threaten him | `elliot_trust-2`; system path easier |

**Branch seed 3 from GDD = E1.a / E0.b.**

---

## 6. Shift radio — push lines

| Beat | Cond | Line (HQ / Shift lead) | Flags |
|---|---|---|---|
| R0 | start | «Case 0 on your desk. Close before end of shift.» | — |
| R1 | `shift_ticks==2` | «Two ticks. Stop sightseeing.» | pressure |
| R2 | `phoned_elliot` && random/heat | «Unlogged call on B. Explain later.» | `profile_flag+1` |
| R3 | `dirty_export` before submit | «Integrity noise on your station.» | — |
| R4 | `cls_result=pass_dirty` | «Anomaly flagged. Continue.» | `radio_anomaly=true` |
| R5 | `cls_result=pass_clean` | «Filed.» flat |
| R6 | `cls_result=fail` | «Resubmit or release the case.» | — |
| R7 | `cls_result=pass_system` | «Alignment noted.» chilling praise | antihero seed |

Radio never debates. It stamps the institution.

---

## 7. Terminal nodes (short)

### T0 — Dossier boot
Shows: Elliot Vane, window, source list.  
Choice: pin order of witnesses (no flag except UX).

### T1 — Request Gate Log B
| Req | Result |
|---|---|
| default | partial log |
| `gate_rupture_known` \|\| `tipped_owen` | full rupture block unlock |

### T2 — Rare risk line (type preset)
Presets only in slice:  
`REQUEST_SILHOUETTE_CLEARANCE` → if `silhouette_known`: +access CAM enhance; else `profile_flag+1`.

---

## 8. Branch seed wiring (from GDD)

| Seed | Entry nodes | Tangible outcome in slice |
|---|---|---|
| **Hard Clara** | C0.c → C2 | more scraps; `clara_hard`; Owen hard; revisit dead |
| **Dirty CAM fill** | decryption mark dirty + export | `dirty_export`; R3/R4; PASS_DIRTY easier |
| **Phone Elliot** | E1.a / E0.b | `gate_rupture_known`; `phoned_elliot`; Act II different opener |

All three can coexist. Priority for Owen line: phone > hard > dirty.

---

## 9. End-of-slice dialogue pack

After CLS, play **one** pack:

1. Radio line R4–R7 matching result  
2. Owen O3 if he is in Smoke/Floor  
3. Optional Elliot one-liner if `elliot_trust!=0` && phone allowed  

Then seed stamp to save:  
`case0_done=true` + all flags above.

---

## 10. Writing voice (anti-slop)

- Short. Work-tired. No speeches.  
- Clara: precise nouns, broken breath when afraid  
- Owen: dry, colleague humor once max  
- Elliot: clipped, contractor practical  
- Radio: procedure English, no empathy  

RU/EN: author in one language per pass; slice draft = **EN lines** for Black Border dossier feel, RU ok in design notes.

---

## 11. Next (your call)

Concept art lock (design-led, not neuroslop):

1. **Character plates:** Elliot / Clara / Owen (+ analyst silhouette)  
2. **Space plates:** Shift Floor / Interview 2 / Archive+CLS (from Wing B map)  

Method next step: art direction sheet (palette, face rules, prop language) → generate **few** locked refs → only then 3D.
