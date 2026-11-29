"""Build Assistive Lab's original workshop and circuit components in Blender 5.3."""
import bpy
import math
import os
import shutil
from mathutils import Vector

BLEND_DIR = os.path.dirname(bpy.data.filepath) if bpy.data.filepath else os.getcwd()
ROOT = os.path.dirname(BLEND_DIR) if os.path.basename(BLEND_DIR).lower() == "authoring" else BLEND_DIR
OUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUT, exist_ok=True)
if bpy.context.view_layer.objects.active and bpy.context.object.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.materials, bpy.data.curves, bpy.data.meshes, bpy.data.cameras, bpy.data.lights):
    for datablock in list(datablocks):
        if datablock.users == 0:
            datablocks.remove(datablock)


def pbr(name, color, roughness=.48, metallic=0.0, noise_scale=None, bump_strength=.1):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if noise_scale:
        noise = mat.node_tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = noise_scale
        noise.inputs["Detail"].default_value = 3.0
        bump = mat.node_tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = bump_strength
        bump.inputs["Distance"].default_value = .035
        mat.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        mat.node_tree.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


wood = pbr("Walnut | satin grain", (.19, .12, .075), .36, noise_scale=5.3, bump_strength=.16)
wood_edge = pbr("Bench | powder coated graphite", (.085, .105, .12), .38, .25)
pegboard = pbr("Backboard | graphite enamel", (.055, .074, .09), .64, .12, 22, .07)
pcb = pbr("PCB | deep teal solder mask", (.018, .20, .24), .37, .16, 34, .05)
pcb_alt = pbr("PCB | blue trace mask", (.025, .12, .18), .38, .17)
silk = pbr("Silkscreen | warm ivory", (.82, .84, .75), .52)
plastic = pbr("Breadboard | ivory ABS", (.76, .75, .67), .42, noise_scale=85, bump_strength=.035)
socket_black = pbr("Socket | carbon", (.027, .035, .037), .61)
metal = pbr("Connector | nickel plated", (.52, .59, .60), .24, .82)
steel_dark = pbr("IC package | ceramic black", (.022, .03, .034), .34, .14)
resistor_beige = pbr("Resistor body | sand ceramic", (.73, .59, .36), .4)
band_red = pbr("Resistor band | oxide red", (.54, .095, .055), .39)
band_gold = pbr("Resistor band | gold", (.67, .43, .13), .29, .44)
led_red = pbr("LED | deep red epoxy", (.46, .045, .027), .22)
sensor_metal = pbr("Ultrasonic can | brushed nickel", (.46, .52, .51), .27, .74)
sensor_inner = pbr("Ultrasonic diaphragm | dark graphite", (.09, .13, .15), .28, .28)
buzzer_black = pbr("Piezo housing | black polymer", (.035, .045, .049), .33, .18)
wire_red = pbr("Lead | vermilion insulation", (.61, .095, .055), .38)
wire_blue = pbr("Lead | signal blue insulation", (.065, .16, .52), .36)
amber = pbr("Diagnostic | amber", (.82, .39, .075), .29, .08)
green_led = pbr("Power LED | emerald", (.08, .52, .27), .2)
screen = pbr("Scope glass | smoked", (.018, .035, .038), .19, .22)


