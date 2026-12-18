"""Imports each building twice (GLB mesh, 3DGS PLY via Blender 5.3's native splat import),
places them side by side, renders an EEVEE preview, and saves out/showcase.blend.

  "/mnt/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup \
      --python "$(wslpath -w tools/blender/showcase_splats.py)"   # writes docs/previews/old-town-blender.png
"""
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "out")
GLB_DIR = os.path.join(HERE, "..", "..", "assets", "models", "old-town")
PNG = os.path.abspath(os.path.join(HERE, "..", "..", "docs", "previews", "old-town-blender.png"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

x = -3.6
for name in ("timber_house", "bell_tower"):
    bpy.ops.import_scene.gltf(filepath=os.path.join(GLB_DIR, name + ".glb"))
    mesh = bpy.context.selected_objects[0]
    mesh.location.x = x
    bpy.ops.wm.ply_import(filepath=os.path.join(OUT_DIR, name + "_splat.ply"), forward_axis="Y", up_axis="Z")
    splat = bpy.context.selected_objects[0]
    splat.location.x = x + 1.8
    print(f"[import] {splat.name}: type={splat.type} data={type(splat.data).__name__} "
          f"subtype={getattr(splat.data, 'type', '-')} points={len(getattr(splat.data, 'points', []))} "
          f"attrs={sorted(a.name for a in splat.data.attributes)[:12]}")
    x += 4.2

bpy.ops.object.camera_add(location=(0.3, -16.5, 7.5), rotation=(math.radians(76), 0, 0))
scene.camera = bpy.context.active_object
scene.camera.data.lens = 38
scene.camera.location.z = 3.6
scene.camera.rotation_euler.x = math.radians(84)
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), math.radians(10), math.radians(-35)))
bpy.context.active_object.data.energy = 2.4
world = bpy.data.worlds.new("World")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.74, 0.86, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
scene.world = world
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
ground = bpy.context.active_object
gm = bpy.data.materials.new("ground")
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.36, 0.5, 0.3, 1)
ground.data.materials.append(gm)

scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1600, 800
scene.render.filepath = PNG
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_DIR, "showcase.blend"))
print("[done]", PNG)
