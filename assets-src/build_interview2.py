"""Rebuild with system Python, Pillow, numpy, and a separate Blender 4.x executable.
Usage: python assets-src/build_interview2.py [path/to/blender]
Local Blender axes: north +Y, up +Z. One unit = one metre.
"""
import os, sys, tempfile, subprocess, math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/models/interview2.glb"
PREVIEW = ROOT / "assets-src/interview2_preview.jpg"

def textures(path):
    from PIL import Image, ImageDraw, ImageFont
    import numpy as np
    r = np.random.default_rng(2781)
    def field(n):
        return (np.asarray(Image.fromarray(r.integers(0,255,(n,n),dtype='uint8')).resize((512,512), Image.Resampling.BICUBIC)).astype(float)-127)/48
    for name,color,speck in [('paint',(152,153,143),1.6),('lino',(100,104,101),4),('resin',(105,106,100),2.3),('seat',(75,77,73),2)]:
        noise=field(8)*1.8+field(45)*1.8+field(160)*1.2+r.normal(0,speck,(512,512))
        im=Image.fromarray(np.uint8(np.clip(np.array(color)+noise[:,:,None],0,255)))
        d=ImageDraw.Draw(im)
        if name=='lino':
            for i in range(220):
                x,y=r.integers(512,size=2); v=int(r.integers(79,122))
                d.line((x,y,x+r.integers(1,5),y+1),fill=(v,v+2,v))
        im.save(path/(name+'.jpg'),quality=87)
    bold=Path(os.environ.get('WINDIR','C:/Windows'))/'Fonts/arialbd.ttf'
    normal=bold.with_name('arial.ttf')
    def font(n,b=False): return ImageFont.truetype(str(bold if b else normal),n)
    def page(name,size,base,draw):
        im=Image.new('RGB',size,base);draw(ImageDraw.Draw(im));im.save(path/(name+'.png'))
    def sign(d):
        d.rectangle((5,5,763,150),outline='#54564e',width=4)
        d.text((384,75),'INTERVIEW 2',font=font(87,True),anchor='mm',fill='#222722')
    page('doorplate',(768,156),'#bdbeb1',sign)
    def policy(d):
        ink='#353b36'; d.rectangle((12,12,499,705),outline=ink,width=2)
        d.rectangle((12,12,499,90),fill=ink)
        d.text((28,51),'HALDEN REVIEW COMPLEX',fill='#e2e1cf',font=font(32,True),anchor='lm')
        d.text((35,125),'INTERVIEW PROCEDURE',fill=ink,font=font(30,True))
        d.text((36,167),'WING B  /  CONTROLLED SPACE',fill=ink,font=font(18))
        lines=[('01','Verify both badges before entry.'),('02','Seal the door. Test the recorder.'),('03','State case and session number.'),('04','Log all breaks and interruptions.'),('05','Return media to Review Archive.')]
        for i,(num,txt) in enumerate(lines):
            y=242+i*61;d.line((35,y-12,475,y-12),fill='#74776a',width=1)
            d.text((34,y),num,font=font(20,True),fill=ink); d.text((82,y),txt,font=font(19),fill=ink)
        d.line((35,608,475,608),fill=ink,width=3)
        d.text((35,625),'HR–02–INTERVIEW',fill=ink,font=font(30,True))
        d.text((36,671),'FACILITIES  /  REV. 04',fill=ink,font=font(15))
    page('policy',(512,720),'#bdbdaf',policy)
    def face(d):
        d.text((16,8),'HR  /  ELAPSED',fill='#c5c6b8',font=font(22,True))
        for x,t in [(54,'SET'),(149,'HOLD'),(249,'RESET')]: d.text((x,138),t,fill='#c6c6b8',font=font(16,True))
    page('timerface',(352,168),'#313431',face)
    def tape(d):
        d.text((12,4),'HRC   FIELD RECORDER',fill='#d1d1c4',font=font(22,True))
        d.text((14,38),'MCR–6   /   MONO',fill='#a8aa9e',font=font(17))
        d.line((12,67,367,67),fill='#878b7f',width=2)
    page('tapeface',(384,78),'#373b37',tape)

if '--i2-blender' not in sys.argv:
    with tempfile.TemporaryDirectory(prefix='halden_i2_') as t:
        textures(Path(t))
        blender=sys.argv[1] if len(sys.argv)>1 else str(Path.home()/'.cursor/design-kit/blender/app/blender.exe')
        subprocess.run([blender,'-b','-t','4','--factory-startup','--python-exit-code','1','-P',__file__,'--','--i2-blender',t],check=True)
    sys.exit(0)

