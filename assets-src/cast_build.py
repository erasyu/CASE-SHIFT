"""Rebuild the three Halden characters: run cast_plates.py, then Blender -b -P this file.

Units in the drafting functions are turnaround sheet pixels (front X, depth
towards the viewer, sheet Y down). GLBs are metres, centred between the soles.
Only the procedurally created scene in this background process is used.
"""
import math
import json
import struct
import tempfile
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
CACHE = Path(tempfile.gettempdir()) / "halden-cast-plates"
TAU = math.tau
CAST = {
    # front/back centres, sole row, height, crown row, chin row, shoulder row, hem
    "elliot": ("elliot_vane", 187.5, 503.5, 264, 1.78, 14, 55, 74, 151),
    "clara": ("clara_orth", 181.5, 504.5, 260, 1.68, 10, 52, 70, 151),
    "owen": ("owen_pike", 201.5, 504, 266, 1.81, 12, 57, 78, 149),
}
# From the locked plates: the centreline follows the actual subject, not the
# rectangular crop. Each row is left silhouette / centre / right silhouette / Y.
PORTRAIT = {
    "elliot": [(323,367,397,66),(282,372,440,92),(262,378,467,122),
               (259,385,477,152),(284,396,473,188),(294,398,470,215),
               (290,401,467,242),(294,402,462,263),(301,402,462,277),
               (308,402,458,303),(318,403,455,321),(335,400,448,347),(371,400,427,365)],
    "clara": [(321,355,386,37),(274,351,439,60),(246,349,470,91),
              (229,343,489,124),(241,315,472,208),(246,312,459,240),
              (251,311,450,266),(259,317,446,301),(265,322,439,316),
              (279,323,428,349),(288,326,416,368),(302,329,399,388),(320,333,365,404)],
    "owen": [(301,327,353,74),(267,325,398,93),(249,322,417,115),
             (238,323,431,142),(256,328,427,182),(267,328,420,214),
             (275,333,415,238),(281,342,415,252),(288,344,413,265),
             (296,347,411,282),(306,348,405,300),(319,352,397,317),(342,354,375,331)],
}
BADGE = {"elliot": (351,722,441,820), "clara": (294,799,410,898), "owen": (328,649,396,772)}


def xyz(p):
    x, d, y = p
    return (x*unit, -d*unit, (sole-y)*unit)


def body_uv(p, back=False):
    x, d, y = p
    return ((bc-x if back else fc+x)/1024, 1-y/1024)


def lock_uv(x, y):
    return x*0.6875/1024, 1-(312+y*0.6875)/1024


def mesh(name, verts, faces, bone, custom_uv=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(p) for p in verts], [], faces)
    data.materials.append(mat)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    uv = data.uv_layers.new(name="Halden_Plates")
    for poly in data.polygons:
        back = sum(verts[i][1] for i in poly.vertices) / len(poly.vertices) < 0
        for loop in poly.loop_indices:
            i = data.loops[loop].vertex_index
            uv.data[loop].uv = custom_uv(poly.index, i, back) if custom_uv else body_uv(verts[i], back)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    for i, p in enumerate(verts):
        weights = bone(p) if callable(bone) else {bone: 1.0}
        for joint, w in weights.items():
            if w > 0:
                group = obj.vertex_groups.get(joint) or obj.vertex_groups.new(name=joint)
                group.add([i], w, 'REPLACE')
    obj.parent = arm
    mod = obj.modifiers.new("Halden skeleton", "ARMATURE")
    mod.object = arm
    return obj


def rings(name, rows, bone, n=16, axis="y", sign=1, chest=False):
    # centre x/depth/y, two cross-section radii. Polygon edge positions
    # alternate slightly between rows to avoid vertical mannequin fluting.
    vs = []
    for j, (cx, cd, cy, a, b) in enumerate(rows):
        for i in range(n):
            t = TAU*i/n
            c, s = math.cos(t), math.sin(t)
            if axis == "y":
                vs.append((cx+a*c, cd+b*s, cy))
            else:
                vs.append((sign*cx, cd+a*c, cy+b*s))
    fs = [tuple(reversed(range(n)))]
    for j in range(len(rows)-1):
        for i in range(n):
            k, l = j*n+i, j*n+(i+1)%n
            fs.append((k,l,l+n,k+n))
    fs.append(tuple(range(len(vs)-n,len(vs))))
    def chest_uv(f,i,back):
        x,d,y=vs[i]
        if back: return body_uv(vs[i],True)
        return (552+6*(x+38))/1024, 1-(328+6*(y-48))/1024
    return mesh(name, vs, fs, bone, chest_uv if chest else None)


