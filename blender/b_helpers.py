"""Shared helper utilities for headless Blender 5.3 asset generation."""
import math
import os
import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(ROOT_DIR, "assets", "textures")
MODEL_DIR = os.path.join(ROOT_DIR, "assets", "models")
os.makedirs(MODEL_DIR, exist_ok=True)

_MAT_CACHE = {}
_IMG_CACHE = {}


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MAT_CACHE.clear()
    _IMG_CACHE.clear()


def ensure_collection(name: str):
    if name in bpy.data.collections:
        return bpy.data.collections[name]
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    return col


def link_to_collection(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def get_image(filename: str):
    if filename in _IMG_CACHE:
        return _IMG_CACHE[filename]
    path = os.path.join(TEX_DIR, filename)
    img = bpy.data.images.load(path)
    img.pack()
    _IMG_CACHE[filename] = img
    return img


def make_color_mat(name: str, rgba, roughness: float = 0.85, metallic: float = 0.0, emission=None, emission_strength: float = 1.0):
    if name in _MAT_CACHE:
        return _MAT_CACHE[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = rgba
    _MAT_CACHE[name] = mat
    return mat


def make_tex_mat(name: str, tex_file: str, roughness: float = 0.92, metallic: float = 0.0):
    if name in _MAT_CACHE:
        return _MAT_CACHE[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = get_image(tex_file)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    _MAT_CACHE[name] = mat
    return mat


def apply_box_uv(obj, scale: float = 0.5):
    """Simple crisp world-aligned box projection UVs for pixel textures."""
    mesh = obj.data
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    for poly in mesh.polygons:
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                uv_layer[li].uv = (v.x * scale, v.y * scale)
            elif ax >= ay and ax >= az:
                uv_layer[li].uv = (v.y * scale, v.z * scale)
            else:
                uv_layer[li].uv = (v.x * scale, v.z * scale)


def set_smooth(obj, smooth: bool = False):
    for p in obj.data.polygons:
        p.use_smooth = smooth


def add_box(name, size, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, col=None, uv_scale=0.5, bevel=0.0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect='EDGES', clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, uv_scale)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_sphere(name, radius, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), mat=None, col=None, segs=12, rings=8, smooth=True, uv_scale=0.6):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius, matrix=Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, uv_scale)
    set_smooth(obj, smooth)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_icosphere(name, radius, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), mat=None, col=None, subdivisions=2, smooth=False, uv_scale=0.45):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius, matrix=Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, uv_scale)
    set_smooth(obj, smooth)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cone(name, r1, r2, depth, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, col=None, segs=10, smooth=False, uv_scale=0.5):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, uv_scale)
    set_smooth(obj, smooth)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_half_disc_lower(name, radius, thickness=0.045, loc=(0, 0, 0), mat=None, col=None, segs=12):
    """Flat-topped lower half-circle disc facing Blender +Y (lazy/relaxed eye shape)."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    hy = thickness * 0.5
    front_verts = []
    back_verts = []
    # Trace semicircle from angle pi (left) -> 3pi/2 (bottom) -> 2pi (right)
    for i in range(segs + 1):
        ang = math.pi + (math.pi * i / segs)
        x = math.cos(ang) * radius
        z = math.sin(ang) * radius
        front_verts.append(bm.verts.new((x, hy, z)))
        back_verts.append(bm.verts.new((x, -hy, z)))
    bm.faces.new(front_verts)
    bm.faces.new(list(reversed(back_verts)))
    n = len(front_verts)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((front_verts[i], back_verts[i], back_verts[ni], front_verts[ni]))
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, 1.0)
    set_smooth(obj, False)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_torus(name, major_r, minor_r, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, col=None, major_seg=18, minor_seg=8):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts_grid = []
    for i in range(major_seg):
        theta = 2.0 * math.pi * i / major_seg
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_seg):
            phi = 2.0 * math.pi * j / minor_seg
            cp, sp = math.cos(phi), math.sin(phi)
            x = (major_r + minor_r * cp) * ct
            y = (major_r + minor_r * cp) * st
            z = minor_r * sp
            ring.append(bm.verts.new((x, y, z)))
        verts_grid.append(ring)
    for i in range(major_seg):
        ni = (i + 1) % major_seg
        for j in range(minor_seg):
            nj = (j + 1) % minor_seg
            bm.faces.new((verts_grid[i][j], verts_grid[ni][j], verts_grid[ni][nj], verts_grid[i][nj]))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, 1.0)
    set_smooth(obj, True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_prism_roof(name, width, depth, height, loc=(0, 0, 0), mat=None, col=None, uv_scale=0.38):
    """Pitched gable roof along Y (ridge runs front-back if width<depth, or left-right along X)."""
    mesh = bpy.data.meshes.new(name)
    hw, hd = width * 0.5, depth * 0.5
    verts = [
        (-hw, -hd, 0.0),
        (hw, -hd, 0.0),
        (hw, hd, 0.0),
        (-hw, hd, 0.0),
        (-hw, 0.0, height),
        (hw, 0.0, height),
    ]
    faces = [
        (0, 1, 5, 4),  # back slope
        (2, 3, 4, 5),  # front slope
        (0, 4, 3),     # left gable
        (1, 2, 5),     # right gable
        (0, 3, 2, 1),  # bottom
    ]
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    if col:
        col.objects.link(obj)
    else:
        bpy.context.scene.collection.objects.link(obj)
    apply_box_uv(obj, uv_scale)
    if mat:
        obj.data.materials.append(mat)
    return obj


def export_collection_glb(col_name: str, out_filename: str):
    col = bpy.data.collections.get(col_name)
    if not col or not col.objects:
        raise RuntimeError(f"Collection {col_name} empty or missing")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in col.objects:
        obj.select_set(True)
    out_path = os.path.join(MODEL_DIR, out_filename)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        use_selection=True,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"Exported {out_filename} ({len(col.objects)} objs)")
