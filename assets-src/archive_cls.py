"""Rebuild archive_cls.glb: python assets-src/archive_cls.py (numpy, trimesh, Pillow).

Optional preview: blender -b -t 4 --python assets-src/archive_cls.py -- --preview
Coordinates are metres, Y up. Wall props use local x=right, y=up, z=out.
The print atlas, tape carriers and CRT graphics are generated without external art.
"""
import sys, os, math, random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/models/archive_cls.glb"
PREVIEW = ROOT / "assets-src/archive_cls_preview.png"


def render():
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT))
    sc = bpy.context.scene
    sc.world = bpy.data.worlds.new("Review archive ambient")
    sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (.20, .235, .235, 1)
    bg.inputs[1].default_value = .52
    def light(loc, target, power, size, color):
        data = bpy.data.lights.new("Softbox", "AREA")
        data.energy, data.shape, data.size, data.color = power, "DISK", size, color
        obj = bpy.data.objects.new("Softbox", data)
        sc.collection.objects.link(obj)
        obj.location = loc
        obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
    light((-3,-3,6), (0,.5,1.3), 490, 5, (.91,.96,1))
    light((.2,1.4,4.7), (0,0,.7), 220, 2.8, (1,.98,.91))
    cam = bpy.data.cameras.new("Archive preview")
    obj = bpy.data.objects.new("Archive preview", cam)
    sc.collection.objects.link(obj); sc.camera = obj
    obj.location = (-4.65,-7.2,4.2)
    obj.rotation_euler = (Vector((.05,.14,1.20))-obj.location).to_track_quat("-Z","Y").to_euler()
    cam.type,cam.ortho_scale = "ORTHO",7.60
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 8; sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1440,1000,100
    sc.render.filepath = str(PREVIEW)
    bpy.ops.render.render(write_still=True)


if "--preview" in sys.argv:
    render()
    raise SystemExit

import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont
from trimesh.visual.texture import TextureVisuals
from trimesh.visual.material import PBRMaterial

rng = random.Random(731)
noise = np.random.default_rng(42)
atlas = Image.new("RGB",(2048,2048))
slots = {}
sx = sy = shelf = 0


def pack(name, image):
    global sx, sy, shelf
    w,h = image.size
    if sx+w+4 > 2048: sx, sy, shelf = 0, sy+shelf, 0
    assert sy+h+4 <= 2048, (name,sy,h)
    # Two-pixel gutters keep mip levels from bleeding onto the card stock.
    x,y = sx+2,sy+2
    atlas.paste(image.resize((w+4,h+4)),(sx,sy))
    atlas.paste(image,(x,y))
    slots[name] = ((x+.5)/2048,1-(y+h-.5)/2048,(x+w-.5)/2048,1-(y+.5)/2048)
    sx += w+4; shelf=max(shelf,h+4)


def stock(w,h,color,grain=2,stain=2):
    coarse = Image.fromarray(noise.integers(0,255,(7,8),dtype=np.uint8)).resize((w,h),Image.Resampling.BICUBIC)
    n = noise.normal(0,grain,(h,w))+(np.asarray(coarse)/128.-1)*stain
    return Image.fromarray(np.uint8(np.clip(np.array(color)+n[:,:,None],0,255)))


palette = {
    "wall":(166,169,156),"green":(79,101,91),"base":(53,66,61),
    "joint":(117,121,111),"rail":(84,86,75),"tin":(117,120,106),
    "dark":(54,58,56),"edge":(76,81,75),"ink":(37,43,41),
    "beige":(156,156,135),"shell":(178,177,154),"paper":(207,200,171),
    "cork":(143,140,116),"carrier":(57,66,69),"steel":(134,138,124),
    "yarn":(143,47,37),"pin":(107,52,43),"red":(216,67,48),
    "glass":(37,56,56),"lamp":(222,227,207),"black":(30,34,32),
}
for key,col in palette.items():
    im = stock(92,92,col,1.8,5 if key in ("wall","cork","green") else 2)
    d=ImageDraw.Draw(im)
    if key in ("wall","green","steel","beige","cork","rail","carrier"):
        for i in range(18):
            x,y=rng.randrange(92),rng.randrange(92)
            d.line((x,y,x+rng.randint(1,5),y),fill=tuple(max(0,a-rng.randint(4,17)) for a in col))
    pack(key,im)
