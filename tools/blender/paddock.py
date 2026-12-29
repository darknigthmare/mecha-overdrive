"""Rebuild the original modular suit. From the project root run
blender -b --factory-startup --python-exit-code 1 -P tools/blender/paddock.py
"""
from math import cos, sin, tau
from pathlib import Path
import bpy
import bmesh

bpy.ops.wm.read_factory_settings(use_empty=True)
CLOTH, TRIM, RUBBER, METAL, LIGHT, CERAMIC, FACE, GLASS = range(8)
verts, faces, tags = [], [], []


def loft(slot, rows, sides=10, region=0):
    """Horizontal rings, bottom to top in metres. A ring is y, rx, rz, cx, cz.
    Mirror complete limbs in Godot so both sides share geometry.
    """
    rings = []
    for y, rx, rz, x, z in rows:
        ring = []
        for k in range(sides):
            a = tau * (k + .5) / sides
            # Author in Godot coordinates. Blender is Z up.
            ring.append(len(verts))
            verts.append((x + rx * cos(a), -z - rz * sin(a), y))
            tags.append((slot / 8, 1 - region / 8))
        rings.append(ring)
    faces.append(rings[0])
    faces.append(list(reversed(rings[-1])))
    for lower, upper in zip(rings, rings[1:]):
        for k in range(sides):
            faces.append((lower[k-1], upper[k-1], upper[k], lower[k]))


def plate(slot, x, y, z, width, height, depth, lean=0, region=0):
    # Bevelled corners, with an optional lateral slope on harness straps.
    rx, rz = width * .54, depth * .54
    bevel = min(.018, height * .21)
    loft(slot, [(y + dy, rx * r, rz * r, x + lean * dy, z)
                for dy, r in [(-height/2, .82), (-height/2+bevel, 1),
                              (height/2-bevel, 1), (height/2, .82)]], 8, region)


