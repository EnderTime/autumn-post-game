"""Build all low-poly hand-painted pixel-style 3D assets for Autumn Post (秋风邮路).

Run with:
  blender.exe --background --python blender/build_all_assets.py

All characters & vehicles face Blender +Y (which maps to Godot -Z forward on glTF export).
"""
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT_DIR = os.path.dirname(SCRIPT_DIR)
sys.path.insert(0, SCRIPT_DIR)
sys.path.insert(0, os.path.join(ROOT_DIR, "tools"))

from b_helpers import (
    add_box,
    add_cone,
    add_half_disc_lower,
    add_icosphere,
    add_prism_roof,
    add_sphere,
    add_torus,
    ensure_collection,
    export_collection_glb,
    make_color_mat,
    make_tex_mat,
    reset_scene,
    set_smooth,
)
from terrain_math import BRIDGE_ARCH_H, BRIDGE_HALF_LEN, BRIDGE_HALF_WID, WORLD_HALF, stream_center_z, terrain_height


def get_mats():
    return {
        "terrain": make_tex_mat("Mat_Terrain", "terrain_autumn.png", roughness=0.98),
        "wood_warm": make_tex_mat("Mat_WoodWarm", "wood_warm.png", roughness=0.92),
        "wood_dark": make_tex_mat("Mat_WoodDark", "wood_dark.png", roughness=0.95),
        "wood_bridge": make_tex_mat("Mat_WoodBridge", "wood_bridge.png", roughness=0.92),
        "plaster": make_tex_mat("Mat_Plaster", "plaster_cream.png", roughness=0.95),
        "roof_red": make_tex_mat("Mat_RoofRed", "roof_terracotta.png", roughness=0.92),
        "roof_slate": make_tex_mat("Mat_RoofSlate", "roof_slate.png", roughness=0.92),
        "roof_honey": make_tex_mat("Mat_RoofHoney", "roof_honey.png", roughness=0.92),
        "cobble": make_tex_mat("Mat_Cobble", "cobble_stone.png", roughness=0.96),
        "bark_brown": make_tex_mat("Mat_BarkBrown", "bark_brown.png", roughness=0.96),
        "bark_birch": make_tex_mat("Mat_BarkBirch", "bark_birch.png", roughness=0.94),
        "leaf_red": make_tex_mat("Mat_LeafRed", "leaf_maple_red.png", roughness=0.94),
        "leaf_orange": make_tex_mat("Mat_LeafOrange", "leaf_maple_orange.png", roughness=0.94),
        "leaf_gold": make_tex_mat("Mat_LeafGold", "leaf_ginkgo_gold.png", roughness=0.94),
        "leaf_pine": make_tex_mat("Mat_LeafPine", "leaf_pine.png", roughness=0.95),
        "rock": make_tex_mat("Mat_Rock", "rock_mossy.png", roughness=0.96),
        "scarf": make_tex_mat("Mat_Scarf", "scarf_red.png", roughness=0.95),
        # Solid cozy stylized colors
        "cat_fur": make_color_mat("Mat_CatFur", (0.06, 0.06, 0.085, 1.0), roughness=0.88),
        "cat_ear_in": make_color_mat("Mat_CatEarIn", (0.78, 0.44, 0.48, 1.0), roughness=0.9),
        "eye_amber": make_color_mat("Mat_EyeAmber", (0.98, 0.78, 0.22, 1.0), roughness=0.25, emission=(0.98, 0.75, 0.18, 1.0), emission_strength=0.4),
        "eye_dark": make_color_mat("Mat_EyeDark", (0.04, 0.03, 0.04, 1.0), roughness=0.2),
        "eye_shine": make_color_mat("Mat_EyeShine", (0.99, 0.98, 0.95, 1.0), roughness=0.1, emission=(1, 1, 1, 1), emission_strength=0.6),
        "nose_pink": make_color_mat("Mat_NosePink", (0.88, 0.56, 0.58, 1.0), roughness=0.7),
        "navy": make_color_mat("Mat_Navy", (0.14, 0.22, 0.38, 1.0), roughness=0.88),
        "brass": make_color_mat("Mat_Brass", (0.92, 0.72, 0.24, 1.0), roughness=0.35, metallic=0.65),
        "bike_red": make_color_mat("Mat_BikeRed", (0.76, 0.18, 0.16, 1.0), roughness=0.42, metallic=0.25),
        "tire": make_color_mat("Mat_Tire", (0.10, 0.10, 0.12, 1.0), roughness=0.9),
        "rim": make_color_mat("Mat_Rim", (0.82, 0.80, 0.76, 1.0), roughness=0.35, metallic=0.7),
        "leather": make_color_mat("Mat_Leather", (0.42, 0.24, 0.12, 1.0), roughness=0.8),
        "wicker": make_color_mat("Mat_Wicker", (0.72, 0.52, 0.28, 1.0), roughness=0.94),
        "paper": make_color_mat("Mat_Paper", (0.96, 0.93, 0.84, 1.0), roughness=0.92),
        "newsprint": make_color_mat("Mat_Newsprint", (0.86, 0.84, 0.78, 1.0), roughness=0.95),
        "wax_red": make_color_mat("Mat_WaxRed", (0.78, 0.16, 0.14, 1.0), roughness=0.5),
        "window_glow": make_color_mat("Mat_WindowGlow", (1.0, 0.86, 0.52, 1.0), roughness=0.3, emission=(1.0, 0.78, 0.36, 1.0), emission_strength=1.4),
        "lantern_glow": make_color_mat("Mat_LanternGlow", (1.0, 0.88, 0.55, 1.0), roughness=0.4, emission=(1.0, 0.76, 0.32, 1.0), emission_strength=2.2),
        "door_red": make_color_mat("Mat_DoorRed", (0.62, 0.20, 0.16, 1.0), roughness=0.8),
        "door_green": make_color_mat("Mat_DoorGreen", (0.24, 0.42, 0.30, 1.0), roughness=0.82),
        "mailbox_red": make_color_mat("Mat_MailboxRed", (0.80, 0.17, 0.15, 1.0), roughness=0.45),
        "pumpkin": make_color_mat("Mat_Pumpkin", (0.90, 0.44, 0.12, 1.0), roughness=0.78),
        "stem_green": make_color_mat("Mat_StemGreen", (0.24, 0.42, 0.20, 1.0), roughness=0.9),
        "straw": make_color_mat("Mat_Straw", (0.92, 0.76, 0.34, 1.0), roughness=0.94),
        "mushroom_cap": make_color_mat("Mat_MushCap", (0.82, 0.22, 0.18, 1.0), roughness=0.8),
        "mushroom_stem": make_color_mat("Mat_MushStem", (0.94, 0.88, 0.74, 1.0), roughness=0.9),
        # Animal furs & outfits
        "bear_fur": make_color_mat("Mat_BearFur", (0.42, 0.26, 0.16, 1.0), roughness=0.92),
        "bear_belly": make_color_mat("Mat_BearBelly", (0.72, 0.56, 0.38, 1.0), roughness=0.92),
        "rabbit_fur": make_color_mat("Mat_RabbitFur", (0.95, 0.92, 0.86, 1.0), roughness=0.92),
        "rabbit_apron": make_color_mat("Mat_RabbitApron", (0.86, 0.54, 0.48, 1.0), roughness=0.92),
        "rabbit_scarf": make_color_mat("Mat_RabbitScarf", (0.44, 0.62, 0.52, 1.0), roughness=0.94),
        "dog_fur": make_color_mat("Mat_DogFur", (0.86, 0.54, 0.22, 1.0), roughness=0.90),
        "dog_cream": make_color_mat("Mat_DogCream", (0.96, 0.90, 0.76, 1.0), roughness=0.92),
        "denim": make_color_mat("Mat_Denim", (0.24, 0.38, 0.58, 1.0), roughness=0.92),
        "squirrel_fur": make_color_mat("Mat_SquirrelFur", (0.64, 0.34, 0.20, 1.0), roughness=0.92),
        "squirrel_shawl": make_color_mat("Mat_SquirrelShawl", (0.74, 0.58, 0.72, 1.0), roughness=0.95),
        "fox_fur": make_color_mat("Mat_FoxFur", (0.82, 0.32, 0.14, 1.0), roughness=0.90),
        "fox_cape": make_color_mat("Mat_FoxCape", (0.22, 0.36, 0.26, 1.0), roughness=0.94),
        "cream": make_color_mat("Mat_Cream", (0.96, 0.92, 0.84, 1.0), roughness=0.92),
        "flower_gold": make_color_mat("Mat_FlowerGold", (0.98, 0.80, 0.24, 1.0), roughness=0.85),
        "awning_cream": make_color_mat("Mat_AwningCream", (0.95, 0.90, 0.78, 1.0), roughness=0.9),
        "awning_teal": make_color_mat("Mat_AwningTeal", (0.28, 0.52, 0.54, 1.0), roughness=0.9),
    }