import bpy
from mathutils import Vector
from math import sin, cos, pi
T=Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
def linear(x): return ((x/255+.055)/1.055)**2.4 if x/255>.04045 else x/255/12.92
# Keep the portable glTF task lamp near 290 cd rather than 4,620 cd.
# Master preview exposure and auxiliary lighting in the same units.
RADIANCE_SCALE = 1 / 16
def mat(name,rgb,m=0,rough=.7,texture=None,emit=0):
    a=bpy.data.materials.new(name); a.use_nodes=True
    p=a.node_tree.nodes.get('Principled BSDF'); c=tuple(linear(v) for v in rgb)+(1,)
    p.inputs['Base Color'].default_value=c;p.inputs['Metallic'].default_value=m;p.inputs['Roughness'].default_value=rough
    if emit:p.inputs['Emission Color'].default_value=c;p.inputs['Emission Strength'].default_value=emit*RADIANCE_SCALE
    if texture:
        tex=a.node_tree.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(T/texture))
        a.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color'])
    return a
wall=mat('Rollered mineral paint',(150,150,144),texture='paint.jpg')
floor=mat('Speckled contract lino',(100,104,101),texture='lino.jpg')
resin=mat('Ash phenolic laminate',(105,106,100),texture='resin.jpg')
seat=mat('Graphite vinyl',(75,77,73),texture='seat.jpg')
steel=mat('Blackened square tube',(54,59,56),.48,.57); edge=mat('Exposed zinc alloy',(119,122,114),.6,.47)
rub=mat('Rubber ferrules and seals',(36,39,37)); door=mat('Enamel / door',(83,86,80),.25)
black=mat('Recess shadow',(25,29,27)); enamel=mat('Lamp charcoal enamel',(57,62,59),.42,.45)
paper=mat('Paper edge',(163,161,146)); red=mat('Ruby pilot',(231,56,39),.05,.26,emit=1.5)
lens=mat('Smoked display acrylic',(26,27,25),.19,.26);lit=mat('Filament diffuser',(255,210,138),rough=.34,emit=3)
ochre=mat('Cassette spools',(182,170,134)); ink=mat('Key legends',(182,185,173))
objects=[]
def finish(o,n,a,b=0):
    o.name=n;o.data.materials.append(a);objects.append(o)
    if b:
        mod=o.modifiers.new('Stamped edge','BEVEL');mod.width=b;mod.segments=1
        mod=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');mod.keep_sharp=True
    return o
def box(n,p,d,a,b=.004):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object
    for v in o.data.vertices:
        for i in range(3):v.co[i]*=d[i]
    uv=o.data.uv_layers.active.data
    for poly in o.data.polygons:
        axis=max(range(3),key=lambda i:abs(poly.normal[i]))
        for k in poly.loop_indices:
            v=o.data.vertices[o.data.loops[k].vertex_index].co
            u,w=([1,2],[0,2],[0,1])[axis];uv[k].uv=((v[u]+p[u])*.85,(v[w]+p[w])*.85)
    return finish(o,n,a,b)
def rod(n,p,q,rad,a,nv=12,r2=None):
    v=Vector(q)-Vector(p)
    bpy.ops.mesh.primitive_cone_add(vertices=nv,radius1=rad,radius2=r2 if r2 is not None else rad,depth=v.length,location=(Vector(p)+Vector(q))/2)
    o=bpy.context.object;o.rotation_euler=v.to_track_quat('Z','Y').to_euler();return finish(o,n,a)
def beam(n,p,q,w,h,a):
    v=Vector(q)-Vector(p);o=box(n,(Vector(p)+Vector(q))/2,(w,h,v.length),a,.002);o.rotation_euler=v.to_track_quat('Z','Y').to_euler();return o
def cluster(n,origin=None):
    if not objects:return
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.convert(target='MESH');bpy.ops.object.join() if len(objects)>1 else None
    o=bpy.context.object;o.name=n;objects.clear()
    if origin is not None:
        bpy.context.scene.cursor.location=origin;bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return o
