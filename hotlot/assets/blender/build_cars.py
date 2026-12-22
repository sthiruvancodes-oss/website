#!/usr/bin/env python3
"""Build original Hot Lot cars in Blender.

Fictional cars in the classes kids actually want: hypercar, wedge supercar,
luxury coupe, rear-engine sport, and muscle. No real marques, badges, logos,
kidney grilles, horseshoe grilles, or 1:1 copies.

Units = Roblox studs. Y=0 is the ground. Exports FBX + OBJ, PNG previews,
and CarKits.luau for runtime assembly.
"""

from __future__ import annotations

import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
PREVIEW = os.path.join(ROOT, "assets", "preview")
KITS_OUT = os.path.join(ROOT, "src", "shared", "CarKits.luau")

os.makedirs(MODELS, exist_ok=True)
os.makedirs(PREVIEW, exist_ok=True)

CAR_IDS = ("Apex", "Blade", "Sable", "Rhea", "Thunder")


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 32
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("HotLotWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.045, 0.05, 0.07, 1)
    bg.inputs[1].default_value = 0.55


def mat(name: str, color: tuple[float, float, float], roughness: float = 0.35, metallic: float = 0.12, emit: float = 0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    elif "Emission" in bsdf.inputs:
        bsdf.inputs["Emission"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*color, 1)
    return m


def bevel(ob: bpy.types.Object, width: float = 0.08) -> None:
    mod = ob.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 3
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)


def make_wedge_mesh(name: str, size: tuple[float, float, float]) -> bpy.types.Mesh:
    """Roblox WedgePart: full height at +Z, slope down toward -Z."""
    sx, sy, sz = size
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    # Local Roblox verts, then convert to Blender (x, -z, y).
    rverts = [
        (-hx, -hy, -hz),
        (hx, -hy, -hz),
        (-hx, -hy, hz),
        (hx, -hy, hz),
        (-hx, hy, hz),
        (hx, hy, hz),
    ]
    bverts = [(x, -z, y) for x, y, z in rverts]
    faces = [
        (0, 1, 3, 2),
        (2, 3, 5, 4),
        (0, 2, 4),
        (1, 5, 3),
        (0, 4, 5, 1),
    ]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(bverts, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def rbx_to_blender(loc: tuple[float, float, float]) -> tuple[float, float, float]:
    rx, ry, rz = loc
    return (rx, -rz, ry)


class KitBuilder:
    def __init__(self, car_id: str, display: str, class_name: str, house: str):
        self.car_id = car_id
        self.display = display
        self.class_name = class_name
        self.house = house
        self.parts: list[dict] = []
        self.objects: list[bpy.types.Object] = []
        self.collection = bpy.data.collections.new(car_id)
        bpy.context.scene.collection.children.link(self.collection)

    def _link(self, ob: bpy.types.Object) -> None:
        self.collection.objects.link(ob)
        if ob.name in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.unlink(ob)
        self.objects.append(ob)

    def add(
        self,
        name: str,
        loc: tuple[float, float, float],
        size: tuple[float, float, float],
        color: tuple[float, float, float],
        shape: str = "Block",
        rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
        material: str = "SmoothPlastic",
        role: str = "body",
        roughness: float = 0.28,
        metallic: float = 0.22,
        emit: float = 0.0,
        do_bevel: bool = True,
    ) -> bpy.types.Object:
        sx, sy, sz = size
        bx, by, bz = rbx_to_blender(loc)

        if shape == "Cylinder":
            bpy.ops.mesh.primitive_cylinder_add(radius=0.5, depth=1, location=(bx, by, bz), vertices=32)
            ob = bpy.context.object
            # Roblox cylinder axis is X. Blender default axis is Z.
            ob.rotation_euler = Euler((0.0, math.radians(90.0), 0.0))
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
            ob.scale = (sx, sz, sy)
        elif shape == "Ball":
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=(bx, by, bz), segments=24, ring_count=16)
            ob = bpy.context.object
            ob.scale = (sx, sz, sy)
        elif shape == "Wedge":
            mesh = make_wedge_mesh(f"{self.car_id}_{name}_mesh", size)
            ob = bpy.data.objects.new(f"{self.car_id}_{name}", mesh)
            bpy.context.scene.collection.objects.link(ob)
            ob.location = (bx, by, bz)
        else:
            bpy.ops.mesh.primitive_cube_add(size=1, location=(bx, by, bz))
            ob = bpy.context.object
            ob.scale = (sx, sz, sy)

        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        if rotation != (0.0, 0.0, 0.0):
            ob.rotation_euler = Euler(
                (math.radians(rotation[0]), math.radians(-rotation[2]), math.radians(rotation[1]))
            )
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        if do_bevel and shape in ("Block", "Wedge"):
            bevel(ob, 0.05 if role != "glass" else 0.015)
        if shape in ("Cylinder", "Ball"):
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.shade_smooth()
        ob.location = (bx, by, bz)
        ob.name = f"{self.car_id}_{name}"
        ob.data.materials.append(mat(f"{self.car_id}_{name}_mat", color, roughness, metallic, emit))
        self._link(ob)
        self.parts.append(
            {
                "name": name,
                "shape": shape,
                "size": [round(sx, 3), round(sy, 3), round(sz, 3)],
                "offset": [round(loc[0], 3), round(loc[1], 3), round(loc[2], 3)],
                "rotation": [round(rotation[0], 2), round(rotation[1], 2), round(rotation[2], 2)],
                "color": [round(c, 4) for c in color],
                "material": material,
                "role": role,
            }
        )
        return ob

    def join_export(self) -> bpy.types.Object:
        bpy.ops.object.select_all(action="DESELECT")
        for ob in self.objects:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = self.objects[0]
        bpy.ops.object.duplicate()
        dupes = [o for o in bpy.context.selected_objects]
        bpy.context.view_layer.objects.active = dupes[0]
        bpy.ops.object.join()
        joined = bpy.context.object
        joined.name = f"{self.car_id}_Mesh"
        return joined


def wheels(b: KitBuilder, track: float, wheelbase: float, radius: float, width: float, rubber, z_off: float = 0.0) -> None:
    d = radius * 2
    zf = -wheelbase + z_off
    zr = wheelbase + z_off
    y = radius
    rim = (0.78, 0.8, 0.84)
    dark = (0.22, 0.23, 0.26)
    for i, (x, z) in enumerate(((-track, zf), (track, zf), (-track, zr), (track, zr)), start=1):
        b.add(f"wheel{i}", (x, y, z), (width, d, d), rubber, "Cylinder", role="wheel", material="Rubber", roughness=0.92, metallic=0.0, do_bevel=False)
        outer = x + (width * 0.52 if x > 0 else -width * 0.52)
        b.add(f"rim{i}", (outer, y, z), (0.08, d * 0.62, d * 0.62), dark, "Cylinder", role="chrome", material="Metal", metallic=0.72, do_bevel=False)
        b.add(
            f"hub{i}",
            (x + (width * 0.58 if x > 0 else -width * 0.58), y, z),
            (0.1, d * 0.26, d * 0.26),
            rim,
            "Cylinder",
            role="chrome",
            material="Metal",
            metallic=0.88,
            do_bevel=False,
        )


def fenders(b: KitBuilder, body, track: float, wheelbase: float, radius: float, z_off: float = 0.0, flare: float = 0.42) -> None:
    zf = -wheelbase + z_off
    zr = wheelbase + z_off
    y = radius + 0.18
    for side, x in (("L", -track + 0.18), ("R", track - 0.18)):
        b.add(f"archF{side}", (x, y, zf), (flare, 0.55, radius * 1.7), body)
        b.add(f"archR{side}", (x, y, zr), (flare, 0.58, radius * 1.85), body)


def glass(b: KitBuilder, name: str, loc, size, rot=(0, 0, 0)) -> None:
    b.add(name, loc, size, (0.07, 0.11, 0.16), role="glass", material="Glass", roughness=0.04, metallic=0.0, rotation=rot)


def build_apex(b: KitBuilder) -> None:
    """Hyperion Apex — long, low hypercar. Original oval intake, not a horseshoe."""
    body = (0.07, 0.28, 0.62)
    dark = (0.04, 0.04, 0.05)
    chrome = (0.8, 0.82, 0.86)
    lamp = (0.72, 0.9, 1.0)
    tail = (1.0, 0.16, 0.12)
    rubber = (0.05, 0.05, 0.06)
    accent = (0.95, 0.78, 0.22)
    glass_c = (0.08, 0.12, 0.16)

    track, wb, radius, width = 2.95, 4.35, 0.86, 0.7
    b.add("chassis", (0, 0.48, 0.05), (4.6, 0.22, 13.4), dark, role="chassis", material="Metal", metallic=0.4)
    b.add("floor", (0, 0.62, 0.1), (5.15, 0.22, 12.6), body)
    b.add("splitter", (0, 0.28, -7.05), (5.7, 0.1, 0.85), dark, role="trim")
    b.add("nose", (0, 0.62, -6.15), (5.05, 0.55, 2.15), body, "Wedge", (0, 180, 0))
    b.add("hood", (0, 0.92, -3.55), (5.2, 0.28, 4.5), body)
    b.add("hoodSlope", (0, 1.08, -1.55), (4.9, 0.22, 1.3), body, "Wedge")
    b.add("cabin", (0, 1.48, 0.55), (4.55, 1.05, 3.7), body)
    b.add("roof", (0, 2.08, 0.72), (3.95, 0.16, 2.7), body)
    b.add("cPillarL", (-2.15, 1.48, 2.15), (0.28, 0.7, 1.15), body)
    b.add("cPillarR", (2.15, 1.48, 2.15), (0.28, 0.7, 1.15), body)
    b.add("engineDeck", (0, 1.12, 4.15), (5.25, 0.42, 3.15), body)
    b.add("tail", (0, 0.88, 6.35), (5.55, 0.72, 1.25), body)
    b.add("diffuser", (0, 0.34, 7.05), (5.15, 0.24, 0.7), dark, role="trim")
    b.add("haunchL", (-2.72, 0.95, 3.85), (0.55, 0.72, 2.9), body)
    b.add("haunchR", (2.72, 0.95, 3.85), (0.55, 0.72, 2.9), body)
    glass(b, "windshield", (0, 1.52, -1.35), (4.15, 0.85, 0.08), (42, 0, 0))
    glass(b, "sideL", (-2.32, 1.52, 0.55), (0.07, 0.7, 2.7))
    glass(b, "sideR", (2.32, 1.52, 0.55), (0.07, 0.7, 2.7))
    glass(b, "rearGlass", (0, 1.52, 2.35), (3.95, 0.62, 0.08), (-32, 0, 0))
    b.add("intake", (0, 0.58, -7.18), (2.15, 0.42, 0.14), dark, role="trim")
    b.add("lampL", (-1.95, 0.78, -7.12), (1.45, 0.12, 0.12), lamp, role="light", material="Neon", emit=5.0)
    b.add("lampR", (1.95, 0.78, -7.12), (1.45, 0.12, 0.12), lamp, role="light", material="Neon", emit=5.0)
    b.add("tailBar", (0, 1.02, 7.02), (5.05, 0.12, 0.1), tail, role="light", material="Neon", emit=3.4)
    b.add("wing", (0, 1.72, 6.45), (5.35, 0.08, 0.72), accent, role="trim")
    b.add("wingL", (-2.2, 1.38, 6.35), (0.1, 0.58, 0.1), dark, role="trim")
    b.add("wingR", (2.2, 1.38, 6.35), (0.1, 0.58, 0.1), dark, role="trim")
    b.add("mirrorL", (-2.55, 1.28, -1.05), (0.48, 0.14, 0.28), body)
    b.add("mirrorR", (2.55, 1.28, -1.05), (0.48, 0.14, 0.28), body)
    b.add("skirtL", (-2.62, 0.42, 0.15), (0.12, 0.12, 9.6), accent, role="trim")
    b.add("skirtR", (2.62, 0.42, 0.15), (0.12, 0.12, 9.6), accent, role="trim")
    b.add("bumperF", (0, 0.38, -7.28), (5.55, 0.22, 0.22), chrome, role="chrome", material="Metal", metallic=0.78)
    b.add("canopyHint", (0, 1.92, 0.55), (3.7, 0.08, 2.4), glass_c, role="glass", material="Glass", roughness=0.04)
    fenders(b, body, track, wb, radius, z_off=0.1)
    wheels(b, track=track, wheelbase=wb, radius=radius, width=width, rubber=rubber, z_off=0.1)


def build_blade(b: KitBuilder) -> None:
    """Vesper Blade — angular wedge supercar. Full-width slash lamp, not Y-lamps."""
    body = (0.78, 0.1, 0.08)
    dark = (0.04, 0.04, 0.05)
    chrome = (0.76, 0.78, 0.82)
    lamp = (0.5, 0.88, 1.0)
    tail = (1.0, 0.2, 0.16)
    rubber = (0.05, 0.05, 0.06)
    accent = (0.08, 0.08, 0.1)

    track, wb, radius, width = 2.92, 4.15, 0.84, 0.68
    b.add("chassis", (0, 0.44, 0.15), (4.5, 0.2, 13.0), dark, role="chassis", material="Metal", metallic=0.4)
    b.add("floor", (0, 0.58, 0.2), (5.05, 0.2, 12.2), body)
    b.add("nose", (0, 0.52, -6.05), (5.15, 0.48, 2.6), body, "Wedge", (0, 180, 0))
    b.add("hood", (0, 0.82, -3.35), (5.2, 0.22, 4.1), body, rotation=(-6, 0, 0))
    b.add("cowl", (0, 1.05, -0.85), (4.85, 0.28, 1.2), body)
    b.add("cabin", (0, 1.46, 1.35), (4.55, 1.02, 3.15), body)
    b.add("canopy", (0, 2.04, 1.25), (3.85, 0.16, 2.35), (0.07, 0.11, 0.16), role="glass", material="Glass", roughness=0.04)
    b.add("engineDeck", (0, 1.08, 4.25), (5.25, 0.48, 2.85), body)
    b.add("tail", (0, 0.86, 6.25), (5.55, 0.78, 1.15), body)
    b.add("diffuser", (0, 0.32, 6.9), (5.1, 0.22, 0.62), dark, role="trim")
    glass(b, "windshield", (0, 1.48, -0.15), (4.15, 0.88, 0.08), (50, 0, 0))
    glass(b, "sideL", (-2.32, 1.48, 1.35), (0.07, 0.68, 2.35))
    glass(b, "sideR", (2.32, 1.48, 1.35), (0.07, 0.68, 2.35))
    b.add("slash", (0, 0.62, -7.22), (4.85, 0.1, 0.1), lamp, role="light", material="Neon", emit=5.2)
    b.add("tailBar", (0, 0.98, 6.88), (5.15, 0.12, 0.1), tail, role="light", material="Neon", emit=3.2)
    b.add("wing", (0, 1.82, 6.15), (5.25, 0.08, 0.62), accent, role="trim")
    b.add("wingPost", (0, 1.42, 6.05), (0.14, 0.62, 0.14), dark, role="trim")
    b.add("skirtL", (-2.58, 0.4, 0.2), (0.12, 0.12, 9.4), accent, role="trim")
    b.add("skirtR", (2.58, 0.4, 0.2), (0.12, 0.12, 9.4), accent, role="trim")
    b.add("mirrorL", (-2.55, 1.28, 0.05), (0.55, 0.14, 0.26), body)
    b.add("mirrorR", (2.55, 1.28, 0.05), (0.55, 0.14, 0.26), body)
    b.add("sideIntakeL", (-2.68, 0.92, 3.15), (0.16, 0.4, 1.25), dark, role="trim")
    b.add("sideIntakeR", (2.68, 0.92, 3.15), (0.16, 0.4, 1.25), dark, role="trim")
    b.add("bumperF", (0, 0.32, -7.28), (5.45, 0.2, 0.22), chrome, role="chrome", material="Metal", metallic=0.72)
    fenders(b, body, track, wb, radius, z_off=0.15)
    wheels(b, track=track, wheelbase=wb, radius=radius, width=width, rubber=rubber, z_off=0.15)


def build_sable(b: KitBuilder) -> None:
    """Nordvik Sable — long-hood luxury coupe. Wide hex intake, not kidneys."""
    body = (0.58, 0.6, 0.64)
    dark = (0.05, 0.05, 0.06)
    chrome = (0.82, 0.84, 0.88)
    lamp = (0.9, 0.95, 1.0)
    tail = (0.85, 0.08, 0.1)
    rubber = (0.06, 0.06, 0.07)

    track, wb, radius, width = 2.78, 3.95, 0.84, 0.58
    b.add("chassis", (0, 0.5, 0.05), (4.4, 0.22, 12.4), dark, role="chassis", material="Metal", metallic=0.4)
    b.add("sill", (0, 0.68, 0.1), (5.05, 0.28, 11.5), body)
    b.add("hood", (0, 1.05, -3.25), (5.15, 0.32, 4.9), body)
    b.add("hoodSlope", (0, 1.18, -0.95), (4.85, 0.18, 1.15), body, "Wedge")
    b.add("nose", (0, 0.88, -6.05), (5.1, 0.62, 1.25), body)
    b.add("cabin", (0, 1.62, 1.05), (4.7, 1.15, 4.15), body)
    b.add("roof", (0, 2.28, 1.15), (4.15, 0.16, 3.15), body)
    b.add("deck", (0, 1.12, 4.55), (5.15, 0.48, 2.25), body)
    b.add("lip", (0, 1.42, 5.55), (4.7, 0.1, 0.42), body, role="trim")
    b.add("haunchL", (-2.62, 0.98, 3.85), (0.42, 0.62, 2.4), body)
    b.add("haunchR", (2.62, 0.98, 3.85), (0.42, 0.62, 2.4), body)
    glass(b, "windshield", (0, 1.78, -1.05), (4.25, 1.05, 0.08), (32, 0, 0))
    glass(b, "rearGlass", (0, 1.85, 3.05), (4.05, 0.85, 0.08), (-26, 0, 0))
    glass(b, "sideL", (-2.4, 1.78, 1.05), (0.07, 0.85, 3.15))
    glass(b, "sideR", (2.4, 1.78, 1.05), (0.07, 0.85, 3.15))
    b.add("hexIntake", (0, 0.82, -6.72), (2.35, 0.55, 0.12), dark, role="trim")
    b.add("lampL", (-1.95, 0.92, -6.68), (1.35, 0.16, 0.1), lamp, role="light", material="Neon", emit=3.6)
    b.add("lampR", (1.95, 0.92, -6.68), (1.35, 0.16, 0.1), lamp, role="light", material="Neon", emit=3.6)
    b.add("tailL", (-1.95, 1.08, 5.75), (1.35, 0.22, 0.1), tail, role="light", material="Neon", emit=2.4)
    b.add("tailR", (1.95, 1.08, 5.75), (1.35, 0.22, 0.1), tail, role="light", material="Neon", emit=2.4)
    b.add("bumperF", (0, 0.46, -6.82), (5.35, 0.3, 0.28), chrome, role="chrome", material="Metal", metallic=0.72)
    b.add("bumperR", (0, 0.48, 5.82), (5.4, 0.32, 0.26), chrome, role="chrome", material="Metal", metallic=0.72)
    b.add("mirrorL", (-2.55, 1.48, -0.75), (0.24, 0.18, 0.42), body)
    b.add("mirrorR", (2.55, 1.48, -0.75), (0.24, 0.18, 0.42), body)
    fenders(b, body, track, wb, radius, z_off=0.05, flare=0.38)
    wheels(b, track=track, wheelbase=wb, radius=radius, width=width, rubber=rubber, z_off=0.05)


def build_rhea(b: KitBuilder) -> None:
    """Rhea Nine — compact rear-engine sport coupe. Round lamps, original greenhouse."""
    body = (0.88, 0.78, 0.16)
    dark = (0.05, 0.05, 0.06)
    chrome = (0.78, 0.8, 0.84)
    lamp = (1.0, 0.95, 0.75)
    tail = (0.95, 0.12, 0.1)
    rubber = (0.06, 0.06, 0.07)

    track, wb, radius, width = 2.68, 3.35, 0.82, 0.58
    b.add("chassis", (0, 0.48, 0.1), (4.3, 0.22, 11.2), dark, role="chassis", material="Metal", metallic=0.4)
    b.add("sill", (0, 0.66, 0.15), (4.9, 0.26, 10.4), body)
    b.add("nose", (0, 0.88, -4.85), (4.95, 0.58, 1.85), body)
    b.add("hood", (0, 1.12, -3.05), (4.75, 0.26, 2.15), body)
    b.add("cabin", (0, 1.62, 0.15), (4.55, 1.18, 3.85), body)
    b.add("roof", (0, 2.28, 0.28), (4.0, 0.16, 2.85), body)
    b.add("engineDeck", (0, 1.22, 3.45), (5.05, 0.58, 2.85), body)
    b.add("tail", (0, 0.98, 5.25), (5.15, 0.72, 1.05), body)
    b.add("haunchL", (-2.58, 1.0, 3.25), (0.48, 0.7, 2.35), body)
    b.add("haunchR", (2.58, 1.0, 3.25), (0.48, 0.7, 2.35), body)
    glass(b, "windshield", (0, 1.78, -1.55), (4.1, 1.05, 0.08), (34, 0, 0))
    glass(b, "rearGlass", (0, 1.85, 1.95), (3.9, 0.9, 0.08), (-34, 0, 0))
    glass(b, "sideL", (-2.32, 1.78, 0.15), (0.07, 0.85, 2.85))
    glass(b, "sideR", (2.32, 1.78, 0.15), (0.07, 0.85, 2.85))
    b.add("lampL", (-1.55, 0.98, -5.78), (0.22, 0.78, 0.78), lamp, "Cylinder", (0, 90, 0), role="light", material="Neon", emit=3.4, do_bevel=False)
    b.add("lampR", (1.55, 0.98, -5.78), (0.22, 0.78, 0.78), lamp, "Cylinder", (0, 90, 0), role="light", material="Neon", emit=3.4, do_bevel=False)
    b.add("tailBar", (0, 1.08, 5.82), (4.45, 0.16, 0.1), tail, role="light", material="Neon", emit=2.6)
    b.add("bumperF", (0, 0.44, -5.88), (5.15, 0.28, 0.26), chrome, role="chrome", material="Metal", metallic=0.68)
    b.add("bumperR", (0, 0.46, 5.88), (5.25, 0.3, 0.24), chrome, role="chrome", material="Metal", metallic=0.68)
    b.add("mirrorL", (-2.48, 1.48, -1.15), (0.22, 0.18, 0.4), body)
    b.add("mirrorR", (2.48, 1.48, -1.15), (0.22, 0.18, 0.4), body)
    b.add("duct", (0, 1.48, 4.15), (1.9, 0.1, 0.95), dark, role="trim")
    fenders(b, body, track, wb, radius, z_off=0.15, flare=0.4)
    wheels(b, track=track, wheelbase=wb, radius=radius, width=width, rubber=rubber, z_off=0.15)


def build_thunder(b: KitBuilder) -> None:
    """Ironbark Thunder — long-hood muscle, wide haunches, short deck."""
    body = (0.62, 0.07, 0.07)
    dark = (0.05, 0.05, 0.06)
    chrome = (0.84, 0.86, 0.9)
    lamp = (1.0, 0.94, 0.72)
    tail = (0.95, 0.1, 0.08)
    rubber = (0.05, 0.05, 0.06)
    gold = (0.78, 0.58, 0.18)

    track, wb, radius, width = 3.05, 4.25, 0.94, 0.7
    b.add("chassis", (0, 0.52, 0.1), (4.7, 0.24, 13.6), dark, role="chassis", material="Metal", metallic=0.4)
    b.add("sill", (0, 0.72, 0.15), (5.35, 0.32, 12.6), body)
    b.add("hood", (0, 1.12, -3.35), (5.45, 0.42, 6.15), body)
    b.add("hoodScoop", (0, 1.42, -2.55), (1.55, 0.24, 2.25), dark, role="trim")
    b.add("nose", (0, 0.95, -6.55), (5.4, 0.78, 1.15), body)
    b.add("cabin", (0, 1.78, 1.55), (5.05, 1.28, 4.15), body)
    b.add("roof", (0, 2.5, 1.62), (4.5, 0.18, 3.15), body)
    b.add("deck", (0, 1.22, 4.95), (5.5, 0.62, 2.25), body)
    b.add("haunchL", (-2.85, 1.05, 4.45), (0.85, 0.9, 2.9), body)
    b.add("haunchR", (2.85, 1.05, 4.45), (0.85, 0.9, 2.9), body)
    glass(b, "windshield", (0, 1.95, -0.55), (4.55, 1.15, 0.08), (28, 0, 0))
    glass(b, "rearGlass", (0, 2.02, 3.5), (4.35, 0.95, 0.08), (-20, 0, 0))
    glass(b, "sideL", (-2.58, 1.95, 1.55), (0.07, 0.95, 3.15))
    glass(b, "sideR", (2.58, 1.95, 1.55), (0.07, 0.95, 3.15))
    b.add("lampL1", (-2.05, 1.05, -7.15), (1.25, 0.22, 0.12), lamp, role="light", material="Neon", emit=2.8)
    b.add("lampL2", (-2.05, 0.76, -7.15), (1.25, 0.2, 0.12), lamp, role="light", material="Neon", emit=2.0)
    b.add("lampR1", (2.05, 1.05, -7.15), (1.25, 0.22, 0.12), lamp, role="light", material="Neon", emit=2.8)
    b.add("lampR2", (2.05, 0.76, -7.15), (1.25, 0.2, 0.12), lamp, role="light", material="Neon", emit=2.0)
    b.add("grille", (0, 0.88, -7.12), (1.85, 0.58, 0.1), gold, role="trim", metallic=0.55)
    b.add("tailL", (-2.15, 1.18, 6.15), (1.5, 0.28, 0.1), tail, role="light", material="Neon", emit=2.2)
    b.add("tailR", (2.15, 1.18, 6.15), (1.5, 0.28, 0.1), tail, role="light", material="Neon", emit=2.2)
    b.add("bumperF", (0, 0.5, -7.28), (5.7, 0.38, 0.32), chrome, role="chrome", material="Metal", metallic=0.78)
    b.add("bumperR", (0, 0.54, 6.22), (5.85, 0.4, 0.3), chrome, role="chrome", material="Metal", metallic=0.78)
    b.add("exhaustL", (-0.7, 0.38, 6.38), (0.28, 0.26, 0.26), chrome, "Cylinder", (0, 90, 0), role="chrome", material="Metal", do_bevel=False)
    b.add("exhaustR", (0.7, 0.38, 6.38), (0.28, 0.26, 0.26), chrome, "Cylinder", (0, 90, 0), role="chrome", material="Metal", do_bevel=False)
    b.add("mirrorL", (-2.72, 1.58, -0.35), (0.22, 0.22, 0.46), body)
    b.add("mirrorR", (2.72, 1.58, -0.35), (0.22, 0.22, 0.46), body)
    fenders(b, body, track, wb, radius, z_off=0.05, flare=0.48)
    wheels(b, track=track, wheelbase=wb, radius=radius, width=width, rubber=rubber, z_off=0.05)


def write_kits(builders: list[KitBuilder]) -> None:
    lines = [
        "--!strict",
        "-- Generated by assets/blender/build_cars.py — original Hot Lot silhouettes.",
        "-- Do not hand-edit; re-run the Blender script.",
        "",
        "export type KitPart = {",
        "	name: string,",
        "	shape: string,",
        "	size: { number },",
        "	offset: { number },",
        "	rotation: { number },",
        "	color: { number },",
        "	material: string,",
        "	role: string,",
        "}",
        "",
        "export type Kit = {",
        "	id: string,",
        "	displayName: string,",
        "	className: string,",
        "	house: string,",
        "	seatOffset: { number },",
        "	promptHeight: number,",
        "	parts: { KitPart },",
        "}",
        "",
        "local kits: { [string]: Kit } = {",
    ]
    seats = {
        "Apex": [0, 1.35, 0.45],
        "Blade": [0, 1.28, 1.25],
        "Sable": [0, 1.55, 0.85],
        "Rhea": [0, 1.52, 0.05],
        "Thunder": [0, 1.68, 1.45],
    }
    prompt_h = {"Apex": 2.9, "Blade": 2.8, "Sable": 3.3, "Rhea": 3.2, "Thunder": 3.5}

    def fmt_num(n: float) -> str:
        s = f"{n:.3f}".rstrip("0").rstrip(".")
        return "0" if s == "-0" else s

    def arr(vals) -> str:
        return "{ " + ", ".join(fmt_num(float(v)) for v in vals) + " }"

    for b in builders:
        lines.append(f"	{b.car_id} = {{")
        lines.append(f'		id = "{b.car_id}",')
        lines.append(f'		displayName = "{b.display}",')
        lines.append(f'		className = "{b.class_name}",')
        lines.append(f'		house = "{b.house}",')
        lines.append(f"		seatOffset = {arr(seats[b.car_id])},")
        lines.append(f"		promptHeight = {fmt_num(prompt_h[b.car_id])},")
        lines.append("		parts = {")
        for p in b.parts:
            lines.append("			{")
            lines.append(f'				name = "{p["name"]}",')
            lines.append(f'				shape = "{p["shape"]}",')
            lines.append(f"				size = {arr(p['size'])},")
            lines.append(f"				offset = {arr(p['offset'])},")
            lines.append(f"				rotation = {arr(p['rotation'])},")
            lines.append(f"				color = {arr(p['color'])},")
            lines.append(f'				material = "{p["material"]}",')
            lines.append(f'				role = "{p["role"]}",')
            lines.append("			},")
        lines.append("		},")
        lines.append("	},")
    lines.append("}")
    lines.append("")
    lines.append("return kits")
    lines.append("")
    with open(KITS_OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print("wrote", KITS_OUT)


def export_mesh(ob: bpy.types.Object, car_id: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    fbx = os.path.join(MODELS, f"{car_id}.fbx")
    obj = os.path.join(MODELS, f"{car_id}.obj")
    bpy.ops.export_scene.fbx(
        filepath=fbx,
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
    )
    bpy.ops.wm.obj_export(
        filepath=obj,
        export_selected_objects=True,
        forward_axis="NEGATIVE_Z",
        up_axis="Y",
        export_materials=True,
    )
    print("exported", fbx, obj)


def setup_preview_camera() -> None:
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    # Front three-quarter: Roblox front is -Z, which is Blender +Y.
    cam.location = (12.4, 16.8, 5.4)
    target = Vector((0.0, 0.2, 1.15))
    cam.rotation_euler = (target - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
    cam_data.lens = 50
    key_data = bpy.data.lights.new("Key", "AREA")
    key_data.energy = 1600
    key_data.size = 10
    key = bpy.data.objects.new("Key", key_data)
    bpy.context.scene.collection.objects.link(key)
    key.location = (8, 12, 11)
    fill_data = bpy.data.lights.new("Fill", "AREA")
    fill_data.energy = 520
    fill_data.size = 14
    fill = bpy.data.objects.new("Fill", fill_data)
    bpy.context.scene.collection.objects.link(fill)
    fill.location = (-11, 6, 6)
    rim_data = bpy.data.lights.new("Rim", "SPOT")
    rim_data.energy = 1100
    rim = bpy.data.objects.new("Rim", rim_data)
    bpy.context.scene.collection.objects.link(rim)
    rim.location = (-7, -12, 8)
    rim.rotation_euler = (math.radians(55), 0, math.radians(200))
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    g = bpy.context.object
    g.name = "Ground"
    g.data.materials.append(mat("Ground", (0.06, 0.06, 0.08), 0.85))


def render_preview(car_id: str, objects: list[bpy.types.Object]) -> None:
    prefixes = tuple(f"{cid}_" for cid in CAR_IDS)
    for ob in bpy.data.objects:
        if ob.name.endswith("_Mesh") or ob.name.startswith(prefixes):
            ob.hide_render = True
            ob.hide_viewport = True
    for ob in objects:
        ob.hide_render = False
        ob.hide_viewport = False
    path = os.path.join(PREVIEW, f"{car_id}.png")
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("preview", path)


def main() -> None:
    reset_scene()
    specs = [
        ("Apex", "Hyperion Apex", "Hyper", "Hyperion", build_apex),
        ("Blade", "Vesper Blade", "Super", "Vesper", build_blade),
        ("Sable", "Nordvik Sable", "Coupe", "Nordvik", build_sable),
        ("Rhea", "Rhea Nine", "Sport", "Rhea", build_rhea),
        ("Thunder", "Ironbark Thunder", "Muscle", "Ironbark", build_thunder),
    ]
    builders: list[KitBuilder] = []
    joined = []
    for car_id, display, class_name, house, fn in specs:
        b = KitBuilder(car_id, display, class_name, house)
        fn(b)
        builders.append(b)
        j = b.join_export()
        joined.append((car_id, j, b.objects))
        export_mesh(j, car_id)

    write_kits(builders)
    setup_preview_camera()
    for car_id, _j, objects in joined:
        render_preview(car_id, objects)

    blend = os.path.join(MODELS, "hotlot_cars.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    print("saved", blend)


if __name__ == "__main__":
    main()
    sys.stdout.flush()
