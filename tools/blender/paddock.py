"""Rebuild the original pressure suit from the repository root.
blender -b --factory-startup --python-exit-code 1 -P tools/blender/paddock.py
"""
from math import cos, sin, tau, copysign
from pathlib import Path
import bpy
import bmesh

bpy.ops.wm.read_factory_settings(use_empty=True)
CLOTH, TRIM, RUBBER, METAL, LIGHT, CERAMIC, FACE, GLASS, LINING = range(9)
verts, faces, tags = [], [], []


def loft(slot, rows, sides=10, region=0, shape=1.0, cant=0):
    """Fit a sequence of horizontal sections in metres, lower to upper.
    Each row stores height, half-width, half-depth and the centre in X/Z.
    The superellipse exponent and pitch control the cut of each panel.
    """
    rings = []
    for y, rx, rz, x, z in rows:
        ring = []
        for k in range(sides):
            a = tau * k / sides
            u = rx * copysign(abs(cos(a)) ** shape, cos(a))
            v = rz * copysign(abs(sin(a)) ** shape, sin(a))
            ring.append(len(verts))
            # Godot -Z faces forward. Blender is Z up.
            verts.append((x + u, -z - v, y + cant * u))
            tags.append((slot / 8, 1 - region / 8))
        rings.append(ring)
    faces.append(rings[0])
    faces.append(list(reversed(rings[-1])))
    for lower, upper in zip(rings, rings[1:]):
        for k in range(sides):
            faces.append((lower[k-1], upper[k-1], upper[k], lower[k]))


def plate(slot, x, y, z, width, height, depth, lean=0, cant=0):
    bevel = min(.006, height * .21)
    loft(slot, [(y + dy, width*r/2, depth*r/2, x + lean*dy, z)
                for dy, r in [(-height/2, .84), (-height/2+bevel, 1),
                              (height/2-bevel, 1), (height/2, .84)]], 8, shape=.36, cant=cant)


def seam(slot, points, width, depth=None):
    loft(slot, [(y, width, depth or width, x, z) for x, y, z in points],
         6 if depth is None else 8, shape=.58 if depth else 1)