def cube(name, location, dimensions, material, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    ob = bpy.context.object
    ob.name = name
    ob.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.data.materials.append(material)
    if bevel:
        mod = ob.modifiers.new("Machined soft edge", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
        ob.modifiers.new("Corner normals", "WEIGHTED_NORMAL")
    return ob


def cylinder(name, location, radius, depth, material, vertices=32, bevel=.008):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(material)
    if bevel:
        mod = ob.modifiers.new("Turned rim", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        ob.modifiers.new("Corner normals", "WEIGHTED_NORMAL")
    return ob


def cylinder_array(name, centers, radius, depth, material, vertices=10):
    """Make many small repeated cylinders as one mesh to keep the GLB light."""
    verts, faces = [], []
    stride = vertices * 2
    for cx, cy, cz in centers:
        base = len(verts)
        for z in (cz - depth / 2, cz + depth / 2):
            for i in range(vertices):
                angle = 2 * math.pi * i / vertices
                verts.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle), z))
        faces.append(tuple(base + i for i in reversed(range(vertices))))
        faces.append(tuple(base + vertices + i for i in range(vertices)))
        for i in range(vertices):
            j = (i + 1) % vertices
            faces.append((base + i, base + j, base + vertices + j, base + vertices + i))
    mesh = bpy.data.meshes.new(name + " mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    return ob


def label(name, body, location, size=.075, material=silk, rotation=(0, 0, 0), align="CENTER"):
    curve = bpy.data.curves.new(name + " glyphs", "FONT")
    curve.body = body
    curve.size = size
    curve.align_x = align
    curve.extrude = .0008
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = rotation
    obj.data.materials.append(material)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj.select_set(False)
    return obj


# Solid walnut worktop, metal aprons, and rubber footed legs.
cube("Workbench | walnut slab", (0, -.42, .34), (7.45, 4.85, .30), wood, .07)
cube("Workbench | front graphite rail", (0, 1.97, .12), (7.42, .12, .28), wood_edge, .025)
for x in (-3.18, 3.18):
    for y in (-2.28, 1.48):
        cube("Workbench | square leg", (x, y, -.82), (.16, .16, 2.06), wood_edge, .025)
        cube("Workbench | rubber foot", (x, y, -1.88), (.2, .2, .1), socket_black, .018)

# Dark diagnostic board with clean perforation pattern.
cube("Backboard | steel pegboard", (0, 2.86, 2.03), (7.45, .16, 3.28), pegboard, .045)
peg_centers = [(x * .24, 2.765, z * .235 + 1.47) for x in range(-14, 15) for z in range(7)]
cylinder_array("Backboard | perforations", peg_centers, .018, .012, socket_black, 8)
cube("Backboard | amber instrument strip", (0, 2.74, 3.57), (7.1, .045, .055), amber, .02)

# Desk scope with glass, ruled scale, waveform, and control knobs.
cube("Oscilloscope | housing", (-2.56, 2.50, 1.46), (1.72, .52, .96), wood_edge, .08)
cube("Oscilloscope | glass", (-2.56, 2.225, 1.52), (1.43, .035, .63), screen, .035)
cube("Oscilloscope | scope bezel", (-2.56, 2.244, 1.52), (1.52, .04, .72), metal, .045)
cube("Oscilloscope | glass inset", (-2.56, 2.218, 1.52), (1.40, .025, .60), screen, .025)
for i in range(7):
    cube("Oscilloscope | grid vertical", (-3.16 + i * .20, 2.200, 1.52), (.008, .006, .54), pegboard, .002)
for i in range(4):
    cube("Oscilloscope | grid horizontal", (-2.56, 2.200, 1.30 + i * .145), (1.3, .006, .008), pegboard, .002)
for x, z in [(-3.16, 1.52), (-2.99, 1.68), (-2.82, 1.36), (-2.65, 1.52), (-2.45, 1.52), (-2.30, 1.68), (-2.12, 1.38), (-1.96, 1.52)]:
    cylinder("Oscilloscope | amber trace node", (x, 2.185, z), .018, .012, amber, 12, .004)
for x in (-3.0, -2.56, -2.12):
    cylinder("Oscilloscope | encoder", (x, 2.24, .97), .075, .085, metal, 24, .012)
label("Scope label", "SCOPE  ·  CH1", (-2.56, 2.195, 1.84), .082, silk, (math.pi / 2, 0, 0))

# Arduino Uno-style controller, with USB shell, IC, regulators, headers, and silk labels.
cube("Arduino | blue PCB", (-2.23, .02, .57), (1.52, 1.06, .13), pcb, .09)
cube("Arduino | USB shield", (-3.03, .02, .58), (.21, .37, .19), metal, .045)
cube("Arduino | USB tongue", (-3.15, .02, .58), (.045, .22, .08), silk, .012)
cube("Arduino | microcontroller", (-2.20, .02, .69), (.48, .38, .13), steel_dark, .02)
cube("Arduino | IC ceramic cap", (-2.20, .02, .763), (.31, .22, .015), wood_edge, .008)
cube("Arduino | voltage regulator", (-2.72, -.27, .68), (.19, .23, .13), steel_dark, .025)
cube("Arduino | crystal", (-1.82, -.22, .67), (.21, .1, .07), metal, .018)
cube("Arduino | digital header", (-1.48, .06, .63), (.11, .86, .13), steel_dark, .02)
cube("Arduino | analog header", (-2.99, .06, .63), (.11, .72, .13), steel_dark, .02)
pin_centers = []
for i in range(14):
    x = -1.48 + (i - 6.5) * .052
    pin_centers.append((x, -.34, .735))
    pin_centers.append((x, .45, .735))
cylinder_array("Arduino | gold pins", pin_centers, .018, .10, band_gold, 8)
cylinder("Arduino | green power LED", (-1.78, .46, .67), .042, .07, green_led, 16, .008)
cylinder("Arduino | reset button", (-2.97, -.38, .68), .065, .09, amber, 20, .008)
label("Arduino | board silkscreen", "UNO  ·  D3  D5  D9  D10", (-2.23, .31, .644), .075, silk)

# Breadboard shell with a single joined array of 220 socket wells.
cube("Breadboard | ABS body", (.14, .12, .53), (2.44, 1.52, .20), plastic, .07)
cube("Breadboard | center trench", (.14, .12, .645), (.085, 1.02, .025), wood_edge, .012)
for z in (-.53, .77):
    cube("Breadboard | positive bus", (.14, z, .65), (2.2, .018, .017), band_red, .006)
    cube("Breadboard | ground bus", (.14, z + .045, .65), (2.2, .018, .017), wire_blue, .006)
socket_centers = []
for row in range(5):
    for col in range(22):
        x = -.84 + col * .093
        y1 = -.35 + row * .112
        socket_centers.append((x, y1, .658))
        socket_centers.append((x, y1 + .69, .658))
cylinder_array("Breadboard | 220 plated contacts", socket_centers, .014, .009, socket_black, 8)
label("Breadboard | rail legend", "+   −", (-.89, -.58, .662), .068, silk)

# Current-limiting resistor with axial leads and legible bands.
cube("Resistor | ceramic body", (-.46, .19, .82), (.42, .115, .12), resistor_beige, .05)
for x, mat in [(-.57, band_red), (-.48, band_gold), (-.39, band_red), (-.29, band_gold)]:
    cube("Resistor | color band", (x, .19, .82), (.028, .118, .124), mat, .008)
for x in (-.70, -.22):
    cube("Resistor | tinned lead", (x, .19, .76), (.27, .018, .018), metal, .007)
label("Resistor | value", "220 Ω", (-0.46, .27, .886), .078, silk)

# Red LED includes a flat cathode side, domed emitter, and unequal leads.
cylinder("LED | nickel collar", (.81, .20, .72), .105, .045, metal, 24, .01)
cylinder("LED | red epoxy emitter", (.81, .20, .83), .083, .19, led_red, 24, .025)
cylinder("LED | translucent lens", (.81, .20, .934), .067, .03, band_red, 24, .01)
cube("LED | long anode lead", (.75, .20, .59), (.018, .018, .25), metal, .006)
cube("LED | short cathode lead", (.87, .20, .615), (.018, .018, .20), metal, .006)
label("LED | polarity", "A  +          K  −", (.81, .40, .69), .065, silk)

# Ultrasonic range module with twin brushed transducers and header pins.
cube("HC-SR04 | blue PCB", (1.58, -1.15, .57), (1.42, .72, .14), pcb_alt, .07)
for x in (1.19, 1.97):
    cylinder("HC-SR04 | outer can", (x, -1.15, .70), .275, .21, sensor_metal, 40, .02)
    cylinder("HC-SR04 | diaphragm", (x, -1.15, .814), .205, .035, sensor_inner, 40, .015)
    cylinder("HC-SR04 | center membrane", (x, -1.15, .837), .08, .016, steel_dark, 32, .006)
    cylinder("HC-SR04 | membrane cap", (x, -1.15, .849), .045, .012, metal, 24, .004)
cube("HC-SR04 | header block", (1.58, -.73, .63), (.55, .12, .15), steel_dark, .018)
for i, txt in enumerate(("VCC", "TRIG", "ECHO", "GND")):
    x = 1.39 + i * .127
    cylinder("HC-SR04 | gold header", (x, -.73, .75), .025, .19, band_gold, 10, .005)
    label("HC-SR04 | pin " + txt, txt, (x, -.65, .67), .042, silk)
label("HC-SR04 | name", "ULTRASONIC  ·  5 V", (1.58, -1.15, .65), .06, silk)

# Piezo transducer with a grille and clear positive marking.
cylinder("Buzzer | polymer shell", (1.77, .82, .64), .30, .22, buzzer_black, 48, .025)
cylinder("Buzzer | nickel rim", (1.77, .82, .765), .24, .045, metal, 48, .012)
cylinder("Buzzer | black face", (1.77, .82, .79), .212, .035, steel_dark, 48, .01)
cylinder("Buzzer | resonator", (1.77, .82, .813), .095, .016, socket_black, 32, .005)
grille_centers = []
for i in range(8):
    a = math.pi * i / 4
    grille_centers.append((1.77 + math.cos(a) * .15, .82 + math.sin(a) * .15, .824))
cylinder_array("Buzzer | grille perforations", grille_centers, .019, .012, metal, 10)
cube("Buzzer | positive mark", (1.91, .82, .84), (.09, .05, .01), amber, .005)
label("Buzzer | plus", "+", (1.92, .75, .84), .075, silk)
for x, text in [(1.64, "GND"), (1.91, "D3 +")]:
    cube("Buzzer | solder terminal", (x, .82, .856), (.09, .08, .025), band_gold, .012)
    cylinder("Buzzer | exposed contact", (x, .82, .875), .025, .016, metal, 16, .004)
    label("Buzzer | terminal label", text, (x, .68, .856), .046, silk)

# Probe, hand tool, and a labelled parts tray add scale to the bench.
cylinder("Probe | handle", (-.12, 1.38, .63), .09, .38, wire_red, 24, .025)
cylinder("Probe | collar", (-.12, 1.38, .42), .10, .045, metal, 24, .008)
cube("Parts tray | low profile", (2.82, .88, .52), (.72, .82, .15), wood_edge, .06)
cube("Parts tray | ivory insert", (2.82, .88, .61), (.62, .71, .035), plastic, .025)
for x, mat in [(2.65, band_red), (2.83, band_gold), (3.01, led_red)]:
    cylinder("Parts tray | spare component", (x, .88, .68), .052, .08, mat, 16, .01)

# Softbox luminaires in the scene file make the PBR setup inspectable/editable.
def area_light(name, location, target, energy, color, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.color = color
    data.shape = "DISK"
    data.size = size
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    ob.location = location
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()
    return ob

area_light("Key | warm bench softbox", (-3.5, -4.0, 6.8), (0, 0, .6), 900, (1.0, .78, .53), 5.0)
area_light("Fill | cool diagnostic softbox", (4.0, 1.0, 5.0), (0, -.5, .8), 700, (.55, .75, 1.0), 4.0)
area_light("Rim | overhead strip", (0, -1.5, 6.5), (0, -.8, .5), 550, (1.0, .90, .74), 3.4)

camera_data = bpy.data.cameras.new("Assistive Lab | product camera")
camera_obj = bpy.data.objects.new("Assistive Lab | product camera", camera_data)
bpy.context.collection.objects.link(camera_obj)
camera_obj.location = (5.7, -8.7, 6.2)
camera_obj.rotation_euler = (Vector((0, -.35, .82)) - camera_obj.location).to_track_quat("-Z", "Y").to_euler()
camera_data.lens = 53
bpy.context.scene.camera = camera_obj

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 32
scene.render.resolution_x = 1200
scene.render.resolution_y = 675
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.world = bpy.data.worlds.new("Assistive Lab | studio ambience")
scene.world.color = (.085, .105, .12)
scene.view_settings.view_transform = "AgX"
scene.render.filepath = os.path.join(ROOT, "visual-bench-render.png")

# Save the editable Blender source, then export a compact, textured GLB for Godot.
blend_path = os.path.join(ROOT, "authoring", "assistive_lab_workbench.blend")
glb_path = os.path.join(OUT, "assistive_lab_assets.glb")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
bpy.ops.object.select_all(action="DESELECT")
for obj in bpy.context.scene.objects:
    if obj.type in {"MESH", "CURVE"}:
        obj.select_set(True)
bpy.context.view_layer.objects.active = next((o for o in bpy.context.scene.objects if o.type == "MESH"), None)
bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", use_selection=True, export_apply=True)
deployment_model = os.path.join(os.path.dirname(ROOT), "docs", "assets", "models", "assistive_lab_assets.glb")
if os.path.isdir(os.path.dirname(deployment_model)):
    shutil.copy2(glb_path, deployment_model)
print("ASSISTIVE LAB ASSETS EXPORTED:", blend_path, glb_path)
