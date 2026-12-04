"""Re-import delivered GLBs, exercise their rigs, render the review plate."""
from pathlib import Path
from math import radians

import bpy
from mathutils import Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets-src" / "previews"
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
actors = []
for i, slug in enumerate(("elliot_vane", "clara_orth", "owen_pike")):
    bpy.ops.import_scene.gltf(filepath=str(ROOT/"assets/models"/(slug+".glb")))
    arm = next(o for o in bpy.context.selected_objects if o.type=="ARMATURE")
    for sign, side in [(1,".L"),(-1,".R")]:
        for joint,axis,angle in [("UpperArm",(0,1,0),sign*(58+i*2)),("Forearm",(0,0,1),-sign*(12+i*4))]:
            pb = arm.pose.bones[joint+side]
            local = pb.bone.matrix_local.to_quaternion().inverted() @ Vector(axis)
            pb.rotation_quaternion = Quaternion(local,radians(angle))
    arm.location.x += (i-1)*1.13
    arm.rotation_euler.z += radians([12,-4,-15][i])
    actors.append(arm)

def aim(obj, point):
    obj.rotation_euler = (Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

def lamp(name, pos, size, power, color):
    bpy.ops.object.light_add(type="AREA",location=pos)
    obj=bpy.context.object
    obj.name=name
    obj.data.energy=power
    obj.data.shape="DISK"
    obj.data.size=size
    obj.data.color=color
    aim(obj,(0,0,1))

bpy.ops.mesh.primitive_plane_add(size=200)
ground=bpy.context.object
mat=bpy.data.materials.new("Institutional grey")
mat.diffuse_color=(.18,.207,.19,1)
ground.data.materials.append(mat)
world=bpy.data.worlds.new("Office ambient")
scene.world=world
world.use_nodes=True
bg=next(n for n in world.node_tree.nodes if n.type=="BACKGROUND")
bg.inputs[0].default_value=(.72,.79,.78,1)
bg.inputs[1].default_value=.55
lamp("Window",(-2,-3,4),5,270,(1,.93,.84))
lamp("Bounce",(3,-1,3),4,140,(.83,.91,1))
lamp("Crown",(0,2,4.2),3.7,210,(.95,1,.95))
bpy.ops.object.camera_add(location=(0,-6,2.1))
cam=bpy.context.object
scene.camera=cam
cam.data.type="ORTHO"
scene.render.engine="CYCLES"
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.render.resolution_percentage=100
scene.view_settings.view_transform="Standard"
def render(name,size,scale,position,focus):
    scene.render.resolution_x,scene.render.resolution_y=size
    cam.data.ortho_scale=scale
    cam.location=position
    aim(cam,focus)
    scene.render.filepath=str(OUT/(name+".png"))
    bpy.ops.render.render(write_still=True)
render("halden_cast",(1100,680),3.45,(0,-6,1.98),(0,0,.91))
for i,(arm,slug,h) in enumerate(zip(actors,("elliot","clara","owen"),(1.78,1.68,1.81))):
    x=(i-1)*1.13
    render(slug+"_portrait",(440,520),.63,(x+.17,-3,h+.03),(x,0,h-.245))