for i in range(5):
    im=stock(160,160,tuple(c+i*2 for c in (108,113,103)),3,6)
    d=ImageDraw.Draw(im); d.rectangle((0,0,159,159),outline=(88,93,85),width=2)
    for j in range(5):
        x,y=rng.randrange(160),rng.randrange(160)
        d.line((x,y,x+12,y-2),fill=(103,108,97))
    pack("tile"+str(i),im)

fontroots=[Path(os.getenv("WINDIR","C:/Windows"))/"Fonts",Path("/usr/share/fonts/truetype/dejavu")]


def font(size,bold=True,mono=False):
    names=("consola.ttf","DejaVuSansMono.ttf") if mono else (("framd.ttf","arialbd.ttf","DejaVuSansCondensed-Bold.ttf") if bold else ("arial.ttf","DejaVuSansCondensed.ttf"))
    for p in fontroots:
        for n in names:
            if (p/n).exists(): return ImageFont.truetype(str(p/n),size)
    return ImageFont.load_default(size=size)


def lettering(d,rect,text,color,bold=True,mono=False,left=False):
    x,y,w,h=rect
    f=font(max(8,int(h)),bold,mono)
    l,t,r,b=d.textbbox((0,0),text,font=f)
    fx=min((w-2)/max(1,r-l),(h-1)/max(1,b-t))
    if fx<.99: f=font(max(6,int(f.size*fx)),bold,mono);l,t,r,b=d.textbbox((0,0),text,font=f)
    d.text((x+(0 if left else (w-r+l)/2)-l,y+(h-b+t)/2-t),text,font=f,fill=color)


def label(key,w,h,rows,bg=(203,201,178),fg=(41,44,39),fasteners=False):
    im=stock(w,h,bg,2.4,4);d=ImageDraw.Draw(im)
    d.rectangle((1,1,w-2,h-2),outline=tuple(max(0,k-33) for k in bg),width=2)
    if fasteners:
        for x in (8,w-9):
            for y in (8,h-9):
                d.ellipse((x-2,y-2,x+2,y+2),fill=(89,90,78))
    for y,hh,text in rows:
        lettering(d,(9,y,w-18,hh),text,fg)
    pack(key,im)


label("title",660,89,[(7,40,"HALDEN REVIEW COMPLEX"),(52,26,"A L I B I   B O A R D")],fasteners=True)
label("board_title",500,32,[(4,23,"PHYSICAL ALIBI TIMELINE")])
label("validation",366,74,[(6,31,"VALIDATION POST"),(42,24,"CLS-7 TERMINAL")],fasteners=True)
label("secure",220,47,[(7,33,"SECURE LOG")],(143,145,131))
label("direction",198,137,[(11,23,"HALDEN"),(38,21,"REVIEW COMPLEX"),(76,15,"VALIDATION POST"),(99,24,"-------->")],(161,164,151))
label("warn",224,52,[(4,22,"CONFLICTS REQUIRE"),(28,18,"VALIDATION")])
label("queue",150,135,[(6,22,"DECRYPT QUEUE"),(44,17,"B14 / SEG-2"),(69,17,"B14 / SEG-3"),(94,17,"D03 / SEG-7")])
label("rack",245,42,[(7,27,"CAM CARRIER INDEX")],(162,164,147))
cards=[
    ("DELIVERY","B14 / HALDEN","DOCKS","09:12"),("CAM-B14","SEG-2","09:40 - 10:15"),
    ("TRANSIT LOG","TRX-221","10:20"),("CAM-B14","SEG-3","11:05 - 11:50"),
    ("WAREHOUSE","SIGN-OFF","12:18"),("CAM-003","SEG-1","13:30 - 14:10"),
    ("CAM-D03","SEG-7","18:20 - 18:55"),("ARCHIVE","TIMEST","WINDOW"),
    ("CAM-B14","SEG-7","16:20 - 16:55"),("DRIVER","STATEMENT","17:10"),("CAM-D09","SEG-2","18:40 - 19:15")]
for k,lines in enumerate(cards):
    label("card"+str(k),140,138,[(13+i*29,23,s) for i,s in enumerate(lines)],(213-k%3*3,207-k%4*2,184-k%5*2))
label("times",720,43,[(6,29,"08:00     10:00     12:00     14:00     16:00     18:00     20:00     22:00")])
for i,s in enumerate(["CAM-A07","CAM-B14","CAM-D03","CAM-F11","CARRIER-A1","CARRIER-B2"]):
    label("tape"+str(i),150,64,[(7,25,s),(38,14,f"HC / {i+12:03} - B")],(187,188,171))


