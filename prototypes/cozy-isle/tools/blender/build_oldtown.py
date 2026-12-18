"""Builds the old-town buildings (timber house, bell tower) in Blender and exports
GLB meshes plus 3D Gaussian Splat PLYs sampled from the same surfaces.

Run (from WSL):
  "/mnt/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup \
      --python "$(wslpath -w tools/blender/build_oldtown.py)" -- "$(wslpath -w assets/models/old-town)"

Production tool only: the GLB/PLY files are the maintained output; the game never runs this.
Blender is Z-up; the door faces -Y, which glTF/Godot turn into +Z (the cozy-isle front).
"""
import math
import os
import random
import struct
import sys

import bpy
from mathutils import Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
# Splat PLYs and .blend files go next to this script (out/ has .gdignore so Godot skips them).
SPLAT_OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
random.seed(7)

PALETTE = {
    "stone": (0.55, 0.53, 0.50),
    "stone_dark": (0.38, 0.37, 0.36),
    "stone_warm": (0.66, 0.60, 0.52),
    "quoin": (0.78, 0.74, 0.66),
    "plaster": (0.90, 0.85, 0.74),
    "timber": (0.24, 0.15, 0.10),
    "roof": (0.62, 0.27, 0.18),
    "slate": (0.27, 0.33, 0.38),
    "window": (0.16, 0.22, 0.30),
    "frame": (0.86, 0.82, 0.72),
    "door": (0.40, 0.25, 0.14),
    "brick": (0.56, 0.32, 0.24),
    "brass": (0.78, 0.60, 0.26),
    "clock": (0.93, 0.90, 0.80),
    "iron": (0.12, 0.12, 0.13),
}
_mats: dict = {}


def mat(key: str) -> bpy.types.Material:
    if key not in _mats:
        m = bpy.data.materials.new(key)
        bsdf = m.node_tree.nodes["Principled BSDF"]
        # PALETTE is sRGB (what the splats store); Principled/glTF base color is linear.
        lin = tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in PALETTE[key])
        bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.35 if key in ("brass", "window") else 0.9
        if key == "brass":
            bsdf.inputs["Metallic"].default_value = 0.8
        _mats[key] = m
    return _mats[key]


def _mesh_obj(name, verts, faces, key, loc=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.materials.append(mat(key))
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = rot
    bpy.context.collection.objects.link(ob)
    return ob


def box(key, size, loc, rot=(0, 0, 0), name="box"):
    x, y, z = (s * 0.5 for s in size)
    v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return _mesh_obj(name, v, f, key, loc, rot)


def prism_y(key, width, depth, height, base_z, name="gable"):
    """Triangular prism, ridge along Y, base on z=base_z."""
    w, d = width * 0.5, depth * 0.5
    v = [(-w, -d, 0), (w, -d, 0), (0, -d, height), (-w, d, 0), (w, d, 0), (0, d, height)]
    f = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (0, 2, 5, 3)]
    return _mesh_obj(name, v, f, key, (0, 0, base_z))


def pyramid(key, half, height, base_z, name="spire"):
    v = [(-half, -half, 0), (half, -half, 0), (half, half, 0), (-half, half, 0), (0, 0, height)]
    f = [(0, 3, 2, 1), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
    return _mesh_obj(name, v, f, key, (0, 0, base_z))


def cyl(key, r1, r2, depth, loc, rot=(0, 0, 0), verts=12, name="cyl"):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat(key))
    return ob


