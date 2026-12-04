"""Rebuild original pixel cels and review board: python tools/night_cast.py."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/night/cast"
NAMES = ("analyst", "clara", "elliot", "owen")
# Cluster ramps: hair (base,light), skin (deep, shade, main, light),
# fabric (shadow, body, light). Shadow temperatures change with the material.
RAMPS = [
    "303744 545564 704e50 9b6860 c58a72 e6b192 2f494b 4e706a 80a098",
    "342f34 5c4e50 846264 ab827b d0aaa0 e6c9b3 574653 846675 aa8290",
    "272d31 465052 694e45 94705b b88e70 d3ad88 2a3c50 40596c 668295",
    "393735 655748 7d6155 a2826c c8ab8a e3c9a7 697a7a a0aeaa d0d4c6",
]
INK, PAPER, BRASS = "#202a32", "#d9d8bf", "#cc9e68"
PANTS, PLEAT, SHOE = "#45505a", "#65717a", "#252c33"


class Ink:
    def __init__(self, size):
        self.im = Image.new("RGBA", size)
        self.d = ImageDraw.Draw(self.im)
        self.dx = self.dy = 0

    def pts(self, seq):
        return [(x + self.dx, y + self.dy) for x, y in zip(seq[::2], seq[1::2])]

    def p(self, col, *seq):
        self.d.polygon(self.pts(seq), fill=col)

    def l(self, col, *seq, w=1):
        self.d.line(self.pts(seq), fill=col, width=w)

    def r(self, col, x, y, x1, y1):
        self.d.rectangle(self.pts((x,y,x1,y1)), fill=col)


# Front and rear heads are deliberately drawn in clusters (not ellipses).
# Each map shares the same position of the nape so heads can pivot at the neck.
FRONT = [
    ["..hhHHhh..", ".hHHhhHhh.", "hhHHhhhsSh", "hhhssSSSSh", ".hHSSlSSSH", ".hinnSnnSi", "..sSSSlSS.", "...sSSsS..", "....ssS..."],
    ["...hhHhh..", "..hHhhHHh.", ".hHHhssHHh", ".hHssllsHh", ".hSSSllShh", ".hnsslnshh", "..SSlSsShh", "...sSSs.hh", "....ss..h."],
    ["...hhHHh..", ".hhHHHhHh.", ".hHhhhsHHh", ".hhSSlllSh", ".hssSllSSh", ".hsnSlsnSs", "..sSllSSs.", "..ssSsSss.", "...sssss.."],
    ["...hHh.H..", ".hHHhHHhh.", "hHhHHhHhh.", ".hhSSlSSSh", ".hSSllSSSh", "..ssSlsnss", "..nsSllSs.", "...SSsss..", "....sss..."],
]
SIDE = [
    ["...HHhh...", "..HhhHHh..", ".HHhhhHhh.", ".hhhhssSh.", ".hhHsSSSh.", "..hHssnnn.", "...hsslSSS", "....sssss.", ".....ssS.."],
    ["...hhhH...", "..hhHHhH..", ".hhhHhHhh.", ".hhhhhssS.", "hhhhhSllS.", "hHh.hhSnS.", "hhh..sSlSS", ".h...sSSS.", "......ss.."],
    ["..hhHHhh..", ".hHHHHhHh.", ".hhhhhsSh.", ".hhhssSSS.", ".hhHssSlS.", "..hHsSSnS.", "...ssSSlSS", "....ssSsS.", "....sssss."],
    ["....Hh.H..", "..hHHHHHh.", ".hHhhHhhHh", ".hhhhhssS.", "..hhHslSS.", "...HssSSS.", "...ssSSnSs", "....sSsSS.", ".....ssss."],
]
BACK = [
    ["..hhHHhh..",".hHHhhHhh.","hHHHhhHhhh","hhHhhhhhHh",".HHhhhhhhh",".hhhhhhhHh","..hhhhhhh.","...hhssh..","....sss..."],
    ["...hhHhh..","..hHhhHHh.",".hHHhhhHhh",".hHHhhHhhh",".hhHhhHhhh",".hhhHHhhhh","..hhHhhHh.","...hhhhhh.","....shhh.."],
    ["...hhHHh..",".hhHHHhHh.",".hHhhHHHHh",".hhhHhhhhh",".hhhHhhhhh",".shhhhhhhS","..shhhhhS.","...sshhs..","....sss..."],
    ["...hHh.H..",".hHHhHHhh.","hHhHHhHhh.",".hhhHhhhhh",".hhhhhHhhh","..hhhHhhhS","..shhhhhh.","...shhhh..","....sss..."],
]


def sprite(k,row,phase,mode):
    a = Ink((24,32))
    h,H,d,s,S,L,f,F,G = ["#"+x for x in RAMPS[k].split()]
    side, back = row in (1,2), row == 3
    walk, work = mode == "walk", mode == "work"
    weight = [0,1,0,-1][phase] if walk else 0
    lean = [0,1,1,0][phase] if work else 0
    # Feet end at the same floor line in every cel. A planted foot and a lifted
    # trailing foot alternate; side walk changes stride along the travel axis.
    for j in range(2):
        x = (10+j*3) if side else (8+j*6)
        stride = ([-3,0,3,1][phase] * (1 if j else -1)) if walk and side else 0
        lift = (2 if (phase//2 == j) else 0) if walk else 0
        end = x+stride+(weight if not side and j else 0)
        a.p(PANTS if j == 0 else "#42515a",x-1,19,x+3,19,end+2,29-lift,end-1,29-lift)
        a.l(PLEAT,x,23,end,26-lift)
        a.l("#47555e",end-1,28-lift,end+1,28-lift)
        toe = end+(3 if side else 2)
        a.p(SHOE,end-1,28-lift,end+1,28-lift,toe+1,30-lift,toe+1,31-lift,end-2,31-lift)
        a.l("#63706d",end,30-lift,toe,30-lift)
    a.dy = -1 if walk and phase in (1,3) else 0
    a.dx = 1 if k==3 and side else 0
    # Four patterned cuts: boxy rain cape, long slim cardigan, broad work
    # jacket with ribbed hem, asymmetrically tucked rolled-sleeve shirt.
    bodies = [
        (7,11,14,10,17,13,18,19,17,23,6,23,5,21),
        (8,11,13,10,16,13,15,17,17,24,7,24,7,19),
        (6,11,14,10,18,12,18,20,16,22,6,22,5,19),
        (7,11,14,10,17,12,17,18,15,22,10,21,7,22,6,18),
    ]
    a.p(f,*bodies[k])
    a.p(F,7,12,13,11,16,13,15,18,15,21,8,21,7,18)
    if k==1:
        a.p("#4d4856",8,22,15,22,16,25,7,25)
        a.l("#776674",8,23,11,23)
    if k==2:
        a.p(F,5,12,8,11,10,12,9,15,4,16)
        a.l(G,5,12,8,11)
    if back:
        a.p(G,7,12,13,11,16,13,14,14,8,14)
        a.l(f,8,15,14,15)
        if k==0: a.l(BRASS,7,13,14,20)
        if k==3: a.l(G,10,15,9,19,11,19)
    else:
        center = 14 if side else 12
        a.p(PAPER if k in (1,3) else "#82908c",center-3,11,center+2,11,center+1,18,center,20)
        a.p(G,7,12,center-2,11,center,16,center-3,14,center-4,15)
        if k==0:
            a.l("#bb9063",center+2,12,8,21,w=2)
            a.r("#6e5247",6,19,10,23)
            a.l(BRASS,6,20,9,20)
        if k==1:
            a.l(f,center-2,14,center,22)
            a.l(INK,center,13,center+1,17)
            a.r(PAPER,center,17,center+2,19)
        if k==2:
            a.l(INK,center-2,14,center-1,21)
            a.l(G,7,15,10,15)
            a.r(PAPER,center+1,16,center+3,18)
        if k==3:
            a.l("#385166",center-3,12,center,17,center+2,13)
            a.r("#465f76",center-1,17,center+1,19)
    # Arm swings and purposeful prop poses, even in the spine/back row.
    for j in (0,1):
        x = (9+j*5) if side else (6+j*11)
        if side and not j: continue
        y = 18 + (([0,2,0,-2][phase] * (1 if j else -1)) if walk else 0)
        if not walk and not work and phase==2: y-=1
        ex = x + (weight * (1 if j else -1) if side else 0)
        if work and (j or k==1):
            ex = ((18 if side else 12) + (1 if side else -1)*lean) if j else 10
            y = [17,15,14,16][phase] if k!=3 else [18,15,12,16][phase]
        a.l(f,x,13,x+(1 if j else -1),17,ex,y,w=4)
        a.l(G,x,13,x+(1 if j else -1),16,w=2)
        if k==3:
            a.l(PAPER,x-1,16,x+1,16)
            a.l(s,x,17,ex,y+1,w=2)
        a.r(s,ex-1,y,ex+1,y+2)
        a.l(L,ex,y,ex+1,y)
        if j and work:
            if k==0:
                a.p("#3c5156",ex-3,y-2,ex+1,y-3,ex+2,y,ex-2,y+2)
                a.l(PAPER,ex-3,y-1,ex,y-2)
            if k==1: a.l("#c9bcb0",ex-1,y+1,ex+1,y+1)
            if k==2: a.l(L,ex+1,y,ex+2+(phase%2),y-1)
            if k==3:
                a.r("#926a4e",ex+1,y-2,ex+3,y+1)
                a.l(PAPER,ex,y-3,ex+4,y-3)
    # Idle eyes, breathing and a one-pixel head turn. All gestures return.
    a.dx += int((work or mode=="idle") and phase==3) + (1 if k==3 and side else 0)
    a.dy += int(mode=="idle" and phase==1)
    grid = (BACK if back else SIDE if side else FRONT)[k]
    px = {"h":h,"H":H,"s":s,"S":S,"l":L,"i":"#8ca8aa","n":d if mode=="idle" and phase==2 else INK}
    for yy,line in enumerate(grid):
        for xx,c in enumerate(line):
            if c in px: a.r(px[c],xx+7,yy+3,xx+7,yy+3)
    return a.im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if row==1 else a.im


def portrait(k,e):
    a=Ink((64,64))
    h,H,d,s,S,L,f,F,G = ["#"+x for x in RAMPS[k].split()]
    # Shoulders and collars, composed separately so the four head/neck
    # rhythms differ: compact, upright, squared, listing to the left.
    cuts=[
        (0,63,1,54,10,49,21,46,23,42,37,42,41,46,53,49,62,54,64,63),
        (3,64,6,55,14,52,22,49,26,45,38,44,41,49,52,53,59,57,62,64),
        (0,64,1,54,6,49,20,45,23,41,39,41,44,45,57,48,63,54,64,64),
        (0,64,1,56,11,51,17,48,21,43,35,43,40,47,51,49,58,51,63,58,64,64),
    ]
    a.p(f,*cuts[k]); a.p(F,2,63,5,55,15,51,23,48,36,47,46,50,53,54,54,64)
    a.p(G,5,55,16,50,20,50,14,53,8,54,5,59)
    a.p(s,22,38,37,34,40,48,34,57,29,60,21,50)
    a.p(d,22,37,37,32,36,43,30,50,24,51)
    if k==0:
        a.p(G,11,49,22,44,25,48,34,55,41,47,46,50,38,60,24,60)
        a.p(f,14,49,23,48,33,56,26,56,29,60,20,54)
        a.l(BRASS,45,50,31,64,w=3)
        a.r("#687974",35,57,39,59)
    elif k==1:
        a.p(PAPER,22,46,29,54,39,46,42,48,37,64,27,64)
        a.p("#9ea99d",23,47,29,54,26,52,24,55)
        a.p(G,21,47,25,52,27,64,24,64,21,52,17,54)
        a.l("#475761",25,52,30,63,36,55)
    elif k==2:
        a.p("#838981",23,45,31,53,39,44,43,47,36,64,27,64)
        a.p(G,23,42,25,47,30,59,21,51,12,51,17,46)
        a.p(f,40,43,47,47,50,53,42,51,34,60)
        a.l("#425566",25,51,29,63,w=2)
        a.l(G,8,57,17,56)
        a.r(PAPER,44,57,50,62); a.l("#638083",45,59,49,59)
    else:
        a.p(PAPER,18,45,27,53,35,45,41,47,36,56,33,53,26,61)
        a.p(G,18,46,26,53,22,58,15,50)
        a.l("#3e5768",21,55,25,62,28,64,w=2)
        a.l("#3e5768",36,54,31,63,w=2)
        a.l("#778885",40,59,47,58)
    # Likeness: custom jaw, hair masses, eye positions and nose lengths.
    a.dy = (0,-1,1)[e]
    a.dx = (0,0,-1)[e]
    jaw=[
        (13,19,19,10,31,7,42,10,48,17,48,31,41,38,36,43,28,44,20,40,16,34),
        (17,17,24,9,36,8,44,15,46,25,41,34,37,41,31,46,26,45,21,39,18,32,16,27),
        (14,19,20,10,34,6,43,11,48,20,45,32,42,40,34,45,24,44,18,38,16,29),
        (13,18,20,10,33,7,40,11,44,20,42,33,35,41,27,44,21,40,17,36,14,28),
    ]
    if k==1:
        a.p(h,38,22,45,25,49,29,50,36,47,41,41,42,37,38)
        a.l(H,43,29,46,31,47,35)
    a.p(d,*jaw[k])
    # Mirror the orientation of Elliot's three-quarter planes.
    a.p(S,17,17,25,11,36,11,41,17,40,25,36,31,35,38,30,42,25,41,20,36,17,29)
    a.p(L,18,18,25,13,34,13,36,17,34,22,29,21,25,22,19,21)
    a.p(s,34,23,41,19,42,26,37,32,35,37,32,36,33,30)
    a.p(L,17,28,21,27,23,29,21,32,18,32)
    a.p(L,28,29,32,27,36,26,35,29,30,32)
    a.p(S,39,22,44,20,46,22,45,27,41,31,38,31)
    a.l(d,41,25,44,23,43,26,41,27)
    a.p(s,22,23,27,22,26,27,24,32,21,32)
    a.l(L,26,24,25,29,24,31)
    a.l(d,21,32,23,33,25,32)
    if k in (2,3):
        a.p(s,17,32,20,35,26,34,33,32,36,30,35,38,30,42,25,41,20,37)
        a.l(d,18,34,21,37,22,38)
        a.l(S,25,40,29,40,32,38)
    # Four haircuts with locks crossing the forehead; a few broad highlights,
    # never contour noise. Owen leans into the crop, Elliot looks right.
    hair=[
        (11,26,10,16,13,10,19,5,27,3,36,4,43,8,48,15,49,23,44,26,42,21,38,22,36,17,27,17,22,19,15,19,15,25),
        (14,25,13,19,15,11,22,6,30,4,38,5,45,10,48,16,47,25,42,23,40,28,38,22,33,16,29,11,26,14,20,17,17,20,16,26),
        (12,25,11,17,14,11,15,8,21,7,24,4,34,4,38,6,44,7,47,12,49,16,48,23,44,22,42,27,39,22,39,15,35,13,27,15,22,13,18,16,16,24),
        (10,26,11,20,7,20,12,14,9,13,15,10,14,7,21,7,23,3,29,5,33,2,38,6,43,6,42,9,46,13,45,17,47,18,43,23,42,28,38,24,38,18,35,13,30,15,26,14,23,20,22,16,17,21,15,20,14,26),
    ]
    a.p(h,*hair[k])
    streaks=[
        [(13,14,17,9,24,7,20,10,18,13),(22,7,28,5,36,6,39,8,29,7,24,9)],
        [(15,17,18,11,25,7,28,7,23,11,19,13),(31,7,37,7,44,12,39,11,35,9)],
        [(14,15,18,10,22,9,21,12),(23,8,27,6,33,6,30,8,26,9)],
        [(12,15,18,10,21,10,19,13),(22,9,26,6,29,7,25,10),(32,7,34,5,38,8,35,8)],
    ]
    for st in streaks[k]: a.p(H,*st)
    # Asymmetric brows / gaze / open vowels / pinched lips. Specific gesture
    # on the third cel communicates the role even without reading the label.
    far,near=[(18,28),(17,28),(17,29),(17,27)][k]
    for j,x in enumerate((far,near)):
        y = 24+(1 if (k==1 or e==2) else 0) + (1 if k==3 and not j else 0)
        length = 4+j*2
        a.l(d,x-1,y-3+(1 if e==2 and j else 0),x+2,y-4-(1 if e==1 else 0),x+length,y-4,w=2 if k in (2,3) else 1)
        a.l("#e1c8b3",x,y,x+length-1,y)
        a.l(h,x-1,y,x+1,y-1,x+length,y-1+(1 if e==2 else 0))
        p=x+(1 if e==2 else 2)+(1 if e==1 and j else 0)
        a.r(INK,p,y-1,p+1,y)
        a.l(s,x+1,y+2,x+length-1,y+2)
        if e==2:
            a.l(d,x,y-2,x+length,y-2+(1 if j else -1))
    if k==3:
        a.l(s,16,28,19,29,21,28)
        a.l(s,28,28,30,29,33,28)
        a.l(d,31,34,33,33)
    if k==2:
        a.l(d,28,19,30,18,35,18)
        a.l(s,19,17,23,17,25,16)
        a.l(d,33,36,35,33)
    if k==1:
        a.p(s,18,27,21,27,22,29,19,29)
        a.l(L,30,34,33,31)
    if k==0:
        for x,w in [(16,8),(27,11)]:
            a.l("#344955",x,22,x+w,22,x+w-1,27,x+2,27,x,25,x,22)
        a.l("#718d93",17,22,20,22); a.l("#344955",24,23,27,23)
        a.l("#344955",38,23,44,21)
    y = 36 if k!=3 else 35
    if e==1:
        a.p("#674b4e",21,y,24,y-1,30,y,28,y+3-(k==1),24,y+3)
        a.l("#caa590" if k==1 else PAPER,23,y,27,y)
    else:
        a.l("#795650",21,y+(e==2),25,y,29,y-1,31,y+(e==2))
        a.l(L,24,y+2,28,y+2)
    if e==2:
        a.l(d,21,y+1,25,y+1,29,y)
    if k==2: a.im=a.im.transpose(Image.Transpose.FLIP_LEFT_RIGHT); a.d=ImageDraw.Draw(a.im)
    a.dx=a.dy=0
    if e==2:
        if k==0:  # folded field ledger raised to the breastbone
            a.p("#263c45",6,53,16,49,23,60,13,64)
            a.l(BRASS,8,53,15,51); a.p(S,14,64,13,59,15,58,17,61,19,58,20,59,19,64)
        if k==1:
            a.p(G,17,63,23,56,28,56,31,60,28,63)
            a.p(S,25,57,27,53,31,52,31,53,28,55,33,54,34,56,29,60)
        if k==2:
            a.p("#acae9d",13,55,21,56,20,64,12,63)
            a.l("#455b6a",14,57,19,58,w=2)
            a.p(S,5,63,8,58,13,57,16,59,15,60,11,59,12,63)
        if k==3:
            a.p("#705b4e",6,43,17,43,16,57,8,58)
            a.p("#ae8964",7,45,15,45,14,55,9,55)
            a.r(INK,5,42,18,44); a.l(PAPER,6,42,17,42)
            a.p(S,3,59,4,52,8,49,13,49,13,51,8,52,12,52,12,54,7,55,7,59)
    return a.im


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    board = Image.new("RGB",(4*196,336),"#35434a")
    bd = ImageDraw.Draw(board)
    for k,n in enumerate(NAMES):
        xx = 196*k
        bd.text((xx+4,3),n.upper(),fill=PAPER)
        portraits = Image.new("RGBA",(192,64))
        for i in range(3): portraits.paste(portrait(k,i),(64*i,0))
        portraits.save(OUT/f"{n}_portrait.png")
        board.paste(portraits,(xx,20),portraits)
        for m,mode in enumerate(("walk","idle","work")):
            sheet=Image.new("RGBA",(96,128))
            for row in range(4):
                for i in range(4): sheet.paste(sprite(k,row,i,mode),(24*i,32*row))
            sheet.save(OUT/f"{n}_{mode}.png")
            panel = sheet if m==0 else sheet.crop((0,0,96,32))
            y=(99,247,295)[m]
            bd.text((xx+3,y-13),mode,fill="#a9bbb6")
            board.paste(panel,(xx+3,y),panel)
            if m==0:
                close=sheet.crop((0,0,24,32)).resize((72,96),Image.Resampling.NEAREST)
                board.paste(close,(xx+109,y+8),close)
    board.resize((board.width*2,board.height*2),Image.Resampling.NEAREST).save(ROOT/"tools/night_cast_review.png")


if __name__=="__main__":
    main()