def screen(key,w,h,is_desk):
    im=stock(w,h,(23,48,48),1.2,4);d=ImageDraw.Draw(im)
    mint=(146,198,181); dim=(89,143,130)
    for y in range(0,h,4): d.line((1,y,w-2,y),fill=(27,53,52))
    def line(y,strng,size,c=mint):
        lettering(d,(16,y,w-32,size),strng,c,mono=True,left=True)
    if is_desk:
        line(12,"DECRYPTION STATION",30); line(52,"TIMELINE STRIP PREVIEW",18)
        for k in range(4):
            x=16+92*k
            # Low-resolution surveillance thumbnail: loading docks and silhouettes.
            f=stock(84,68,(61+k*2,87+k*2,80+k*2),5,7)
            fd=ImageDraw.Draw(f);fd.polygon([(0,38),(46,25),(83,34),(83,68),(0,68)],fill=(64,85,78))
            for j in range(4):
                xx=(j*26+k*13)%70; yy=(j*15+k*4)%18+12
                fd.rectangle((xx,yy,xx+9,yy+22),fill=(40,66,61))
            for j in range(0,68,4):fd.line((0,j,83,j),fill=(71,94,83))
            im.paste(f,(x,85));d.rectangle((x,85,x+84,153),outline=dim)
            lettering(d,(x,161,85,16),["CAM-B14","CAM-D03","CAM-F11","CAM-A07"][k],mint,mono=True)
        line(193,"< 09:12          12:18          17:10 >",16,dim)
    else:
        line(16,"CLS-7",32);line(61,"VALIDATION TERMINAL",24)
        line(118,"STANDBY",24);line(173,"INSERT CARRIER OR ID",20)
        cx,cy=w//2,246
        d.line([(cx,cy-24),(cx+21,cy-12),(cx+21,cy+12),(cx,cy+24),(cx-21,cy+12),(cx-21,cy-12),(cx,cy-24)],fill=mint,width=3)
        d.line([(cx-21,cy-12),(cx,cy),(cx+21,cy-12)],fill=mint,width=3);d.line((cx,cy,cx,cy+23),fill=mint,width=3)
    d.line((14,76 if is_desk else 99,w-14,76 if is_desk else 99),fill=dim,width=2)
    pack(key,im)
screen("crt_ui",390,220,True);screen("cls_ui",310,292,False)

material=PBRMaterial(name="Halden lithograph • matte enamel, stock and phosphor",baseColorTexture=atlas,metallicFactor=.04,roughnessFactor=.91)
# Standby lamp and phosphor stay legible in a dimly lit game level.
mask=Image.new("RGB",atlas.size)
for key in ("crt_ui","cls_ui","red"):
    a,b,c,d=slots[key]
    rect=(int(a*2048),int((1-d)*2048),int(c*2048)+1,int((1-b)*2048)+1)
    mask.paste(atlas.crop(rect),rect)
material.emissiveTexture=mask
material.emissiveFactor=[.43,.57,.53]
groups={}; group=""; side=False


def setgroup(name,right=False):
    global group,side
    group=name; side=right
    groups.setdefault(group,([],[],[]))


def face(points,mat):
    verts,faces,uv=groups[group]; start=len(verts)
    pts=[(2.62-z,y,x) if side else (x,y,z) for x,y,z in points]
    verts.extend(pts); p=np.array(points); delta=np.ptp(p,axis=0)
    # Planar mapping on the two most significant axes. Front/top use x across.
    axis=int(np.argmin(delta)); i,j=[(2,1),(0,2),(0,1)][axis]
    rr=(p[:,i]-p[:,i].min())/max(delta[i],1e-8);tt=(p[:,j]-p[:,j].min())/max(delta[j],1e-8)
    if axis==1:tt=1-tt
    a,b,c,d=slots[mat];uv.extend(zip(a+rr*(c-a),b+tt*(d-b)))
    faces.extend((start,start+k,start+k+1) for k in range(1,len(p)-1))


def shape(poly,z0,z1,mat,front=None):
    # CCW perimeter in XY, front faces positive Z.
    face([(x,y,z0) for x,y in reversed(poly)],mat)
    face([(x,y,z1) for x,y in poly],front or mat)
    for k,(x,y) in enumerate(poly):
        a,b=poly[(k+1)%len(poly)]
        face([(x,y,z0),(a,b,z0),(a,b,z1),(x,y,z1)],mat)