def beam(p0, p1, t=0.05, key="timber"):
    """Timber beam between two points (thin box along the segment)."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    ob = box(key, (t, t, d.length), (a + b) * 0.5, name="beam")
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


def window(cx, face_y, cz, w=0.2, h=0.26, sign=-1, axis="y"):
    """Dark pane with a light frame on a wall facing ±Y (axis y) or ±X (axis x)."""
    out = 0.012 * sign
    if axis == "y":
        box("frame", (w + 0.05, 0.02, h + 0.05), (cx, face_y + out, cz))
        box("window", (w, 0.025, h), (cx, face_y + out * 1.6, cz))
        box("frame", (w + 0.08, 0.05, 0.035), (cx, face_y + out * 2, cz - h * 0.5 - 0.03))
    else:
        box("frame", (0.02, w + 0.05, h + 0.05), (face_y + out, cx, cz))
        box("window", (0.025, w, h), (face_y + out * 1.6, cx, cz))
        box("frame", (0.05, w + 0.08, 0.035), (face_y + out * 2, cx, cz - h * 0.5 - 0.03))


def timber_wall_y(x0, x1, y, z0, z1, posts, braces=True):
    """Half-timber pattern on a wall plane at y, spanning x0..x1, z0..z1."""
    beam((x0, y, z0), (x1, y, z0), 0.06)
    beam((x0, y, z1), (x1, y, z1), 0.06)
    xs = [x0 + (x1 - x0) * i / posts for i in range(posts + 1)]
    for x in xs:
        beam((x, y, z0), (x, y, z1))
    if braces:
        beam((xs[0], y, z0), (xs[1], y, z1))
        beam((xs[-1], y, z0), (xs[-2], y, z1))


def timber_wall_x(y0, y1, x, z0, z1, posts):
    beam((x, y0, z0), (x, y1, z0), 0.06)
    beam((x, y0, z1), (x, y1, z1), 0.06)
    ys = [y0 + (y1 - y0) * i / posts for i in range(posts + 1)]
    for y in ys:
        beam((x, y, z0), (x, y, z1))
    beam((x, ys[0], z0), (x, ys[1], z1))
    beam((x, ys[-1], z0), (x, ys[-2], z1))


def build_timber_house():
    W, D = 1.5, 1.4
    G = 0.62  # ground floor height
    box("stone", (W, D, G), (0, 0, G / 2), name="plinth")
    box("stone_dark", (W + 0.06, D + 0.06, 0.08), (0, 0, 0.04), name="footing")
    # Jettied upper floors overhang the stone ground floor.
    UW, UD = W + 0.12, D + 0.12
    for i, (z0, h) in enumerate(((G, 0.56), (G + 0.56, 0.5))):
        grow = 0.06 * i
        uw, ud = UW + grow, UD + grow
        box("plaster", (uw, ud, h), (0, 0, z0 + h / 2), name=f"floor{i + 1}")
        fy, by, sx = -ud / 2 - 0.02, ud / 2 + 0.02, uw / 2 + 0.02
        timber_wall_y(-uw / 2, uw / 2, fy, z0 + 0.03, z0 + h - 0.03, 4)
        timber_wall_y(-uw / 2, uw / 2, by, z0 + 0.03, z0 + h - 0.03, 4)
        timber_wall_x(-ud / 2, ud / 2, sx, z0 + 0.03, z0 + h - 0.03, 3)
        timber_wall_x(-ud / 2, ud / 2, -sx, z0 + 0.03, z0 + h - 0.03, 3)
        for wx in (-uw * 0.25 + 0.02, uw * 0.25 - 0.02):
            window(wx, fy, z0 + h * 0.52, 0.18, 0.22)
            window(wx, by, z0 + h * 0.52, 0.18, 0.22, sign=1)
        window(0, sx, z0 + h * 0.52, 0.18, 0.22, sign=1, axis="x")
        window(0, -sx, z0 + h * 0.52, 0.18, 0.22, axis="x")
    top = G + 1.06
    gw, gd, gh = UW + 0.06, UD + 0.06, 0.95
    prism_y("plaster", gw, gd, gh, top, name="gable")
    for y in (-gd / 2 - 0.02, gd / 2 + 0.02):
        beam((0, y, top), (0, y, top + gh - 0.08))
        beam((-gw * 0.27, y, top + gh * 0.45), (gw * 0.27, y, top + gh * 0.45))
        window(0, y, top + gh * 0.25, 0.14, 0.18, sign=-1 if y < 0 else 1)
    # Steep roof: two slabs with overhang, plus a ridge cap.
    slope = math.atan2(gh, gw / 2)
    run = math.hypot(gw / 2, gh) + 0.16
    for s in (-1, 1):
        box("roof", (run, gd + 0.24, 0.07),
            (s * (gw / 4 + 0.02), 0, top + gh / 2 + 0.06), rot=(0, s * slope, 0), name="roof")
    box("roof", (0.1, gd + 0.26, 0.08), (0, 0, top + gh + 0.07), name="ridge")
    box("brick", (0.18, 0.18, 0.7), (0.35, 0.25, top + gh * 0.55 + 0.1), name="chimney")
    box("stone_dark", (0.22, 0.22, 0.05), (0.35, 0.25, top + gh * 0.55 + 0.47), name="chimney_cap")
    # Ground floor: door, windows, step.
    fy = -D / 2
    box("door", (0.3, 0.04, 0.46), (-0.3, fy - 0.01, 0.23 + 0.02), name="door")
    cyl("door", 0.15, 0.15, 0.04, (-0.3, fy - 0.01, 0.48), rot=(math.pi / 2, 0, 0), verts=10, name="door_arch")
    box("stone_dark", (0.42, 0.18, 0.05), (-0.3, fy - 0.09, 0.025), name="step")
    window(0.32, fy, 0.36, 0.26, 0.22)
    window(0, D / 2, 0.36, 0.26, 0.22, sign=1)


def build_bell_tower():
    S = 1.24
    SH = 3.3
    box("stone_dark", (S + 0.24, S + 0.24, 0.28), (0, 0, 0.14), name="plinth")
    box("stone_warm", (S, S, SH), (0, 0, 0.28 + SH / 2), name="shaft")
    # Alternating corner quoins.
    q = 0.2
    for i in range(int(SH / q)):
        z = 0.28 + q * (i + 0.5)
        long_side = 0.26 if i % 2 == 0 else 0.16
        for sx in (-1, 1):
            for sy in (-1, 1):
                box("quoin", (long_side, 0.16, q - 0.025),
                    (sx * (S / 2 - long_side / 2 + 0.015), sy * (S / 2 - 0.065), z))
                box("quoin", (0.16, long_side, q - 0.025),
                    (sx * (S / 2 - 0.065), sy * (S / 2 - long_side / 2 + 0.015), z))
    # Bands, clock faces, slit windows.
    for z in (1.45, 0.28 + SH):
        box("stone", (S + 0.1, S + 0.1, 0.1), (0, 0, z), name="band")
    cz = 2.95
    for ang in range(4):
        r = Matrix.Rotation(ang * math.pi / 2, 4, "Z")
        p = r @ Vector((0, -S / 2 - 0.02, cz))
        face = cyl("clock", 0.3, 0.3, 0.04, p, rot=(math.pi / 2, 0, ang * math.pi / 2), verts=20, name="clock")
        cyl("iron", 0.33, 0.33, 0.025, r @ Vector((0, -S / 2 - 0.005, cz)),
            rot=(math.pi / 2, 0, ang * math.pi / 2), verts=20, name="clock_rim")
        h1 = r @ Vector((0.0, -S / 2 - 0.045, cz + 0.1))
        h2 = r @ Vector((0.08, -S / 2 - 0.045, cz - 0.04))
        beam(r @ Vector((0, -S / 2 - 0.045, cz)), h1, 0.03, "iron")
        beam(r @ Vector((0, -S / 2 - 0.045, cz)), h2, 0.03, "iron")
        for wz in (1.0, 2.1):
            if ang == 0 and wz == 1.0:
                continue
            pw = r @ Vector((0, -S / 2 - 0.012, wz))
            o = box("window", (0.1, 0.03, 0.34), pw, rot=(0, 0, ang * math.pi / 2), name="slit")
            box("frame", (0.16, 0.025, 0.4), r @ Vector((0, -S / 2 - 0.004, wz)), rot=(0, 0, ang * math.pi / 2))
        del face, o
    # Door.
    box("door", (0.34, 0.05, 0.56), (0, -S / 2 - 0.01, 0.28 + 0.28), name="door")
    cyl("door", 0.17, 0.17, 0.05, (0, -S / 2 - 0.01, 0.84), rot=(math.pi / 2, 0, 0), verts=12, name="door_arch")
    box("quoin", (0.48, 0.07, 0.07), (0, -S / 2 - 0.02, 1.04), name="lintel")
    # Belfry: open stage with corner piers, bell and headstock.
    bz = 0.33 + SH
    box("stone", (S + 0.04, S + 0.04, 0.08), (0, 0, bz), name="belfry_floor")
    P, PH = 0.26, 0.92
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("stone_warm", (P, P, PH), (sx * (S / 2 - P / 2), sy * (S / 2 - P / 2), bz + PH / 2), name="pier")
    for ang in range(4):
        r = Matrix.Rotation(ang * math.pi / 2, 4, "Z")
        box("stone", (S - 2 * P + 0.02, 0.1, 0.12), r @ Vector((0, -S / 2 + 0.05, bz + 0.18)),
            rot=(0, 0, ang * math.pi / 2), name="parapet")
        arch = cyl("stone_warm", (S - 2 * P) / 2, (S - 2 * P) / 2, 0.12, r @ Vector((0, -S / 2 + 0.06, bz + PH - 0.02)),
                   rot=(math.pi / 2, 0, ang * math.pi / 2), verts=16, name="arch")
        del arch
    box("timber", (S - 0.1, 0.1, 0.1), (0, 0, bz + PH - 0.16), name="headstock")
    cyl("brass", 0.25, 0.1, 0.36, (0, 0, bz + PH - 0.42), verts=16, name="bell")
    cyl("brass", 0.28, 0.25, 0.05, (0, 0, bz + PH - 0.62), verts=16, name="bell_lip")
    top = bz + PH
    box("stone", (S + 0.18, S + 0.18, 0.14), (0, 0, top + 0.07), name="cornice")
    pyramid("slate", S / 2 + 0.06, 1.7, top + 0.14, name="spire")
    for ang in range(4):
        r = Matrix.Rotation(ang * math.pi / 2, 4, "Z")
        p = r @ Vector((0, -S / 2 + 0.05, top + 0.36))
        dormer = prism_y("slate", 0.24, 0.2, 0.22, 0, name="dormer")
        dormer.location = p
        dormer.rotation_euler = (0, 0, ang * math.pi / 2)
        box("window", (0.12, 0.02, 0.12), r @ Vector((0, -S / 2 - 0.05, top + 0.42)), rot=(0, 0, ang * math.pi / 2))
    cyl("iron", 0.02, 0.02, 0.5, (0, 0, top + 0.14 + 1.7 + 0.22), verts=6, name="finial_rod")
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.07, location=(0, 0, top + 1.98))
    bpy.context.active_object.data.materials.append(mat("brass"))


def finish(name: str) -> bpy.types.Object:
    obs = [o for o in bpy.context.collection.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    ob.data.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for poly in ob.data.polygons:
        poly.use_smooth = False
    return ob


def export_glb(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True)


def sample_splats(ob, density: float):
    """Area-weighted surface samples -> flat oriented Gaussians (surfels) in Blender coordinates."""
    me = ob.data
    me.calc_loop_triangles()
    tris = []
    for lt in me.loop_triangles:
        a, b, c = (me.vertices[i].co.copy() for i in lt.vertices)
        tris.append((a, b, c, lt.normal.copy(), PALETTE[me.materials[lt.material_index].name], lt.area))
    total = sum(t[5] for t in tris)
    n_target = int(total * density)
    radius = 0.75 / math.sqrt(density)
    splats = []
    for a, b, c, n, col, area in tris:
        k = area * density
        count = int(k) + (1 if random.random() < k - int(k) else 0)
        q = Vector((0, 0, 1)).rotation_difference(n)
        for _ in range(count):
            u, v = random.random(), random.random()
            if u + v > 1:
                u, v = 1 - u, 1 - v
            p = a + (b - a) * u + (c - a) * v + n * 0.002
            j = 1.0 + random.uniform(-0.07, 0.07)  # slight value jitter reads as material texture
            rgb = tuple(min(1.0, max(0.0, ch * j)) for ch in col)
            splats.append((p, n, rgb, q))
    print(f"[splat] {ob.name}: area {total:.2f}, target {n_target}, wrote {len(splats)}, r {radius:.4f}")
    return splats, radius


def write_splat_ply(path, splats, radius):
    """Standard 3DGS PLY (INRIA layout, SH degree 0)."""
    sh0 = 0.28209479177387814
    props = ["x", "y", "z", "nx", "ny", "nz", "f_dc_0", "f_dc_1", "f_dc_2", "opacity",
             "scale_0", "scale_1", "scale_2", "rot_0", "rot_1", "rot_2", "rot_3"]
    head = "ply\nformat binary_little_endian 1.0\nelement vertex %d\n" % len(splats)
    head += "".join("property float %s\n" % p for p in props) + "end_header\n"
    ls, lt = math.log(radius), math.log(radius * 0.08)
    opacity_logit = math.log(0.98 / 0.02)
    with open(path, "wb") as f:
        f.write(head.encode("ascii"))
        for p, n, rgb, q in splats:
            f.write(struct.pack("<17f", p.x, p.y, p.z, n.x, n.y, n.z,
                                *((ch - 0.5) / sh0 for ch in rgb), opacity_logit,
                                ls, ls, lt, q.w, q.x, q.y, q.z))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(SPLAT_OUT, exist_ok=True)
    for name, builder, density in (("timber_house", build_timber_house, 380.0),
                                   ("bell_tower", build_bell_tower, 280.0)):
        reset()
        builder()
        ob = finish(name)
        print(f"[mesh] {name}: {len(ob.data.polygons)} faces, dims {tuple(round(d, 2) for d in ob.dimensions)}")
        export_glb(ob, os.path.join(OUT, name + ".glb"))
        splats, r = sample_splats(ob, density)
        write_splat_ply(os.path.join(SPLAT_OUT, name + "_splat.ply"), splats, r)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SPLAT_OUT, name + ".blend"))


main()
