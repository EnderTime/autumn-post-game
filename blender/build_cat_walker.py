"""Build standalone cat_walker.glb and parked_bike.glb for dismount/walk gameplay.

Run with:
  blender.exe --background --python blender/build_cat_walker.py
"""
import math
import os
import sys
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)

from b_helpers import (
    add_box,
    add_cone,
    add_half_disc_lower,
    add_sphere,
    add_torus,
    ensure_collection,
    export_collection_glb,
    reset_scene,
)
from build_all_assets import get_mats, make_wheel


def build_cat_walker(mats):
    col = ensure_collection("CatWalker")
    root = bpy.data.objects.new("CatWalkerRoot", None)
    col.objects.link(root)

    body_pivot = bpy.data.objects.new("WalkerBody", None)
    body_pivot.location = (0.0, 0.0, 0.0)
    col.objects.link(body_pivot)
    body_pivot.parent = root

    torso = add_sphere("CatTorso", 0.23, (0, 0, 0.48), (0.95, 0.85, 1.12), (0, 0, 0), mats["cat_fur"], col, 12, 8)
    satchel = add_box("CatSatchel", (0.11, 0.22, 0.18), (0.21, -0.02, 0.46), (0.08, 0.10, 0), mats["leather"], col, bevel=0.02)
    sat_letter = add_box("SatchelLetter", (0.03, 0.15, 0.10), (0.26, -0.01, 0.50), (0.08, 0.12, 0), mats["paper"], col)

    # Legs (separate pivots for waddle walking!)
    leg_l = bpy.data.objects.new("LegL", None)
    leg_l.location = (-0.11, 0, 0.24)
    col.objects.link(leg_l)
    leg_l.parent = body_pivot
    add_box("LegLMesh", (0.10, 0.12, 0.24), (0, 0, -0.12), (0, 0, 0), mats["cat_fur"], col, bevel=0.03).parent = leg_l

    leg_r = bpy.data.objects.new("LegR", None)
    leg_r.location = (0.11, 0, 0.24)
    col.objects.link(leg_r)
    leg_r.parent = body_pivot
    add_box("LegRMesh", (0.10, 0.12, 0.24), (0, 0, -0.12), (0, 0, 0), mats["cat_fur"], col, bevel=0.03).parent = leg_r

    # Arms
    arm_l = bpy.data.objects.new("ArmL", None)
    arm_l.location = (-0.23, 0, 0.56)
    col.objects.link(arm_l)
    arm_l.parent = body_pivot
    add_box("ArmLMesh", (0.09, 0.10, 0.26), (0, 0, -0.11), (0.1, 0.18, 0), mats["cat_fur"], col, bevel=0.03).parent = arm_l

    arm_r = bpy.data.objects.new("ArmR", None)
    arm_r.location = (0.23, 0, 0.56)
    col.objects.link(arm_r)
    arm_r.parent = body_pivot
    add_box("ArmRMesh", (0.09, 0.10, 0.26), (0, 0, -0.11), (0.1, -0.18, 0), mats["cat_fur"], col, bevel=0.03).parent = arm_r

    # Oversized Chibi Cat Head with lazy lower half-circle eyes!
    head = add_sphere("CatHead", 0.31, (0, 0.04, 0.91), (1.06, 0.96, 0.92), (0.04, 0, 0), mats["cat_fur"], col, 14, 10)
    ear_l = add_cone("CatEarL", 0.12, 0.015, 0.22, (-0.19, 0.02, 1.18), (0.06, -0.32, 0.08), mats["cat_fur"], col, 4, False)
    ear_r = add_cone("CatEarR", 0.12, 0.015, 0.22, (0.19, 0.02, 1.18), (0.06, 0.32, -0.08), mats["cat_fur"], col, 4, False)
    ear_in_l = add_cone("CatEarInL", 0.065, 0.01, 0.13, (-0.185, 0.07, 1.16), (0.10, -0.32, 0.08), mats["cat_ear_in"], col, 4, False)
    ear_in_r = add_cone("CatEarInR", 0.065, 0.01, 0.13, (0.185, 0.07, 1.16), (0.10, 0.32, -0.08), mats["cat_ear_in"], col, 4, False)
    eye_l = add_half_disc_lower("CatEyeL", 0.082, 0.042, (-0.125, 0.32, 0.945), mats["eye_amber"], col, 10)
    eye_r = add_half_disc_lower("CatEyeR", 0.082, 0.042, (0.125, 0.32, 0.945), mats["eye_amber"], col, 10)
    pup_l = add_half_disc_lower("CatPupL", 0.044, 0.038, (-0.125, 0.336, 0.944), mats["eye_dark"], col, 8)
    pup_r = add_half_disc_lower("CatPupR", 0.044, 0.038, (0.125, 0.336, 0.944), mats["eye_dark"], col, 8)
    nose = add_sphere("CatNose", 0.030, (0, 0.34, 0.86), (1.15, 0.65, 0.72), (0, 0, 0), mats["nose_pink"], col, 8, 6)

    # Postal cap & knitted scarf
    cap = add_cone("PostalCap", 0.21, 0.18, 0.12, (0, 0.02, 1.18), (-0.12, 0, 0), mats["navy"], col, 12, True)
    brim = add_box("CapBrim", (0.28, 0.18, 0.03), (0, 0.17, 1.15), (0.15, 0, 0), mats["navy"], col, bevel=0.01)
    badge = add_sphere("CapBadge", 0.038, (0, 0.20, 1.21), (1, 0.35, 1), (0, 0, 0), mats["brass"], col, 8, 6)
    scarf_neck = add_torus("ScarfNeck", 0.20, 0.068, (0, 0.02, 0.69), (0.12, 0, 0), mats["scarf"], col, 14, 8)

    for p in (torso, satchel, sat_letter, head, ear_l, ear_r, ear_in_l, ear_in_r,
              eye_l, eye_r, pup_l, pup_r, nose, cap, brim, badge, scarf_neck):
        p.parent = body_pivot

    scarf_tail = bpy.data.objects.new("ScarfTail", None)
    scarf_tail.location = (-0.08, -0.10, 0.67)
    col.objects.link(scarf_tail)
    scarf_tail.parent = body_pivot
    add_box("ScarfEnd1", (0.11, 0.34, 0.042), (0, -0.16, -0.04), (0.35, 0.12, 0.08), mats["scarf"], col, bevel=0.012).parent = scarf_tail
    add_box("ScarfEnd2", (0.09, 0.24, 0.038), (0.05, -0.36, -0.12), (0.22, -0.15, -0.12), mats["scarf"], col, bevel=0.01).parent = scarf_tail

    tail = bpy.data.objects.new("CatTail", None)
    tail.location = (0.0, -0.15, 0.38)
    col.objects.link(tail)
    tail.parent = body_pivot
    add_box("TailSeg1", (0.072, 0.24, 0.072), (0, -0.09, 0.06), (-0.52, 0, 0), mats["cat_fur"], col, bevel=0.022).parent = tail
    add_box("TailSeg2", (0.068, 0.22, 0.068), (0, -0.20, 0.22), (-1.15, 0, 0), mats["cat_fur"], col, bevel=0.022).parent = tail

    export_collection_glb("CatWalker", "cat_walker.glb")