def module(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    uv = mesh.uv_layers.new(name='Finish')
    for loop in mesh.loops:
        uv.data[loop.index].uv = tags[loop.vertex_index]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    # Preserve the highlights down the length of a limb while keeping the
    # profile breaks, folded collars and the ends of rivets sharp.
    for face in bm.faces:
        face.smooth = len(face.verts) == 4
    for edge in bm.edges:
        edge.smooth = edge.calc_face_angle(0) < .99
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    # The engineer shares a triangle budget with the entire docking bay.
    # Preserve the shape and palette islands, collapse smaller surface details
    # once at authoring time. No run-time mesh simplification or readback.
    if name not in ("Citizen", "Case"):
        reduced = bpy.data.objects.new("Deck" + name, mesh.copy())
        bpy.context.collection.objects.link(reduced)
        bpy.context.view_layer.objects.active = reduced
        modifier = reduced.modifiers.new(name="Bay LOD", type='DECIMATE')
        modifier.ratio = .402
        modifier.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        print(reduced.name, len(reduced.data.polygons))
    verts.clear()
    faces.clear()
    tags.clear()


# Hip and rib cage are separate shapes. A flexible insert spans the waist.
# Flat reinforced waistband. Keep the crotch seam behind the leg roots.
loft(LINING, [(.895,.087,.054,0,.016),(.936,.141,.129,0,.003),
              (.952,.171,.136,0,.007),(1.04,.179,.128,0,.008),
              (1.116,.153,.104,0,.004),(1.247,.173,.123,0,-.007)],16,shape=.68)
loft(CLOTH, [(1.112,.15,.103,0,0),(1.139,.163,.116,0,-.003),
             (1.169,.158,.119,0,-.003),(1.253,.183,.127,0,-.007),
             (1.325,.199,.138,0,-.01),(1.391,.214,.145,0,-.012),
             (1.449,.224,.128,0,-.004),(1.494,.247,.106,0,.004),
             (1.533,.202,.113,0,.005),(1.588,.09,.089,0,.011)],16,shape=.88)
# Neck seal. The rigid top lip sits under the free-turning jaw.
loft(RUBBER, [(1.51,.112,.094,0,.013),(1.593,.082,.084,0,.016),
              (1.637,.064,.071,0,.014),(1.676,.059,.069,0,.012)],16)
loft(LINING, [(1.542,.153,.119,0,.008),(1.576,.122,.113,0,.009),
              (1.607,.101,.099,0,.009),(1.639,.092,.091,0,.009)],16)
for y, r, rz, finish in [(1.565,.142,.121,METAL),(1.583,.126,.118,TRIM),
                          (1.615,.106,.104,RUBBER),(1.632,.1,.1,LINING)]:
    loft(finish, [(y-.006,r,rz,0,.009),(y+.006,r-.006,rz-.004,0,.009)],16)
for side in [-1,1]:
    plate(METAL,.078*side,1.596,-.074,.042,.034,.024,-.1*side)
loft(RUBBER,[(1.011,.185,.136,0,.009),(1.039,.191,.14,0,.009),
             (1.083,.177,.132,0,.004)],16,shape=.78)
plate(METAL,0,1.049,-.139,.083,.061,.029)
plate(RUBBER,0,1.049,-.157,.054,.03,.008)
plate(LIGHT,0,1.05,-.163,.03,.007,.004)
# Routed zipper, two folded fabric bellows and an offset radio.
seam(RUBBER,[(0,1.077,-.124),(0,1.18,-.125),(0,1.392,-.159),
             (0,1.444,-.139),(0,1.53,-.093)],.009,.007)
plate(METAL,.012,1.459,-.139,.019,.04,.011,.13)
for s in [-1,1]:
    seam(LINING,[(s*.125,1.083,-.063),(s*.116,1.158,-.093),(s*.15,1.259,-.087),
                 (s*.175,1.368,-.093),(s*.191,1.437,-.062)],.027,.023)
    seam(TRIM,[(s*.119,1.09,-.09),(s*.102,1.175,-.106),(s*.138,1.286,-.113),
               (s*.159,1.386,-.122),(s*.186,1.471,-.086),(s*.208,1.525,-.044)],.006)
    # Padded chest harness follows the rib cage up to the shoulder.
    web = [(.052,1.066,-.129),(.083,1.214,-.132),(.103,1.38,-.144),
           (.129,1.445,-.119),(.142,1.511,-.092),(.144,1.55,-.024)]
    seam(RUBBER,[(s*x,y,z) for x,y,z in web],.024,.012)
    seam(METAL,[(s*x,y,z-.012) for x,y,z in web[1:4]],.003)
    plate(METAL,s*.088,1.255,-.148,.057,.058,.018,.13*s)
    plate(RUBBER,s*.088,1.255,-.16,.037,.036,.012,.13*s)
    plate(TRIM,s*.088,1.259,-.167,.032,.011,.006)
    plate(RUBBER,s*.172,1.019,-.046,.056,.127,.097)
    plate(TRIM,s*.178,1.043,-.055,.052,.016,.098)
    plate(METAL,s*.182,1.016,-.097,.022,.035,.021)
    # Hip reinforcement and rear jacket gussets.
    seam(CLOTH,[(s*.112,.926,.073),(s*.127,.96,.106),(s*.128,1.017,.1)],.038,.017)
    seam(LINING,[(s*.103,1.081,.099),(s*.135,1.26,.084),
                 (s*.157,1.409,.09),(s*.188,1.492,.071)],.029,.025)
plate(RUBBER,.052,1.353,-.158,.085,.081,.028)
for i in range(3):
    plate(LIGHT if i == 0 else METAL,.028+i*.023,1.36,-.175,.012,.026,.008)
plate(CERAMIC,-.056,1.414,-.156,.067,.017,.007,cant=-.09)
module('Torso')

# Low profile spine protector. Twin reservoirs terminate below the shoulders.
loft(RUBBER,[(1.048,.074,.039,0,.123),(1.139,.103,.057,0,.135),
             (1.354,.124,.062,0,.152),(1.457,.138,.049,0,.132),
             (1.504,.083,.043,0,.115)],12,shape=.66)
loft(METAL,[(1.104,.057,.027,0,.171),(1.212,.084,.038,0,.183),
            (1.411,.089,.031,0,.193),(1.467,.062,.025,0,.173)],12,shape=.53)
for s in [-1,1]:
    loft(LINING,[(1.132,.026,.025,s*.108,.134),(1.19,.037,.04,s*.119,.16),
                 (1.403,.043,.046,s*.142,.165),(1.451,.031,.034,s*.145,.144)],10)
    for y in [1.207,1.386]:
        loft(TRIM,[(y,.041,.046,s*(.122+.101*(y-1.207)),.164),
                   (y+.023,.04,.047,s*(.124+.101*(y-1.207)),.164)],10)
    seam(METAL,[(s*.122,1.153,.15),(s*.133,1.225,.2),(s*.152,1.39,.207),
                (s*.146,1.441,.183),(s*.122,1.483,.153)],.006)
    seam(TRIM,[(s*.061,1.19,.216),(s*.074,1.297,.222),(s*.075,1.405,.22)],.006)
    # Exposed high pressure return hoses curve back towards the neck.
    seam(RUBBER, [(s*.14,1.425,.167),(s*.161,1.474,.136),(s*.155,1.51,.082),
                  (s*.13,1.546,.041),(s*.105,1.562,.028)],.013)
    plate(LIGHT,s*.129,1.32,.211,.009,.071,.009)
for i in range(5):
    plate(RUBBER,0,1.357-i*.026,.221,.112-i*.007,.015,.012)
plate(TRIM,0,1.412,.218,.088,.033,.014)
plate(LIGHT,0,1.411,.229,.056,.009,.005)
plate(CERAMIC,0,1.159,.213,.051,.014,.006)
module('Pack')

# Lower limbs share their ankle and knee centres across all four suits.
loft(CLOTH,[(-.472,.059,.063,-.005,0),(-.39,.069,.077,-.007,-.009),
            (-.326,.073,.085,-.009,-.017),(-.26,.079,.102,-.007,-.016),
            (-.183,.089,.119,-.002,-.009),(-.1,.103,.135,.002,.003),
            (-.049,.101,.126,.001,.012),(.053,.081,.095,0,.018)],12)
loft(LINING,[(-.413,.068,.076,-.005,0),(-.362,.077,.085,-.007,-.01),
             (-.341,.069,.083,-.008,-.019)],12,cant=-.12)
loft(RUBBER,[(-.257,.082,.108,-.004,-.016),(-.234,.09,.113,-.004,-.013)],12,cant=.19)
seam(TRIM,[(.061,-.371,-.026),(.077,-.254,-.043),(.092,-.189,-.044),(.101,-.077,-.021)],.006)
seam(LINING,[(.054,-.346,.01),(.091,-.249,.013),(.101,-.149,.019),(.085,-.108,.019)],.023,.053)
plate(METAL,.116,-.184,.011,.018,.045,.089)
plate(TRIM,.126,-.176,.011,.006,.009,.053)
module('Thigh')

loft(RUBBER,[(-.44,.051,.064,0,.004),(-.354,.049,.054,0,.007),
             (-.302,.053,.069,0,.013),(-.226,.067,.091,.004,.021),
             (-.15,.077,.105,.004,.02),(-.103,.073,.101,.001,.013),
             (-.04,.064,.071,0,.001),(.05,.063,.071,0,.002)],12)
loft(LINING,[(-.292,.056,.072,0,.013),(-.219,.072,.097,.003,.021),
             (-.143,.08,.105,.004,.018),(-.108,.072,.091,.004,.018)],12)
loft(TRIM,[(-.255,.068,.092,.002,.018),(-.232,.073,.095,.002,.017)],12,cant=-.19)
loft(LINING,[(-.121,.041,.017,0,-.069),(-.072,.063,.032,0,-.079),
            (-.007,.074,.049,0,-.073),(.041,.062,.032,0,-.061),(.057,.041,.028,0,-.061)],10,shape=.7)
plate(METAL,0,.004,-.121,.054,.009,.009)
loft(CLOTH,[(-.336,.031,.016,0,-.045),(-.245,.046,.017,0,-.069),
            (-.153,.053,.019,0,-.079),(-.119,.04,.016,0,-.072)],8,shape=.69)
seam(METAL,[(.048,-.325,.013),(.069,-.229,.016),(.081,-.157,.017),(.061,-.062,.004)],.007)
module('Calf')

# Heel, narrow Achilles, toe cap and segmented non-slip soles.
loft(RUBBER,[(-.092,.075,.153,0,-.064),(-.061,.076,.157,0,-.066),
             (-.026,.067,.127,0,-.042),(.009,.059,.093,0,-.013),
             (.084,.055,.069,0,.004)],12,shape=.66)
loft(LINING,[(-.125,.072,.15,0,-.063),(-.116,.079,.16,0,-.064),
             (-.082,.078,.159,0,-.064)],12,shape=.62)
loft(METAL,[(-.083,.073,.058,0,-.167),(-.057,.072,.057,0,-.167),
            (-.034,.055,.04,0,-.144)],12,shape=.61)
loft(LINING,[(.012,.066,.094,0,-.011),(.072,.063,.079,0,.003),
             (.088,.058,.074,0,.004)],12,shape=.68)
plate(TRIM,0,-.04,.083,.092,.017,.012)
for i in range(3):
    plate(TRIM if i==0 else RUBBER,0,-.02+i*.022,-.129+i*.025,.10,.018,.023)
module('Boot')

loft(CLOTH,[(-.367,.044,.049,0,.003),(-.311,.056,.06,0,.006),
            (-.271,.052,.063,.004,.005),(-.206,.063,.078,.006,0),
            (-.157,.067,.083,.004,0),(-.067,.073,.079,.002,.004),(.042,.065,.078,-.01,.003)],12)
loft(LINING,[(-.355,.051,.053,0,.005),(-.328,.059,.066,0,.011),
             (-.304,.058,.065,0,.009)],12)
loft(LINING,[(-.106,.061,.081,.011,.004),(-.051,.083,.1,.005,.005),
           (.015,.089,.094,-.004,.003),(.06,.069,.076,-.013,.003),
           (.074,.043,.047,-.021,.001)],12,cant=-.18)
loft(LINING,[(-.072,.081,.099,.007,.004),(-.051,.088,.105,.005,.005),
           (.015,.094,.1,-.004,.003),(.06,.073,.081,-.013,.003)],12,cant=-.18)
loft(TRIM,[(-.145,.071,.086,.004,.001),(-.135,.073,.088,.005,.001)],12,cant=-.18)
plate(LINING,.081,-.027,0,.023,.066,.094,-.012)
plate(CERAMIC,.092,-.021,0,.007,.009,.051)
seam(TRIM,[(.047,-.301,-.013),(.066,-.234,-.025),(.071,-.147,-.028)],.005)
module('Sleeve')

# Wrist below a tapered forearm. All five digits curve towards the palm at
# y=-.318. The left arm is mirrored through its upper-arm parent in Godot.
loft(CLOTH,[(-.279,.033,.037,0,-.004),(-.227,.044,.044,0,-.003),
            (-.19,.045,.046,0,0),(-.121,.056,.061,.002,.004),
            (-.073,.063,.071,.002,.005),(-.028,.06,.062,0,.001),(.034,.048,.051,0,0)],12)
loft(METAL,[(-.196,.021,.034,.033,0),(-.155,.021,.047,.044,.005),
            (-.087,.026,.053,.049,.004),(-.051,.016,.036,.047,0)],10,shape=.7)
plate(TRIM,.07,-.11,.005,.006,.049,.009)
loft(RUBBER,[(-.26,.042,.044,0,0),(-.23,.048,.051,0,0),(-.205,.044,.048,0,0)],12)
loft(TRIM,[(-.234,.05,.052,0,0),(-.217,.049,.052,0,.001)],12)
loft(RUBBER,[(-.351,.023,.047,0,0),(-.337,.032,.055,.004,.002),
             (-.298,.028,.052,.006,.003),(-.267,.026,.04,.004,0),(-.245,.026,.035,0,0)],10,shape=.76)
plate(LINING,.031,-.315,0,.015,.05,.077)
# UV.y identifies one of five articulated digits. The joint rings bracket
# each phalanx so that the surface is continuous even at full flexion.
for i, length in enumerate([.081,.088,.082,.069]):
    z = -.035+i*.023
    r = (.0119,.012,.0116,.0105)[i]
    rows = []
    for fraction, width in [(1,.58),(.954,.84),(.79,.86),(.708,.87),
                            (.52,.97),(.407,1),(.1,1.04),(-.10,.96)]:
        rows.append((-.345-length*fraction,r*width,r*.93*width,.006,z))
    loft(RUBBER,rows,7,1+i)
# The thumb opposes the curled fingertips from the front of the palm.
loft(LINING,[(-.365,.009,.009,-.046,-.036),(-.36,.013,.012,-.045,-.04),
             (-.341,.014,.013,-.04,-.044),(-.331,.015,.014,-.036,-.045),
             (-.314,.017,.017,-.024,-.042),(-.305,.016,.018,-.015,-.04),
             (-.293,.015,.013,-.009,-.037)],7,5)
module('Gauntlet')

# Recess the side rails so that each palm can close around a vertical grip.
plate(METAL,0,1.172,-.519,.333,.366,.382)
plate(LINING,0,1.211,-.519,.344,.042,.4)
for s in [-1,1]:
    plate(RUBBER,.115*s,1.172,-.519,.038,.384,.404)
    plate(TRIM,.115*s,1.22,-.726,.038,.044,.01)
    for y in [1.104,1.266]:
        plate(METAL,.188*s,y,-.54,.085,.025,.048)
    loft(RUBBER,[(1.104,.016,.016,.215*s,-.55),(1.266,.016,.016,.215*s,-.53)],10)
module('Case')

# Shared low detail silhouette used in the stands. Keep under 500 triangles.
loft(CLOTH,[(.894,.159,.119,0,.01),(1.14,.156,.121,0,.004),
            (1.4,.221,.149,0,-.007),(1.507,.24,.093,0,0),(1.56,.084,.07,0,.009)],8)
loft(TRIM,[(1.402,.219,.149,0,-.014),(1.463,.234,.144,0,-.009)],6)
loft(LINING,[(1.098,.089,.054,0,.133),(1.394,.129,.072,0,.16)],6)
for i, s in enumerate([-1,1]):
    x = .102*s
    loft(CLOTH,[(.136,.05,.062,x,0),(.388,.078,.098,x,.017),
                (.535,.066,.074,x,-.01),(.89,.104,.116,x,.009),(.968,.094,.1,x,0)],6,1+i)
    loft(RUBBER,[(.004,.079,.155,x,-.057),(.172,.054,.09,x,-.023)],6,1+i)
    x = .236*s
    loft(CLOTH,[(.865,.043,.045,x,-.164),(1.13,.061,.064,x,0),
                (1.27,.065,.079,x,0),(1.497,.074,.081,x,0)],5,3+i)
    loft(TRIM,[(1.386,.079,.092,x,0),(1.538,.077,.087,x,0)],5,3+i)
    loft(RUBBER,[(.787,.036,.047,x,-.194),(.914,.044,.055,x,-.14)],5,3+i)
loft(FACE,[(1.543,.067,.073,0,.005),(1.671,.071,.083,0,-.017),
           (1.759,.096,.105,0,0),(1.85,.093,.102,0,.007)],6,5)
loft(RUBBER,[(1.833,.104,.109,0,.006),(1.91,.068,.076,0,.01)],6,5)
loft(GLASS,[(1.752,.084,.032,0,-.086),(1.801,.089,.038,0,-.082)],6,5)
module('Citizen')

out = Path(__file__).resolve().parents[2] / 'godot/assets/paddock/crew.glb'
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_yup=True,
                          export_materials='NONE', export_animations=False)
