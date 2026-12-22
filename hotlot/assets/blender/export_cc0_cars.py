#!/usr/bin/env python3
"""Export original CC0 car GLBs into packed Hot Lot mesh blobs.

Cars are fictional/original public-domain models. No real marques or logos.
Units become Roblox studs. Y=0 is the ground. Nose points toward -Z.
"""

from __future__ import annotations

import math
import os
import struct

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets", "meshes", "cc0")
OUT = os.path.join(ROOT, "assets", "meshes", "packed")
os.makedirs(OUT, exist_ok=True)

STUD = 1.0 / 0.28
TARGET_LENGTH = {
    "Apex": 16.4,
    "Blade": 16.2,
    "Sable": 16.6,
    "Rhea": 16.0,
    "Thunder": 17.2,
}

CARS = ("Apex", "Blade", "Sable", "Rhea", "Thunder")

ROLE_BODY = 0
ROLE_GLASS = 1
ROLE_WHEEL = 2
ROLE_LIGHT = 3
ROLE_TRIM = 4

MAT_PLASTIC = 0
MAT_GLASS = 1
MAT_METAL = 2
MAT_NEON = 3
MAT_RUBBER = 4


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_from_linear(c: float) -> float:
    c = max(0.0, min(1.0, c))
    if c <= 0.0031308:
        return 12.92 * c
    return 1.055 * (c ** (1.0 / 2.4)) - 0.055


def mat_info(mat) -> tuple[tuple[int, int, int], int, int, bool]:
    name = (mat.name if mat else "").lower()
    color = (0.7, 0.7, 0.72)
    metal = 0.0
    rough = 0.4
    alpha = 1.0
    if mat and mat.use_nodes:
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            base = bsdf.inputs["Base Color"].default_value
            color = (base[0], base[1], base[2])
            metal = bsdf.inputs["Metallic"].default_value
            rough = bsdf.inputs["Roughness"].default_value
            if "Alpha" in bsdf.inputs:
                alpha = bsdf.inputs["Alpha"].default_value
    rgb = tuple(int(round(srgb_from_linear(c) * 255)) for c in color)
    role = ROLE_TRIM
    material = MAT_PLASTIC
    tint = False
    if "glass" in name or "backlight" in name or "lens" in name:
        role = ROLE_GLASS
        material = MAT_GLASS
    elif "tire" in name or "rubber" in name:
        role = ROLE_WHEEL
        material = MAT_RUBBER
    elif "light" in name or "lamp" in name or "reflector" in name:
        role = ROLE_LIGHT
        material = MAT_NEON
    elif "paint" in name:
        role = ROLE_BODY
        material = MAT_PLASTIC
        tint = True
        rgb = (255, 255, 255)
    elif metal > 0.55 or "chrome" in name or "rim" in name or "brake" in name:
        material = MAT_METAL
    if "wheel" in name:
        role = ROLE_WHEEL
    return rgb, role, material, tint


def world_bounds(objects):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for ob in objects:
        for corner in ob.bound_box:
            w = ob.matrix_world @ Vector(corner)
            mins = Vector((min(mins.x, w.x), min(mins.y, w.y), min(mins.z, w.z)))
            maxs = Vector((max(maxs.x, w.x), max(maxs.y, w.y), max(maxs.z, w.z)))
    return mins, maxs


def to_roblox(v: Vector, origin: Vector, scale: float) -> tuple[float, float, float]:
    # Blender Z-up, glTF front is typically -Y after import.
    x = (v.x - origin.x) * scale
    y = (v.z - origin.z) * scale
    z = -(v.y - origin.y) * scale
    return (x, y, z)


def write_part(buf: bytearray, name: str, role: int, material: int, tint: bool, verts, norms, cols, tris) -> None:
    name_b = name.encode("utf-8")[:60]
    buf += struct.pack("<H", len(name_b))
    buf += name_b
    buf += struct.pack("<BBB", role, material, 1 if tint else 0)
    buf += struct.pack("<II", len(verts), len(tris))
    for p in verts:
        buf += struct.pack("<fff", *p)
    for n in norms:
        buf += struct.pack("<fff", *n)
    for c in cols:
        buf += struct.pack("<BBB", *c)
    for t in tris:
        buf += struct.pack("<III", *t)


def sample_image(img, uv) -> tuple[int, int, int]:
    if img is None:
        return (220, 220, 224)
    w, h = img.size
    if w == 0 or h == 0:
        return (220, 220, 224)
    u = uv[0] % 1.0
    v = uv[1] % 1.0
    x = min(w - 1, max(0, int(u * (w - 1))))
    y = min(h - 1, max(0, int(v * (h - 1))))
    px = img.pixels
    i = (y * w + x) * img.channels
    r = px[i]
    g = px[i + 1] if img.channels > 1 else r
    b = px[i + 2] if img.channels > 2 else r
    return (
        int(round(srgb_from_linear(r) * 255)),
        int(round(srgb_from_linear(g) * 255)),
        int(round(srgb_from_linear(b) * 255)),
    )


