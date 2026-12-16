import bpy
import math

OUT = "/home/pownkd/Документы/Проект по умолчанию/tavern_defense/art/archer_tower.png"

# ---------------------------------------------------------------- clean scene
bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, rough=0.6, metal=0.0, emission=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emission is not None:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 3.0
    return m


STONE = make_mat("Stone", (0.42, 0.40, 0.36), 0.85)
STONE_DARK = make_mat("StoneDark", (0.28, 0.26, 0.24), 0.9)
WOOD = make_mat("Wood", (0.38, 0.20, 0.09), 0.7)
WOOD_DARK = make_mat("WoodDark", (0.22, 0.11, 0.05), 0.75)
WOOD_LIGHT = make_mat("WoodLight", (0.50, 0.29, 0.14), 0.65)
ROOF = make_mat("Roof", (0.13, 0.30, 0.13), 0.7)
ROOF_LIGHT = make_mat("RoofLight", (0.20, 0.40, 0.18), 0.65)
GOLD = make_mat("Gold", (0.85, 0.62, 0.20), 0.35, 0.6)
WINDOW = make_mat("Window", (1.0, 0.72, 0.32), 0.4, 0.0, emission=(1.0, 0.65, 0.25))
DARK = make_mat("Dark", (0.06, 0.05, 0.04), 0.8)
FLAG = make_mat("Flag", (0.62, 0.12, 0.10), 0.7)


def cube(name, loc, dims, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    ob.scale = dims
    ob.data.materials.append(material)
    return ob


def cyl(name, loc, radius, depth, material, verts=24, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material)
    return ob


def cone(name, loc, r1, r2, depth, material, verts=24):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material)
    return ob


def sphere(name, loc, radius, material):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, location=loc, segments=20, ring_count=12)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material)
    return ob


def torus(name, loc, major, minor, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(location=loc, major_radius=major, minor_radius=minor, rotation=rot, major_segments=24, minor_segments=8)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material)
    return ob


# ---------------------------------------------------------------- stone base
cyl("Base", (0, 0, 0.45), 1.05, 0.9, STONE)
for i in range(7):
    a = i * math.tau / 7.0
    r = 1.0
    sphere("Rock%d" % i, (math.cos(a) * r, math.sin(a) * r, 0.12), 0.30 + 0.06 * (i % 3), STONE_DARK)
cube("BaseTop", (0, 0, 0.95), (1.85, 1.85, 0.18), STONE_DARK)

# ---------------------------------------------------------------- wooden body
for sx in (-1, 1):
    for sy in (-1, 1):
        cube("Post", (sx * 0.72, sy * 0.72, 2.35), (0.20, 0.20, 2.85), WOOD_DARK)
for side in range(4):
    rot = (0, 0, side * math.pi / 2.0)
    if side % 2 == 0:
        loc = (0, -0.66 if side == 0 else 0.66, 2.35)
        dims = (1.35, 0.12, 2.6)
    else:
        loc = (-0.66 if side == 1 else 0.66, 0, 2.35)
        dims = (0.12, 1.35, 2.6)
    cube("Plank", loc, dims, WOOD)
for z in (1.35, 3.35):
    cube("Beam", (0, 0, z), (1.75, 1.75, 0.16), WOOD_LIGHT)
    cube("BeamDeco", (0, 0, z + 0.12), (1.95, 1.95, 0.06), WOOD_DARK)

# window with warm light
cube("WindowFrame", (0, -0.73, 2.75), (0.60, 0.10, 0.72), WOOD_DARK)
cube("WindowGlow", (0, -0.77, 2.75), (0.46, 0.06, 0.58), WINDOW)
cube("WindowBarV", (0, -0.80, 2.75), (0.05, 0.04, 0.58), WOOD_DARK)
cube("WindowBarH", (0, -0.80, 2.75), (0.46, 0.04, 0.05), WOOD_DARK)

# bow emblem
torus("Bow", (0, -0.80, 3.45), 0.24, 0.035, GOLD, rot=(math.pi / 2, 0, 0))
cube("BowString", (0, -0.80, 3.45), (0.02, 0.02, 0.48), GOLD)
cube("Arrow", (0, -0.83, 3.45), (0.02, 0.03, 0.40), WOOD_LIGHT, rot=(0, math.pi / 2, 0))

# ---------------------------------------------------------------- platform
cube("Platform", (0, 0, 3.85), (2.15, 2.15, 0.20), WOOD_LIGHT)
cube("PlatformTrim", (0, 0, 3.72), (2.3, 2.3, 0.08), WOOD_DARK)
for sx in (-1, 1):
    for sy in (-1, 1):
        cube("RailPost", (sx * 1.0, sy * 1.0, 4.25), (0.10, 0.10, 0.55), WOOD_DARK)
    cube("Rail", (0, sx * 1.0, 4.5), (2.1, 0.08, 0.08), WOOD)
    cube("Rail", (sx * 1.0, 0, 4.5), (0.08, 2.1, 0.08), WOOD)

# archer silhouette
cyl("ArcherBody", (0.15, 0.05, 4.25), 0.13, 0.45, DARK)
sphere("ArcherHead", (0.15, 0.05, 4.58), 0.14, DARK)
torus("ArcherBow", (0.30, -0.12, 4.30), 0.20, 0.025, WOOD_DARK, rot=(0, math.pi / 2, 0))
cube("ArcherArrow", (0.34, -0.12, 4.30), (0.02, 0.30, 0.02), WOOD_LIGHT)

# ---------------------------------------------------------------- roof
cone("Roof", (0, 0, 4.95), 1.55, 0.12, 1.15, ROOF)
cone("RoofTrim", (0, 0, 4.42), 1.62, 1.45, 0.16, ROOF_LIGHT)
cone("RoofTop", (0, 0, 5.62), 0.60, 0.02, 0.35, ROOF_LIGHT)
sphere("Finial", (0, 0, 5.88), 0.12, GOLD)

# flag
cyl("FlagPole", (0, 0, 6.25), 0.025, 0.8, WOOD_DARK, verts=8)
bpy.ops.mesh.primitive_plane_add(size=1, location=(0.30, 0, 6.45), rotation=(math.pi / 2, 0, 0))
flag = bpy.context.object
flag.name = "Flag"
flag.scale = (0.55, 0.32, 1)
flag.data.materials.append(FLAG)

# ---------------------------------------------------------------- camera and lights
bpy.ops.object.empty_add(location=(0, 0, 3.0))
target = bpy.context.object
target.name = "Target"

bpy.ops.object.camera_add(location=(5.6, -7.2, 5.6))
cam = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 7.4
con = cam.constraints.new(type="TRACK_TO")
con.target = target
con.track_axis = "TRACK_NEGATIVE_Z"
con.up_axis = "UP_Y"

bpy.ops.object.light_add(type="SUN", location=(4, -6, 9))
sun = bpy.context.object
sun.data.energy = 3.2
sun.data.angle = math.radians(8)
sun.rotation_euler = (math.radians(48), math.radians(6), math.radians(28))

bpy.ops.object.light_add(type="AREA", location=(-5, -5, 4))
fill = bpy.context.object
fill.data.energy = 250
fill.data.size = 6
fill.rotation_euler = (math.radians(65), 0, math.radians(-45))

bpy.ops.object.light_add(type="AREA", location=(0, 5, 5))
rim = bpy.context.object
rim.data.energy = 150
rim.data.size = 4
rim.rotation_euler = (math.radians(-60), 0, math.radians(180))

# ---------------------------------------------------------------- render
scene = bpy.context.scene
scene.camera = cam
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 64
scene.cycles.use_denoising = True
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("RENDERED:", OUT)
