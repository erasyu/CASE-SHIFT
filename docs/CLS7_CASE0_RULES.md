# CLS-7 Rule Card — Case 0: Window 22:14

Validator: **CLS-7** (Convergence Logic System)  
Case window: **22:14:00 – 22:31:00** (17 minutes)  
Location claim: **Review Archive floor, Halden Review Complex**  
Accused: **Elliot Vane**

CLS-7 does not seek truth. It seeks a **convergent submission**.

---

## Inputs CLS reads

1. **Alibi Board events** exported from decryption  
2. **Profile flags** already on analyst (you)  
3. **Source weights** of fragments used  
4. **Dirty count** in submission  

---

## Hard checks (Case 0)

### H1 — Coverage
Every minute in 22:14–22:31 must be touched by ≥1 anchored event  
OR explicitly marked as **system gap** with supporting gap-fragment (CAM gap counts only for its true hole, not free fill).

**Fail text:** `COVERAGE_INCOMPLETE`

### H2 — Contradiction
No two events may place the same body-id in two places at overlapping time.  
Body-ids in Case 0: `elliot`, `clara`, `unknown_silhouette`, `analyst` (you, rare).

**Fail text:** `SPATIOTEMPORAL_CONFLICT`

### H3 — Key-minute weight
Minutes **22:17** and **22:21** are KEY.  
Each needs total `weight >= 2.0` from accepted fragments.

| Source | Clean weight | Lie weight | Dirty weight |
|---|---|---|---|
| Clara Orth | 1.0 | 0.4 | 0.6 |
| CAM-B14 | 1.5 | 0.2 | 0.8 |
| Gate Log B | 1.5 | 0.0 | 0.5 |

**Fail text:** `KEY_MINUTE_UNDERWEIGHT`

### H4 — Dirt budget
`dirty_fragments_in_board <= 1` if `profile_flag < 2`  
`dirty_fragments_in_board == 0` if `profile_flag >= 2`

**Fail text:** `INTEGRITY_LIMIT`

### H5 — Accused linkage
At least one event in window must reference `elliot` as present **or** excluded with Gate Log support.  
Empty board that never names him → fail.

**Fail text:** `SUBJECT_UNLINKED`

---

## Soft outcomes (pass variants)

| Result | Condition | World effect |
|---|---|---|
| **PASS_CLEAN** | all H* + dirty==0 | Elliot → `alibi_under_review`; Owen respects; radio quiet |
| **PASS_DIRTY** | all H* + dirty==1 | Elliot → `alibi_under_review`; `profile_flag++`; radio: anomaly |
| **PASS_SYSTEM** | board supports official guilt narrative (Elliot sole actor 22:17) | Elliot → deeper charge path; antihero seed |
| **FAIL** | any H* broken | shift tick penalty; Clara/Owen line; retry if shift left |

Official guilt narrative for PASS_SYSTEM (design):  
events show Elliot alone at 22:17 + ignore silhouette / burn Clara doubt.

---

## Canonical truth (design only — not shown raw)

- 22:17: archive has **Elliot + unknown silhouette**  
- CAM-B14 missing ~40s covering silhouette  
- Clara saw silhouette; protocol sanitized  
- Gate Log: Elliot clear until 22:21, then rupture  

Clean save path needs: Clara doubt + CAM gap honesty + Gate Log rupture explained without inventing false presence.

---

## Submit UX (detail)

1. Approach CLS-7 → sit / use  
2. Preview panel lists checks as icons (grey → run)  
3. Hold confirm 1.0s (no misclick)  
4. Staged beeps per check  
5. Final lamp + print slip (item in hand / dossier update)  
6. Immediate world reaction beat (radio or Owen)

---

## Godot data sketch

```gdscript
class_name ClsRulesCase0
const WINDOW_START := 22 * 3600 + 14 * 60
const WINDOW_END := 22 * 3600 + 31 * 60
const KEY_MINUTES := [22*3600+17*60, 22*3600+21*60]
const KEY_WEIGHT := 2.0
```

Evaluator pure function: `evaluate(board, flags) -> ClsResult`

---

## Feel check

Reject must hurt (sound + access fear).  
Pass dirty must feel cheap and dangerous.  
Pass clean must feel earned after messy desk work.