def decal(n,origin,right,up,w,h,file):
    p=Vector(origin);u=Vector(right)*w/2;v=Vector(up)*h/2
    me=bpy.data.meshes.new(n);me.from_pydata([p-u-v,p+u-v,p+u+v,p-u+v],[],[(0,1,2,3)])
    uv=me.uv_layers.new(); 
    for i,xy in enumerate([(0,0),(1,0),(1,1),(0,1)]):uv.data[i].uv=xy
    o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o)
    return finish(o,n,mat(n,(255,255,255),texture=file+'.png'))

box('floor',(0,0,-.06),(4.44,3.64,.12),floor,.005);cluster('I2_Floor-col')
# Front cut-away matches the three-quarter production plate. Three full-height walls.
for n,p,d in [('N',(0,1.76,1.35),(4.44,.12,2.7)),('E',(2.16,0,1.35),(.12,3.4,2.7)),('W_N',(-2.16,.775,1.35),(.12,1.85,2.7)),('W_S',(-2.16,-1.415,1.35),(.12,.57,2.7)),('W_Top',(-2.16,-.64,2.412),(.12,.98,.576))]:
    box(n,p,d,wall);cluster('I2_Wall_'+n+'-col')
for p,d in [((0,1.68,.083),(4.2,.042,.166)),((2.08,0,.083),(.042,3.4,.166)),((-2.08,.775,.083),(.042,1.85,.166)),((-2.08,-1.415,.083),(.042,.57,.166))]:
    box('Skirting',p,d,steel,.003)
box('north crown',(0,1.65,2.60),(4.19,.10,.135),wall)
cluster('I2_Base_and_cornice')
# The hinge is the door node origin; frames remain stationary if animated.
for y in [-1.122,-.158]:box('Folded steel jamb',(-2.086,y,1.066),(.19,.064,2.13),steel)
box('Header',(-2.086,-.64,2.113),(.19,1.03,.068),steel)
box('Threshold',(-2.075,-.64,.009),(.25,.97,.018),edge,.001);cluster('I2_Doorframe')
box('Pressed steel leaf',(-2.075,-.64,1.048),(.057,.908,2.070),door,.009)
box('Stamped centre',(-2.043,-.64,1.075),(.013,.75,1.87),door,.008)
box('Kickplate',(-2.033,-.64,.18),(.009,.735,.22),steel)
box('Vent pocket',(-2.032,-.64,.44),(.018,.445,.184),black)
for i in range(6):box('Angled blade',(-2.020,-.64,.365+i*.030),(.015,.429,.016),steel,.002).rotation_euler.y=-.23
box('Inspection port rim',(-2.032,-.64,1.48),(.028,.22,.11),edge)
box('Privacy slide',(-2.014,-.64,1.48),(.012,.183,.076),black)
box('Lock escutcheon',(-2.028,-.97,.985),(.032,.09,.248),steel)
rod('Handle return',(-2.014,-.97,1.018),(-1.966,-.97,1.018),.019,edge)
box('Lever',(-1.966,-.916,1.018),(.032,.128,.025),edge)
rod('Cylinder',(-2.013,-.97,.928),(-2.007,-.97,.928),.017,edge)
for z in [.28,1.82]:rod('Hinge',(-2.032,-.205,z),(-2.032,-.205,z+.1),.012,edge)
cluster('I2_Door-col',(-2.075,-.191,0))
box('Plate extrusion',(-2.078,-.64,2.319),(.05,.775,.168),steel)
decal('Interview plate',(-2.050,-.64,2.319),(0,1,0),(0,0,1),.75,.151,'doorplate')
for y in [-.997,-.283]:
    for z in [2.26,2.378]:rod('Flush screw',(-2.049,y,z),(-2.046,y,z),.007,edge,8)
cluster('I2_Sign')
box('Access reader',(-2.07,-.086,2.318),(.073,.104,.18),steel)
rod('Pilot bezel',(-2.032,-.086,2.352),(-2.02,-.086,2.352),.032,black)
rod('Pilot LED',(-2.02,-.086,2.352),(-2.012,-.086,2.352),.021,red)
cluster('I2_Door_LED')
# North-wall exhaust and mandatory procedure sheet.
box('Vent frame',(-1.36,1.678,2.15),(.55,.055,.32),edge)
box('Vent void',(-1.36,1.643,2.15),(.493,.023,.255),black)
for i in range(5):box('Airfoil',(-1.36,1.623,2.049+i*.05),(.477,.046,.023),steel,.002).rotation_euler.x=-.24
cluster('I2_Vent')
box('Notice backing',(-.67,1.69,1.54),(.432,.019,.604),paper,.001)
decal('Procedure print',(-.67,1.679,1.54),(1,0,0),(0,0,1),.425,.597,'policy');cluster('I2_Poster')
# Contract table with folded apron, undershelf, cuffed legs and laminate edge.
cx,cy=.35,.37
box('Impact band',(cx,cy,.746),(1.39,1.16,.068),steel,.013)
box('Laminate slab',(cx,cy,.782),(1.385,1.155,.023),resin,.009);cluster('I2_TableTop-col')
for x in [cx-.595,cx+.595]:
    for y in [cy-.48,cy+.48]:
        box('Steel stanchion',(x,y,.376),(.066,.066,.70),steel)
        box('Rubber boot',(x,y,.031),(.071,.071,.061),rub)
    for z in [.149,.678]:box('Side runner',(x,cy,z),(.054,.98,.068),steel)
