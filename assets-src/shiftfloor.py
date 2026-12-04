"""Rebuild Wing B from scratch: python assets-src/shiftfloor.py (Pillow + NumPy).
Coordinates below are metres, Z up. Export is standard glTF, Y up. No external art.
Objects are batched by editable prop; paint, type, paperwork and wear share one atlas.
"""
import io
import json
import math
import random
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
R = random.Random(147)
N = np.random.default_rng(147)
A = Image.new("RGB", (2048, 2048), "#767970")
regions = {}
px = py = row = 0


def patch(name, w, h, color, noise=2, weather=0):
    global px, py, row
    if px + w + 4 > A.width:
        px, py, row = 0, py + row, 0
    assert py + h + 4 <= A.height
    c = np.array(list(bytes.fromhex(color)))
    g = N.normal(0, noise, (h, w))
    if weather:
        fog = Image.fromarray(N.integers(30, 218, (10, 10), dtype=np.uint8)).resize((w,h),Image.Resampling.BICUBIC)
        g += (np.asarray(fog).astype(float)-128)*weather/100
    im = Image.fromarray(np.uint8(np.clip(c + g[:,:,None], 0, 255)))
    regions[name] = (px+2,py+2,w,h)
    px += w+4
    row=max(row,h+4)
    return im


def store(name, im):
    x,y,w,h=regions[name]
    A.paste(im,(x,y))
    for k in (1,2):
        A.paste(im.crop((0,0,1,h)),(x-k,y)); A.paste(im.crop((w-1,0,w,h)),(x+w-1+k,y))
        A.paste(im.crop((0,0,w,1)),(x,y-k)); A.paste(im.crop((0,h-1,w,h)),(x,y+h-1+k))


def font(size, mono=False):
    paths = (["C:/Windows/Fonts/consola.ttf","DejaVuSansMono.ttf"] if mono else
             ["C:/Windows/Fonts/arialbd.ttf","DejaVuSans-Bold.ttf"])
    for f in paths:
        try: return ImageFont.truetype(f,size)
        except OSError: pass
    return ImageFont.load_default(size=size)


