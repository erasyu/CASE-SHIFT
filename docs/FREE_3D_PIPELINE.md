# Free concept → 3D pipeline (no budget)

## Decision (locked)
Money = 0 → **no Meshy/Tripo paid, no Hyper3D top-up**.  
Use: **concept LOCK images → free image-to-3D → Blender polish → Godot GLB**.

## What works today (tested)

| Step | Tool | Cost | Status |
|---|---|---|---|
| Concept plates | Cursor GenerateImage + DESIGN.md | 0 | DONE |
| Clean i2i3d ref (no dossier UI) | `assets-src/ref_elliot_clean_i2i3d.jpg` | 0 | DONE |
| Image → mesh | `hf3d.py --engine hunyuan` | 0 (HF Space) | DONE → `elliot-hunyuan2.glb` |
| Facet + game density | Blender planar dissolve ~25k | 0 | DONE |
| Palette materials | Region assign from LOCK colors | 0 | DONE |
| Body + face bones | Armature (weights imperfect) | 0 | PARTIAL |
| Room textures | Poly Haven CC0 | 0 | DONE Interview2 |

## Blocked / flaky free routes

| Tool | Why |
|---|---|
| Hyper3D Rodin | `API_INSUFFICIENT_FUNDS` |
| TRELLIS HF | ZeroGPU quota / timeouts |
| Hunyuan `--texture` | Space error `texgen_worker` |
| InstantMesh HF | Space exception / quota |
| Tripo / Meshy in MCP | `off` until free API key pasted in Blender N-panel |

## Best free upgrade (still $0)

1. **Free Hugging Face account** + token → bigger ZeroGPU quota → retry TRELLIS textured GLB from `ref_elliot_clean_i2i3d.jpg`  
2. **Meshy free 100 cr/mo** or **Tripo free** → create key → enable in Blender MCP sidebar (still $0)  
3. Tomorrow: retry TRELLIS / InstantMesh when quota resets  

## Commands

```powershell
# Shape from concept (works now)
uv run "$env:USERPROFILE\.cursor\design-kit\scripts\hf3d.py" `
  --image "c:\Users\era\JUZ40\GAMEJAM_SU\assets-src\ref_elliot_clean_i2i3d.jpg" `
  --engine hunyuan `
  --out "c:\Users\era\JUZ40\GAMEJAM_SU\assets-src\elliot-hunyuan2.glb"

# InstantMesh helper (when Space healthy)
uv run "c:\Users\era\JUZ40\GAMEJAM_SU\tools\instantmesh_i2i3d.py" `
  --image "c:\Users\era\JUZ40\GAMEJAM_SU\assets-src\ref_elliot_clean_i2i3d.jpg" `
  --out "c:\Users\era\JUZ40\GAMEJAM_SU\assets-src\elliot-instantmesh.glb"
```

## Licence note
Hunyuan3D community licence: **non-commercial**, excludes EU/UK/KR. Prototype OK; for ship prefer TRELLIS (MIT) or Meshy free CC-BY when key available.

## Current deliverables
- `assets-src/halden_interview2_elliot.blend`
- `assets/models/elliot_vane.glb` (~25k tris, faceted, armature)
- `assets/models/interview2.glb`
- Concept LOCK set in `docs/concept/`
