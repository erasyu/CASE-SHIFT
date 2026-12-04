"""Prepare bleed-safe front/back colour plates in sheet coordinates for cast_build.py.

Run with system Python (Pillow, OpenCV, SciPy). Intermediate PNGs go in TEMP.
The segmentation is for texture bleed only; no background geometry is generated.
"""
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

ROOT = Path(__file__).resolve().parents[1]
CACHE = Path(tempfile.gettempdir()) / "halden-cast-plates"
CACHE.mkdir(exist_ok=True)

for who, bounds in {
    "elliot": [(54, 11, 319, 265), (372, 11, 634, 265)],
    "clara": [(52, 7, 311, 261), (375, 7, 634, 261)],
    "owen": [(70, 9, 333, 267), (374, 9, 636, 267)],
}.items():
    src = Image.open(ROOT / f"docs/concept/CA_turn_{who}.jpg").convert("RGB")
    atlas = Image.new("RGB", (1024, 1024))
    for view, (x0, y0, x1, y1) in enumerate(bounds):
        scale = src.width / 1024
        crop = src.crop(tuple(round(a * scale) for a in (x0, y0, x1, y1)))
        img = np.asarray(crop)
        mask = np.zeros(img.shape[:2], np.uint8)
        cv2.grabCut(img, mask, (1, 1, img.shape[1]-2, img.shape[0]-2),
                    None, None, 6, cv2.GC_INIT_WITH_RECT)
        inside = cv2.erode((mask % 2).astype(np.uint8), np.ones((3, 3), np.uint8))
        idx = distance_transform_edt(inside == 0, return_distances=False, return_indices=True)
        extended = Image.fromarray(img[tuple(idx)]).resize((x1-x0, y1-y0), Image.Resampling.LANCZOS)
        # Extend plate edges too (toe, fingertips, hair tips).
        pad = np.pad(np.asarray(extended), ((10, 10), (10, 10), (0, 0)), mode="edge")
        atlas.paste(Image.fromarray(pad), (x0-10, y0-10))
    # Full dossier resolution is unnecessary; preserve the ~250px wide face and badge.
    portrait = Image.open(ROOT / f"docs/concept/CA_char_{who}_LOCK.jpg").convert("RGB")
    atlas.paste(portrait.resize((528, 704), Image.Resampling.LANCZOS), (0, 312))
    # Transfer the higher-frequency cloth/collar from the dossier to the chest.
    # Sleeve, silhouette, hem and the reverse remain sourced from the turnaround.
    # Landmarks are (sheet row, dossier row, centre, pixels per sheet unit).
    landmarks = {
        "elliot": [(55,346,383,8),(60,390,386,8),(68,464,390,8.4),(81,533,391,8.1),
                   (99,708,393,7.6),(108,770,395,7.1),(118,830,395,7.2),(151,840,395,7.2)],
        "clara": [(52,400,349,8),(58,450,346,8),(68,521,343,8.6),(82,604,339,8.5),
                  (94,776,340,8.7),(104,851,342,8.3),(115,907,341,8.2),(151,907,341,8.2)],
        "owen": [(57,317,358,7.1),(66,363,355,7.1),(77,421,349,7.5),(94,508,350,7.3),
                 (110,632,363,7),(121,698,364,6.6),(134,788,361,6.8),(150,847,360,6.8)],
    }[who]
    h,w=648,456
    yy,xx=np.mgrid[:h,:w].astype(np.float32)
    ax,ay=xx/6-38,yy/6+48
    rows,ys,centres,slopes=np.array(landmarks).T
    px=np.interp(ay,rows,centres)+ax*np.interp(ay,rows,slopes)
    py=np.interp(ay,rows,ys)
    # For Owen's shirt the cup crosses the camera-left edge of the dossier.
    # Fold unoccluded right-hand cloth across the seam outside the placket.
    garment=np.array(portrait.resize((768,1024)))
    # Remove the printed card from the cloth pass: the actual GLB badge
    # carries this print independently, with a small stand-off for parallax.
    card={"elliot":(347,713,447,829),"clara":(282,785,416,912),"owen":(309,636,409,791)}[who]
    matte=np.zeros(garment.shape[:2],np.uint8)
    cv2.rectangle(matte,card[:2],card[2:],255,-1)
    garment=cv2.inpaint(garment,matte,7,cv2.INPAINT_TELEA)
    hi=cv2.remap(garment,px.astype("f"),py.astype("f"),cv2.INTER_LINEAR)
    if who=="owen":
        # Donor is plain cloth beyond the blue strap, not the mirrored strap.
        donor_x=459+np.clip((306-px)*.43,0,85)
        reflected=cv2.remap(garment,donor_x.astype("f"),py.astype("f"),cv2.INTER_LINEAR)
        # Left hand and takeaway lid enter as far as x=281 at y=420.
        # Mask in portrait coordinates, before depth/proportions are changed.
        mirror=(np.clip((307-px)/22,0,1)*np.clip((py-393)/20,0,1))[:,:,None]
        hi=hi*(1-mirror)+reflected*mirror
    fc={"elliot":187.5,"clara":181.5,"owen":201.5}[who]
    lo=cv2.remap(np.array(atlas),(ax+fc).astype("f"),ay,cv2.INTER_LINEAR)
    fade=np.clip((ay-rows[0])/5,0,1)*np.clip((rows[-2]+5-ay)/10,0,1)*np.clip((31-abs(ax))/8,0,1)
    # Keep the dossier background out of the sloping shoulder silhouette.
    fade*=np.clip((ay-rows[0]-abs(ax)*.40)/4,0,1)
    mix=np.uint8(np.clip(hi*fade[:,:,None]+lo*(1-fade[:,:,None]),0,255))
    atlas.paste(Image.fromarray(mix),(552,328))
    atlas.save(CACHE / f"{who}.png", optimize=True)
