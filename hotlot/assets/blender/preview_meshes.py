#!/usr/bin/env python3
"""Render 3/4 previews of downloaded CC0 car GLBs."""

from __future__ import annotations

import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MESHES = os.path.join(ROOT, "assets", "meshes")
OUT = os.path.join(ROOT, "assets", "preview", "meshes")
os.makedirs(OUT, exist_ok=True)

FILES = [
    "supercar.glb",
    "sports.glb",
    "coupe.glb",
    "muscle.glb",
    "sports90.glb",
    "hypercar.glb",
    "gtcoupe.glb",
    "midsupercar.glb",
]


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 24
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.04, 0.045, 0.06, 1)
    bg.inputs[1].default_value = 0.7


def setup_stage() -> None:
    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    cam.location = (4.6, -6.2, 2.1)
    target = Vector((0.0, 0.0, 0.7))
    cam.rotation_euler = (target - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
    cam_data.lens = 50
    key = bpy.data.lights.new("Key", "AREA")
    key.energy = 800
    key.size = 6
    key_ob = bpy.data.objects.new("Key", key)
    bpy.context.scene.collection.objects.link(key_ob)
    key_ob.location = (4, -4, 5)
    fill = bpy.data.lights.new("Fill", "AREA")
    fill.energy = 250
    fill.size = 8
    fill_ob = bpy.data.objects.new("Fill", fill)
    bpy.context.scene.collection.objects.link(fill_ob)
    fill_ob.location = (-5, -2, 3)
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))


def bounds():
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.name == "Plane":
            continue
        for corner in ob.bound_box:
            w = ob.matrix_world @ Vector(corner)
            mins.x, mins.y, mins.z = min(mins.x, w.x), min(mins.y, w.y), min(mins.z, w.z)
            maxs.x, maxs.y, maxs.z = max(maxs.x, w.x), max(maxs.y, w.y), max(maxs.z, w.z)
    return mins, maxs


def render_one(filename: str) -> None:
    reset()
    setup_stage()
    path = os.path.join(MESHES, filename)
    bpy.ops.import_scene.gltf(filepath=path)
    mins, maxs = bounds()
    size = maxs - mins
    print(filename, "size", tuple(round(v, 3) for v in size), "min", tuple(round(v, 3) for v in mins))
    # Center on origin, sit on ground.
    cx = (mins.x + maxs.x) * 0.5
    cy = (mins.y + maxs.y) * 0.5
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH" and ob.name != "Plane" and ob.parent is None:
            ob.location.x -= cx
            ob.location.y -= cy
            ob.location.z -= mins.z
    out = os.path.join(OUT, filename.replace(".glb", ".png"))
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("wrote", out)


def main() -> None:
    for filename in FILES:
        render_one(filename)


if __name__ == "__main__":
    main()