def build_terrain(mats):
    col = ensure_collection("Terrain")
    res = 136
    mesh = bpy.data.meshes.new("AutumnTerrain")
    bm = bmesh.new()
    verts = []
    for iy in range(res + 1):
        gz = -WORLD_HALF + (iy / res) * (2.0 * WORLD_HALF)
        by = -gz
        row = []
        for ix in range(res + 1):
            gx = -WORLD_HALF + (ix / res) * (2.0 * WORLD_HALF)
            h = terrain_height(gx, gz)
            row.append(bm.verts.new((gx, by, h)))
        verts.append(row)

    uv_layer = bm.loops.layers.uv.new("UVMap")
    for iy in range(res):
        for ix in range(res):
            v00 = verts[iy][ix]
            v10 = verts[iy][ix + 1]
            v11 = verts[iy + 1][ix + 1]
            v01 = verts[iy + 1][ix]
            face = bm.faces.new((v00, v01, v11, v10))
            face.smooth = True
            # Note: PNG row 0 = gz=-WORLD_HALF (v=1), row max = gz=+WORLD_HALF (v=0)
            uvs = [
                (ix / res, 1.0 - iy / res),
                (ix / res, 1.0 - (iy + 1) / res),
                ((ix + 1) / res, 1.0 - (iy + 1) / res),
                ((ix + 1) / res, 1.0 - iy / res),
            ]
            for loop, uv in zip(face.loops, uvs):
                loop[uv_layer].uv = uv

    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("AutumnTerrain", mesh)
    obj.data.materials.append(mats["terrain"])
    col.objects.link(obj)
    export_collection_glb("Terrain", "terrain.glb")


def make_wheel(name, loc, mats, col, r=0.34):
    pivot = bpy.data.objects.new(name, None)
    pivot.location = loc
    col.objects.link(pivot)
    tire = add_torus(f"{name}_Tire", r, 0.055, (0, 0, 0), (0, math.pi / 2, 0), mats["tire"], col, 16, 8)
    rim = add_torus(f"{name}_Rim", r - 0.04, 0.022, (0, 0, 0), (0, math.pi / 2, 0), mats["rim"], col, 16, 6)
    hub = add_cone(f"{name}_Hub", 0.045, 0.045, 0.14, (0, 0, 0), (0, math.pi / 2, 0), mats["brass"], col, 8, True)
    parts = [tire, rim, hub]
    for i in range(6):
        ang = i * math.pi / 3.0
        sp = add_box(f"{name}_Spoke{i}", (0.015, 0.015, (r - 0.05) * 2.0), (0, 0, 0), (ang, 0, 0), mats["rim"], col)
        parts.append(sp)
    for p in parts:
        p.parent = pivot
    return pivot


