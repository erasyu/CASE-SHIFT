"""Rebuild the authored Halden pixel atlas and modular room scenes (Pillow)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import random

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/night/world"
OUT.mkdir(parents=True, exist_ok=True)
(ROOT / "scenes/rooms").mkdir(parents=True, exist_ok=True)
W,H = 640,368
INK,DARK,SLATE,EDGE,PALE = '#14232a','#20323a','#364d53','#597277','#a7b6ac'
GLASS,CYAN,HONEY,CREAM = '#507779','#a4cbc0','#bb834b','#f4c783'
rooms = [
    ('courtyard','ДВОР','ES','01'),('canteen','СТОЛОВАЯ','WES','02'),
    ('lift','ЛИФТЫ','WES','03'),('shift','СМЕННЫЙ ЗАЛ','WES','04'),
    ('gate','ПРОХОДНАЯ','NE','08'),('interview','ДОПРОСНАЯ','NWE','07'),
    ('archive','АРХИВ','NWE','06'),('cls','CLS-7','NWE','05'),
    ('copy','КОПИРОВАЛЬНАЯ','WS','09'),('lockers','ШКАФЧИКИ','NW','10')]

def font(size,bold=False):
    for path in (('C:/Windows/Fonts/segoeuib.ttf' if bold else 'C:/Windows/Fonts/segoeui.ttf'),
                 ('C:/Windows/Fonts/consolab.ttf' if bold else 'C:/Windows/Fonts/consola.ttf'),
                 ('DejaVuSansMono-Bold.ttf' if bold else 'DejaVuSansMono.ttf')):
        try:return ImageFont.truetype(path,size)
        except OSError:pass
    return ImageFont.load_default(size=size)
def t(d,x,y,s,c=PALE,size=8,bold=False):
    d.fontmode="1";d.text((x,y),s,font=font(size,bold),fill=c,stroke_width=0)
def box(d,x,y,w,h,c):d.rectangle((x,y,x+w-1,y+h-1),fill=c)
def line(d,xy,c,w=1):d.line(xy,fill=c,width=w)
def pane(d,x,y,w,h,warm=False):
    box(d,x-3,y-3,w+6,h+7,INK)
    box(d,x,y,w,h,'#98724f' if warm else GLASS)
    box(d,x+1,y+1,w-2,3,'#e1aa6d' if warm else '#91aaa2')
    for q in range(x+4,x+w-4,9):
        line(d,(q,y+5,q-3,y+10),'#c69765' if warm else '#638687')
    for q in range(x+23,x+w,24):box(d,q,y,3,h,'#4e4b40' if warm else '#334d55')
    box(d,x,y+h//2,w,2,'#645744' if warm else '#3f5b62')
    box(d,x-4,y+h+1,w+8,3,EDGE)
def vent(d,x,y,w,h):
    box(d,x-1,y-1,w+2,h+2,EDGE);box(d,x,y,w,h,DARK)
    for yy in range(y+2,y+h-1,3):line(d,(x+2,yy,x+w-3,yy),'#617071')
def sig(d,x,y,sz,c):
    for k in (0,1,2):d.polygon([(x+k*sz,y+sz*2),(x+(k+1)*sz,y),(x+(k+1)*sz+sz//2,y),(x+k*sz+sz//2,y+sz*2)],fill=c)

# Atlas of noise-limited patterned floors; tile seams remain material-specific.
atlas=Image.new("RGBA",(128,16*len(rooms)))
for ri,(name,*_) in enumerate(rooms):
    for v in range(8):
        rng=random.Random(80*ri+v)
        tile=Image.new("RGB",(16,16));d=ImageDraw.Draw(tile)
        palette=[('#344950','#2d4047'),('#57645f','#4b5855'),('#44545a','#3c4c51'),
                ('#4a5a58','#40504e'),('#3e5559','#34494d'),('#5b625b','#505850'),
                ('#405458','#394a4e'),('#465655','#3b4d4d'),('#3f5358','#36484c'),('#4b5d5a','#40524f')]
        colors=palette[min(ri,len(palette)-1)]
        box(d,0,0,16,16,colors[0]);line(d,(0,15,15,15),colors[1])
        if v%4==0 or ri not in (0,4):line(d,(15,0,15,15),colors[1])
        for j in range(3 if ri==0 else 2):
            x,y=rng.randrange(1,14),rng.randrange(1,14)
            line(d,(x,y,x+rng.randrange(1,3),y),colors[1])
        atlas.paste(tile,(16*v,16*ri))
atlas.save(OUT/'floor.png')

def courtyard(d,rng):
    # Continuous north elevation: skyline, sawtooth roofs, warm kitchen, gatehouse.
    box(d,0,0,W,102,'#192a35')
    for x in range(0,W,21):
        y=rng.randrange(4,28);ww=rng.randrange(14,32)
        box(d,x,y,ww,47,'#293c46')
        for yy in range(y+4,42,6):
            for xx in range(x+3,x+ww-2,6):
                if rng.randrange(3)==0:box(d,xx,yy,2,2,'#67716b')
    for x,y in [(0,37),(51,31),(104,24),(158,18),(218,13)]:
        d.polygon([(x,y+12),(x+50,y),(x+50,70),(x,70)],fill='#3e5459')
        line(d,(x,y+12,x+50,y),'#82918a',2)
    box(d,0,50,287,59,'#475958')
    for yy in range(54,107,9):
        line(d,(0,yy,284,yy),'#34494c')
        for x in range(12+(yy%2)*14,282,29):line(d,(x,yy,x,yy+8),'#3c5052')
    pane(d,52,64,178,32,True)
    for x in range(54,214,24):
        box(d,x,65,21,5,'#cb9b67');box(d,x+1,66,19,1,'#e1b581')
        d.polygon([(x+3,72),(x+18,72),(x+20,77),(x+1,77)],fill='#ad8157')
    # Kitchen silhouettes: pendant fixtures, steam pot, trays and person behind glass.
    for x in [71,127,201]:
        line(d,(x,64,x,70),'#575044');d.polygon([(x-6,74),(x-3,70),(x+3,70),(x+6,74)],fill='#6e5c46');line(d,(x-4,75,x+4,75),CREAM)
    box(d,89,87,14,7,'#705a45');box(d,87,85,18,2,'#5e5444')
    d.ellipse((154,77,160,84),fill='#765c45');d.polygon([(151,94),(153,85),(160,84),(165,94)],fill='#6b5947')
    for x in range(53,228,24):box(d,x,64,2,32,'#615746')
    box(d,38,45,199,13,'#273b3e');t(d,49,44,'Халден / столовая',CREAM,11,True)
    box(d,239,58,33,45,'#293e44');vent(d,245,65,21,17)
    for x in [14,280]:
        box(d,x,42,5,64,'#243b40');line(d,(x+1,43,x+1,103),'#7a8176')
        for y in [57,88]:box(d,x-1,y,7,2,SLATE)
    box(d,292,40,107,69,'#30434a')
    line(d,(290,39,399,39),EDGE,3);vent(d,304,58,43,20)
    t(d,354,53,'B', '#748883',32,True);t(d,306,81,'СЛУЖБА  09',PALE,8)
    box(d,406,34,234,75,'#364c54');box(d,401,31,239,5,'#718583')
    pane(d,424,50,111,42);box(d,547,46,46,60,DARK);pane(d,552,51,36,28)
    box(d,584,86,3,9,PALE);box(d,597,59,25,31,INK);sig(d,600,63,5,CYAN)
    t(d,594,79,'ворота',CYAN,9);box(d,416,42,119,2,'#c7ddd0')
    for x in [0,286,401,634]:box(d,x,103,6,9,INK)
    for x,y in [(23,23),(238,11),(391,18)]:
        box(d,x,y,5,21,'#293c42');box(d,x-1,y,7,2,'#86918a')
    for x in [431,455,479,503]:
        line(d,(x,55,x+8,55),'#91aba5')
    # Concrete plinths, sill drains, clipped-down conduit and meter boxes.
    for x,w in [(0,48),(50,185),(239,45),(403,131),(547,85)]:
        d.polygon([(x,103),(x+w,103),(x+w+5,110),(x+6,110)],fill='#273e43')
        line(d,(x,103,x+w,103),'#687975')
    line(d,[(295,92),(308,92),(313,87),(342,87),(347,92),(396,92)],'#879187',2)
    for xx in (300,319,333,367,390):box(d,xx,89,2,6,'#465b5c')
    # Hanging cables dip between the roof piers.
    for k in [0,3]:
        line(d,[(275,14+k),(318,23+k),(350,25+k),(386,23+k),(418,16+k)],INK)
    for base,width,color in [(145,174,'#a78059'),(474,108,'#6a9390')]:
        for i in range(155):
            y=rng.randrange(113,275);f=(y-108)/170
            x=int(base+rng.uniform(-1,1)*(width*(1-f/2)/2)+f*14)
            if rng.random()>f*.75:line(d,(x,y,x+rng.randrange(2,14),y),rng.choice([color,'#526364','#43585b']))
    for x,y,w in [(16,149,67),(232,246,61),(80,271,49),(466,198,98),(391,278,62)]:
        d.polygon([(x,y),(x+w//2,y-2),(x+w,y),(x+w-8,y+3),(x+13,y+4)],fill='#293e48')
        line(d,(x+10,y+1,x+w//2,y+1),'#73827e')
    # Wind breaks the reflected window into low, irregular horizontal facets.
    for x,y,w in [(72,130,62),(122,145,78),(105,162,94),(440,137,68),(473,155,67)]:
        d.polygon([(x-5,y),(x+18,y-2),(x+w,y-2),(x+w-7,y+1),(x+36,y+2),(x+12,y+1)],fill='#57605b' if x<300 else '#486365')
        line(d,(x+13,y,x+29,y),'#98836a' if x<300 else '#77918a')
    # Striped service apron and diagonal drain.
    for x in range(38,235,20):line(d,(x,310,x+10,299),'#728179',3)
    for x in range(337,600,12):
        yy=312-(x-337)//12;box(d,x,yy,12,5,'#23383f');line(d,(x+3,yy+1,x+1,yy+4),'#697976')
    t(d,413,239,'B / 01','#7c8e88',18,True);t(d,416,262,'двор','#8a9990',9)
    line(d,(410,263,388,263),'#839389',2);line(d,(389,263,394,258),'#839389',2)

def interior(d,ri,name,title,num,rng):
    # Architecture occupies same 112px band as its footing. Northern doors cut through it.
    variants=['','#4e5e58','#3c5157','#51605d','#405961','#655f55','#40555b','#4a5554','#3d5054','#4a5756']
    box(d,0,0,W,110,variants[ri]);box(d,0,0,W,22,'#1c3038')
    for x in range(0,W,64):
        box(d,x,21,2,83,'#344a4d');box(d,x+3,23,1,70,'#61726e')
    for yy in [21,25,99,104]:box(d,0,yy,W,2,DARK)
    for x in [37,391]:
        box(d,x,16,120,5,'#13282f');box(d,x+5,18,110,2,'#afc3b4')
    box(d,22,35,201,57,'#263d43');sig(d,30,44,7,'#829b93')
    t(d,61,40,'Халден / B-'+num,'#a7b9aa',9)
    t(d,31,57,title,'#d1d1b9',min(18,240//len(title)),True)
    if name=='canteen':
        pane(d,369,46,181,42,True);box(d,385,82,37,8,'#81634b');t(d,555,47,'СУП',CREAM,13);t(d,555,65,'02.40',PALE,10)
    elif name=='lift':
        for x in (375,467):
            box(d,x,31,75,77,INK);box(d,x+4,38,66,68,'#6c7772')
            box(d,x+8,41,26,63,'#596b68');box(d,x+37,40,30,63,'#61736e')
            box(d,x+35,38,2,67,DARK);box(d,x+25,25,23,7,INK);t(d,x+31,23,'B',HONEY,9)
        t(d,558,47,'L2',CYAN,25,True)
    elif name=='shift':
        pane(d,364,42,145,44);d.ellipse((553,38,584,69),fill=DARK,outline=PALE,width=2)
        line(d,[(568,43),(568,54),(558,57)],CREAM,2);vent(d,537,80,62,12)
    elif name=='gate':
        pane(d,367,41,160,51);box(d,548,42,53,51,INK);sig(d,559,51,8,CYAN);t(d,551,76,'вход',CYAN,11)
    elif name=='interview':
        pane(d,380,42,122,44);box(d,521,48,62,32,'#384a49');t(d,524,54,'запись','#c9ad86',11)
    elif name=='archive':
        for x in range(362,608,41):
            box(d,x,35,37,61,DARK)
            for y in (41,67):
                for j in range(4):box(d,x+3+j*8,y,6,19,rng.choice([EDGE,SLATE,'#78837a']));box(d,x+4+j*8,y+3,4,2,PALE)
    elif name=='copy':
        pane(d,344,40,168,46)
        for x in range(358,526,34):
            box(d,x,78,24,18,DARK);vent(d,x+3,80,18,12)
        t(d,532,46,'A3',CYAN,18,True);t(d,532,72,'СУХ',PALE,9)
        line(d,(250,118,390,118),HONEY,2);line(d,(252,120,388,120),CREAM,1)
    elif name=='lockers':
        for x in range(348,592,41):
            box(d,x,34,37,61,DARK)
            box(d,x+4,38,29,52,EDGE)
            box(d,x+14,44,14,10,'#6a7772')
            line(d,(x+20,54,x+20,86),SLATE,2)
        vent(d,520,82,48,14);t(d,556,88,'B-10',PALE,10)
    else:
        for x in [372,436,500]:
            box(d,x,34,56,61,DARK);vent(d,x+6,42,44,22);box(d,x+7,78,19,3,CYAN)
        t(d,568,42,'07',PALE,22,True)
    for j in range(24):
        x,y=rng.randrange(20,618),rng.randrange(122,341);line(d,(x,y,x+rng.randrange(2,8),y),'#65716a')
    for x in range(45,590,21):box(d,x,228,10,1,'#76847a')
    t(d,480,278,'B / '+num,'#839189',21,True)
    t(d,482,304,title,'#8a978b',9)

def open_gap(d,x,y,w,h):
    """Walkable gap reads as open passage, not a sealed hatch."""
    box(d,x,y,w,h,'#121f24')
    box(d,x+2,y+2,w-4,2,CYAN)
    box(d,x+2,y+h-3,w-4,1,'#5a7a74')

def doors(d,edges):
    if 'N' in edges:
        open_gap(d,291,90,58,20)
        for x in [283,352]:
            box(d,x,0,5,111,INK)
            box(d,x+1,29,2,42,CYAN)
        for yy in [4,8,88]:box(d,288,yy,64,2,'#74918a')
    else:
        box(d,288,0,64,110,'#43585a')
        for yy in [4,8,98,102]:box(d,288,yy,64,2,'#74918a')
    for edge,x in [('W',0),('E',624)]:
        box(d,x,110,16,H-110,'#22393e')
        box(d,x+3,110,2,H-110,'#586e6a')
        if edge in edges:
            gx = x+3 if edge=='W' else x+2
            open_gap(d,gx,178,11,56)
            for yy in (174,239):
                box(d,x,yy,16,3,INK)
                box(d,x+2,yy,12,1,CYAN)
        elif edge not in edges:
            pass
    box(d,0,H-15,W,15,DARK);box(d,0,H-16,W,2,EDGE)
    for x in range(7,W,29):box(d,x,H-11,4,2,'#617671')
    if 'S' in edges:
        open_gap(d,291,H-18,58,14)
        for yy in [H-14]:box(d,288,yy,64,2,'#789089')
    else:
        box(d,288,H-16,64,16,'#4d6261')
for ri,(name,title,edges,num) in enumerate(rooms):
    im=Image.new('RGBA',(W,H));d=ImageDraw.Draw(im);rng=random.Random(984+ri)
    if ri==0:courtyard(d,rng)
    else:interior(d,ri,name,title,num,rng)
    doors(d,edges)
    # Enamel direction plates sit beside, never in, the pedestrian lane.
    destinations={'courtyard':{'E':'столовая','S':'ворота'},'canteen':{'W':'двор','E':'лифт','S':'допрос'},
        'lift':{'W':'столовая','E':'смена','S':'архив'},'shift':{'W':'лифт','E':'копир','S':'CLS-7'},
        'gate':{'N':'двор','E':'допрос'},'interview':{'W':'ворота','E':'архив','N':'столовая'},
        'archive':{'W':'допрос','N':'лифт','E':'CLS-7'},'cls':{'N':'смена','W':'архив'},
        'copy':{'W':'смена','S':'шкафчики'},'lockers':{'N':'копир','W':'CLS-7'}}[name]
    for direction,target in destinations.items():
        xx,yy={'W':(17,157),'E':(558,157),'N':(296,84),'S':(337,335)}[direction]
        caption=('< '+target) if direction=='W' else (target+' >') if direction=='E' else ('^ '+target) if direction=='N' else ('v '+target)
        ww=len(caption)*5+8
        if direction=='N':xx=354
        box(d,xx,yy,ww,13,'#253b40');box(d,xx,yy+12,ww,1,'#78918a')
        t(d,xx+4,yy,caption,'#c4cbb7',9,True)
    im.save(OUT/(name+'.png'))
    (ROOT/f'scenes/rooms/{name}.tscn').write_text(f'''[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/world/room.gd" id="1"]

[node name="{name.title()}" type="Node2D"]
script = ExtResource("1")
room_id = "{name}"
floor_row = {ri}
doors = "{edges}"
''',encoding='utf-8')

def prop(name,w,h,paint):
    im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
    paint(d);im.save(OUT/(name+'.png'))
def desk(d,mode):
    box(d,4,24,76,15,INK);box(d,6,28,5,13,SLATE);box(d,71,29,5,12,SLATE)
    d.polygon([(5,18),(73,18),(81,28),(0,28)],fill='#8b8b73')
    box(d,1,28,79,4,'#586561')
    if mode=='phone':
        box(d,15,14,22,10,DARK);box(d,13,12,25,4,INK)
        for y in [18,21]:
            for x in [19,23,27]:box(d,x,y,2,1,PALE)
        line(d,[(37,17),(42,17),(42,23),(47,24)],INK)
    else:
        box(d,9,3,31,17,INK);box(d,12,5,25,12,'#71968b');box(d,16,7,15,2,'#afc6af')
        for yy in [10,13]:box(d,16,yy,10,1,SLATE)
        box(d,22,20,5,3,DARK);box(d,16,23,18,2,SLATE);box(d,38,22,19,3,'#4e5b55')
    box(d,60,18,9,6,'#cec6a5');line(d,(61,21,66,21),'#898f7a')
def bench(d):
    for x in (7,63):box(d,x,15,4,15,INK)
    for y in (7,12,18):box(d,1,y,74,4,'#8a866c');line(d,(1,y,74,y),'#b2a086')
    for x in [9,62]:box(d,x,5,3,18,'#53615c')
def shelf(d):
    box(d,2,1,86,46,INK);box(d,5,4,80,38,SLATE)
    for y in (6,25):
        for j in range(9):
            x=8+j*8;box(d,x,y,6,14,[EDGE,'#83948a','#6f7970'][j%3]);box(d,x+1,y+3,4,2,'#d0c3a2')
        box(d,4,y+15,82,3,'#819089')
def board(d):
    box(d,3,0,78,37,INK);box(d,6,3,72,31,'#64695a')
    for x,y in [(10,6),(26,16),(40,5),(56,12)]:
        box(d,x,y,12,12,'#c3b99a');line(d,(x+2,y+4,x+8,y+4),'#818975')
    line(d,[(16,12),(32,22),(46,11),(60,18)],HONEY)
    for x in [10,72]:box(d,x,37,3,9,SLATE)
def cabinet(d):
    box(d,2,3,35,42,INK);box(d,4,4,31,35,EDGE)
    for y in [8,19,30]:box(d,6,y,27,8,SLATE);box(d,15,y+2,8,2,PALE)
def table(d):
    for x in (8,72):box(d,x,21,5,15,DARK)
    d.polygon([(7,8),(73,8),(82,24),(0,24)],fill='#9d9273');box(d,1,24,80,4,'#686d5c')
    box(d,38,11,11,7,INK);box(d,40,12,5,3,CYAN)
    for x in (16,63):box(d,x,12,5,5,'#d7c6a0');box(d,x+5,12,2,3,'#8f9179')
def plant(d):
    d.polygon([(10,29),(30,29),(27,41),(13,41)],fill='#887762')
    for x,y in [(2,11),(9,2),(24,5),(37,10),(28,1),(3,21),(32,20)]:
        line(d,[(20,32),(20+(x-20)//2,y+8),(x,y)],'#727a61',2)
        d.polygon([(x,y),(x+5,y+2),(x+8,y+8),(x+2,y+5)],fill='#919172')
def machine(d):
    box(d,3,8,39,42,INK);box(d,5,6,35,40,'#73877e')
    box(d,8,10,29,18,DARK);box(d,11,13,23,12,'#87a99b')
    sig(d,16,14,4,'#435b59');box(d,10,32,20,3,'#d5caac');box(d,9,38,24,3,SLATE)
def post(d):
    box(d,12,45,11,3,INK);box(d,15,12,4,35,SLATE);box(d,15,14,1,31,EDGE)
    box(d,6,5,23,8,INK);box(d,8,9,19,3,'#b8cdbb')
def trolley(d):
    for x in [6,43]:d.ellipse((x,29,x+6,35),fill=INK)
    box(d,2,9,52,21,'#536869');box(d,4,11,48,3,'#92a19a')
    for x in [8,21,37]:box(d,x,5,12,6,'#9b967e')
    line(d,[(52,27),(57,7),(61,7)],'#a5afa0',2)
def drum(d):
    box(d,4,7,19,22,SLATE);d.ellipse((3,4,23,10),fill=EDGE,outline=INK)
    for y in [12,22,28]:box(d,4,y,19,2,DARK)
def printer(d):
    box(d,2,15,45,20,INK);box(d,4,12,41,18,'#9ba799')
    box(d,10,5,30,12,SLATE);box(d,12,2,25,10,'#c1c5af');box(d,9,23,27,3,SLATE)
    d.polygon([(16,25),(29,25),(33,33),(19,31)],fill='#d4cead')
def cycles(d):
    for x in [6,29,53,77]:
        line(d,[(x,37),(x+1,23),(x+4,20),(x+7,20),(x+9,23),(x+9,37)],'#637475',2)
    for x,y in [(3,6),(44,0)]:
        for cx in (x+10,x+37):
            d.ellipse((cx-9,y+15,cx+9,y+33),outline=INK,width=2)
            d.ellipse((cx-6,y+18,cx+6,y+30),outline='#73827a')
        line(d,[(x+10,y+24),(x+17,y+14),(x+24,y+24),(x+10,y+24),(x+27,y+13),(x+37,y+24),(x+30,y+9)],'#a39070',2)
        line(d,(x+13,y+12,x+20,y+12),INK,2);line(d,(x+27,y+8,x+34,y+8),PALE,2)
def planter(d):
    rng=random.Random(222)
    d.polygon([(5,56),(77,56),(85,62),(4,62)],fill='#83887a')
    box(d,4,62,81,8,'#516361');box(d,4,69,81,2,INK)
    for x in (24,52,65):
        line(d,[(x+4,60),(x,37),(x+1,18)],'#424b43',3)
        for k in range(14):
            ex,ey=x+rng.randint(-17,17),rng.randint(2,38)
            line(d,[(x,43),(x+(ex-x)//2,ey+8),(ex,ey)],'#3e4e48',2)
            for j in range(4):
                xx,yy=ex+rng.randint(-3,4),ey+rng.randint(-2,3)
                line(d,(xx,yy,xx+3,yy-2),rng.choice(['#73816b','#687762','#525f52','#90917a']),2)
def hatch(d):
    box(d,1,1,91,53,INK);box(d,3,3,87,46,'#63746c');pane(d,7,6,77,32,True)
    box(d,1,41,91,5,'#ac9774');box(d,4,47,85,5,SLATE);t(d,11,26,'ТАЛОНЫ / ЧАЙ',CREAM,8)
def rail(d):
    for x in (6,34,62):box(d,x,10,3,15,'#566868');box(d,x-2,24,7,2,INK)
    line(d,(3,6,69,6),'#93a69c',3);line(d,(4,15,68,15),'#677e78',2)
def notice(d):
    for x in (4,31):box(d,x,15,3,10,DARK)
    box(d,1,1,36,19,INK);box(d,3,3,32,14,'#bdad85');t(d,6,3,'ПЕЧ',DARK,10,True)
    for x in range(5,32,6):line(d,(x,16,x+4,13),DARK)
for n,p,w,h in [('desk',lambda d:desk(d,'terminal'),82,42),('telephone',lambda d:desk(d,'phone'),82,42),
                 ('bench',bench,76,32),('shelf',shelf,90,48),('board',board,85,48),('cabinet',cabinet,40,46),
                 ('table',table,84,38),('plant',plant,42,44),('machine',machine,46,52),('post',post,35,50),
                 ('trolley',trolley,63,37),('drum',drum,27,32),('printer',printer,50,37),('cycles',cycles,97,42),
                 ('planter',planter,90,73),('hatch',hatch,94,55),('rail',rail,73,28),('sealnotice',notice,39,26)]:
    prop(n,w,h,p)

# Minor cast are working people, not alternate tints of the principal cast.
for character in ['mara','porter']:
    for action in ['idle','walk','work']:
        sheet=Image.new('RGBA',(96,128))
        for row in range(4):
            for f in range(4):
                im=Image.new('RGBA',(24,32));d=ImageDraw.Draw(im)
                bob=int(action=='walk' and f%2);skin='#b58a6e' if character=='mara' else '#8d6a53'
                coat='#75837a' if character=='mara' else '#495857';leg='#34434a'
                left,right=(2,-1) if action=='walk' and f==1 else (-1,2) if action=='walk' and f==3 else (0,0)
                box(d,7,23+bob,4,6+left,leg);box(d,14,23+bob,4,6+right,leg)
                box(d,6,28+left,6,2,INK);box(d,13,28+right,6,2,INK)
                d.polygon([(7,11+bob),(16,11+bob),(19,15+bob),(20,23+bob),(5,23+bob),(5,15+bob)],fill=coat)
                box(d,9,4+bob,8,7,skin);box(d,11,10+bob,4,3,skin)
                if character=='mara':
                    d.polygon([(7,6+bob),(8,3+bob),(12,1+bob),(16,2+bob),(18,5+bob),(16,6+bob)],fill='#d6cdb1')
                    if row!=3:
                        d.polygon([(9,14+bob),(15,14+bob),(17,24+bob),(7,24+bob)],fill='#c0b59b')
                        box(d,10,19+bob,5,3,'#939883')
                else:
                    box(d,8,3+bob,10,3,'#75614e');box(d,7 if row==1 else 9,5+bob,11,1,'#b49a71')
                    box(d,6,16+bob,12,2,'#ac966a');box(d,14,13+bob,2,3,'#bfc4a9')
                if row==3:box(d,9,6+bob,8,5,'#61564c')
                else:box(d,9 if row==1 else 15,7+bob,1,1,INK)
                hand=15 if action=='work' and f%3 else 20
                box(d,5,hand+bob,3,3,skin);box(d,17,20+bob,3,3,skin)
                if character=='porter' and row!=3:box(d,16,19+bob,5,6,'#a89879')
                sheet.paste(im,(24*f,32*row))
        sheet.save(OUT/(character+'_'+action+'.png'))
