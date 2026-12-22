#!/usr/bin/env python3
"""Build four original Hot Lot car silhouettes in Blender 4.0.

Hatch / muscle / sport / van. No real marques, no kidney grilles, no
G-Wagon lamps, no 1:1 copies. Units = Roblox studs (Z-up in Blender).

Exports FBX + OBJ for Studio import, PNG previews, and src/shared/CarKits.luau
so the playable Rojo game uses the same part kit without MeshId uploads.
"""

from __future__ import annotations

import math
import os
import sys

import bpy
from mathutils import Euler, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
PREVIEW = os.path.join(ROOT, "assets", "preview")
KITS_OUT = os.path.join(ROOT, "src", "shared", "CarKits.luau")

os.makedirs(MODELS, exist_ok=True)
os.makedirs(PREVIEW, exist_ok=True)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("HotLotWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.04, 0.035, 0.055, 1)
    bg.inputs[1].default_value = 1.0


def mat(name: str, color: tuple[float, float, float], roughness: float = 0.4, metallic: float = 0.05, emit: float = 0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Emission" in bsdf.inputs:
        bsdf.inputs["Emission"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*color, 1)
    return m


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
        roughness: float = 0.38,
        metallic: float = 0.08,
        emit: float = 0.0,
    ) -> bpy.types.Object:
        loc_b = (loc[0], loc[2], loc[1])  # Roblox (x,y,z) -> Blender (x,z,y) wait
        # We author in Roblox space: X right, Y up, Z back (nose -Z).
        # Blender: X right, Y forward, Z up. Conversion:
        # bx, by, bz = rx, -rz, ry
        rx, ry, rz = loc
        sx, sy, sz = size
        bx, by, bz = rx, -rz, ry
        bsize = (sx, sz, sy)
        brot = (math.radians(rotation[2]), math.radians(rotation[0]), math.radians(rotation[1]))

        if shape == "Cylinder":
            bpy.ops.mesh.primitive_cylinder_add(
                radius=0.5, depth=1, location=(bx, by, bz), vertices=16
            )
            ob = bpy.context.object
            ob.scale = (bsize[0], bsize[1], bsize[2])
        elif shape == "Ball":
            bpy.ops.mesh.primitive_uv_sphere_add(
                radius=0.5, location=(bx, by, bz), segments=16, ring_count=8
            )
            ob = bpy.context.object
            ob.scale = (bsize[0], bsize[1], bsize[2])
        elif shape == "Wedge":
            bpy.ops.mesh.primitive_cube_add(size=1, location=(bx, by, bz))
            ob = bpy.context.object
            ob.scale = bsize
            # Approximate wedge by scaling a cube; Luau uses WedgePart.
        else:
            bpy.ops.mesh.primitive_cube_add(size=1, location=(bx, by, bz))
            ob = bpy.context.object
            ob.scale = bsize

        ob.rotation_euler = Euler(
            (math.radians(rotation[0]), math.radians(-rotation[2]), math.radians(rotation[1]))
        )
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        ob.location = (bx, by, bz)
        ob.name = f"{self.car_id}_{name}"
        ob.data.materials.append(
            mat(f"{self.car_id}_{name}_mat", color, roughness, metallic, emit)
        )
        self._link(ob)
        self.parts.append(
            {
                "name": name,
                "shape": shape,
                "size": [round(sx, 3), round(sy, 3), round(sz, 3)],
                "offset": [round(rx, 3), round(ry, 3), round(rz, 3)],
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


def build_pint(b: KitBuilder) -> None:
    """Kettle Pint — tall short hatch. Round kettle lamps. Steep hatch glass."""
    body = (0.55, 0.82, 0.58)  # mint cream
    dark = (0.07, 0.08, 0.10)
    glass = (0.15, 0.22, 0.28)
    chrome = (0.75, 0.78, 0.82)
    lamp = (1.0, 0.92, 0.65)
    tail = (0.95, 0.18, 0.12)
    rubber = (0.08, 0.08, 0.09)

    b.add("chassis", (0, 0.45, 0), (4.6, 0.28, 8.2), dark, role="chassis", material="Metal")
    b.add("rocker", (0, 0.72, 0.1), (5.1, 0.38, 7.6), body, role="body")
    b.add("belt", (0, 1.35, 0.15), (5.3, 1.05, 8.0), body, role="body")
    # Tall greenhouse, almost a kettle
    b.add("cabin", (0, 2.45, 0.35), (4.9, 1.35, 5.4), body, role="body")
    b.add("roof", (0, 3.22, 0.55), (4.4, 0.28, 4.6), body, role="body")
    b.add("hatchGlass", (0, 2.55, 2.55), (4.2, 1.15, 0.12), glass, role="glass", material="Glass", roughness=0.08)
    b.add("windshield", (0, 2.5, -2.15), (4.3, 1.2, 0.12), glass, role="glass", material="Glass", roughness=0.08, rotation=(18, 0, 0))
    b.add("sideGlassL", (-2.48, 2.5, 0.4), (0.08, 1.05, 4.2), glass, role="glass", material="Glass")
    b.add("sideGlassR", (2.48, 2.5, 0.4), (0.08, 1.05, 4.2), glass, role="glass", material="Glass")
    # Short snub nose
    b.add("nose", (0, 1.15, -3.55), (4.8, 0.85, 1.5), body, role="body")
    b.add("bumperF", (0, 0.7, -4.35), (4.9, 0.45, 0.45), chrome, role="chrome", material="Metal", metallic=0.6)
    b.add("bumperR", (0, 0.7, 4.25), (5.0, 0.5, 0.45), chrome, role="chrome", material="Metal", metallic=0.6)
    # Round kettle lamps
    b.add("lampL", (-1.55, 1.15, -4.25), (0.85, 0.85, 0.35), lamp, "Cylinder", (90, 0, 0), role="light", emit=2.5, roughness=0.15)
    b.add("lampR", (1.55, 1.15, -4.25), (0.85, 0.85, 0.35), lamp, "Cylinder", (90, 0, 0), role="light", emit=2.5, roughness=0.15)
    b.add("tailL", (-1.6, 1.35, 4.35), (1.1, 0.45, 0.18), tail, role="light", emit=1.5)
    b.add("tailR", (1.6, 1.35, 4.35), (1.1, 0.45, 0.18), tail, role="light", emit=1.5)
    b.add("mirrorL", (-2.75, 2.05, -1.5), (0.35, 0.25, 0.55), dark, role="trim")
    b.add("mirrorR", (2.75, 2.05, -1.5), (0.35, 0.25, 0.55), dark, role="trim")
    wheels(b, track=2.15, wheelbase=2.55, radius=0.72, width=0.42, rubber=rubber)


def build_thunder(b: KitBuilder) -> None:
    """Ironbark Thunder — long-hood muscle, wide haunches, short deck. Not a Mustang."""
    body = (0.72, 0.22, 0.10)  # ironbark red-brown
    dark = (0.06, 0.06, 0.07)
    glass = (0.12, 0.16, 0.20)
    chrome = (0.82, 0.84, 0.86)
    lamp = (1.0, 0.95, 0.75)
    tail = (0.9, 0.12, 0.08)
    rubber = (0.07, 0.07, 0.07)
    gold = (0.85, 0.65, 0.22)

    b.add("chassis", (0, 0.5, 0.2), (5.6, 0.3, 14.4), dark, role="chassis", material="Metal")
    b.add("sill", (0, 0.78, 0.3), (6.4, 0.42, 13.6), body, role="body")
    # Long hood (about half the car)
    b.add("hood", (0, 1.25, -3.4), (6.0, 0.85, 6.6), body, role="body")
    b.add("hoodScoop", (0, 1.82, -2.6), (1.6, 0.28, 2.4), dark, role="trim")
    b.add("nose", (0, 1.05, -6.7), (5.8, 0.95, 1.3), body, role="body")
    b.add("bumperF", (0, 0.65, -7.45), (6.2, 0.5, 0.55), chrome, role="chrome", material="Metal", metallic=0.7)
    # Cabin set back
    b.add("cabin", (0, 2.15, 1.55), (5.7, 1.55, 4.8), body, role="body")
    b.add("roof", (0, 3.05, 1.7), (5.1, 0.28, 3.6), body, role="body")
    b.add("windshield", (0, 2.25, -0.85), (5.2, 1.4, 0.12), glass, role="glass", material="Glass", roughness=0.08, rotation=(28, 0, 0))
    b.add("rearGlass", (0, 2.35, 3.85), (5.0, 1.15, 0.12), glass, role="glass", material="Glass", roughness=0.08, rotation=(-22, 0, 0))
    b.add("sideGlassL", (-2.88, 2.25, 1.55), (0.08, 1.1, 3.6), glass, role="glass", material="Glass")
    b.add("sideGlassR", (2.88, 2.25, 1.55), (0.08, 1.1, 3.6), glass, role="glass", material="Glass")
    # Short deck + wide haunches
    b.add("deck", (0, 1.45, 5.15), (6.1, 0.85, 2.6), body, role="body")
    b.add("haunchL", (-3.35, 1.15, 4.7), (1.1, 1.1, 3.4), body, role="body")
    b.add("haunchR", (3.35, 1.15, 4.7), (1.1, 1.1, 3.4), body, role="body")
    b.add("bumperR", (0, 0.7, 6.55), (6.6, 0.55, 0.5), chrome, role="chrome", material="Metal", metallic=0.7)
    # Stacked rectangular lamps — not round quads, not tri-bar
    b.add("lampL1", (-2.15, 1.15, -7.35), (1.3, 0.32, 0.18), lamp, role="light", emit=2.2)
    b.add("lampL2", (-2.15, 0.78, -7.35), (1.3, 0.28, 0.18), lamp, role="light", emit=1.6)
    b.add("lampR1", (2.15, 1.15, -7.35), (1.3, 0.32, 0.18), lamp, role="light", emit=2.2)
    b.add("lampR2", (2.15, 0.78, -7.35), (1.3, 0.28, 0.18), lamp, role="light", emit=1.6)
    b.add("grilleBar", (0, 0.95, -7.32), (2.2, 0.55, 0.12), gold, role="trim", metallic=0.5)
    b.add("tailL", (-2.4, 1.35, 6.55), (1.6, 0.38, 0.16), tail, role="light", emit=1.6)
    b.add("tailR", (2.4, 1.35, 6.55), (1.6, 0.38, 0.16), tail, role="light", emit=1.6)
    b.add("exhaustL", (-0.7, 0.45, 6.7), (0.28, 0.28, 0.4), chrome, "Cylinder", (90, 0, 0), role="chrome")
    b.add("exhaustR", (0.7, 0.45, 6.7), (0.28, 0.28, 0.4), chrome, "Cylinder", (90, 0, 0), role="chrome")
    wheels(b, track=2.7, wheelbase=4.15, radius=0.85, width=0.55, rubber=rubber, z_off=0.15)


def build_dart(b: KitBuilder) -> None:
    """Vexel Dart — low wedge sport. Cabin rear. Single slash lamp bar (not kidneys)."""
    body = (0.18, 0.12, 0.42)  # night violet
    dark = (0.05, 0.05, 0.07)
    glass = (0.10, 0.14, 0.22)
    chrome = (0.7, 0.72, 0.78)
    lamp = (0.55, 0.85, 1.0)
    tail = (1.0, 0.25, 0.45)
    rubber = (0.06, 0.06, 0.07)
    accent = (0.95, 0.45, 0.15)

    b.add("chassis", (0, 0.38, 0.4), (5.4, 0.22, 13.6), dark, role="chassis", material="Metal")
    b.add("floor", (0, 0.62, 0.5), (6.0, 0.32, 13.0), body, role="body")
    # Wedge nose — cabin starts far back
    b.add("noseLow", (0, 0.72, -5.6), (5.5, 0.55, 3.6), body, role="body")
    b.add("hoodWedge", (0, 1.05, -3.1), (5.7, 0.7, 5.0), body, role="body")
    b.add("cowl", (0, 1.35, -0.4), (5.5, 0.55, 1.6), body, role="body")
    b.add("cabin", (0, 1.85, 1.9), (5.2, 1.15, 3.8), body, role="body")
    b.add("canopy", (0, 2.55, 1.7), (4.4, 0.45, 2.8), glass, role="glass", material="Glass", roughness=0.06)
    b.add("windshield", (0, 1.95, -0.15), (4.8, 1.05, 0.1), glass, role="glass", material="Glass", roughness=0.06, rotation=(42, 0, 0))
    b.add("sideGlassL", (-2.62, 1.9, 1.85), (0.08, 0.85, 2.8), glass, role="glass", material="Glass")
    b.add("sideGlassR", (2.62, 1.9, 1.85), (0.08, 0.85, 2.8), glass, role="glass", material="Glass")
    b.add("engineDeck", (0, 1.15, 4.55), (5.8, 0.7, 3.2), body, role="body")
    b.add("tailKamm", (0, 1.05, 6.35), (6.1, 0.95, 1.1), body, role="body")
    b.add("diffuser", (0, 0.48, 6.7), (5.4, 0.28, 0.7), dark, role="trim")
    b.add("wing", (0, 1.85, 6.15), (5.6, 0.12, 0.7), accent, role="trim")
    b.add("wingStands", (0, 1.5, 6.05), (0.2, 0.55, 0.2), dark, role="trim")
    # Single full-width slash — deliberately NOT dual kidneys
    b.add("slashLamp", (0, 0.85, -7.15), (5.2, 0.16, 0.14), lamp, role="light", emit=4.0, roughness=0.1)
    b.add("slashBar", (0, 0.85, -7.05), (5.4, 0.08, 0.08), chrome, role="chrome")
    b.add("tailBar", (0, 1.15, 6.85), (5.6, 0.18, 0.12), tail, role="light", emit=3.0)
    b.add("mirrorL", (-2.85, 1.65, 0.2), (0.7, 0.18, 0.35), dark, role="trim")
    b.add("mirrorR", (2.85, 1.65, 0.2), (0.7, 0.18, 0.35), dark, role="trim")
    b.add("skirtL", (-3.05, 0.55, 0.4), (0.22, 0.22, 10.5), accent, role="trim")
    b.add("skirtR", (3.05, 0.55, 0.4), (0.22, 0.22, 10.5), accent, role="trim")
    wheels(b, track=2.55, wheelbase=3.85, radius=0.7, width=0.5, rubber=rubber, z_off=0.35)


def build_loaf(b: KitBuilder) -> None:
    """Boxhaul Loaf — one-box high-roof van. Snub nose, slab sides. Not a Sprinter."""
    body = (0.22, 0.38, 0.55)  # slate blue
    dark = (0.08, 0.09, 0.10)
    glass = (0.18, 0.24, 0.30)
    chrome = (0.7, 0.72, 0.74)
    lamp = (1.0, 0.93, 0.7)
    tail = (0.92, 0.2, 0.12)
    rubber = (0.08, 0.08, 0.08)
    cream = (0.9, 0.88, 0.8)

    b.add("chassis", (0, 0.5, 0.2), (5.8, 0.32, 12.2), dark, role="chassis", material="Metal")
    b.add("floor", (0, 0.85, 0.25), (6.4, 0.45, 11.8), body, role="body")
    # One-box: roof starts almost at the bumper
    b.add("box", (0, 2.55, 0.45), (6.5, 3.0, 11.2), body, role="body")
    b.add("roof", (0, 4.2, 0.5), (6.3, 0.32, 10.8), cream, role="body")
    b.add("snub", (0, 1.55, -5.85), (6.2, 1.7, 1.4), body, role="body")
    b.add("bumperF", (0, 0.7, -6.55), (6.5, 0.55, 0.5), chrome, role="chrome", material="Metal", metallic=0.55)
    b.add("bumperR", (0, 0.75, 6.35), (6.6, 0.6, 0.5), chrome, role="chrome", material="Metal", metallic=0.55)
    b.add("windshield", (0, 2.7, -5.35), (5.6, 2.2, 0.12), glass, role="glass", material="Glass", roughness=0.1)
    b.add("bandGlassL", (-3.28, 2.85, 0.3), (0.08, 1.4, 8.5), glass, role="glass", material="Glass")
    b.add("bandGlassR", (3.28, 2.85, 0.3), (0.08, 1.4, 8.5), glass, role="glass", material="Glass")
    b.add("rearGlass", (0, 2.9, 6.05), (5.4, 1.8, 0.12), glass, role="glass", material="Glass")
    # Sliding-door groove (left only) — van language without copying a brand
    b.add("doorGroove", (-3.32, 1.7, 1.1), (0.1, 0.12, 5.5), dark, role="trim")
    b.add("handle", (-3.4, 2.05, -0.6), (0.18, 0.18, 0.7), chrome, role="chrome")
    b.add("lampL", (-2.2, 1.25, -6.45), (1.1, 0.7, 0.22), lamp, role="light", emit=2.0)
    b.add("lampR", (2.2, 1.25, -6.45), (1.1, 0.7, 0.22), lamp, role="light", emit=2.0)
    b.add("tailL", (-2.4, 1.55, 6.4), (1.4, 0.9, 0.16), tail, role="light", emit=1.4)
    b.add("tailR", (2.4, 1.55, 6.4), (1.4, 0.9, 0.16), tail, role="light", emit=1.4)
    b.add("roofRackL", (-1.8, 4.5, 0.4), (0.18, 0.18, 8.0), dark, role="trim")
    b.add("roofRackR", (1.8, 4.5, 0.4), (0.18, 0.18, 8.0), dark, role="trim")
    wheels(b, track=2.55, wheelbase=3.6, radius=0.78, width=0.48, rubber=rubber, z_off=0.15)


def wheels(b: KitBuilder, track: float, wheelbase: float, radius: float, width: float, rubber, z_off: float = 0.0) -> None:
    d = radius * 2
    zf = -wheelbase + z_off
    zr = wheelbase + z_off
    y = radius
    for i, (x, z) in enumerate(((-track, zf), (track, zf), (-track, zr), (track, zr)), start=1):
        b.add(
            f"wheel{i}",
            (x, y, z),
            (width, d, d),
            rubber,
            "Cylinder",
            (0, 0, 90),
            role="wheel",
            material="Rubber",
            roughness=0.9,
            metallic=0.0,
        )
        b.add(
            f"hub{i}",
            (x + (0.02 if x > 0 else -0.02), y, z),
            (width * 0.35, d * 0.45, d * 0.45),
            (0.7, 0.72, 0.75),
            "Cylinder",
            (0, 0, 90),
            role="chrome",
            material="Metal",
            metallic=0.7,
        )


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
        "Pint": [0, 2.05, 0.4],
        "Thunder": [0, 1.85, 1.6],
        "Dart": [0, 1.55, 1.9],
        "Loaf": [0, 2.15, -2.4],
    }
    prompt_h = {"Pint": 4.2, "Thunder": 3.6, "Dart": 3.1, "Loaf": 5.2}

    def fmt_num(n: float) -> str:
        s = f"{n:.3f}".rstrip("0").rstrip(".")
        if s == "-0":
            s = "0"
        return s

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
    # Blender 4.0 OBJ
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
    cam.location = (16, -18, 9)
    cam.rotation_euler = (math.radians(68), 0, math.radians(42))
    cam_data.lens = 35
    light_data = bpy.data.lights.new("Key", "AREA")
    light_data.energy = 1200
    light_data.size = 12
    key = bpy.data.objects.new("Key", light_data)
    bpy.context.scene.collection.objects.link(key)
    key.location = (8, -10, 14)
    fill_data = bpy.data.lights.new("Fill", "AREA")
    fill_data.energy = 400
    fill_data.size = 16
    fill = bpy.data.objects.new("Fill", fill_data)
    bpy.context.scene.collection.objects.link(fill)
    fill.location = (-10, -4, 8)
    rim_data = bpy.data.lights.new("Rim", "SPOT")
    rim_data.energy = 800
    rim = bpy.data.objects.new("Rim", rim_data)
    bpy.context.scene.collection.objects.link(rim)
    rim.location = (-6, 10, 10)
    rim.rotation_euler = (math.radians(50), 0, math.radians(-20))
    ground = bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    g = bpy.context.object
    g.name = "Ground"
    g.data.materials.append(mat("Ground", (0.06, 0.06, 0.08), 0.8))


def render_preview(car_id: str, objects: list[bpy.types.Object]) -> None:
    # Hide other cars
    for ob in bpy.data.objects:
        if ob.name.endswith("_Mesh") or ob.name.startswith("Pint_") or ob.name.startswith("Thunder_") or ob.name.startswith("Dart_") or ob.name.startswith("Loaf_"):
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
        ("Pint", "Kettle Pint", "Hatch", "Kettle", build_pint),
        ("Thunder", "Ironbark Thunder", "Muscle", "Ironbark", build_thunder),
        ("Dart", "Vexel Dart", "Sport", "Vexel", build_dart),
        ("Loaf", "Boxhaul Loaf", "Van", "Boxhaul", build_loaf),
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