def box(x,y,z,w,h,depth,mat,front=None,cut=0):
    l,r,b,t=x-w/2,x+w/2,y-h/2,y+h/2
    p=[(l,b),(r,b),(r,t),(l,t)] if not cut else [(l+cut,b),(r-cut,b),(r,b+cut),(r,t-cut),(r-cut,t),(l+cut,t),(l,t-cut),(l,b+cut)]
    shape(p,z-depth/2,z+depth/2,mat,front)


def rod(a,b,r,mat,n=8,r2=None):
    a=np.array(a); b=np.array(b); v=b-a; v/=np.linalg.norm(v)
    ax=np.array([0.,1.,0.]) if abs(v[1])<.9 else np.array([1.,0.,0.])
    u=np.cross(v,ax);u/=np.linalg.norm(u);w=np.cross(v,u)
    ring=[u*math.cos(2*k*math.pi/n)+w*math.sin(2*k*math.pi/n) for k in range(n)]
    A=[a+r*s for s in ring];B=[b+(r if r2 is None else r2)*s for s in ring]
    face(A[::-1],mat);face(B,mat)
    for i in range(n):j=(i+1)%n;face([A[i],A[j],B[j],B[i]],mat)


setgroup("01 • Floor / laid linoleum")
box(0,-.085,.03,5.48,.15,4.32,"base")
for i in range(10):
    for j in range(8):
        x=-2.7+.54*(i+.5);z=-2.09+.535*(j+.5)
        face([(x-.269,0,z+.267),(x+.269,0,z+.267),(x+.269,0,z-.267),(x-.269,0,z-.267)],"tile"+str(rng.randrange(5)))
for sidewall in (False,True):
    setgroup("02 • East elevation" if sidewall else "03 • North elevation",sidewall)
    length=4.26 if sidewall else 5.42; center=.03 if sidewall else 0
    z=-.08 if sidewall else -2.04
    box(center,1.42,z,length,2.84,.14,"wall")
    for k in range(7 if not sidewall else 6):
        count=6 if sidewall else 7
        x=center-length/2+length/count*(k+.5)
        box(x,1.84,z+.076,length/count-.009,1.96,.012,"wall")
        box(x,.49,z+.08,length/count-.006,.86,.025,"green")
    box(center,.063,z+.10,length,.124,.05,"base")
    box(center,2.825+(.004 if sidewall else 0),z+.013,length+.025,.055,.17,"rail")
    box(center,.925,z+.079,length,.016,.029,"edge")

setgroup("04 • Physical alibi board")
X=-.53;Z=-1.85
box(X,1.91,Z,3.54,1.30,.115,"rail")
box(X,1.91,Z+.062,3.46,1.22,.02,"cork")
box(X,2.685,Z,2.70,.226,.083,"dark")
box(X,2.685,Z+.047,2.60,.214,.018,"tin","title")
box(X,2.463,Z+.081,1.59,.094,.014,"paper","board_title")
box(X,2.345,Z+.082,3.36,.097,.012,"paper","times")
for i in range(8):
    x=X-1.68+3.36*i/8
    box(x,1.88,Z+.076,.006,.84,.006,"joint")
positions=[(X+(i-2.5)*.546,2.09) for i in range(6)]+[(X+v,1.585) for v in [-1.34,-.67,0,.67,1.34]]
for i,(x,y) in enumerate(positions):
    setgroup("05 • Evidence slips / thumbtacks")
    box(x,y,Z+.107,.407,.355,.026,"paper","card"+str(i))
    rod((x,y+.128,Z+.119),(x,y+.128,Z+.140),.016,"edge",8,.012)
setgroup("06 • Red routing cord")
for a,b in [(0,1),(1,6),(6,7),(7,2),(2,8),(3,8),(8,9),(9,4),(4,5),(5,10)]:
    x1,y1=positions[a];x2,y2=positions[b]
    # Pins catch the cord at the lower or upper card edges; text remains clear.
    y1+=.15 if y1<y2 else -.15;y2+=.15 if y2<positions[a][1] else -.15
    d=Z+.133
    mid=((x1+x2)/2,(y1+y2)/2-.025,d+.004)
    rod((x1,y1,d),mid,.0054,"yarn",6);rod(mid,(x2,y2,d),.0054,"yarn",6)
    for x,y in [(x1,y1),(x2,y2)]:rod((x,y,d-.016),(x,y,d+.011),.012,"pin",7)