def build_cat_cyclist(mats):
    col = ensure_collection("CatCyclist")
    root = bpy.data.objects.new("CatCyclistRoot", None)
    col.objects.link(root)

    # Wheels (centered at z=0.38 so tire touches ground nicely)
    w_front = make_wheel("WheelFront", (0.0, 0.62, 0.38), mats, col, r=0.33)
    w_rear = make_wheel("WheelRear", (0.0, -0.58, 0.38), mats, col, r=0.33)
    w_front.parent = root
    w_rear.parent = root

    # Vintage Red Bicycle Frame
    frame_parts = [
        add_box("FrameDown", (0.06, 0.66, 0.06), (0, 0.24, 0.56), (0.68, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameTop", (0.06, 0.68, 0.06), (0, 0.12, 0.78), (-0.08, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameSeat", (0.06, 0.06, 0.56), (0, -0.18, 0.64), (-0.18, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameRearL", (0.04, 0.52, 0.045), (-0.09, -0.39, 0.44), (0.28, 0, 0), mats["bike_red"], col),
        add_box("FrameRearR", (0.04, 0.52, 0.045), (0.09, -0.39, 0.44), (0.28, 0, 0), mats["bike_red"], col),
        add_box("FrameStayL", (0.038, 0.58, 0.038), (-0.09, -0.39, 0.60), (-0.68, 0, 0), mats["bike_red"], col),
        add_box("FrameStayR", (0.038, 0.58, 0.038), (0.09, -0.39, 0.60), (-0.68, 0, 0), mats["bike_red"], col),
        # Rear luggage rack
        add_box("RackTop", (0.28, 0.42, 0.035), (0, -0.58, 0.76), (0, 0, 0), mats["wood_warm"], col, bevel=0.008),
        add_box("RackPostL", (0.03, 0.03, 0.38), (-0.10, -0.60, 0.58), (0, 0, 0), mats["rim"], col),
        add_box("RackPostR", (0.03, 0.03, 0.38), (0.10, -0.60, 0.58), (0, 0, 0), mats["rim"], col),
        # Cute rolled newspaper bundle on rear rack!
        add_cone("RackNews", 0.075, 0.075, 0.36, (0, -0.58, 0.84), (0, math.pi / 2, 0.12), mats["newsprint"], col, 10, True),
        add_torus("RackStrap", 0.078, 0.012, (0, -0.58, 0.84), (0, math.pi / 2, 0.12), mats["leather"], col, 12, 6),
        # Leather saddle
        add_sphere("Saddle", 0.14, (0, -0.22, 0.94), (1.05, 1.35, 0.42), (0, 0, 0), mats["leather"], col, 10, 6),
        # Brass warm front fender & rear fender
        add_box("FenderRear", (0.14, 0.48, 0.035), (0, -0.58, 0.72), (0, 0, 0), mats["bike_red"], col, bevel=0.01),
    ]
    for fp in frame_parts:
        fp.parent = root

    # Crank & Pedals (named Crank for spinning)
    crank = bpy.data.objects.new("Crank", None)
    crank.location = (0.0, -0.02, 0.40)
    col.objects.link(crank)
    crank.parent = root
    c_gear = add_cone("Chainring", 0.11, 0.11, 0.03, (0.09, 0, 0), (0, math.pi / 2, 0), mats["brass"], col, 12, False)
    c_arm_l = add_box("PedalArmL", (0.028, 0.03, 0.18), (-0.12, 0, 0.09), (0, 0, 0), mats["rim"], col)
    c_ped_l = add_box("PedalL", (0.10, 0.07, 0.028), (-0.17, 0, 0.18), (0, 0, 0), mats["tire"], col)
    c_arm_r = add_box("PedalArmR", (0.028, 0.03, 0.18), (0.12, 0, -0.09), (0, 0, 0), mats["rim"], col)
    c_ped_r = add_box("PedalR", (0.10, 0.07, 0.028), (0.17, 0, -0.18), (0, 0, 0), mats["tire"], col)
    for p in (c_gear, c_arm_l, c_ped_l, c_arm_r, c_ped_r):
        p.parent = crank

    # Steering Handlebar pivot + front fork + wicker mail basket!
    hbar = bpy.data.objects.new("Handlebar", None)
    hbar.location = (0.0, 0.48, 0.80)
    col.objects.link(hbar)
    hbar.parent = root
    h_parts = [
        add_box("ForkStem", (0.055, 0.055, 0.48), (0, 0.02, 0.04), (-0.28, 0, 0), mats["bike_red"], col, bevel=0.01),
        add_box("ForkL", (0.036, 0.042, 0.46), (-0.09, 0.10, -0.24), (-0.26, 0, 0), mats["bike_red"], col),
        add_box("ForkR", (0.036, 0.042, 0.46), (0.09, 0.10, -0.24), (-0.26, 0, 0), mats["bike_red"], col),
        add_box("BarCross", (0.58, 0.042, 0.042), (0, -0.06, 0.25), (0, 0, 0), mats["rim"], col, bevel=0.01),
        add_cone("GripL", 0.034, 0.034, 0.13, (-0.28, -0.08, 0.25), (0, math.pi / 2, -0.22), mats["leather"], col, 8, True),
        add_cone("GripR", 0.034, 0.034, 0.13, (0.28, -0.08, 0.25), (0, math.pi / 2, 0.22), mats["leather"], col, 8, True),
        # Cute brass bell!
        add_sphere("Bell", 0.048, (0.17, -0.05, 0.30), (1, 1, 0.72), (0, 0, 0), mats["brass"], col, 10, 6),
        # Warm vintage headlight
        add_cone("HeadlightBody", 0.06, 0.045, 0.09, (0, 0.16, 0.06), (math.pi / 2, 0, 0), mats["brass"], col, 10, True),
        add_sphere("HeadlightLens", 0.052, (0, 0.20, 0.06), (1, 0.4, 1), (0, 0, 0), mats["lantern_glow"], col, 10, 6),
        # Wicker front basket full of letters!
        add_box("Basket", (0.34, 0.24, 0.22), (0, 0.14, 0.22), (0, 0, 0), mats["wicker"], col, bevel=0.02),
        add_box("BasketRim", (0.37, 0.27, 0.04), (0, 0.14, 0.33), (0, 0, 0), mats["wood_warm"], col, bevel=0.01),
        add_box("Letter1", (0.19, 0.02, 0.14), (-0.05, 0.13, 0.34), (0.18, -0.15, 0.2), mats["paper"], col),
        add_sphere("Wax1", 0.022, (-0.05, 0.145, 0.34), (1, 0.4, 1), (0, 0, 0), mats["wax_red"], col, 8, 5),
        add_box("Letter2", (0.18, 0.02, 0.13), (0.06, 0.16, 0.36), (-0.12, 0.18, -0.15), mats["paper"], col),
        add_cone("BasketNews", 0.055, 0.055, 0.24, (0.09, 0.11, 0.35), (0.25, 0.5, 0.3), mats["newsprint"], col, 8, True),
    ]
    for hp in h_parts:
        hp.parent = hbar

    # RiderBody: Adorable Chibi Black Cat Postmaster!
    rider = bpy.data.objects.new("RiderBody", None)
    rider.location = (0.0, -0.18, 0.96)
    col.objects.link(rider)
    rider.parent = root

    torso = add_sphere("CatTorso", 0.22, (0, 0.06, 0.22), (0.95, 0.85, 1.15), (0.24, 0, 0), mats["cat_fur"], col, 12, 8)
    # Little navy postal vest/satchel
    satchel = add_box("CatSatchel", (0.11, 0.22, 0.18), (0.21, -0.02, 0.20), (0.15, 0.12, 0), mats["leather"], col, bevel=0.02)
    sat_letter = add_box("SatchelLetter", (0.03, 0.15, 0.10), (0.26, -0.01, 0.24), (0.15, 0.15, 0), mats["paper"], col)
    # Arms reaching to handlebar
    arm_l = add_box("CatArmL", (0.08, 0.38, 0.08), (-0.19, 0.24, 0.28), (-0.12, 0, -0.14), mats["cat_fur"], col, bevel=0.025)
    arm_r = add_box("CatArmR", (0.08, 0.38, 0.08), (0.19, 0.24, 0.28), (-0.12, 0, 0.14), mats["cat_fur"], col, bevel=0.025)
    # Legs
    leg_l = add_box("CatLegL", (0.09, 0.11, 0.32), (-0.14, 0.04, -0.14), (-0.35, 0, 0), mats["cat_fur"], col, bevel=0.028)
    leg_r = add_box("CatLegR", (0.09, 0.11, 0.32), (0.14, 0.04, -0.14), (0.25, 0, 0), mats["cat_fur"], col, bevel=0.028)
    # Oversized Chibi Cat Head!
    head = add_sphere("CatHead", 0.31, (0, 0.12, 0.64), (1.06, 0.96, 0.92), (0.10, 0, 0), mats["cat_fur"], col, 14, 10)
    ear_l = add_cone("CatEarL", 0.12, 0.015, 0.22, (-0.19, 0.10, 0.91), (0.08, -0.32, 0.08), mats["cat_fur"], col, 4, False)
    ear_r = add_cone("CatEarR", 0.12, 0.015, 0.22, (0.19, 0.10, 0.91), (0.08, 0.32, -0.08), mats["cat_fur"], col, 4, False)
    ear_in_l = add_cone("CatEarInL", 0.065, 0.01, 0.13, (-0.185, 0.15, 0.89), (0.12, -0.32, 0.08), mats["cat_ear_in"], col, 4, False)
    ear_in_r = add_cone("CatEarInR", 0.065, 0.01, 0.13, (0.185, 0.15, 0.89), (0.12, 0.32, -0.08), mats["cat_ear_in"], col, 4, False)
    # Lazy, relaxed lower half-circle amber eyes (cozy sleepy cat vibe!)
    eye_l = add_half_disc_lower("CatEyeL", 0.082, 0.042, (-0.125, 0.402, 0.675), mats["eye_amber"], col, 10)
    eye_r = add_half_disc_lower("CatEyeR", 0.082, 0.042, (0.125, 0.402, 0.675), mats["eye_amber"], col, 10)
    pup_l = add_half_disc_lower("CatPupL", 0.044, 0.038, (-0.125, 0.418, 0.674), mats["eye_dark"], col, 8)
    pup_r = add_half_disc_lower("CatPupR", 0.044, 0.038, (0.125, 0.418, 0.674), mats["eye_dark"], col, 8)
    nose = add_sphere("CatNose", 0.030, (0, 0.422, 0.59), (1.15, 0.65, 0.72), (0, 0, 0), mats["nose_pink"], col, 8, 6)
    # Tiny navy postal cap tilted jauntily on head!
    cap = add_cone("PostalCap", 0.21, 0.18, 0.12, (0, 0.09, 0.90), (-0.12, 0, 0), mats["navy"], col, 12, True)
    brim = add_box("CapBrim", (0.28, 0.18, 0.03), (0, 0.24, 0.87), (0.15, 0, 0), mats["navy"], col, bevel=0.01)
    badge = add_sphere("CapBadge", 0.038, (0, 0.28, 0.93), (1, 0.35, 1), (0, 0, 0), mats["brass"], col, 8, 6)
    # Knitted red-gold scarf wrap
    scarf_neck = add_torus("ScarfNeck", 0.20, 0.068, (0, 0.08, 0.42), (0.18, 0, 0), mats["scarf"], col, 14, 8)
    for p in (torso, satchel, sat_letter, arm_l, arm_r, leg_l, leg_r, head, ear_l, ear_r, ear_in_l, ear_in_r,
              eye_l, eye_r, pup_l, pup_r, nose, cap, brim, badge, scarf_neck):
        p.parent = rider

    # Fluttering ScarfTail child (animated in Godot!)
    scarf_tail = bpy.data.objects.new("ScarfTail", None)
    scarf_tail.location = (-0.08, -0.06, 0.40)
    col.objects.link(scarf_tail)
    scarf_tail.parent = rider
    st1 = add_box("ScarfEnd1", (0.11, 0.38, 0.042), (0, -0.18, -0.02), (0.22, 0.12, 0.08), mats["scarf"], col, bevel=0.012)
    st2 = add_box("ScarfEnd2", (0.09, 0.26, 0.038), (0.06, -0.42, -0.06), (0.10, -0.15, -0.12), mats["scarf"], col, bevel=0.01)
    st1.parent = scarf_tail
    st2.parent = scarf_tail

    # Cute wagging CatTail child (snugly attached to torso!)
    tail = bpy.data.objects.new("CatTail", None)
    tail.location = (0.0, -0.12, 0.14)
    col.objects.link(tail)
    tail.parent = rider
    t1 = add_box("TailSeg1", (0.072, 0.24, 0.072), (0, -0.09, 0.06), (-0.52, 0, 0), mats["cat_fur"], col, bevel=0.022)
    t2 = add_box("TailSeg2", (0.068, 0.22, 0.068), (0, -0.20, 0.22), (-1.15, 0, 0), mats["cat_fur"], col, bevel=0.022)
    t1.parent = tail
    t2.parent = tail

    export_collection_glb("CatCyclist", "cat_cyclist.glb")


def build_chibi_npc(col_name, filename, mats, species):
    col = ensure_collection(col_name)
    root = bpy.data.objects.new(f"{col_name}_Root", None)
    col.objects.link(root)

    fur_map = {
        "bear": mats["bear_fur"],
        "rabbit": mats["rabbit_fur"],
        "dog": mats["dog_fur"],
        "squirrel": mats["squirrel_fur"],
        "fox": mats["fox_fur"],
    }
    fur = fur_map[species]
    belly_scale = (1.12, 0.95, 1.0) if species == "bear" else (0.92, 0.85, 1.0)
    height_mult = 1.16 if species == "bear" else (0.90 if species == "squirrel" else 1.0)

    body = add_sphere("Body", 0.29 * height_mult, (0, 0, 0.44 * height_mult), belly_scale, (0, 0, 0), fur, col, 12, 8)
    leg_l = add_box("LegL", (0.12, 0.14, 0.22 * height_mult), (-0.12, 0, 0.11 * height_mult), (0, 0, 0), fur, col, bevel=0.03)
    leg_r = add_box("LegR", (0.12, 0.14, 0.22 * height_mult), (0.12, 0, 0.11 * height_mult), (0, 0, 0), fur, col, bevel=0.03)
    arm_l = add_box("ArmL", (0.11, 0.12, 0.28 * height_mult), (-0.28 * height_mult, 0.04, 0.48 * height_mult), (0.25, 0.28, 0), fur, col, bevel=0.035)
    arm_r = add_box("ArmR", (0.11, 0.12, 0.28 * height_mult), (0.28 * height_mult, 0.04, 0.48 * height_mult), (0.25, -0.28, 0), fur, col, bevel=0.035)

    head_z = 0.88 * height_mult
    head = add_sphere("Head", 0.34 * height_mult, (0, 0.02, head_z), (1.05, 0.96, 0.94), (0, 0, 0), fur, col, 14, 10)
    eye_l = add_sphere("EyeL", 0.048, (-0.13 * height_mult, 0.31 * height_mult, head_z + 0.03), (1, 0.55, 1.05), (0, 0, 0), mats["eye_dark"], col, 8, 6)
    eye_r = add_sphere("EyeR", 0.048, (0.13 * height_mult, 0.31 * height_mult, head_z + 0.03), (1, 0.55, 1.05), (0, 0, 0), mats["eye_dark"], col, 8, 6)
    shine_l = add_sphere("ShineL", 0.017, (-0.115 * height_mult, 0.34 * height_mult, head_z + 0.05), (1, 0.5, 1), (0, 0, 0), mats["eye_shine"], col, 6, 4)
    shine_r = add_sphere("ShineR", 0.017, (0.145 * height_mult, 0.34 * height_mult, head_z + 0.05), (1, 0.5, 1), (0, 0, 0), mats["eye_shine"], col, 6, 4)

    extras = []
    if species == "bear":
        extras += [
            add_sphere("Belly", 0.23, (0, 0.17, 0.46), (1.0, 0.55, 1.05), (0, 0, 0), mats["bear_belly"], col, 10, 8),
            add_sphere("Snout", 0.13, (0, 0.34, head_z - 0.06), (1.0, 0.72, 0.72), (0, 0, 0), mats["bear_belly"], col, 10, 8),
            add_sphere("Nose", 0.048, (0, 0.42, head_z - 0.03), (1.1, 0.7, 0.7), (0, 0, 0), mats["eye_dark"], col, 8, 6),
            add_sphere("EarL", 0.12, (-0.28, 0, head_z + 0.28), (1, 0.55, 1), (0, 0, 0), fur, col, 10, 8),
            add_sphere("EarR", 0.12, (0.28, 0, head_z + 0.28), (1, 0.55, 1), (0, 0, 0), fur, col, 10, 8),
            add_cone("PostCap", 0.24, 0.20, 0.14, (0, 0, head_z + 0.34), (-0.08, 0, 0), mats["navy"], col, 12, True),
            add_box("CapBrim", (0.30, 0.20, 0.035), (0, 0.20, head_z + 0.29), (0.12, 0, 0), mats["navy"], col, bevel=0.01),
            add_sphere("CapBadge", 0.045, (0, 0.22, head_z + 0.37), (1, 0.35, 1), (0, 0, 0), mats["brass"], col, 8, 6),
        ]
    elif species == "rabbit":
        extras += [
            add_sphere("EarL", 0.085, (-0.13, -0.02, head_z + 0.48), (0.95, 0.55, 2.9), (-0.16, -0.14, 0), fur, col, 10, 8),
            add_sphere("EarR", 0.085, (0.13, -0.02, head_z + 0.48), (0.95, 0.55, 2.9), (-0.16, 0.14, 0), fur, col, 10, 8),
            add_sphere("Nose", 0.032, (0, 0.34, head_z - 0.03), (1.1, 0.7, 0.75), (0, 0, 0), mats["nose_pink"], col, 8, 6),
            add_sphere("Tail", 0.10, (0, -0.26, 0.30), (1, 1, 1), (0, 0, 0), mats["cream"], col, 8, 6),
            add_box("Apron", (0.36, 0.08, 0.42), (0, 0.22, 0.42), (0, 0, 0), mats["rabbit_apron"], col, bevel=0.02),
            add_torus("Scarf", 0.22, 0.055, (0, 0.02, head_z - 0.24), (0, 0, 0), mats["rabbit_scarf"], col, 12, 6),
        ]
    elif species == "dog":
        extras += [
            add_sphere("Snout", 0.115, (0, 0.33, head_z - 0.06), (1.05, 0.85, 0.75), (0, 0, 0), mats["dog_cream"], col, 10, 8),
            add_sphere("Nose", 0.04, (0, 0.42, head_z - 0.03), (1.1, 0.7, 0.7), (0, 0, 0), mats["eye_dark"], col, 8, 6),
            add_cone("EarL", 0.12, 0.02, 0.22, (-0.21, 0, head_z + 0.30), (0, -0.28, 0), fur, col, 4, False),
            add_cone("EarR", 0.12, 0.02, 0.22, (0.21, 0, head_z + 0.30), (0, 0.28, 0), fur, col, 4, False),
            add_box("Overalls", (0.46, 0.38, 0.36), (0, 0, 0.39), (0, 0, 0), mats["denim"], col, bevel=0.05),
            add_box("StrapL", (0.07, 0.10, 0.24), (-0.13, 0.18, 0.56), (0.18, 0, 0), mats["denim"], col),
            add_box("StrapR", (0.07, 0.10, 0.24), (0.13, 0.18, 0.56), (0.18, 0, 0), mats["denim"], col),
            add_torus("CurlyTail", 0.11, 0.052, (0, -0.27, 0.42), (0, math.pi / 2, 0), fur, col, 10, 6),
            # Rolled morning paper hint
            add_cone("Newspaper", 0.055, 0.055, 0.30, (0.34, 0.16, 0.50), (0.6, 0.2, 0.2), mats["newsprint"], col, 8, True),
        ]
    elif species == "squirrel":
        extras += [
            add_sphere("EarL", 0.09, (-0.21, 0, head_z + 0.25), (0.9, 0.5, 1.3), (0, -0.2, 0), fur, col, 8, 6),
            add_sphere("EarR", 0.09, (0.21, 0, head_z + 0.25), (0.9, 0.5, 1.3), (0, 0.2, 0), fur, col, 8, 6),
            add_sphere("Nose", 0.032, (0, 0.32, head_z - 0.03), (1, 0.7, 0.7), (0, 0, 0), mats["eye_dark"], col, 8, 6),
            # Cute cozy spectacles!
            add_torus("SpecL", 0.072, 0.014, (-0.12, 0.31, head_z + 0.02), (math.pi / 2, 0, 0), mats["brass"], col, 12, 6),
            add_torus("SpecR", 0.072, 0.014, (0.12, 0.31, head_z + 0.02), (math.pi / 2, 0, 0), mats["brass"], col, 12, 6),
            # Cozy purple shawl
            add_cone("Shawl", 0.32, 0.18, 0.26, (0, 0, 0.54), (0, 0, 0), mats["squirrel_shawl"], col, 10, True),
            # Big fluffy curved tail!
            add_sphere("BigTail1", 0.20, (0, -0.28, 0.44), (0.9, 0.85, 1.3), (-0.4, 0, 0), fur, col, 10, 8),
            add_sphere("BigTail2", 0.22, (0, -0.34, 0.72), (0.9, 0.9, 1.15), (0.2, 0, 0), fur, col, 10, 8),
        ]
    elif species == "fox":
        extras += [
            add_cone("Snout", 0.12, 0.04, 0.24, (0, 0.36, head_z - 0.06), (-math.pi / 2, 0, 0), mats["cream"], col, 8, True),
            add_sphere("Nose", 0.038, (0, 0.48, head_z - 0.05), (1, 0.8, 0.8), (0, 0, 0), mats["eye_dark"], col, 8, 6),
            add_cone("EarL", 0.13, 0.02, 0.28, (-0.21, 0, head_z + 0.32), (0, -0.28, 0), fur, col, 4, False),
            add_cone("EarR", 0.13, 0.02, 0.28, (0.21, 0, head_z + 0.32), (0, 0.28, 0), fur, col, 4, False),
            add_cone("Cape", 0.38, 0.20, 0.44, (0, -0.02, 0.50), (0, 0, 0), mats["fox_cape"], col, 10, True),
            add_sphere("BushTail", 0.18, (0, -0.30, 0.34), (0.85, 1.55, 0.85), (0.28, 0, 0), fur, col, 10, 8),
            add_sphere("TailTip", 0.12, (0, -0.52, 0.42), (0.9, 1.1, 0.9), (0, 0, 0), mats["cream"], col, 8, 6),
            # Cozy hunter lantern
            add_box("LanternStaff", (0.045, 0.045, 1.15), (0.38, 0.12, 0.58), (0, 0, 0), mats["wood_dark"], col),
            add_box("LanternArm", (0.04, 0.16, 0.04), (0.38, 0.18, 1.14), (0, 0, 0), mats["wood_dark"], col),
            add_box("LanternGlow", (0.14, 0.14, 0.18), (0.38, 0.22, 0.98), (0, 0, 0), mats["lantern_glow"], col),
            add_cone("LanternCap", 0.14, 0.02, 0.10, (0.38, 0.22, 1.11), (0, 0, 0.78), mats["wood_dark"], col, 4, False),
            add_box("LanternBase", (0.17, 0.17, 0.04), (0.38, 0.22, 0.88), (0, 0, 0), mats["wood_dark"], col),
        ]

    for p in [body, leg_l, leg_r, arm_l, arm_r, head, eye_l, eye_r, shine_l, shine_r] + extras:
        p.parent = root

    export_collection_glb(col_name, filename)


def build_building(col_name, filename, mats, style="post_office"):
    col = ensure_collection(col_name)
    root = bpy.data.objects.new(f"{col_name}_Root", None)
    col.objects.link(root)

    if style == "post_office":
        w, d, h = 6.8, 5.2, 3.4
        roof_mat, wall_mat, door_mat = mats["roof_red"], mats["plaster"], mats["door_red"]
    elif style == "bakery":
        w, d, h = 5.4, 4.6, 3.1
        roof_mat, wall_mat, door_mat = mats["roof_slate"], mats["plaster"], mats["door_green"]
    elif style == "cottage_honey":
        w, d, h = 4.8, 4.2, 2.8
        roof_mat, wall_mat, door_mat = mats["roof_honey"], mats["plaster"], mats["wood_warm"]
    elif style == "cottage_slate":
        w, d, h = 4.8, 4.2, 2.8
        roof_mat, wall_mat, door_mat = mats["roof_slate"], mats["plaster"], mats["door_red"]
    else:  # cabin_hunter
        w, d, h = 5.6, 4.8, 3.0
        roof_mat, wall_mat, door_mat = mats["roof_red"], mats["wood_dark"], mats["wood_warm"]

    parts = [
        # Cobblestone foundation
        add_box("Base", (w + 0.5, d + 0.5, 0.45), (0, 0, 0.22), (0, 0, 0), mats["cobble"], col, uv_scale=0.5),
        # Main walls
        add_box("Walls", (w, d, h), (0, 0, 0.42 + h * 0.5), (0, 0, 0), wall_mat, col, uv_scale=0.35),
        # Pitched overhanging roof
        add_prism_roof("Roof", w + 1.0, d + 1.2, 2.35, (0, 0, 0.42 + h - 0.1), roof_mat, col, uv_scale=0.36),
        # Timber corner beams
        add_box("BeamFL", (0.28, 0.28, h), (-w / 2, d / 2, 0.42 + h / 2), (0, 0, 0), mats["wood_dark"], col),
        add_box("BeamFR", (0.28, 0.28, h), (w / 2, d / 2, 0.42 + h / 2), (0, 0, 0), mats["wood_dark"], col),
        add_box("BeamBL", (0.28, 0.28, h), (-w / 2, -d / 2, 0.42 + h / 2), (0, 0, 0), mats["wood_dark"], col),
        add_box("BeamBR", (0.28, 0.28, h), (w / 2, -d / 2, 0.42 + h / 2), (0, 0, 0), mats["wood_dark"], col),
        # Front wooden door (+Y face)
        add_box("DoorFrame", (1.42, 0.18, 2.15), (0, d / 2 + 0.04, 1.48), (0, 0, 0), mats["wood_warm"], col),
        add_box("Door", (1.16, 0.22, 1.98), (0, d / 2 + 0.06, 1.42), (0, 0, 0), door_mat, col),
        add_sphere("DoorKnob", 0.065, (0.38, d / 2 + 0.20, 1.38), (1, 1, 1), (0, 0, 0), mats["brass"], col, 8, 6),
        # Cozy porch deck
        add_box("Porch", (w * 0.65, 1.4, 0.24), (0, d / 2 + 0.72, 0.24), (0, 0, 0), mats["wood_bridge"], col, uv_scale=0.5),
        # Warm glowing windows!
        add_box("WinL", (0.95, 0.18, 0.95), (-w * 0.31, d / 2 + 0.06, 2.0), (0, 0, 0), mats["window_glow"], col),
        add_box("WinLFrame", (1.12, 0.14, 1.12), (-w * 0.31, d / 2 + 0.02, 2.0), (0, 0, 0), mats["wood_warm"], col),
        add_box("WinR", (0.95, 0.18, 0.95), (w * 0.31, d / 2 + 0.06, 2.0), (0, 0, 0), mats["window_glow"], col),
        add_box("WinRFrame", (1.12, 0.14, 1.12), (w * 0.31, d / 2 + 0.02, 2.0), (0, 0, 0), mats["wood_warm"], col),
        # Stone chimney
        add_box("Chimney", (0.78, 0.78, 2.4), (w * 0.3, -d * 0.2, 0.42 + h + 1.1), (0, 0, 0), mats["cobble"], col, uv_scale=0.6),
    ]

    if style == "post_office":
        parts += [
            add_box("PorchRoof", (w * 0.72, 1.65, 0.22), (0, d / 2 + 0.8, 3.05), (0.2, 0, 0), mats["roof_red"], col),
            add_box("PillarL", (0.22, 0.22, 2.85), (-w * 0.32, d / 2 + 1.25, 1.68), (0, 0, 0), mats["wood_dark"], col),
            add_box("PillarR", (0.22, 0.22, 2.85), (w * 0.32, d / 2 + 1.25, 1.68), (0, 0, 0), mats["wood_dark"], col),
            # Hanging wooden envelope emblem sign above porch!
            add_box("SignBoard", (1.9, 0.16, 0.9), (0, d / 2 + 1.52, 3.55), (0, 0, 0), mats["paper"], col, bevel=0.02),
            add_box("SignBorder", (2.1, 0.12, 1.08), (0, d / 2 + 1.49, 3.55), (0, 0, 0), mats["wood_dark"], col),
            add_sphere("SignWax", 0.16, (0, d / 2 + 1.62, 3.55), (1, 0.3, 1), (0, 0, 0), mats["wax_red"], col, 10, 6),
        ]
    elif style == "bakery":
        # Striped awning over porch
        for i in range(5):
            ax = -1.6 + i * 0.8
            amat = mats["awning_teal"] if i % 2 == 0 else mats["awning_cream"]
            parts.append(add_box(f"Awning{i}", (0.8, 1.5, 0.12), (ax, d / 2 + 0.72, 2.9), (0.35, 0, 0), amat, col))
        parts.append(add_sphere("BreadSign", 0.42, (0, d / 2 + 1.15, 3.65), (1.3, 0.4, 0.85), (0, 0, 0), mats["straw"], col, 10, 8))
    elif style == "cabin_hunter":
        # Cozy firewood pile beside the cabin
        for r in range(3):
            for c in range(4 - r):
                lx = -w / 2 - 0.52
                ly = -0.8 + c * 0.36 + r * 0.18
                lz = 0.25 + r * 0.30
                parts.append(add_cone(f"Log_{r}_{c}", 0.16, 0.16, 0.9, (lx, ly, lz), (0, math.pi / 2, 0), mats["bark_brown"], col, 8, False))

    for p in parts:
        p.parent = root
    export_collection_glb(col_name, filename)


def build_bridge(mats):
    col = ensure_collection("BridgeWood")
    root = bpy.data.objects.new("BridgeRoot", None)
    col.objects.link(root)

    span = BRIDGE_HALF_LEN * 2.0  # 13.6m total span connecting both banks cleanly!
    width = BRIDGE_HALF_WID * 2.0 - 0.1  # 4.6m wide
    arch = BRIDGE_ARCH_H
    segs = 18
    parts = []
    for i in range(segs):
        t = (i + 0.5) / segs * 2.0 - 1.0  # -1..1
        y = t * (span * 0.5)
        z = (1.0 - t * t) * arch - 0.06
        tilt = math.atan2(-2.0 * t * arch, span * 0.5)
        parts.append(add_box(f"Plank{i}", (width, span / segs * 0.94, 0.22), (0, y, z), (tilt, 0, 0), mats["wood_bridge"], col, bevel=0.02))

    # Solid timber beams underneath the arch
    for side in (-1.0, 1.0):
        bx = side * (width * 0.36)
        for i in range(6):
            t = (i + 0.5) / 6.0 * 2.0 - 1.0
            by = t * (span * 0.46)
            bz = (1.0 - t * t) * arch - 0.24
            tilt = math.atan2(-2.0 * t * arch, span * 0.5)
            parts.append(add_box(f"Stringer_{side}_{i}", (0.30, span / 6.0 * 1.04, 0.26), (bx, by, bz), (tilt, 0, 0), mats["wood_dark"], col))

    # Heavy cobblestone bank abutments deeply buried into both earthen riverbanks!
    for end_sign in (-1.0, 1.0):
        ay = end_sign * (span * 0.5 - 0.15)
        parts.append(add_box(f"Abutment_{end_sign}", (width + 0.7, 2.4, 2.3), (0, ay + end_sign * 0.55, -1.16), (0, 0, 0), mats["cobble"], col, uv_scale=0.5))
        # Subtle earth-colored entry ramp wedge leading onto the first plank
        parts.append(add_box(f"Ramp_{end_sign}", (width + 0.1, 1.8, 0.22), (0, end_sign * (span * 0.5 + 0.55), -0.10), (-end_sign * 0.14, 0, 0), mats["wood_bridge"], col, bevel=0.02))

    # Side rails & sturdy posts following the gentle arch
    for side in (-1.0, 1.0):
        px = side * (width * 0.5 - 0.16)
        for p_idx in range(7):
            t = p_idx / 6.0 * 2.0 - 1.0
            py = t * (span * 0.48)
            pz = (1.0 - t * t) * arch - 0.04
            parts.append(add_box(f"Post_{side}_{p_idx}", (0.24, 0.24, 1.24), (px, py, pz + 0.58), (0, 0, 0), mats["wood_dark"], col))
        for r_idx in range(6):
            t0 = r_idx / 6.0 * 2.0 - 1.0
            t1 = (r_idx + 1) / 6.0 * 2.0 - 1.0
            tm = (t0 + t1) * 0.5
            ym = tm * (span * 0.48)
            z0 = (1.0 - t0 * t0) * arch
            z1 = (1.0 - t1 * t1) * arch
            zm = (z0 + z1) * 0.5
            dy = (t1 - t0) * (span * 0.48)
            seg_len = math.hypot(dy, z1 - z0) + 0.08
            ang = math.atan2(z1 - z0, dy)
            parts.append(add_box(f"RailTop_{side}_{r_idx}", (0.14, seg_len, 0.13), (px, ym, zm + 1.08), (ang, 0, 0), mats["wood_warm"], col))
            parts.append(add_box(f"RailMid_{side}_{r_idx}", (0.10, seg_len, 0.10), (px, ym, zm + 0.64), (ang, 0, 0), mats["wood_warm"], col))

    # Support piers sunk deep into the stream bed
    for py in (-3.6, 0.0, 3.6):
        for px in (-1.75, 1.75):
            parts.append(add_cone(f"Pier_{px}_{py}", 0.28, 0.22, 3.6, (px, py, -1.65), (0, 0, 0), mats["wood_dark"], col, 8, False))

    for p in parts:
        p.parent = root
    export_collection_glb("BridgeWood", "bridge_wood.glb")


def build_tree_broadleaf(col_name, filename, bark_mat, leaf_mat, seed=0):
    col = ensure_collection(col_name)
    root = bpy.data.objects.new(f"{col_name}_Root", None)
    col.objects.link(root)

    trunk = add_cone("Trunk", 0.36, 0.20, 3.0, (0, 0, 1.45), (0, 0, 0), bark_mat, col, 7, False, uv_scale=0.55)
    c1 = add_icosphere("Canopy1", 1.85, (0, 0, 3.65), (1.12, 1.08, 0.88), (0.2, 0.3, seed * 0.7), leaf_mat, col, 2, False, 0.35)
    c2 = add_icosphere("Canopy2", 1.32, (0.95, 0.55, 3.35), (1.05, 1.0, 0.82), (0.5, 0.1, seed), leaf_mat, col, 1, False, 0.35)
    c3 = add_icosphere("Canopy3", 1.28, (-0.9, -0.45, 3.55), (1.0, 1.05, 0.85), (0.1, 0.4, seed + 1), leaf_mat, col, 1, False, 0.35)
    c4 = add_icosphere("Canopy4", 1.15, (0.1, -0.8, 4.45), (1.05, 0.95, 0.80), (0.3, 0.2, seed + 2), leaf_mat, col, 1, False, 0.35)
    for p in (trunk, c1, c2, c3, c4):
        p.parent = root
    export_collection_glb(col_name, filename)


def build_tree_pine(mats):
    col = ensure_collection("TreePine")
    root = bpy.data.objects.new("TreePine_Root", None)
    col.objects.link(root)
    parts = [
        add_cone("Trunk", 0.34, 0.22, 2.2, (0, 0, 1.05), (0, 0, 0), mats["bark_brown"], col, 7, False),
        add_cone("Tier1", 2.05, 0.35, 2.35, (0, 0, 2.65), (0, 0, 0), mats["leaf_pine"], col, 7, False, 0.38),
        add_cone("Tier2", 1.62, 0.28, 2.15, (0, 0, 4.10), (0, 0, 0.45), mats["leaf_pine"], col, 7, False, 0.38),
        add_cone("Tier3", 1.18, 0.08, 2.05, (0, 0, 5.45), (0, 0, 0.9), mats["leaf_pine"], col, 7, False, 0.38),
    ]
    for p in parts:
        p.parent = root
    export_collection_glb("TreePine", "tree_pine.glb")


def build_props(mats):
    # Rocks
    for cname, fname, rad, sc in [("RockA", "rock_a.glb", 1.0, (1.25, 0.95, 0.72)), ("RockB", "rock_b.glb", 0.78, (0.95, 1.18, 0.86))]:
        col = ensure_collection(cname)
        r = add_icosphere(cname, rad, (0, 0, rad * sc[2] * 0.55), sc, (0.2, 0.4, 0.1), mats["rock"], col, 1, False, 0.5)
        export_collection_glb(cname, fname)

    # Autumn pumpkin
    col = ensure_collection("Pumpkin")
    p_body = add_sphere("PumpkinBody", 0.42, (0, 0, 0.30), (1.18, 1.12, 0.76), (0, 0, 0), mats["pumpkin"], col, 10, 7, False)
    p_stem = add_cone("PumpkinStem", 0.065, 0.035, 0.22, (0, 0, 0.64), (0.15, 0.1, 0), mats["stem_green"], col, 6, False)
    export_collection_glb("Pumpkin", "pumpkin.glb")

    # Classic vintage red mailbox
    col = ensure_collection("MailboxRed")
    m_post = add_box("MPost", (0.16, 0.16, 1.1), (0, 0, 0.55), (0, 0, 0), mats["wood_dark"], col)
    m_body = add_box("MBody", (0.50, 0.44, 0.72), (0, 0, 1.38), (0, 0, 0), mats["mailbox_red"], col, bevel=0.04)
    m_top = add_cone("MTop", 0.25, 0.25, 0.44, (0, 0, 1.72), (math.pi / 2, 0, 0), mats["mailbox_red"], col, 10, True)
    m_slot = add_box("MSlot", (0.30, 0.06, 0.06), (0, 0.23, 1.54), (0, 0, 0), mats["eye_dark"], col)
    m_flag = add_box("MFlag", (0.04, 0.16, 0.08), (0.27, 0.08, 1.62), (0, 0, 0), mats["brass"], col)
    export_collection_glb("MailboxRed", "mailbox_red.glb")

    # Crossroads signpost
    col = ensure_collection("Signpost")
    add_box("SPost", (0.18, 0.18, 2.3), (0, 0, 1.15), (0, 0, 0), mats["wood_dark"], col)
    add_box("SBoard1", (1.45, 0.10, 0.34), (0.42, 0.12, 1.92), (0, 0, 0.18), mats["wood_warm"], col, bevel=0.015)
    add_box("SBoard2", (1.35, 0.10, 0.34), (-0.38, -0.12, 1.50), (0, 0, -0.25), mats["wood_warm"], col, bevel=0.015)
    export_collection_glb("Signpost", "signpost.glb")

    # Cozy lantern post
    col = ensure_collection("LanternPost")
    add_box("LPost", (0.16, 0.16, 2.95), (0, 0, 1.47), (0, 0, 0), mats["wood_dark"], col)
    add_box("LArm", (0.12, 0.72, 0.12), (0, 0.32, 2.86), (0, 0, 0), mats["wood_dark"], col)
    add_box("LLantern", (0.34, 0.34, 0.44), (0, 0.58, 2.52), (0, 0, 0), mats["lantern_glow"], col)
    add_cone("LCap", 0.32, 0.04, 0.22, (0, 0.58, 2.82), (0, 0, 0.78), mats["wood_dark"], col, 4, False)
    export_collection_glb("LanternPost", "lantern_post.glb")

    # Park / Overlook wooden bench
    col = ensure_collection("BenchWood")
    add_box("BSeat", (2.0, 0.56, 0.10), (0, 0, 0.48), (0, 0, 0), mats["wood_warm"], col, bevel=0.015)
    add_box("BBack", (2.0, 0.10, 0.46), (0, -0.24, 0.88), (-0.18, 0, 0), mats["wood_warm"], col, bevel=0.015)
    add_box("BLegL", (0.14, 0.50, 0.48), (-0.78, 0, 0.24), (0, 0, 0), mats["wood_dark"], col)
    add_box("BLegR", (0.14, 0.50, 0.48), (0.78, 0, 0.24), (0, 0, 0), mats["wood_dark"], col)
    export_collection_glb("BenchWood", "bench_wood.glb")

    # Rustic 2-rail wooden fence segment
    col = ensure_collection("FenceWood")
    add_box("FPostL", (0.18, 0.18, 1.05), (-1.45, 0, 0.52), (0, 0, 0), mats["wood_dark"], col)
    add_box("FPostR", (0.18, 0.18, 1.05), (1.45, 0, 0.52), (0, 0, 0), mats["wood_dark"], col)
    add_box("FRail1", (3.0, 0.08, 0.13), (0, 0, 0.78), (0, 0, 0), mats["wood_warm"], col)
    add_box("FRail2", (3.0, 0.08, 0.13), (0, 0, 0.42), (0, 0, 0), mats["wood_warm"], col)
    export_collection_glb("FenceWood", "fence_wood.glb")

    # Shiba's Lost Straw Hat!
    col = ensure_collection("StrawHat")
    add_cone("Brim", 0.58, 0.42, 0.06, (0, 0, 0.08), (0, 0, 0), mats["straw"], col, 14, True)
    add_cone("Crown", 0.30, 0.26, 0.26, (0, 0, 0.22), (0, 0, 0), mats["straw"], col, 14, True)
    add_torus("Ribbon", 0.30, 0.042, (0, 0, 0.12), (0, 0, 0), mats["wax_red"], col, 14, 6)
    export_collection_glb("StrawHat", "straw_hat.glb")

    # Forest red toadstool mushroom cluster
    col = ensure_collection("MushroomCluster")
    for ox, oy, sc in [(0.0, 0.0, 1.0), (0.34, 0.22, 0.72), (-0.28, 0.18, 0.58)]:
        add_cone(f"MStem_{ox}", 0.08 * sc, 0.06 * sc, 0.36 * sc, (ox, oy, 0.18 * sc), (0, 0, 0), mats["mushroom_stem"], col, 8, True)
        add_cone(f"MCap_{ox}", 0.28 * sc, 0.05 * sc, 0.18 * sc, (ox, oy, 0.38 * sc), (0, 0, 0), mats["mushroom_cap"], col, 10, False)
    export_collection_glb("MushroomCluster", "mushroom_cluster.glb")

    # Autumn bush
    col = ensure_collection("BushAutumn")
    add_icosphere("B1", 0.65, (0, 0, 0.38), (1.2, 1.0, 0.72), (0, 0, 0), mats["leaf_orange"], col, 1, False, 0.5)
    add_icosphere("B2", 0.48, (0.45, 0.22, 0.32), (1.0, 1.0, 0.75), (0, 0, 0), mats["leaf_red"], col, 1, False, 0.5)
    add_icosphere("B3", 0.44, (-0.42, -0.18, 0.30), (1.0, 1.0, 0.72), (0, 0, 0), mats["leaf_gold"], col, 1, False, 0.5)
    export_collection_glb("BushAutumn", "bush_autumn.glb")


def render_preview_cast():
    """Line up the hero cat cyclist and all 5 animal NPCs for visual inspection."""
    scene = bpy.context.scene
    scene.render.resolution_x = 960
    scene.render.resolution_y = 480
    scene.render.image_settings.file_format = "PNG"
    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        try:
            scene.render.engine = "BLENDER_EEVEE"
        except TypeError:
            scene.render.engine = "CYCLES"
            scene.cycles.samples = 16

    # Hide everything except cast
    cast_cols = ["CatCyclist", "NPC_Bear", "NPC_Rabbit", "NPC_Dog", "NPC_Squirrel", "NPC_Fox"]
    offsets = [-2.4, -0.8, 0.25, 1.3, 2.35, 3.4]
    for col in bpy.data.collections:
        col.hide_render = col.name not in cast_cols

    for cname, ox in zip(cast_cols, offsets):
        col = bpy.data.collections[cname]
        for obj in col.objects:
            if obj.parent is None:
                obj.location = (ox, 0.0, 0.0)
                obj.rotation_euler = (0.0, 0.0, math.pi * 0.92 if cname != "CatCyclist" else math.pi * 0.72)

    # Warm autumn backdrop + ground
    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.98, 0.86, 0.68, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    floor_col = ensure_collection("PreviewFloor")
    floor_mat = make_color_mat("Mat_PrevFloor", (0.76, 0.66, 0.44, 1.0), roughness=0.95)
    add_box("PrevFloor", (18, 10, 0.2), (0.5, 0, -0.1), (0, 0, 0), floor_mat, floor_col)

    sun_data = bpy.data.lights.new("PrevSun", type="SUN")
    sun_data.energy = 3.2
    sun_data.color = (1.0, 0.92, 0.76)
    sun = bpy.data.objects.new("PrevSun", sun_data)
    sun.rotation_euler = (0.9, 0.1, 0.5)
    floor_col.objects.link(sun)

    cam_data = bpy.data.cameras.new("PrevCam")
    cam_data.lens = 30
    cam = bpy.data.objects.new("PrevCam", cam_data)
    cam.location = (0.55, -7.2, 2.2)
    direction = Vector((0.55, 0.0, 0.95)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    floor_col.objects.link(cam)
    scene.camera = cam

    out_png = os.path.join(SCRIPT_DIR, "preview_cast.png")
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"Rendered {out_png}")

    # Close-up of the lazy-eyed black cat face!
    scene.render.resolution_x = 480
    scene.render.resolution_y = 480
    cam_data.lens = 52
    cat_face = Vector((-2.4, 0.25, 1.62))
    cam.location = Vector((-1.45, 1.85, 1.72))
    direction = cat_face - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    out_cat = os.path.join(SCRIPT_DIR, "preview_cat_eyes.png")
    scene.render.filepath = out_cat
    bpy.ops.render.render(write_still=True)
    print(f"Rendered {out_cat}")


def main():
    reset_scene()
    mats = get_mats()
    build_terrain(mats)
    build_cat_cyclist(mats)
    build_chibi_npc("NPC_Bear", "npc_bear.glb", mats, "bear")
    build_chibi_npc("NPC_Rabbit", "npc_rabbit.glb", mats, "rabbit")
    build_chibi_npc("NPC_Dog", "npc_dog.glb", mats, "dog")
    build_chibi_npc("NPC_Squirrel", "npc_squirrel.glb", mats, "squirrel")
    build_chibi_npc("NPC_Fox", "npc_fox.glb", mats, "fox")
    build_building("PostOffice", "post_office.glb", mats, "post_office")
    build_building("Bakery", "bakery.glb", mats, "bakery")
    build_building("CottageHoney", "cottage_honey.glb", mats, "cottage_honey")
    build_building("CottageSlate", "cottage_slate.glb", mats, "cottage_slate")
    build_building("CabinHunter", "cabin_hunter.glb", mats, "cabin_hunter")
    build_bridge(mats)
    build_tree_broadleaf("TreeMapleRed", "tree_maple_red.glb", mats["bark_brown"], mats["leaf_red"], 1)
    build_tree_broadleaf("TreeMapleOrange", "tree_maple_orange.glb", mats["bark_brown"], mats["leaf_orange"], 2)
    build_tree_broadleaf("TreeGinkgo", "tree_ginkgo.glb", mats["bark_birch"], mats["leaf_gold"], 3)
    build_tree_pine(mats)
    build_props(mats)

    # Save master source blend file before moving cast for preview render
    blend_path = os.path.join(SCRIPT_DIR, "autumn_post_assets.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    print(f"Saved {blend_path}")

    render_preview_cast()
    print("ALL BLENDER ASSETS BUILT SUCCESSFULLY!")


if __name__ == "__main__":
    main()
