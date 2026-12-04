# /// script
# requires-python = ">=3.10"
# dependencies = ["gradio_client>=1.3"]
# ///
"""Free InstantMesh (HF Space) image -> GLB. Zero cost."""
from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

SPACE = "TencentARC/InstantMesh"


def _find_glb(result) -> str | None:
    stack = [result]
    while stack:
        item = stack.pop(0)
        if isinstance(item, (list, tuple)):
            stack.extend(item)
        elif isinstance(item, dict):
            stack.extend(item.values())
        elif isinstance(item, str) and item.lower().endswith(".glb") and Path(item).exists():
            return item
    return None


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--image", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--steps", type=int, default=75)
    args = ap.parse_args()

    from gradio_client import Client, handle_file

    print(f"[instantmesh] connecting {SPACE} ...")
    client = Client(SPACE, verbose=False)
    img = handle_file(args.image)

    try:
        info = client.view_api(return_format="dict")
        named = info.get("named_endpoints") or {}
        print("[instantmesh] endpoints:", list(named.keys())[:30])
    except Exception as e:
        print("[instantmesh] view_api fail", e)

    print("[instantmesh] preprocess ...")
    processed = client.predict(img, True, api_name="/preprocess")
    print("[instantmesh] generate_mvs ...")
    mv = client.predict(processed, float(args.steps), float(args.seed), api_name="/generate_mvs")
    mv_state = mv[0] if isinstance(mv, (list, tuple)) else mv
    print("[instantmesh] make3d ...")
    result = client.predict(mv_state, api_name="/make3d")

    glb = _find_glb(result)
    if not glb:
        print("InstantMesh returned no GLB:", result, file=sys.stderr)
        return 1

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(glb, out)
    print(f"[instantmesh] OK file={out} size={out.stat().st_size / 1e6:.2f}MB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