box(X+1.30,1.335,Z+.098,.58,.118,.015,"paper","warn")

setgroup("07 • Decryption desk / drawers")
dx=-.35;dz=-.97
box(dx,.781,dz,2.14,.095,.925,"rail",cut=.018)
box(dx,.837,dz,2.16,.031,.936,"tin",cut=.008)
box(dx,.48,dz-.35,1.8,.40,.05,"edge")
for x in [dx-.79,dx+.79]:
    box(x,.39,dz,.46,.74,.77,"edge")
    box(x,.072,dz-.018,.40,.14,.70,"dark")
    for y,h in [(.22,.25),(.456,.19),(.632,.143)]:
        box(x,y,dz+.40,.426,h,.038,"rail",cut=.010)
        box(x,y+.045,dz+.43,.127,.025,.048,"dark")
        box(x,y+.053,dz+.45,.132,.013,.022,"tin")

setgroup("08 • CRT / vented taper cabinet")
cx=dx-.10
box(cx,.888,dz-.07,.60,.075,.47,"dark",cut=.02)
box(cx,.946,dz-.09,.55,.09,.43,"beige",cut=.015)
box(cx,1.214,dz-.16,.57,.44,.51,"beige",cut=.05)
box(cx,1.246,dz+.035,.772,.554,.30,"shell",cut=.028)
box(cx,1.26,dz+.190,.699,.448,.025,"rail",cut=.019)
box(cx,1.273,dz+.209,.648,.385,.026,"ink",cut=.021)
box(cx,1.273,dz+.225,.607,.344,.008,"glass","crt_ui",cut=.010)
for i in range(7):
    box(cx-.27+i*.027,1.005,dz+.192,.015,.017,.013,"rail")
box(cx+.256,1.005,dz+.195,.075,.019,.016,"edge");box(cx+.304,1.004,dz+.197,.015,.012,.017,"green")
for i in range(10):
    box(cx-.288,1.23,dz-.375+i*.033,.008,.176,.015,"dark")
setgroup("09 • Decrypt keyboard / desk equipment")
kz=dz+.325
box(cx,.875,kz,.623,.037,.189,"dark",cut=.007)
for j in range(4):
    for i in range(14):
        space=j==0 and 4<=i<=8
        if space and i!=4:continue
        box(cx-.277+i*.041+(.082 if space else 0),.899,kz+.061-j*.041,.193 if space else .035,.015,.030,"edge" if j!=3 else "rail")
for k in range(3):
    box(dx+.74+k*.009,.856+k*.004,dz+.155,.30,.004,.37,"paper")
face([(dx+.59,.873,dz+.337),(dx+.89,.873,dz+.337),(dx+.89,.873,dz-.03),(dx+.59,.873,dz-.03)],"queue")
for i in range(2):
    box(dx-.80,.887+i*.058,dz-.12,.265,.055,.228,"carrier",cut=.009)
    box(dx-.80,.892+i*.058,dz+.001,.17,.025,.012,"paper")
for k in range(6):
    x=cx+.36+k*.06; z=dz-.25-.07*math.sin(k*.7)
    rod((x,.867,z),(x+.06,.867,dz-.25-.07*math.sin((k+1)*.7)),.007,"ink",6)

setgroup("10 • CAM carrier cage")
rx=-2.105; rz=-1.01
box(rx,.55,rz-.28,.93,1.09,.046,"base")
for x in [rx-.469,rx+.469]: box(x,.565,rz,.046,1.13,.62,"rail")
for y in [.08,.44,.79,1.11]:box(rx,y,rz,.94,.045,.63,"tin")
box(rx,1.112,rz+.324,.70,.07,.019,"rail","rack")
for row in range(3):
    setgroup("11 • CAM drawers / row "+str(row+1))
    for i in range(4):
        x=rx+(i-1.5)*.216;y=[.253,.607,.951][row]
        z=rz+(.035 if (i,row)==(1,1) else 0)
        box(x,y,z,.191,.27,.54,"carrier",cut=.009)
        box(x,y,z+.275,.17,.237,.014,"dark",cut=.008)
        box(x,y+.032,z+.287,.153,.088,.012,"paper","tape"+str((i+row*2)%6))
        box(x,y-.071,z+.291,.097,.020,.020,"ink")
        for dx1 in [-.056,.056]:box(x+dx1,y+.14,z-.008,.015,.008,.394,"edge")