def module(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    # Material and limb identifiers share a UV channel, one surface per module.
    uv = mesh.uv_layers.new(name='Finish')
    for loop in mesh.loops:
        uv.data[loop.index].uv = tags[loop.vertex_index]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    verts.clear()
    faces.clear()
    tags.clear()


# Tapered pressurised suit, shoulder yoke, articulated hip belt.
loft(CLOTH, [(.885,.19,.146,0,.01), (.98,.265,.182,0,.018),
             (1.11,.232,.16,0,0), (1.29,.274,.197,0,-.013),
             (1.425,.309,.205,0,-.011), (1.51,.27,.15,0,0),
             (1.55,.18,.115,0,0)], 14)
loft(RUBBER, [(1.48,.142,.13,0,0), (1.59,.138,.124,0,0),
               (1.66,.111,.098,0,0)])
loft(TRIM, [(1.417,.305,.217,0,-.013), (1.483,.319,.208,0,0),
            (1.53,.184,.146,0,0)], 14)
loft(METAL, [(1.519,.186,.155,0,0), (1.554,.181,.144,0,0)])
loft(RUBBER, [(.971,.267,.195,0,0), (1.062,.254,.185,0,0)], 14)
plate(METAL,0,1.016,-.191,.12,.079,.047)
plate(LIGHT,0,1.02,-.217,.075,.016,.009)
for side in [-1, 1]:
    plate(RUBBER,.151*side,1.29,-.181,.089,.42,.072,.296*side)
    plate(METAL,.15*side,1.29,-.216,.081,.088,.024,.296*side)
    plate(CERAMIC,.152*side,1.285,-.232,.057,.024,.009,.296*side)
    plate(RUBBER,side*.238,.996,-.041,.103,.155,.153)
    plate(TRIM,side*.261,1.031,-.059,.071,.032,.144)
plate(RUBBER,0,1.327,-.216,.153,.104,.049)
for i in range(3):
    plate(LIGHT if i == 0 else METAL,-.04 + i*.04,1.33,-.242,.023,.049,.008)
module('Torso')

# Backpack with power cells, heat sink and charge indicators.
plate(RUBBER,0,1.29,.216,.44,.468,.206)
plate(METAL,0,1.292,.294,.307,.368,.094)
for side in [-1,1]:
    plate(TRIM,.177*side,1.306,.274,.074,.362,.091)
    plate(CERAMIC,.177*side,1.38,.278,.078,.054,.096)
for i in range(5):
    plate(LIGHT if i < 2 else RUBBER,0,1.39-i*.049,.344,.211,.024,.017)
module('Pack')

loft(CLOTH, [(-.451,.105,.112,0,-.006),(-.303,.119,.13,0,-.002),
             (-.094,.137,.157,0,0),(.026,.125,.129,0,0)])
loft(RUBBER,[(-.373,.117,.127,0,0),(-.324,.125,.132,0,0)])
plate(TRIM,.103,-.203,-.01,.087,.221,.218)
plate(RUBBER,.137,-.21,-.019,.051,.173,.166)
plate(METAL,.15,-.171,-.02,.049,.045,.138)
module('Thigh')

loft(RUBBER,[(-.418,.099,.098,0,0),(-.181,.121,.137,0,.021),(.046,.108,.107,0,0)])
loft(CLOTH,[(-.321,.101,.121,0,.009),(-.135,.121,.148,0,.016),(-.072,.115,.132,0,.005)])
loft(TRIM,[(-.212,.126,.145,0,.015),(-.154,.128,.156,0,.017)])
loft(METAL,[(-.139,.07,.044,0,-.096),(-.046,.129,.072,0,-.105),
            (.048,.124,.063,0,-.091),(.088,.09,.036,0,-.079)],8)
plate(CERAMIC,0,.001,-.168,.116,.032,.02)
module('Calf')

# Local origin at the ankle, independent from the knee.
loft(RUBBER,[(-.084,.132,.229,0,-.071),(-.022,.133,.228,0,-.072),
             (.008,.121,.196,0,-.052),(.077,.11,.119,0,.003)],12)
loft(METAL,[(-.120,.122,.216,0,-.071),(-.109,.134,.234,0,-.071),
            (-.070,.134,.234,0,-.071)],12)
plate(TRIM,0,-.033,-.253,.181,.058,.068)
module('Boot')

loft(CLOTH,[(-.358,.088,.081,0,0),(-.156,.116,.109,0,0),(.042,.103,.131,0,0)])
loft(TRIM,[(-.121,.122,.142,0,0),(-.062,.145,.165,0,0),
           (.038,.14,.152,0,0),(.104,.09,.094,0,0),(.121,.048,.046,0,0)])
loft(CERAMIC,[(-.16,.121,.121,0,0),(-.128,.123,.124,0,0)])
plate(RUBBER,.126,-.035,0,.043,.095,.134)
plate(LIGHT,.148,-.032,0,.007,.023,.082)
module('Sleeve')

# Elbow pivot. Glove centre at local y=-.318, aligned with the tool socket.
loft(RUBBER,[(-.317,.076,.074,0,0),(-.093,.097,.097,0,0),(.058,.084,.093,0,0)])
loft(METAL,[(-.217,.086,.084,0,0),(-.085,.102,.107,0,0),(-.038,.098,.101,0,0)])
loft(TRIM,[(-.246,.092,.093,0,0),(-.207,.092,.093,0,0)])
plate(RUBBER,0,-.315,0,.155,.161,.175)
plate(TRIM,.063,-.312,0,.049,.075,.132)
for i in range(4):
    plate(RUBBER,-.016,-.393+.008*abs(1-i),-.065+i*.043,.118,.074,.041)
plate(RUBBER,-.048,-.319,-.076,.084,.112,.067,-.18)
module('Gauntlet')

plate(METAL,0,1.172,-.519,.668,.452,.481)
plate(TRIM,0,1.211,-.519,.695,.086,.497)
for side in [-1,1]:
    plate(RUBBER,.203*side,1.172,-.519,.057,.475,.501)
    plate(CERAMIC,.203*side,1.22,-.769,.062,.072,.017)
module('Case')

# Shared low detail silhouette, also used in the stands. Regions identify
# joints for GPU-only arm sweeps, stride, neck turn and crowd movement.
loft(CLOTH,[(.893,.232,.152,0,0),(1.428,.319,.222,0,0),(1.54,.199,.151,0,0)],8)
loft(TRIM,[(1.387,.325,.235,0,0),(1.471,.322,.214,0,0)],8)
loft(RUBBER,[(.958,.254,.178,0,0),(1.067,.257,.183,0,0)],8)
loft(RUBBER,[(1.096,.197,.093,0,.237),(1.482,.201,.09,0,.237)],6)
loft(METAL,[(1.224,.156,.06,0,.31),(1.401,.144,.059,0,.31)],6)
for i, side in enumerate([-1,1]):
    x = .145 * side
    loft(CLOTH,[(.125,.112,.126,x,0),(.956,.142,.151,x,0)],6,1+i)
    loft(RUBBER,[(0,.13,.215,x,-.057),(.175,.116,.201,x,-.051)],6,1+i)
    loft(METAL,[(.46,.121,.077,x,-.103),(.61,.13,.074,x,-.105)],6,1+i)
    x = .35 * side
    loft(CLOTH,[(.87,.089,.09,x,-.153),(1.145,.116,.107,x,0),
                (1.465,.128,.131,x,0)],6,3+i)
    loft(TRIM,[(1.343,.138,.154,x,0),(1.525,.136,.142,x,0)],6,3+i)
    loft(RUBBER,[(.772,.081,.092,x,-.204),(.94,.103,.094,x,-.118)],6,3+i)
loft(FACE,[(1.554,.105,.115,0,0),(1.747,.179,.17,0,0),
           (1.914,.162,.148,0,.007)],8,5)
loft(RUBBER,[(1.855,.175,.172,0,.006),(1.966,.126,.119,0,.01)],8,5)
loft(GLASS,[(1.727,.152,.058,0,-.119),(1.805,.158,.066,0,-.117)],6,5)
module('Citizen')

out = Path(__file__).resolve().parents[2] / 'godot/assets/paddock/crew.glb'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True,
                          export_materials='NONE', export_animations=False)
