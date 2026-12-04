"""Use: blender -b --factory-startup -P assets-src/shiftfloor_preview.py.
The preview reloads the actual shipped GLB; lights and camera are preview-only.
"""
import math
from pathlib import Path
import bpy
from mathutils import Vector

root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/"assets/models/shiftfloor.glb"))
objs=[o for o in bpy.context.scene.objects if o.type=="MESH"]
tris=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in objs)
print("Reimport:",len(objs),"meshes;",tris,"triangles")
assert tris>10000 and len(objs)>=26 and all(math.isfinite(c) for o in objs for v in o.data.vertices for c in v.co)
s=bpy.context.scene
s.world=bpy.data.worlds.new("Institutional grey");s.world.use_nodes=True
bg=s.world.node_tree.nodes.get("Background");bg.inputs[0].default_value=(.35,.39,.39,1);bg.inputs[1].default_value=.68
def light(name,loc,at,power,size,rgb):
    a=bpy.data.lights.new(name,"AREA");a.energy=power;a.shape="DISK";a.size=size;a.color=rgb
    ob=bpy.data.objects.new(name,a);s.collection.objects.link(ob);ob.location=loc
    ob.rotation_euler=(Vector(at)-ob.location).to_track_quat("-Z","Y").to_euler()
light("Fluorescent softbox",(-1.9,-2.5,6.6),(0,.5,0),460,5.2,(.90,1,.96))
light("Door fill",(3,-1,4.2),(1,1,1),156,3,(.98,.97,.87))
light("West bounce",(-5,2,4.5),(-1,1,1),128,4,(.85,.94,1))
bpy.ops.object.camera_add(location=(-5.7,-10.8,6.8))
c=bpy.context.object;c.rotation_euler=(Vector((.12,.14,1.34))-c.location).to_track_quat("-Z","Y").to_euler()
c.data.type="ORTHO";c.data.ortho_scale=11.15;s.camera=c
s.render.engine="CYCLES";s.cycles.samples=6;s.cycles.use_denoising=True
s.view_settings.view_transform="AgX"
s.render.resolution_x=1440;s.render.resolution_y=1000;s.render.resolution_percentage=100
s.render.image_settings.file_format="PNG";s.render.filepath=str(root/"assets-src/shiftfloor_preview.png")
bpy.ops.render.render(write_still=True)