setgroup("12 • CLS-7 / security arch",True)
D=.04
def bezel(y,z,w,h,depth,cut,material,front=None):
    x=D;l=x-w/2;r=x+w/2;b=y-h/2;t=y+h/2
    shape([(l,b),(r,b),(r,t-cut),(r-cut,t),(l+cut,t),(l,t-cut)],z-depth/2,z+depth/2,material,front)
bezel(1.13,.063,1.53,2.26,.17,.17,"edge")
bezel(1.105,.161,1.36,2.21,.089,.148,"ink")
bezel(1.074,.211,1.242,2.148,.063,.12,"rail")
bezel(1.06,.25,1.096,2.12,.041,.092,"dark")
box(D,2.476,.046,1.29,.256,.077,"rail","validation",cut=.009)
box(D,2.204,.166,.152,.10,.045,"ink",cut=.013)
box(D,2.205,.195,.093,.058,.021,"red",cut=.009)
box(D,1.548,.286,.91,.906,.14,"edge",cut=.044)
box(D,1.55,.364,.807,.798,.035,"black",cut=.036)
box(D,1.55,.389,.728,.709,.023,"glass","cls_ui",cut=.019)
box(D-.193,.925,.304,.472,.207,.110,"edge",cut=.012)
box(D-.193,.94,.369,.35,.069,.023,"black")
box(D-.193,.918,.387,.331,.014,.028,"tin")
box(D+.299,.903,.324,.297,.300,.155,"ink",cut=.012)
for j in range(4):
    for i in range(3):box(D+.300+(i-1)*.069,.903+(j-1.5)*.054,.411,.052,.04,.027,"rail",cut=.005)
box(D,.422,.284,.822,.52,.034,"edge",cut=.025)
box(D,.452,.308,.50,.136,.021,"tin","secure")
for x in [D-.60,D+.60]:box(x,1.04,.24,.062,.285,.081,"edge",cut=.01)
box(D,.025,.275,1.48,.044,.51,"ink")
setgroup("13 • Reader / wayfinding",True)
box(D+1.01,1.37,.06,.192,.357,.07,"tin",cut=.015)
box(D+1.01,1.382,.10,.133,.275,.037,"edge",cut=.012)
for i in range(3):box(D+1.01,1.39+i*.036,.125,.082,.018,.014,"beige")
box(D+1.01,1.31,.128,.072,.020,.02,"ink")
box(-1.29,1.52,.012,.621,.44,.012,"wall","direction")
setgroup("14 • Surveillance dome",True)
rod((-1.385,2.55,.018),(-1.385,2.55,.237),.091,"edge",10)
rod((-1.385,2.64,.211),(-1.385,2.51,.211),.137,"shell",12)
rod((-1.385,2.51,.211),(-1.385,2.466,.211),.134,"dark",12,.122)
rod((-1.385,2.466,.211),(-1.385,2.39,.211),.118,"glass",12,.060)
rod((-1.385,2.39,.211),(-1.385,2.377,.211),.060,"black",12,.031)
rod((-1.385,2.434,.291),(-1.385,2.424,.318),.040,"black",10,.031)
setgroup("15 • Half-height queue partition")
box(1.76,.49,1.72,1.67,.98,.12,"wall")
box(1.76,.08,1.72,1.68,.16,.13,"base")
box(1.76,.996,1.72,1.69,.035,.15,"rail")
for x in [.937,2.58]:box(x,.49,1.72,.05,.97,.135,"tin")

scene=trimesh.Scene(base_frame="Archive_CLS")
for name,(v,f,u) in groups.items():
    m=trimesh.Trimesh(v,f,process=False)
    m.visual=TextureVisuals(uv=u,material=material)
    scene.add_geometry(m,node_name=name,geom_name=name)
OUT.parent.mkdir(parents=True,exist_ok=True)
def declare_buffer_targets(tree):
    for mesh in tree["meshes"]:
        for prim in mesh["primitives"]:
            for idx in prim["attributes"].values():
                tree["bufferViews"][tree["accessors"][idx]["bufferView"]]["target"]=34962
            tree["bufferViews"][tree["accessors"][prim["indices"]]["bufferView"]]["target"]=34963

scene.export(OUT,tree_postprocessor=declare_buffer_targets)
print(f"{OUT}: {sum(len(f) for v,f,u in groups.values()):,} triangles; {len(groups)} groups; {OUT.stat().st_size:,} bytes")