def blend(a,b,t):
    t = min(1,max(0,t))
    return {a:1-t,b:t}


def joint(name, a, b, parent=None):
    bone = arm.data.edit_bones.new(name)
    bone.head, bone.tail = xyz(a), xyz(b)
    if parent:
        bone.parent = arm.data.edit_bones[parent]


def torso_weight(p):
    return blend("Pelvis","Spine", (141-p[2])/29)


def build():
    global arm,mat,fc,bc,sole,unit
    slug,fc,bc,sole,height,top,chin,sh,hem = CAST[who]
    female, rolled = who == "clara", who == "owen"
    unit = height/(sole-top)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm = bpy.data.objects.new(slug, bpy.data.armatures.new("Halden_Humanoid"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    joint("Pelvis",(0,0,149),(0,0,127))
    joint("Spine",(0,0,127),(0,0,sh),"Pelvis")
    joint("Neck",(0,0,sh),(0,0,chin),"Spine")
    joint("Head",(0,0,chin),(0,0,top),"Neck")
    for sign, side in [(1,".L"),(-1,".R")]:
        for name,a,b,parent in [
                ("Clavicle",(0,0,sh),(24,0,sh),"Spine"),
                ("UpperArm",(24,0,sh),(70,0,sh+3),"Clavicle"+side),
                ("Forearm",(70,0,sh+3),(103,0,sh+5),"UpperArm"+side),
                ("Hand",(103,0,sh+5),(125,0,sh+6),"Forearm"+side),
                ("Thigh",(12,0,143),(17,0,198),"Pelvis"),
                ("Shin",(17,0,198),(20,0,sole-15),"Thigh"+side),
                ("Foot",(20,0,sole-15),(20,16,sole-3),"Shin"+side)]:
            joint(name+side,(a[0]*sign,*a[1:]),(b[0]*sign,*b[1:]),parent)
    bpy.ops.object.mode_set(mode="OBJECT")
    mat = bpy.data.materials.new(slug+"_cloth_and_skin")
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(CACHE/f"{who}.png"))
    tex.image.pack()
    mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .88
    width = 0.92 if female else 1.0
    rings("Garment",[(0,0,y,a*width,b) for y,a,b in [
        (chin+3,9,7),(sh-11,23,11),(sh-4,33,12),(sh+6,32,14),
        (sh+16,31,15),(108,30,14),(125,30 if not rolled else 26,13),
        (hem-4,33 if not rolled else 27,15),(hem,33 if not rolled else 26,14.7)]],torso_weight,24,chest=True)
    rings("Neck",[(0,0,chin-8,8,7.8),(0,0,chin+5,7.4,8),(0,0,sh-8,10,9)],"Neck")
    for sign, side in [(-1,".R"),(1,".L")]:
        def armw(p):
            x = abs(p[0])
            if x < 32: return blend("Clavicle"+side,"UpperArm"+side,(x-19)/13)
            if x < 92: return blend("UpperArm"+side,"Forearm"+side,(x-63)/14)
            return blend("Forearm"+side,"Hand"+side,(x-100)/8)
        sleeve_end = 73 if rolled else (98 if female else 101)
        rows = [(20,0,sh,7.8,7.8),(26,0,sh,10.2,10.5),(32,0,sh,11.3,11.2),(44,0,sh+1,10.2,10),
                (59,0,sh+2.7,8.7,8.5),(69,0,sh+3,8.1,8)]
        if rolled:
            rows.extend([(70,0,sh+3,9,8.7),(sleeve_end,0,sh+3,8.2,8.4)])
        else:
            rows.extend([(76,0,sh+3.4,7.7,7.8),(sleeve_end-3,0,sh+4.4,6.6,6.9),
                         (sleeve_end,0,sh+4.4,6.6,6.5)])
        rings("Sleeve"+side,rows,armw,14,"x",sign)
        rings("Wrist_and_palm"+side,[(sleeve_end-1,.2,sh+4,6.2 if rolled else 4.7,5.5 if rolled else 3.2),
              (90 if rolled else sleeve_end+1,.2,sh+4.4,5 if rolled else 4.2,4 if rolled else 3),
              (104,.3,sh+5,3.8,2.6),(111,.5,sh+5,5.5,2.5),(116,.5,sh+5.5,5.4,1.9)],
              armw,12,"x",sign)
        for j,(d,length) in enumerate([(4.3,11),(1.7,13),(-1,12),(-3.7,9)]):
            rings("Digit%d%s"%(j+2,side),[(115,d,sh+5.5,1.5,1.65),(120,d*1.14,sh+6,1.3,1.25),
                  (116+length,d*1.20,sh+6.6,0.8,.72)],"Hand"+side,8,"x",sign)
        rings("Thumb"+side,[(107,3.7,sh+5,2.0,2.3),(110,6.2,sh+6.4,1.8,1.8),
              (115,8.4,sh+7.6,1.2,1.2)],"Hand"+side,8,"x",sign)
        def legw(p):
            if p[2]<160: return blend("Pelvis","Thigh"+side,(p[2]-133)/20)
            return blend("Thigh"+side,"Shin"+side,(p[2]-190)/15)
        rings("Trouser"+side,[(sign*x,d,y,a*width,b) for x,d,y,a,b in [
            (12,0,138,14.2,12.7),(13,0,151,15,14),(14,-.4,164,13.4,12.8),(15,0,183,12.4,11.3),
            (16,1.3,198,11.6,10.8),(17,-.3,204,11.1,10),(18,-1,222,10.5,9.7),
            (20,-1.2,sole-21,9.7,8.6),(20,0,sole-16,9.9,9.2),(20,-.2,sole-12,9.5,8.8)]],legw)
        rings("Shoe"+side,[(sign*x,d,y,a*width,b) for x,d,y,a,b in [
            (20,-.7,sole-18,7.3,7.5),(20,0,sole-14,8,9),(20.3,3,sole-9,9.3,13.1),
            (21,5,sole-5,10,16.9),(21,5,sole-2.1,10.1,17.1),(21,5,sole,9.8,16.8)]],"Foot"+side)
    # A sculpted facial cage: temples, eye sockets, cheek planes, nose bridge,
    # alae and chin have independent depth. Portrait landmarks wrap over it.
    vs, uv, fs, idxfront = [],[],[],set()
    xs = [-1,-.88,-.68,-.46,-.25,-.13,0,.13,.25,.46,.68,.88,1]
    levels = [(0,.38,4,0),(.055,.68,8,0),(.14,.91,11,0),(.24,1,13,0),
              (.38,1,13.6,1),(.48,.97,12.6,2.2),(.56,.96,13.6,3),(.64,.92,14,5.4),
              (.69,.90,13.5,2.2),(.77,.85,14.3,1.3),(.84,.80,14,1),(.93,.68,13.8,1),(1,.42,12,1)]
    for j,(t,w,depth,bump) in enumerate(levels):
        left,mid,right,py = PORTRAIT[who][j]
        for k,r in enumerate(xs):
            a = abs(r)
            d = depth*math.sqrt(max(0,1-r*r))**.67 + bump*math.exp(-(r/.17)**2)
            if j in (5,6): d -= (1.7 if j==5 else .7)*math.exp(-((a-.47)/.22)**2)
            vs.append((r*w*(15.8 if female else 15.1),d,top+(chin-top)*t))
            # At the eye line map left and right irises explicitly. The source
            # camera is three-quarter, with unequal apparent cheek widths.
            if j in (4,5,6):
                eyes={"elliot":(357,438),"clara":(273,372),"owen":(301,368)}[who]
                ep=eyes[int(r>0)]
                px=mid+(ep-mid)*a/.46 if a<=.46 else ep+((right if r>0 else left)-ep)*(a-.46)/.54
            else: px = mid+(right-mid)*r if r>=0 else mid+(mid-left)*r
            tilt = (-12*r if who=="owen" else -2*r if female else 0)*math.sin(t*math.pi)
            uv.append(lock_uv(px,py+tilt))
        for k in range(1,12):
            ang=math.pi*k/12
            vs.append((math.cos(ang)*w*(15.8 if female else 15.1),
                       -math.sin(ang)*((13.5 if not female else 14.5)*w+1.6),top+(chin-top)*t))
            uv.append(None)
    n=24
    for j in range(len(levels)-1):
        for k in range(n):
            p=j*n+k;q=j*n+(k+1)%n
            if k<12: idxfront.add(len(fs))
            fs.append((p,q,q+n,p+n))
    fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
    mesh("Head",vs,fs,"Head",lambda f,i,b:uv[i] if f in idxfront else body_uv(vs[i],True))
    for sign,side in [(-1,".R"),(1,".L")]:
        # A separate folded pinna catches light in profile; the helix and bowl
        # sample the unobstructed ear on each character's own locked portrait.
        ew,eh,ex,ey={"elliot":(12,28,270,249),"clara":(16,28,491,260),
                     "owen":(11,24,439,210)}[who]
        outline=[(-.36,-1),(.48,-.93),(.8,-.52),(.78,.02),(.31,.78),
                 (-.10,1),(-.54,.79),(-.77,.25),(-.69,-.55)]
        vs=[];earuv=[];fs=[]
        for scale,spread in [(1,.1),(.88,1.9),(.55,2.1),(.28,.95)]:
            for dx,dy in outline:
                vs.append((sign*(14+spread-.7*dy),.1+dx*3.5*scale,(top+chin)*.5+3.0+dy*5.4*scale))
                earuv.append(lock_uv(ex+dx*ew*scale,ey+dy*eh*scale))
        for j in range(3):
            for k in range(9):
                a=j*9+k;b=j*9+(k+1)%9
                fs.append((a,b,b+9,a+9))
        fs.extend([tuple(range(27,36)),tuple(reversed(range(9)))])
        mesh("Pinna"+side,vs,fs,"Head",lambda f,i,b:earuv[i])
    if female:
        rings("Low_chignon",[(0,-11,33,5,4),(0,-14,36,8,7),(0,-16,41,9,8),
              (0,-15,46,7,6),(0,-13,49,4,3)],"Head")
    # The card stands off the garment. Its printed face comes from the dossier,
    # not from a stock texture or an unreadable synthetic face label.
    cy={"clara":102,"elliot":107,"owen":120}[who]
    aw,ah=(7.1,7.4) if not rolled else (8.4,11.7)
    front=15.5
    pts=[(-aw,front,cy-ah),(aw,front,cy-ah),(aw,front+.7,cy+ah),(-aw,front+.7,cy+ah)]
    pts+= [(x,d-.9,y) for x,d,y in pts]
    x0,y0,x1,y1=BADGE[who]
    corners=[lock_uv(x0,y0),lock_uv(x1,y0),lock_uv(x1,y1),lock_uv(x0,y1)]
    mesh("Credential",pts,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],
         torso_weight,lambda f,i,b:corners[i%4])
    bpy.context.view_layer.objects.active=arm
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"assets-src"/(slug+".blend")))
    # Keep editable garment pieces in the blend. In the runtime mesh, batch
    # everything except the replaceable ID and independently selectable head.
    bpy.ops.object.select_all(action="DESELECT")
    pieces=[o for o in bpy.context.scene.objects if o.type=="MESH" and o.name not in ("Credential","Head")]
    for o in pieces:o.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.join()
    bpy.context.object.name="Body"
    out=ROOT/"assets/models"/(slug+".glb")
    bpy.ops.export_scene.gltf(filepath=str(out),
                              export_format="GLB",export_animations=False,export_all_influences=False)
    # glTF skin matrices are world-relative. Export skinned mesh nodes at scene
    # level as recommended by Khronos, retaining the skeleton's own hierarchy.
    blob=out.read_bytes()
    length=struct.unpack_from("<I",blob,12)[0]
    tree=json.loads(blob[20:20+length])
    roots=tree["scenes"][tree.get("scene",0)]["nodes"]
    for node in tree["nodes"]:
        for i in node.get("children",[])[:]:
            if "skin" in tree["nodes"][i]:
                node["children"].remove(i)
                roots.append(i)
        if node.get("children")==[]:node.pop("children")
    meta=json.dumps(tree,separators=(",",":")).encode()
    meta+=b" "*(-len(meta)%4)
    chunks=struct.pack("<I4s",len(meta),b"JSON")+meta+blob[20+length:]
    out.write_bytes(struct.pack("<4sII",b"glTF",2,12+len(chunks))+chunks)


if not bpy.app.background:
    raise RuntimeError("Run as a separate background Blender process")
bpy.context.preferences.filepaths.save_version = 0
for who in CAST:
    build()