for y in [cy-.48,cy+.48]:
    for z in [.149,.678]:box('Cross rail',(cx,y,z),(1.19,.054,.068),steel)
box('Undershelf',(cx,cy,.163),(1.14,.90,.023),door,.006);cluster('I2_TableFrame')
def chair(n,x,y,ang):
    def pos(l):
        a,b,c=l;return (x+a*cos(ang)-b*sin(ang),y+a*sin(ang)+b*cos(ang),c)
    def cb(l,d,a,b=.004):
        o=box('Chair part',pos(l),d,a,b);o.rotation_euler.z=ang;return o
    for s in [-1,1]:
        for k in [-1,1]:
            foot=(s*.238,k*.235,.022);thigh=(s*.218,k*.197,.439)
            beam('Splayed leg',pos(foot),pos(thigh),.031,.034,steel)
            cb((foot[0],foot[1],.022),(.041,.045,.044),rub)
        beam('Back stile',pos((s*.217,.182,.405)),pos((s*.217,.259,.897)),.032,.034,steel)
        cb((s*.224,-.153,.531),(.026,.029,.215),steel)
        cb((s*.224,.02,.65),(.039,.405,.037),steel)
        cb((s*.224,.018,.667),(.048,.402,.022),rub)
    cb((0,0,.431),(.471,.453,.035),steel)
    cb((0,-.003,.461),(.454,.437,.046),seat,.014)
    o=cb((0,.229,.768),(.468,.048,.253),seat,.012);o.rotation_euler.x=-.15
    cluster('I2_Chair'+n+'-col',pos((0,0,0)))
chair('A',-.79,.27,pi*.42)
chair('B',1.50,.31,-pi*.43)
# Timer face: individual extruded seven-segment numerals, each with a dark inactive centre.
tx,ty=.54,.60
box('Timer housing',(tx,ty,.91),(.382,.233,.224),door,.017)
box('Front surround',(tx,ty-.117,.91),(.357,.014,.194),steel,.006)
decal('Timer front print',(tx,ty-.125,.907),(1,0,0),(0,0,1),.344,.174,'timerface')
box('Smoked window',(tx,ty-.128,.919),(.262,.009,.088),lens,.005)
for x in [-.104,-.010,.084]:box('Key',(tx+x,ty-.133,.854),(.043,.013,.012),edge,.002)
cluster('I2_Timer')
for x in [-.086,-.038,.033,.081]:
    for dx,dz,w,h in [(0,.028,.026,.0046),(0,-.028,.026,.0046),(-.016,.015,.0045,.020),(.016,.015,.0045,.020),(-.016,-.015,.0045,.020),(.016,-.015,.0045,.020)]:
        box('Phosphor',(tx+x+dx,ty-.134,.919+dz),(w,.002,h),red,.0008)
for dz in [-.012,.012]:box('Colon',(tx-.003,ty-.134,.919+dz),(.005,.002,.006),red,.0007)
cluster('I2_TimerLED')
# Pocket cassette machine: visible tape wells, bridge, capstan, mic grill and transport keys.
rx,ry=.005,.05
box('Recorder shell',(rx,ry,.817),(.177,.272,.048),steel,.009)
box('Lid seam',(rx,ry+.015,.843),(.157,.173,.006),black)
box('Cassette window',(rx,ry+.011,.848),(.139,.086,.005),door,.003)
for x in [-.039,.039]:
    rod('Hub shadow',(rx+x,ry+.012,.85),(rx+x,ry+.012,.853),.024,lens,16)
    rod('Tape hub',(rx+x,ry+.012,.853),(rx+x,ry+.012,.855),.012,ochre,10)
    rod('Spindle',(rx+x,ry+.012,.855),(rx+x,ry+.012,.857),.006,black,8)
