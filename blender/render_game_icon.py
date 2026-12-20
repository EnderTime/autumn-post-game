"""Render an iconic cozy 512x512 game icon for Autumn Post (秋风邮路).

Uses the actual lazy-eyed Black Cat Postmaster & red bicycle basket with sealed letter
from build_all_assets.py, framed against a vibrant warm autumn maple backdrop.
Run with:
  blender.exe --background --python blender/render_game_icon.py
"""
import math
import os
import sys
import bpy
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT_DIR = os.path.dirname(SCRIPT_DIR)
sys.path.insert(0, SCRIPT_DIR)

from b_helpers import (
    add_box,
    add_icosphere,
    add_sphere,
    ensure_collection,
    reset_scene,
)
from build_all_assets import build_cat_cyclist, build_tree_broadleaf, get_mats


def render_icon():
    reset_scene()
    mats = get_mats()
    build_cat_cyclist(mats)

    # Cozy warm autumn foliage backdrop (slightly out-of-focus / painterly behind the cat!)
    bg_col = ensure_collection("IconBG")
    build_tree_broadleaf("IconMapleRed", "tmp_skip.glb", mats["bark_brown"], mats["leaf_red"], 1) if False else None
    # Soft sunlit autumn leaf orbs framing upper corners cleanly BEHIND the cream halo
    add_icosphere("LeafOrbL", 1.55, (-2.35, -3.6, 2.45), (1.15, 0.85, 1.05), (0.3, 0.2, 0.4), mats["leaf_red"], bg_col, 2, False, 0.35)
    add_icosphere("LeafOrbR", 1.55, (2.35, -3.6, 2.35), (1.15, 0.85, 1.05), (0.1, 0.4, 0.2), mats["leaf_gold"], bg_col, 2, False, 0.35)
    add_icosphere("LeafOrbTop", 1.50, (0.0, -3.8, 3.45), (1.65, 0.7, 0.90), (0.2, 0.1, 0.5), mats["leaf_orange"], bg_col, 2, False, 0.35)
    # Clean warm cream circular halo disc framing the black cat silhouette cleanly!
    halo_mat = bpy.data.materials.new("Mat_Halo")
    halo_mat.use_nodes = True
    bsdf = next(n for n in halo_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (1.0, 0.92, 0.72, 1.0)
    bsdf.inputs["Emission Color"].default_value = (1.0, 0.90, 0.64, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 0.65
    bsdf.inputs["Roughness"].default_value = 1.0
    add_sphere("HaloDisc", 1.24, (0.0, -1.45, 1.44), (1.0, 0.08, 1.0), (0, 0, 0), halo_mat, bg_col, 36, 16, True)

    # Gently balanced floating autumn leaf accents inside frame
    add_box("FgLeaf1", (0.16, 0.035, 0.12), (-0.68, 0.85, 2.02), (0.3, 0.5, 0.6), mats["leaf_red"], bg_col, bevel=0.01)
    add_box("FgLeaf2", (0.15, 0.035, 0.11), (0.72, 0.78, 1.90), (-0.25, -0.4, 0.5), mats["leaf_gold"], bg_col, bevel=0.01)

    # Gently angle the cat cyclist in a charming 3/4 portrait showing face, cap, scarf & letter basket!
    cat_col = bpy.data.collections["CatCyclist"]
    for obj in cat_col.objects:
        if obj.parent is None:
            obj.location = (0.04, 0.0, 0.0)
            obj.rotation_euler = (0.0, 0.0, -0.42) # turned slightly toward camera right/front!

    scene = bpy.context.scene
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        try:
            scene.render.engine = "BLENDER_EEVEE"
        except TypeError:
            scene.render.engine = "CYCLES"
            scene.cycles.samples = 32

    # Warm autumn amber sky world
    world = bpy.data.worlds.new("IconWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.94, 0.56, 0.28, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    # Warm key + soft fill + golden rim light to outline the black cat silhouette!
    key_data = bpy.data.lights.new("IconKey", type="SUN")
    key_data.energy = 3.2
    key_data.color = (1.0, 0.92, 0.76)
    key = bpy.data.objects.new("IconKey", key_data)
    key.rotation_euler = (0.75, -0.25, -0.65)
    bg_col.objects.link(key)

    fill_data = bpy.data.lights.new("IconFill", type="AREA")
    fill_data.energy = 65.0
    fill_data.size = 4.0
    fill_data.color = (1.0, 0.86, 0.68)
    fill = bpy.data.objects.new("IconFill", fill_data)
    fill.location = (2.2, 2.8, 2.2)
    fill.rotation_euler = (Vector((0, 0.1, 1.35)) - fill.location).to_track_quat("-Z", "Y").to_euler()
    bg_col.objects.link(fill)

    rim_data = bpy.data.lights.new("IconRim", type="AREA")
    rim_data.energy = 90.0
    rim_data.size = 3.2
    rim_data.color = (1.0, 0.78, 0.42)
    rim = bpy.data.objects.new("IconRim", rim_data)
    rim.location = (-2.0, -1.2, 2.6)
    rim.rotation_euler = (Vector((0, 0.1, 1.45)) - rim.location).to_track_quat("-Z", "Y").to_euler()
    bg_col.objects.link(rim)

    # Slightly tighter framing keeping the full halo, cat head & letter basket centered
    cam_data = bpy.data.cameras.new("IconCam")
    cam_data.lens = 50.0
    cam = bpy.data.objects.new("IconCam", cam_data)
    cam.location = (0.32, 3.28, 1.54)
    target = Vector((0.02, 0.08, 1.40))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    bg_col.objects.link(cam)
    scene.camera = cam

    out_512 = os.path.join(ROOT_DIR, "assets", "icon.png")
    scene.render.filepath = out_512
    bpy.ops.render.render(write_still=True)
    print(f"Rendered {out_512}")

    # Also export 180x180 and 144x144 for PWA / Web export presets
    for sz in (180, 144):
        scene.render.resolution_x = sz
        scene.render.resolution_y = sz
        out_p = os.path.join(ROOT_DIR, "assets", f"icon_{sz}.png")
        scene.render.filepath = out_p
        bpy.ops.render.render(write_still=True)
        print(f"Rendered {out_p}")


if __name__ == "__main__":
    render_icon()