def build_parked_bike(mats):
    col = ensure_collection("ParkedBike")
    root = bpy.data.objects.new("ParkedBikeRoot", None)
    col.objects.link(root)

    w_front = make_wheel("WheelFront", (0.0, 0.62, 0.38), mats, col, r=0.33)
    w_rear = make_wheel("WheelRear", (0.0, -0.58, 0.38), mats, col, r=0.33)
    w_front.parent = root
    w_rear.parent = root

    parts = [
        add_box("FrameDown", (0.06, 0.66, 0.06), (0, 0.24, 0.56), (0.68, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameTop", (0.06, 0.68, 0.06), (0, 0.12, 0.78), (-0.08, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameSeat", (0.06, 0.06, 0.56), (0, -0.18, 0.64), (-0.18, 0, 0), mats["bike_red"], col, bevel=0.012),
        add_box("FrameRearL", (0.04, 0.52, 0.045), (-0.09, -0.39, 0.44), (0.28, 0, 0), mats["bike_red"], col),
        add_box("FrameRearR", (0.04, 0.52, 0.045), (0.09, -0.39, 0.44), (0.28, 0, 0), mats["bike_red"], col),
        add_box("FrameStayL", (0.038, 0.58, 0.038), (-0.09, -0.39, 0.60), (-0.68, 0, 0), mats["bike_red"], col),
        add_box("FrameStayR", (0.038, 0.58, 0.038), (0.09, -0.39, 0.60), (-0.68, 0, 0), mats["bike_red"], col),
        add_box("RackTop", (0.28, 0.42, 0.035), (0, -0.58, 0.76), (0, 0, 0), mats["wood_warm"], col, bevel=0.008),
        add_box("RackPostL", (0.03, 0.03, 0.38), (-0.10, -0.60, 0.58), (0, 0, 0), mats["rim"], col),
        add_box("RackPostR", (0.03, 0.03, 0.38), (0.10, -0.60, 0.58), (0, 0, 0), mats["rim"], col),
        add_cone("RackNews", 0.075, 0.075, 0.36, (0, -0.58, 0.84), (0, math.pi / 2, 0.12), mats["newsprint"], col, 10, True),
        add_torus("RackStrap", 0.078, 0.012, (0, -0.58, 0.84), (0, math.pi / 2, 0.12), mats["leather"], col, 12, 6),
        add_sphere("Saddle", 0.14, (0, -0.22, 0.94), (1.05, 1.35, 0.42), (0, 0, 0), mats["leather"], col, 10, 6),
        add_box("FenderRear", (0.14, 0.48, 0.035), (0, -0.58, 0.72), (0, 0, 0), mats["bike_red"], col, bevel=0.01),
        # Cute little kickstand angled to ground!
        add_box("Kickstand", (0.03, 0.03, 0.42), (-0.12, -0.18, 0.21), (0.1, -0.42, 0), mats["rim"], col),
        # Front fork + handlebar + wicker basket
        add_box("ForkStem", (0.055, 0.055, 0.48), (0, 0.50, 0.84), (-0.28, 0, 0), mats["bike_red"], col, bevel=0.01),
        add_box("ForkL", (0.036, 0.042, 0.46), (-0.09, 0.58, 0.56), (-0.26, 0, 0), mats["bike_red"], col),
        add_box("ForkR", (0.036, 0.042, 0.46), (0.09, 0.58, 0.56), (-0.26, 0, 0), mats["bike_red"], col),
        add_box("BarCross", (0.58, 0.042, 0.042), (0, 0.42, 1.05), (0, 0, 0), mats["rim"], col, bevel=0.01),
        add_cone("GripL", 0.034, 0.034, 0.13, (-0.28, 0.40, 1.05), (0, math.pi / 2, -0.22), mats["leather"], col, 8, True),
        add_cone("GripR", 0.034, 0.034, 0.13, (0.28, 0.40, 1.05), (0, math.pi / 2, 0.22), mats["leather"], col, 8, True),
        add_sphere("Bell", 0.048, (0.17, 0.43, 1.10), (1, 1, 0.72), (0, 0, 0), mats["brass"], col, 10, 6),
        add_cone("HeadlightBody", 0.06, 0.045, 0.09, (0, 0.64, 0.86), (math.pi / 2, 0, 0), mats["brass"], col, 10, True),
        add_sphere("HeadlightLens", 0.052, (0, 0.68, 0.86), (1, 0.4, 1), (0, 0, 0), mats["lantern_glow"], col, 10, 6),
        add_box("Basket", (0.34, 0.24, 0.22), (0, 0.62, 1.02), (0, 0, 0), mats["wicker"], col, bevel=0.02),
        add_box("BasketRim", (0.37, 0.27, 0.04), (0, 0.62, 1.13), (0, 0, 0), mats["wood_warm"], col, bevel=0.01),
        add_box("Letter1", (0.19, 0.02, 0.14), (-0.05, 0.61, 1.14), (0.18, -0.15, 0.2), mats["paper"], col),
        add_sphere("Wax1", 0.022, (-0.05, 0.625, 1.14), (1, 0.4, 1), (0, 0, 0), mats["wax_red"], col, 8, 5),
        add_cone("BasketNews", 0.055, 0.055, 0.24, (0.09, 0.59, 1.15), (0.25, 0.5, 0.3), mats["newsprint"], col, 8, True),
    ]
    for p in parts:
        p.parent = root

    export_collection_glb("ParkedBike", "parked_bike.glb")


def main():
    reset_scene()
    mats = get_mats()
    build_cat_walker(mats)
    build_parked_bike(mats)
    print("BUILT cat_walker.glb AND parked_bike.glb SUCCESSFULLY!")


if __name__ == "__main__":
    main()