decal('Machine silkscreen',(rx,ry+.074,.849),(1,0,0),(0,1,0),.145,.035,'tapeface')
for i in range(6):box('Microphone slot',(rx-.042+i*.009,ry+.112,.843),(.003,.026,.003),black,.0007)
for i in range(5):box('Transport piano key',(rx-.060+i*.030,ry-.102,.85),(.025,.037,.014),edge if i!=0 else door,.002)
cluster('I2_Recorder')
rod('Record lamp',(rx+.065,ry+.113,.842),(rx+.065,ry+.113,.845),.005,red);cluster('I2_RecorderLED')
# Double-link inspection light, conical folded shade with open lip and true punctual spot.
box('Wall mounting shoe',(2.057,.62,1.615),(.083,.138,.255),steel,.009)
box('Pivot fork',(1.995,.62,1.64),(.11,.077,.112),enamel)
p=(1.964,.62,1.674); q=(1.79,.65,2.073); s=(1.482,.55,2.116)
for off in [-.022,.022]:
    for a,b in [(p,q),(q,s)]:
        beam('Link',(a[0],a[1]+off,a[2]),(b[0],b[1]+off,b[2]),.023,.014,enamel)
for a in [p,q,s]:
    rod('Pivot barrel',(a[0],a[1]-.041,a[2]),(a[0],a[1]+.041,a[2]),.034,steel)
    rod('Rivet',(a[0],a[1]-.046,a[2]),(a[0],a[1]-.041,a[2]),.014,edge)
for a,b in [((2.035,.614,1.53),(2.035,.614,1.40)),((2.035,.614,1.40),(2.070,.63,1.37)),((2.07,.63,1.37),(2.095,.65,1.41))]:rod('Power cord',a,b,.005,rub,8)
tip=Vector((1.355,.503,1.861)); top=Vector(s);axis=(tip-top).normalized()
rod('Socket',top,top+axis*.100,.052,enamel,12)
rod('Flared shade',top+axis*.084,tip,.053,enamel,16,.146)
rod('Rolled rim',tip-axis*.007,tip+axis*.002,.148,steel,16)
rod('Illuminated reflector',tip+axis*.002,tip+axis*.004,.134,lit,16)
cluster('I2_Lamp')
lamp=bpy.data.lights.new('I2_TaskLight','SPOT');lamp.energy=85*RADIANCE_SCALE;lamp.color=(1,.63,.32);lamp.spot_size=math.radians(57);lamp.spot_blend=.58;lamp.shadow_soft_size=.045
lo=bpy.data.objects.new('I2_TaskLight',lamp);bpy.context.collection.objects.link(lo);lo.location=tip+axis*.01;lo.rotation_euler=axis.to_track_quat('-Z','Y').to_euler()
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',export_lights=True,export_yup=True,export_cameras=False)
# Preview is rendered from a clean import of the actual GLB. No preview rig in export.
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(OUT))
scene=bpy.context.scene
def area(n,p,target,size,power,col):
    l=bpy.data.lights.new(n,'AREA');l.energy=power*RADIANCE_SCALE;l.shape='DISK';l.size=size;l.color=col
    o=bpy.data.objects.new(n,l);scene.collection.objects.link(o);o.location=p;o.rotation_euler=(Vector(target)-Vector(p)).to_track_quat('-Z','Y').to_euler()
area('Cool overhead bounce',(-.55,-.34,3.4),(0,.2,0),3.7,91,(.87,.93,1))
area('Open side ambient',(-.25,-2.8,2.3),(-.4,.7,1),3.5,45,(.91,.95,1))
scene.world=bpy.data.worlds.new('Studio');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.16,.17,.16,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.26*RADIANCE_SCALE
scene.view_settings.exposure=-math.log2(RADIANCE_SCALE)
cam=bpy.data.cameras.new('Preview');co=bpy.data.objects.new('Preview',cam);scene.collection.objects.link(co);scene.camera=co
co.location=(.79,-3.58,2.48);co.rotation_euler=(Vector((-.24,.43,1.04))-co.location).to_track_quat('-Z','Y').to_euler();cam.lens=24
scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=True
scene.view_settings.view_transform='AgX';scene.render.resolution_x=1120;scene.render.resolution_y=720;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=93;scene.render.filepath=str(PREVIEW);bpy.ops.render.render(write_still=True)