def export_tevy(car_id: str, objects) -> None:
    mins, maxs = world_bounds(objects)
    size = maxs - mins
    length = max(size.x, size.y)
    scale = TARGET_LENGTH[car_id] / max(length, 0.001)
    origin = Vector(((mins.x + maxs.x) * 0.5, (mins.y + maxs.y) * 0.5, mins.z))
    parts = []
    for ob in objects:
        mesh = ob.data
        mesh.calc_loop_triangles()
        # Split by material so paint can be tinted independently.
        by_mat: dict[int, list] = {}
        for tri in mesh.loop_triangles:
            by_mat.setdefault(tri.material_index, []).append(tri)
        for mat_index, tris in by_mat.items():
            mat = ob.material_slots[mat_index].material if mat_index < len(ob.material_slots) else None
            rgb, role, material, tint = mat_info(mat)
            if "wheel" in ob.name.lower():
                role = ROLE_WHEEL
            verts = []
            norms = []
            cols = []
            faces = []
            index = {}
            for tri in tris:
                ids = []
                for loop_index, vert_index in zip(tri.loops, tri.vertices):
                    key = (vert_index, loop_index)
                    if key not in index:
                        world = ob.matrix_world @ mesh.vertices[vert_index].co
                        normal = (ob.matrix_world.to_3x3() @ mesh.vertices[vert_index].normal).normalized()
                        rx, ry, rz = to_roblox(world, origin, scale)
                        nx, ny, nz = normal.x, normal.z, -normal.y
                        index[key] = len(verts)
                        verts.append((rx, ry, rz))
                        norms.append((nx, ny, nz))
                        cols.append(rgb)
                    ids.append(index[key])
                faces.append(tuple(ids))
            if len(faces) == 0 or len(faces) > 20000:
                raise RuntimeError(f"{car_id} part {ob.name} has {len(faces)} tris")
            part_name = f"{ob.name}_{mat.name if mat else 'mat'}"
            parts.append((part_name, role, material, tint, verts, norms, cols, faces))
    write_car(car_id, parts)


def export_mint(car_id: str, objects) -> None:
    mins, maxs = world_bounds(objects)
    size = maxs - mins
    length = max(size.x, size.y, size.z)
    # Mint files are authored undersized; fit to a real car length.
    scale = TARGET_LENGTH[car_id] / max(length, 0.001)
    origin = Vector(((mins.x + maxs.x) * 0.5, (mins.y + maxs.y) * 0.5, mins.z))
    paint_verts, paint_norms, paint_cols, paint_tris = [], [], [], []
    rest_verts, rest_norms, rest_cols, rest_tris = [], [], [], []
    paint_index, rest_index = {}, {}
    for ob in objects:
        mesh = ob.data
        mesh.calc_loop_triangles()
        uv_layer = mesh.uv_layers.active
        img = None
        if ob.material_slots and ob.material_slots[0].material:
            mat = ob.material_slots[0].material
            if mat.use_nodes:
                for node in mat.node_tree.nodes:
                    if node.type == "TEX_IMAGE" and node.image:
                        img = node.image
                        break
        for tri in mesh.loop_triangles:
            colors = []
            for loop_index in tri.loops:
                uv = uv_layer.data[loop_index].uv if uv_layer else (0.0, 0.0)
                colors.append(sample_image(img, uv))
            avg = tuple(sum(c[i] for c in colors) / 3.0 for i in range(3))
            lum = 0.2126 * avg[0] + 0.7152 * avg[1] + 0.0722 * avg[2]
            sat = max(avg) - min(avg)
            is_paint = lum > 145 and sat < 55
            verts = paint_verts if is_paint else rest_verts
            norms = paint_norms if is_paint else rest_norms
            cols = paint_cols if is_paint else rest_cols
            faces = paint_tris if is_paint else rest_tris
            index = paint_index if is_paint else rest_index
            ids = []
            for loop_index, vert_index, col in zip(tri.loops, tri.vertices, colors):
                key = (ob.name, vert_index, loop_index)
                if key not in index:
                    world = ob.matrix_world @ mesh.vertices[vert_index].co
                    normal = (ob.matrix_world.to_3x3() @ mesh.loops[loop_index].normal).normalized()
                    rx, ry, rz = to_roblox(world, origin, scale)
                    nx, ny, nz = normal.x, normal.z, -normal.y
                    index[key] = len(verts)
                    verts.append((rx, ry, rz))
                    norms.append((nx, ny, nz))
                    cols.append((255, 255, 255) if is_paint else col)
                ids.append(index[key])
            faces.append(tuple(ids))
    parts = []
    if paint_tris:
        parts.append(("body_paint", ROLE_BODY, MAT_PLASTIC, True, paint_verts, paint_norms, paint_cols, paint_tris))
    if rest_tris:
        parts.append(("body_detail", ROLE_TRIM, MAT_PLASTIC, False, rest_verts, rest_norms, rest_cols, rest_tris))
    for part in parts:
        if len(part[7]) > 20000:
            raise RuntimeError(f"{car_id} {part[0]} has {len(part[7])} tris")
    write_car(car_id, parts)


def write_car(car_id: str, parts) -> None:
    buf = bytearray()
    buf += b"HLCM"
    buf += struct.pack("<I", len(parts))
    total = 0
    for part in parts:
        write_part(buf, *part)
        total += len(part[7])
    path = os.path.join(OUT, f"{car_id}.hlcm")
    with open(path, "wb") as f:
        f.write(buf)
    print(f"{car_id}: {len(parts)} parts, {total} tris, {len(buf)} bytes")


def main() -> None:
    for car_id in CARS:
        reset()
        path = os.path.join(SRC, f"{car_id}.glb")
        bpy.ops.import_scene.gltf(filepath=path)
        objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
        if car_id == "Blade":
            export_mint(car_id, objects)
        else:
            export_tevy(car_id, objects)


if __name__ == "__main__":
    main()