def sign(name,w,h,lines,bg="26394B",colour="#E6E5D2",logo=False):
    im=patch(name,w,h,bg,1.8,4)
    d=ImageDraw.Draw(im); d.rectangle((4,4,w-5,h-5),outline="#899393",width=1)
    left=8
    if logo:
        cx,cy,r=int(h*.50),h//2,int(h*.36)
        d.ellipse((cx-r,cy-r,cx+r,cy+r),outline=colour,width=max(2,h//34))
        d.polygon([(cx-r*.48,cy-r*.68),(cx+r*.20,cy-r*.68),(cx+r*.53,cy-r*.32),(cx+r*.53,cy+r*.68),(cx-r*.48,cy+r*.68)],fill=colour)
        for i in range(3): d.line((cx-r*.30,cy-r*.18+i*r*.24,cx+r*.33,cy-r*.18+i*r*.24),fill="#354A53",width=2)
        left=h
    for j,line in enumerate(lines):
        s=int((h-12)/len(lines)*.79); f=font(s)
        while d.textlength(line,font=f)>w-left-14:
            s-=1; f=font(s)
        d.text(((w+left-6)/2,7+(j+.50)*(h-14)/len(lines)),line,font=f,anchor="mm",fill=colour)
    for u,v in [(8,8),(w-9,h-9)]: d.ellipse((u-1,v-1,u+1,v+1),fill="#B2B3A4")
    store(name,im)


sign("halden",736,108,["HALDEN REVIEW COMPLEX"],logo=True)
sign("shift",256,104,["WING B","SHIFT FLOOR"])
sign("accuracy",300,128,["REVIEW · RECORD · RETAIN","ACCURACY MATTERS"])
sign("repair",284,108,["OUT OF SERVICE","USE PRINTER A-3"])
sign("mat",272,118,["SAFETY FIRST"],logo=True)
sign("doorid",170,75,["B-12"])
sign("dossier",156,48,["DOSSIERS"],"C6BA96","#363932")
sign("waterlabel",102,64,["FAULT","LOG 049"],"CFC6A7","#664541")
sign("traylabel",110,44,["INCOMING"],"C4C1AC","#3D453E")
for i in range(3):
    im=patch(f"screen{i}",224,154,["253A32","293943","26403E"][i],1.3,4)
    d=ImageDraw.Draw(im)
    rows=[["HALDEN   ::  TERMINAL 04","------------------------","STAFF REVIEW / WING B","OPEN QUEUE ........ 032","RECEIVED .......... 018","","B:\\SHIFT> _"],
          ["SHIFT LOG   07:40","--------------------","AWAITING OPERATOR","","B:\\> _"]][i%2]
    for j,t in enumerate(rows): d.text((11,10+j*17),t,font=font(12,True),fill=["#A2B69A","#97ACAC"][i%2])
    for j in range(0,154,3): d.line((0,j,224,j),fill=tuple(int(k*.89) for k in im.getpixel((1,j))))
    store(f"screen{i}",im)

im=patch("clock",188,188,"CDCBB8",2,3); d=ImageDraw.Draw(im)
for i in range(60):
    a=i*math.tau/60; s,c=math.sin(a),-math.cos(a); r=78 if i%5==0 else 84
    d.line((94+s*r,94+c*r,94+s*87,94+c*87),fill="#353933",width=3 if not i%5 else 1)
for i in range(1,13):
    a=i*math.tau/12
    d.text((94+66*math.sin(a),94-66*math.cos(a)),str(i),font=font(17),fill="#393D34",anchor="mm")
d.line((55,108,94,94,129,53),fill="#30352E",width=5); d.ellipse((90,90,98,98),fill="#41463C"); store("clock",im)
im=patch("notice",132,174,"C5C3AE",2,2); d=ImageDraw.Draw(im)
d.text((9,9),"HALDEN / B",font=font(17),fill="#515850")
d.line((10,34,120,34), fill="#797C71",width=2)
for j in range(15): d.line((10,47+j*6,R.randint(62,121),47+j*6),fill="#98988A",width=1)
store("notice",im)
pal={"wall":"C4C8BB","lower":"808A7E","trim":"657166","base":"3C4642","floor":"929486","joint":"757A70","edge":"555F58",
     "cab":"7A8177","drawer":"8F9386","desk":"A09E8E","oak":"847E67","case":"CABFA6","bezel":"686C61","bone":"D6CFB9",
     "ink":"323B38","void":"252D2B","silver":"A1A69B","blue":"34485A","seat":"35495B","back":"33404A","paper":"D9D5C2",
     "file":"B6AB8B","file2":"A89C7F","cork":"827961","pot":"746956","leaf":"817950","dry":"9B8962",
     "water":"7FA0A0","waterrim":"A1BAB5","puddle":"858F87","red":"873E3E","green":"8CAD88","partition":"798381","door":"69756F"}
pal.update(floor1="96988A",floor2="8E9183",floor3="949689",lamp="E3E8D9")
for name,c in pal.items():
    w,h=(180,216) if name in ("wall","lower","desk","partition") or name.startswith("floor") else (45,45)
    im=patch(name,w,h,c,3 if w>100 else 1.8,5 if w>100 else 3)
    if name in ("wall","lower","floor","desk"):
        d=ImageDraw.Draw(im)
        for i in range(24):
            x,y=R.randrange(w),R.randrange(h); p=im.getpixel((x,y))
            d.line((x,y,x+R.randrange(1,10),y+R.randrange(-1,2)),fill=tuple(max(0,v-R.randint(4,12)) for v in p))
    store(name,im)

parts={}; active=None
def group(name):
    global active
    active=parts.setdefault(name,[[],[],[],[]])


def face(points,mat,uv=None):
    p=np.asarray(points,dtype=float); n=np.cross(p[1]-p[0],p[2]-p[0]); length=np.linalg.norm(n)
    if length<1.e-9: return
    n/=length
    if uv is None:
        uv=[(0,1),(1,1),(1,0),(0,0)] if len(p)==4 else [(0.5+.49*math.cos(i*math.tau/len(p)),.5+.49*math.sin(i*math.tau/len(p))) for i in range(len(p))]
    x,y,w,h=regions[mat]; vp,vn,vt,ix=active; k=len(vp)
    for (a,b,c),(u,v) in zip(points,uv):
        vp.append((a,c,-b)); vn.append((n[0],n[2],-n[1])); vt.append(((x+1+u*(w-2))/2048,(y+1+v*(h-2))/2048))
    for i in range(1,len(p)-1): ix.extend((k,k+i,k+i+1))


def box(x,y,z,w,l,h,m,b=0,rot=0):
    # Origin is the centre in XY, the underside in Z.
    W,L=w/2,l/2
    if b:
        b=min(b,W*.44,L*.44,h*.40)
        profile=[(-W+b,-L),(W-b,-L),(W,-L+b),(W,L-b),(W-b,L),(-W+b,L),(-W,L-b),(-W,-L+b)]
    else: profile=[(-W,-L),(W,-L),(W,L),(-W,L)]
    def ring(dz,shrink):
        return [(x+u*(1-shrink/W)*math.cos(rot)-v*(1-shrink/L)*math.sin(rot),y+u*(1-shrink/W)*math.sin(rot)+v*(1-shrink/L)*math.cos(rot),z+dz) for u,v in profile]
    rings=[ring(0,b*.48),ring(b*.48,0),ring(h-b*.48,0),ring(h,b*.48)] if b else [ring(0,0),ring(h,0)]
    for a,c in zip(rings,rings[1:]):
        for i in range(len(a)): j=(i+1)%len(a);face([a[i],a[j],c[j],c[i]],m)
    face(rings[0][::-1],m); face(rings[-1],m)


def rod(a,b,r,mat,sides=8,r2=None):
    a,b=np.array(a),np.array(b); axis=b-a;axis=axis/np.linalg.norm(axis)
    u=np.cross(axis,(0,0,1) if abs(axis[2])<.9 else (0,1,0));u/=np.linalg.norm(u)
    v=np.cross(axis,u)
    circ=[u*math.cos(t*math.tau/sides)+v*math.sin(t*math.tau/sides) for t in range(sides)]
    p=[a+r*c for c in circ]; q=[b+(r if r2 is None else r2)*c for c in circ]
    for i in range(sides): j=(i+1)%sides;face([p[i],p[j],q[j],q[i]],mat)
    face(p[::-1],mat);face(q,mat)


def wire(points,r=.009,mat="ink"):
    for a,b in zip(points,points[1:]): rod(a,b,r,mat,5)


def plaque(x,y,z,w,h,m,side=False):
    def p(u,v): return (x if side else x+u,y-u if side else y,z+v)
    face([p(-w/2,-h/2),p(w/2,-h/2),p(w/2,h/2),p(-w/2,h/2)],m)


def horizontal(x,y,z,w,l,mat,angle=0):
    face([(x+u*math.cos(angle)-v*math.sin(angle),y+v*math.cos(angle)+u*math.sin(angle),z) for u,v in [(-w/2,-l/2),(w/2,-l/2),(w/2,l/2),(-w/2,l/2)]],mat)


group("01 | Linoleum and exposed slab")
box(0,0,-.17,8,5.6,.165,"base",.04)
for i in range(16):
    for j in range(11):
        x,y=-4+i*.5,-2.8+j*5.6/11
        horizontal(x+.25,y+2.8/11,0,.495,5.6/11-.005,["floor","floor1","floor2","floor3"][(i*71+j*53+i*j)%4],math.pi*R.randrange(2))
group("02 | North wall and rail")
box(0,2.86,0,8.15,.12,3.10,"wall")
for i in range(10):
    x=-4+(i+.5)*.8
    box(x,2.791,1.01,.795,.025,2.06,"wall")
    box(x,2.774,.09,.794,.038,.92,"lower")
box(0,2.748,1.01,8,.08,.063,"trim");box(0,2.745,0,8,.09,.13,"base")
box(0,2.825,3.07,8.12,.19,.075,"edge")
group("03 | East wall and dado")
box(4.06,.02,0,.12,5.76,3.10,"wall")
for i in range(7):
    y=-2.8+(i+.5)*.8
    box(3.995,y,1.01,.022,.795,2.06,"wall");box(3.981,y,.09,.04,.795,.92,"lower")
box(3.95,.00,1.01,.085,5.60,.063,"trim");box(3.95,0,0,.09,5.6,.13,"base")
box(4.025,.00,3.07,.19,5.76,.075,"edge")
group("04 | Administrative signage")
for x,z,w,h,m in [(-.68,2.46,3.28,.51,"halden"),(-.83,1.84,1.09,.46,"shift"),(-2.87,1.71,1.30,.56,"accuracy")]:
    box(x,2.735,z-h/2,w+.033,.055,h+.033,"base",.011)
    plaque(x,2.705,z+.015,w,h,m)
horizontal(-.73,-.84,.005,1.37,.68,"mat",-.09)
group("05 | Analogue wall clock")
cx,cy,cz=-3.43,2.71,2.46
rod((cx,cy+.02,cz),(cx,cy-.075,cz),.26,"ink",32)
p=[]; uv=[]
for i in range(48):
    a=math.tau*i/48;u,v=math.cos(a),math.sin(a)
    p.append((cx+u*.234,cy-.076,cz+v*.234));uv.append((.5+.5*u,.5-.5*v))
face(p,"clock",uv)
group("06 | B12 door and closer")
yd=.72
box(3.93,yd,0,.14,1.21,2.31,"base");box(3.843,yd,.025,.05,1.064,2.19,"door",.014)
box(3.809,yd+.29,.86,.025,.17,.24,"silver",.014);box(3.77,yd+.225,1.005,.074,.18,.034,"ink",.01)
box(3.81,yd+.30,1.39,.039,.155,.62,"base");box(3.786,yd+.30,1.42,.012,.104,.56,"back")
plaque(3.81,yd-.16,1.63,.37,.17,"doorid",True)
box(3.80,yd+.17,2.09,.10,.39,.066,"edge",.01)
group("07 | Pinboard and shift circulars")
box(3.94,1.98,1.31,.10,1.25,.78,"edge",.02);box(3.875,1.98,1.35,.04,1.16,.70,"cork")
for i,(y,z,w,h) in enumerate([(2.32,1.82,.21,.27),(2.05,1.72,.23,.30),(1.72,1.81,.21,.26),(2.26,1.53,.20,.18),(1.80,1.53,.16,.17)]):
    plaque(3.850-i*.0005,y,z,w,h,"notice",True);box(3.842,y,z+h*.38,.015,.021,.022,"red")
group("08 | Copier service notice")
box(3.957,-1.64,1.38,.07,1.03,.43,"base");plaque(3.92,-1.64,1.598,1.00,.40,"repair",True)
group("09 | Shielded fluorescent strip")
box(2.36,2.707,2.67,1.66,.114,.135,"edge",.016)
box(2.36,2.62,2.69,1.57,.097,.083,"bone",.013)
rod((1.62,2.566,2.729),(3.10,2.566,2.729),.037,"lamp",10)
for xx in (1.60,1.96,2.36,2.76,3.12):box(xx,2.566,2.684,.011,.087,.09,"silver")


def stack(x,y,z,count=5):
    for i in range(count):
        box(x+R.uniform(-.015,.015),y+R.uniform(-.018,.018),z+i*.017,.25,.32,.017,"file" if i%3==0 else "paper",rot=R.uniform(-.085,.085))
    horizontal(x,y,z+count*.017+.002,.213,.28,"notice",.027)


def drawers(x,y,width,height=.7):
    box(x,y,.035,width,.65,height-.035,"cab",.019)
    for i in range(3):
        z=.09+i*.194;box(x,y-.332,z,width-.049,.032,.18,"drawer",.008)
        box(x,y-.358,z+.12,width*.32,.037,.020,"ink",.005)


def monitor(x,y,z,idx):
    box(x,y,z,.39,.34,.048,"bezel",.019);box(x,y,z+.045,.235,.20,.077,"case",.014)
    front=y-.235
    def ring(yy,w,h,base):
        return [(x-w/2,yy,base),(x+w/2,yy,base),(x+w/2,yy,base+h),(x-w/2,yy,base+h)]
    rings=[ring(front,.57,.438,z+.12),ring(front+.095,.59,.45,z+.112),ring(front+.25,.53,.408,z+.137),ring(front+.49,.36,.30,z+.174)]
    face(rings[0],"case");face(rings[-1][::-1],"bezel")
    for p,q in zip(rings,rings[1:]):
        for k in range(4):j=(k+1)%4;face([p[k],q[k],q[j],p[j]],"case")
    box(x,front-.009,z+.176,.495,.026,.338,"bezel",.016)
    plaque(x,front-.024,z+.346,.455,.299,f"screen{idx}")
    box(x+.216,front-.014,z+.139,.042,.026,.018,"green",.004)
    for j in range(9): box(x+.261,y+j*.014-.034,z+.305,.008,.007,.123,"bezel")
    box(x,y-.50,z,.51,.187,.028,"case",.013)
    for row in range(4):
        for col in range(14):
            if row==0 and 3<=col<=8:continue
            box(x+(col-6.5)*.033,y-.50+(row-1.5)*.037,z+.028,.027,.028,.009,"bone")
    box(x-.023,y-.555,z+.027,.194,.028,.013,"bone")
    box(x+.40,y-.485,z,.095,.135,.041,"bezel",.018)
    wire([(x+.40,y-.42,z+.016),(x+.44,y-.26,z+.012),(x+.43,y+.063,z+.007),(x+.29,y+.13,z+.006)])


def basket(x,y,z):
    box(x,y,z,.38,.35,.027,"ink")
    for i in range(6):
        box(x+R.uniform(-.009,.009),y,z+.029+i*.027,.35,.31,.023,"file" if i%2 else "file2",rot=R.uniform(-.025,.025))
    for dz in (.03,.105,.226):
        for dy in (-.18,.18):box(x,y+dy,z+dz,.4,.011,.012,"ink")
        for dx in (-.197,.197):box(x+dx,y,z+dz,.011,.36,.012,"ink")
    for dx in (-.195,0,.195):
        for dy in (-.179,.179):box(x+dx,y+dy,z,.010,.010,.23,"ink")
    plaque(x,y-.187,z+.115,.29,.098,"dossier")


def chair(x,y,zrot):
    def pt(dx,dy,z):
        return (x+dx*math.cos(zrot)-dy*math.sin(zrot),y+dx*math.sin(zrot)+dy*math.cos(zrot),z)
    def c(dx,dy,z,w,l,h,m,b):box(*pt(dx,dy,z),w,l,h,m,b,zrot)
    rod(pt(0,0,.12),pt(0,0,.46),.055,"ink")
    for i in range(5):
        a=i*math.tau/5;u,v=math.sin(a),math.cos(a)
        rod(pt(0,0,.19),pt(.33*u,.33*v,.089),.029,"base",6,.023)
        rod(pt(.33*u-.026*v,.33*v+.026*u,.068),pt(.33*u+.026*v,.33*v-.026*u,.068),.053,"ink",10)
    c(0,0,.435,.50,.49,.088,"seat",.037);c(0,-.20,.49,.082,.07,.29,"ink",.012)
    c(0,-.238,.64,.49,.088,.32,"back",.037);c(0,-.190,.65,.455,.040,.292,"seat",.023)
    for dx in (-.265,.265):
        c(dx,0,.50,.032,.051,.13,"ink",.008);c(dx,.022,.62,.055,.215,.035,"ink",.012)


for i,(x,y) in enumerate([(-2.45,1.65),(1.01,1.40)]):
    group(f"{11+i*10} | Desk {i+1} and divider")
    box(x,y,.739,2.36,.98,.061,"desk",.017)
    box(x,y-.485,.738,2.32,.026,.022,"oak")
    box(x-1.085,y,.037,.073,.83,.705,"cab",.01);drawers(x+.86,y,.49)
    box(x,y+.36,.26,2.1,.035,.43,"cab")
    box(x,y+.49,.8,2.31,.064,.38,"partition",.015);box(x,y+.49,1.171,2.32,.078,.024,"edge",.006)
    for dx in (-1.145,1.145):box(x+dx,y+.49,.8,.026,.078,.39,"edge")
    group(f"{12+i*10} | CRT keyboard and wired mouse");monitor(x-.11,y+.08,.8,i)
    group(f"{13+i*10} | Paperwork and carrier");basket(x+.86,y+.18,.8);stack(x+.67,y-.29,.8,2)
    group(f"{14+i*10} | Five caster task chair");chair(x+.025,y-1.03,(-.17,.23)[i])
    group(f"{15+i*10} | Desk cable loom")
    wire([(x-.14,y+.27,.83),(x-.26,y+.49,.76),(x-.22,y+.53,.26),(x-.29,y+.48,.028),(x+.33,y+.35,.017),(x+.72,y+.47,.019),(x+.84,y+.34,.06)])
group("16 | Dispatch radio and handset")
x,y,z=-3.26,1.55,.8
box(x,y,z,.385,.235,.145,"ink",.026);plaque(x-.05,y-.12,z+.095,.195,.065,"screen2")
for j in range(6):box(x+.119,y-.12,z+.035+j*.014,.075,.009,.005,"bezel")
for dx in (-.13,.13):rod((x+dx,y-.016,z+.144),(x+dx,y-.016,z+.168),.022,"bezel")
wire([(x+.14,y+.081,z+.14),(x+.225,y+.14,z+.51)],.008,"silver")
box(x-.19,y-.21,z,.077,.20,.044,"ink",.017)
wire([(x-.18,y-.30,z+.018),(x-.23,y-.34,z+.009),(x-.27,y-.28,z+.009),(x-.24,y-.09,z+.047)])
group("17 | West-side binders")
box(-3.17,2.47,.035,1.10,.33,.514,"cab",.012)
box(-3.17,2.47,.54,1.14,.36,.067,"cab")
for i in range(6):
    x=-3.62+i*.14
    box(x,2.465,.61,.116,.27,.39+(.026 if i%2 else 0),["blue","cab","file"][i%3],.007)
    plaque(x,2.327,.865,.077,.148,"notice")
    rod((x,2.327,.689),(x,2.319,.689),.019,"ink",10)
group("26 | Ceramic mug")
x,y,z=.27,1.16,.8
rod((x,y,z),(x,y,z+.104),.046,"blue",12,.052)
rod((x,y,z+.104),(x,y,z+.1055),.041,"void",12)
wire([(x+.044,y,z+.086),(x+.079,y,z+.084),(x+.083,y,z+.041),(x+.044,y,z+.032)],.009,"blue")
group("27 | Dead plant")
x,y,z=1.46,1.70,.8
rod((x,y,z),(x,y,z+.215),.096,"pot",12,.145);rod((x,y,z+.196),(x,y,z+.23),.152,"pot",12)
rod((x,y,z+.229),(x,y,z+.233),.134,"void",12)
for i in range(15):
    a=i*2.39; dz=R.uniform(.22,.58);rad=R.uniform(.069,.199);u,v=math.cos(a),math.sin(a)
    start=(x+R.uniform(-.048,.048),y+R.uniform(-.048,.048),z+.23)
    mid=(x+rad*u*.47,y+rad*v*.47,z+.23+dz*.73);tip=(x+rad*u,y+rad*v,z+.23+dz)
    wire([start,mid,tip],.006,"pot")
    for k in (0,1):
        p=np.array(mid if k else tip);sg=(-1 if i%2 else 1);offs=np.array([.048*u+.044*v*sg,.048*v-.044*u*sg,.011]);w=np.array([-.019*v,.019*u,0])
        leaf=[p,p+offs*.6+w*1.3,p+offs*2.2+(0,0,-.077),p+offs*.6-w*1.3]
        face(leaf,"dry" if i%3 else "leaf");face(leaf[::-1],"leaf")
group("28 | Duty officer handheld")
x,y,z=1.47,1.12,.8
box(x,y,z,.082,.060,.16,"ink",.010)
rod((x-.024,y,z+.155),(x-.035,y,z+.30),.007,"ink",6)
rod((x+.022,y,z+.158),(x+.022,y,z+.174),.009,"bezel")
for j in range(6):box(x,y-.033,z+.032+j*.013,.055,.006,.004,"bezel")
group("30 | Leaking dispenser and tagged taps")
x,y=-.64,2.22
box(x,y,.018,.47,.45,.90,"case",.031);box(x,y-.226,.22,.33,.017,.49,"bezel",.012)
box(x,y-.24,.51,.29,.025,.18,"void");box(x,y-.26,.424,.32,.12,.038,"ink",.012)
for dx,m in [(-.082,"red"),(.082,"blue")]:
    box(x+dx,y-.259,.634,.052,.079,.049,m,.009);rod((x+dx,y-.29,.64),(x+dx,y-.29,.584),.014,"silver")
plaque(x+.115,y-.24,.817,.145,.084,"waterlabel")
for za,zb,ra,rb,m in [(.92,.98,.085,.09,"waterrim"),(.98,1.08,.09,.188,"water"),(1.08,1.37,.188,.19,"water"),(1.37,1.43,.19,.15,"water")]:
    rod((x,y,za),(x,y,zb),ra,m,16,rb)
for zz in (1.095,1.14,1.33,1.37):rod((x,y,zz),(x,y,zz+.017),.194,"waterrim",16)
pts=[];n=20
for i in range(n):
    a=i*math.tau/n;r=R.uniform(.75,1);pts.append((x+.41*r*math.cos(a),y-.24+.32*r*math.sin(a),.004))
for i in range(n):face([(x,y-.24,.004),pts[i],pts[(i+1)%n]],"puddle")
for i in range(7):
    angle=R.random()*6.28;xx=x+.27*math.cos(angle); yy=y-.30+.20*math.sin(angle)
    box(xx,yy,.006,.035,.072,.013,"waterrim",rot=angle)
group("40 | Copier pedestal")
x,y=3.29,-1.66
box(x,y,.028,1.09,.75,.70,"cab",.018);box(x,y,.72,1.18,.81,.065,"desk",.014)
for i in (-1,1):
    box(x+i*.255,y-.382,.093,.494,.032,.60,"drawer",.008);box(x+i*.072,y-.405,.543,.025,.039,.092,"ink")
group("41 | Offline laser printer")
z=.785
box(x,y,z,.74,.57,.10,"bezel",.026);box(x,y,z+.095,.73,.55,.215,"case",.028)
box(x,y+.011,z+.298,.752,.55,.12,"bone",.028);box(x,y+.055,z+.418,.54,.36,.032,"bezel",.009)
box(x,y+.065,z+.444,.47,.285,.017,"back",.006)
box(x-.035,y-.286,z+.117,.49,.021,.13,"void");box(x-.036,y-.345,z+.081,.49,.26,.028,"bezel",.011)
box(x-.037,y-.354,z+.108,.34,.238,.018,"paper",rot=.027)
box(x+.278,y-.197,z+.416,.105,.092,.011,"blue",.004)
for j in range(7):box(x+.36,y-.08+j*.034,z+.16,.021,.017,.093,"bezel")
group("42 | Wastepaper bin")
x,y=-3.57,.96
rod((x,y,.006),(x,y,.297),.098,"base",9,.129);rod((x,y,.293),(x,y,.31),.133,"edge",9)
rod((x,y,.310),(x,y,.311),.113,"void",9)


def export():
    payload=bytearray();views=[];access=[]; meshes=[];nodes=[]
    def view(data,target=None):
        while len(payload)%4:payload.append(0)
        entry={"buffer":0,"byteOffset":len(payload),"byteLength":len(data)}
        if target:entry["target"]=target
        views.append(entry);payload.extend(data);return len(views)-1
    def acc(data,dtype,kind,typ,target,bounds=False):
        arr=np.array(data,dtype=dtype)
        entry={"bufferView":view(arr.tobytes(),target),"type":kind,"componentType":typ,"count":len(arr)}
        if bounds:entry.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        access.append(entry);return len(access)-1
    for name,(vp,vn,vt,ix) in parts.items():
        prim={"attributes":{"POSITION":acc(vp,"<f4","VEC3",5126,34962,True),"NORMAL":acc(vn,"<f4","VEC3",5126,34962),"TEXCOORD_0":acc(vt,"<f4","VEC2",5126,34962)},"indices":acc(ix,"<u2","SCALAR",5123,34963),"material":0}
        assert len(vp)<65536
        nodes.append({"name":name,"mesh":len(meshes)});meshes.append({"name":name,"primitives":[prim]})
    buf=io.BytesIO();A.save(buf,format="JPEG",quality=88,subsampling=0,optimize=True)
    imageview=view(buf.getvalue())
    model={"asset":{"version":"2.0","generator":"Halden Shift Floor / procedural set dressing"},"scene":0,"scenes":[{"name":"Wing B – Shift Floor","nodes":list(range(len(nodes)))}],"nodes":nodes,"meshes":meshes,"buffers":[{"byteLength":len(payload)}],"bufferViews":views,"accessors":access,"materials":[{"name":"Halden institutional surfaces","pbrMetallicRoughness":{"baseColorTexture":{"index":0},"metallicFactor":0,"roughnessFactor":.91}}],"images":[{"name":"Wing B signage, surfaces and stationery","bufferView":imageview,"mimeType":"image/jpeg"}],"textures":[{"source":0}]}
    text=json.dumps(model,separators=(",",":")).encode()
    text+=b" "*(-len(text)%4);payload.extend(b"\0"*(-len(payload)%4))
    data=struct.pack("<4sII",b"glTF",2,28+len(text)+len(payload))+struct.pack("<I4s",len(text),b"JSON")+text+struct.pack("<I4s",len(payload),b"BIN\0")+payload
    out=ROOT/"assets/models/shiftfloor.glb";out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(data)
    print(f"{out.name}: {sum(len(p[3])//3 for p in parts.values())} triangles, {len(parts)} meshes, {len(data):,} bytes")


if __name__=="__main__":export()
