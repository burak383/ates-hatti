"""v5.6 deneme: devriye teknesini Blender'da (bpy, başsız) 3B modelleyip
önceden-render edilmiş 16-bit sprite'a çevirir (Donkey Kong Country /
Metal Slug yöntemi).

    python3 tekne_3d.py            -> ../../../assets/v56/tekne.png

Model: kıvrık pruvalı gövde (kesitlerden), ahşap güverte tahtaları,
korkuluk, dıştan takma motor, bayrak direği, pruvada projektör. Işık:
sol üstten güneş + gökyüzü dolgusu + arkadan kenar ışığı. 4 kat büyük
render edilir, sonra oyunun çözünürlüğüne indirilip renk sayısı azaltılır
ve 1 px koyu dış çizgi eklenir (piksel.py ile aynı görünüm dili).
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
OUT = os.path.join(HERE, '..', '..', '..', 'assets', 'v56')

HEDEF_W, HEDEF_H = 158, 44       # oyundaki boyut (güverte 132 px)
KAT = 4                          # render bu kadar büyük, sonra küçültülür
PX = 1.0 / 16.0                  # 1 oyun pikseli = 1/16 Blender birimi


def temizle():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def malzeme(ad, renk, puruz=0.5, metal=0.0, dokulu=None):
    m = bpy.data.materials.new(ad)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*renk, 1.0)
    b.inputs['Roughness'].default_value = puruz
    b.inputs['Metallic'].default_value = metal
    if dokulu == 'tahta':
        # tahta damarı: uzatılmış gürültü, iki ton arası
        tc = nt.nodes.new('ShaderNodeTexCoord')
        mp = nt.nodes.new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = (1.0, 18.0, 1.0)
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 6.0
        nz.inputs['Detail'].default_value = 6.0
        cr = nt.nodes.new('ShaderNodeValToRGB')
        cr.color_ramp.elements[0].color = (renk[0] * 0.55, renk[1] * 0.5, renk[2] * 0.45, 1)
        cr.color_ramp.elements[1].color = (*renk, 1)
        nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
        nt.links.new(mp.outputs['Vector'], nz.inputs['Vector'])
        nt.links.new(nz.outputs['Fac'], cr.inputs['Fac'])
        nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
    elif dokulu == 'eski_boya':
        # aşınmış boya: gürültüyle koyu lekeler
        tc = nt.nodes.new('ShaderNodeTexCoord')
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 3.0
        nz.inputs['Detail'].default_value = 8.0
        cr = nt.nodes.new('ShaderNodeValToRGB')
        cr.color_ramp.elements[0].position = 0.45
        cr.color_ramp.elements[0].color = (renk[0] * 0.7, renk[1] * 0.7, renk[2] * 0.72, 1)
        cr.color_ramp.elements[1].position = 0.6
        cr.color_ramp.elements[1].color = (*renk, 1)
        nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
        nt.links.new(nz.outputs['Fac'], cr.inputs['Fac'])
        nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
    return m


def obje(ad, mesh, mat):
    o = bpy.data.objects.new(ad, mesh)
    bpy.context.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    return o


def kutu(ad, merkez, boyut, mat, egim=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= boyut[0]
        v.co.y *= boyut[1]
        v.co.z *= boyut[2]
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    o = obje(ad, me, mat)
    o.location = merkez
    if egim > 0:
        bv = o.modifiers.new('pah', 'BEVEL')
        bv.width = egim
        bv.segments = 2
    return o


def silindir(ad, merkez, r, boy, mat, eksen='Z', seg=16):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=boy)
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    o = obje(ad, me, mat)
    o.location = merkez
    if eksen == 'X':
        o.rotation_euler = (0, math.radians(90), 0)
    elif eksen == 'Y':
        o.rotation_euler = (math.radians(90), 0, 0)
    return o


def govde(mat_alt, mat_ust):
    """Gövde: x boyunca kesitler (pruva sağda, +x). Her kesit bir U şekli:
    güverte genişliği, dip derinliği ve pruvaya doğru yükselen omurga."""
    L = 146 * PX
    kesit = 18
    bm = bmesh.new()
    halkalar = []
    for i in range(kesit + 1):
        t = i / kesit
        x = -L / 2 + t * L
        # pruvada daralır ve yükselir; kıçta düz ayna
        gen = 0.62 * (1.0 - max(0.0, t - 0.72) / 0.28 * 0.96) if t > 0.72 else 0.62
        gen = max(gen, 0.03)
        dip = -0.9 + 0.75 * max(0.0, t - 0.62) / 0.38 * (max(0.0, t - 0.62) / 0.38)
        ust = 0.0 + 0.35 * max(0.0, t - 0.8) / 0.2
        pts = []
        n = 9
        for k in range(n):
            a = math.pi * k / (n - 1)        # 0..pi: sol üst -> dip -> sağ üst
            y = -math.cos(a) * gen
            z = ust - math.sin(a) * (ust - dip) * (0.85 + 0.15 * math.sin(a))
            pts.append(bm.verts.new((x, y, z)))
        halkalar.append(pts)
    for i in range(kesit):
        for k in range(8):
            bm.faces.new((halkalar[i][k], halkalar[i + 1][k], halkalar[i + 1][k + 1], halkalar[i][k + 1]))
    bm.faces.new(list(reversed(halkalar[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('govde')
    bm.to_mesh(me)
    bm.free()
    o = obje('govde', me, mat_alt)
    o.data.materials.append(mat_ust)
    sub = o.modifiers.new('yumusat', 'SUBSURF')
    sub.levels = 2
    sub.render_levels = 2
    for p in o.data.polygons:
        p.use_smooth = True
        # üstteki iki şerit açık renk (küpeşte)
        z = sum(o.data.vertices[v].co.z for v in p.vertices) / len(p.vertices)
        if z > -0.25:
            p.material_index = 1
    return o, L


def kur():
    temizle()
    sc = bpy.context.scene
    lacivert = malzeme('lacivert', (0.05, 0.11, 0.24), 0.45, 0.2, 'eski_boya')
    acik = malzeme('acik', (0.18, 0.3, 0.52), 0.4, 0.2, 'eski_boya')
    kirmizi = malzeme('kirmizi', (0.62, 0.07, 0.04), 0.4)
    tahta = malzeme('tahta', (0.42, 0.24, 0.1), 0.7, 0.0, 'tahta')
    celik = malzeme('celik', (0.55, 0.58, 0.62), 0.3, 0.9)
    siyah = malzeme('siyah', (0.03, 0.03, 0.035), 0.5, 0.3)
    kauçuk = malzeme('kaucuk', (0.02, 0.02, 0.02), 0.9)
    lamba = malzeme('lamba', (1.0, 0.85, 0.5), 0.2)
    lamba.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = (1.0, 0.8, 0.4, 1)
    lamba.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 6.0

    g, L = govde(lacivert, acik)
    # kırmızı şerit (gövdenin yanında ince bant)
    kutu('serit', (-0.05, -0.6, -0.33), (L * 0.86, 0.04, 0.07), kirmizi)
    # ahşap güverte: tahtalar
    for i in range(14):
        x = -L / 2 + 0.25 + i * 0.6
        if x > L / 2 - 1.6:
            break
        kutu('tahta%d' % i, (x, 0, 0.02), (0.56, 1.12, 0.07), tahta, 0.01)
    # küpeşte kenarı (koyu tahta)
    kutu('kupeste_o', (-0.9, -0.6, 0.06), (L * 0.78, 0.06, 0.1), tahta, 0.01)
    kutu('kupeste_a', (-0.9, 0.6, 0.06), (L * 0.78, 0.06, 0.1), tahta, 0.01)
    # korkuluk: arka yarıda direkler + halat
    for x in (-4.0, -2.9, -1.8):
        silindir('direk', (x, -0.58, 0.32), 0.035, 0.55, celik)
    silindir('halat', (-2.9, -0.58, 0.52), 0.03, 2.3, celik, 'X')
    # pruvada projektör ve tampon
    kutu('proj_alt', (2.9, 0, 0.12), (0.4, 0.3, 0.18), celik, 0.02)
    silindir('proj', (3.05, 0, 0.32), 0.13, 0.28, siyah, 'X')
    silindir('proj_cam', (3.2, 0, 0.32), 0.1, 0.03, lamba, 'X')
    # dıştan takma motor (kıçta, solda)
    kutu('motor', (-4.85, 0, 0.25), (0.55, 0.42, 0.6), kirmizi, 0.06)
    kutu('motor_kapak', (-4.85, 0, 0.58), (0.5, 0.38, 0.12), siyah, 0.04)
    kutu('motor_ayak', (-4.85, 0, -0.55), (0.18, 0.12, 1.1), siyah, 0.03)
    kutu('pervane', (-4.85, 0, -1.08), (0.4, 0.04, 0.16), celik, 0.02)
    # bayrak direği ve bayrak
    silindir('bayrak_direk', (-4.3, 0.3, 0.9), 0.03, 1.7, celik)
    kutu('bayrak', (-4.0, 0.3, 1.55), (0.55, 0.02, 0.32), kirmizi)
    # lastik usturmaçalar (yan tamponlar)
    for x in (-2.0, 0.4, 2.0):
        silindir('lastik', (x, -0.66, -0.2), 0.16, 0.12, kauçuk, 'Y', 20)

    # kamera: 3/4 görünüm (hafif yukarıdan ve hafif önden: güverte görünsün),
    # ortografik; kadraj modelin sınırlarına göre
    cam = bpy.data.cameras.new('kam')
    cam.type = 'ORTHO'
    co = bpy.data.objects.new('kam', cam)
    sc.collection.objects.link(co)
    sc.camera = co
    co.rotation_euler = (math.radians(72), 0, math.radians(-8))
    bpy.context.view_layer.update()
    yon = co.matrix_world.to_3x3() @ Vector((0, 0, -1))
    sag = co.matrix_world.to_3x3() @ Vector((1, 0, 0))
    yuk = co.matrix_world.to_3x3() @ Vector((0, 1, 0))
    noktalar = []
    deps = bpy.context.evaluated_depsgraph_get()
    for o in sc.objects:
        if o.type == 'MESH':
            oe = o.evaluated_get(deps)
            noktalar += [oe.matrix_world @ v.co for v in oe.data.vertices]
    xs = [p.dot(sag) for p in noktalar]
    ys = [p.dot(yuk) for p in noktalar]
    gx, gy = max(xs) - min(xs), max(ys) - min(ys)
    pay = 1.06
    oran = HEDEF_W / HEDEF_H
    cam.ortho_scale = max(gx, gy * oran) * pay
    merkez = sag * (max(xs) + min(xs)) / 2 + yuk * (max(ys) + min(ys)) / 2
    co.location = merkez - yon * 30
    # ışıklar: güneş sol üst önden, dolgu gökyüzü, arkadan kenar ışığı
    def isik(ad, tip, guc, rot, renk=(1, 1, 1)):
        l = bpy.data.lights.new(ad, tip)
        l.energy = guc
        l.color = renk
        o = bpy.data.objects.new(ad, l)
        sc.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
        return l
    gunes = isik('gunes', 'SUN', 4.2, (50, -30, -40), (1.0, 0.96, 0.88))
    gunes.angle = math.radians(6)
    isik('kenar', 'SUN', 2.0, (-60, 20, 160), (0.6, 0.8, 1.0))
    w = bpy.data.worlds.new('gok')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.25, 0.35, 0.45, 1)
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.6
    # render
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.resolution_x = HEDEF_W * KAT
    sc.render.resolution_y = HEDEF_H * KAT
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'


def render(yol):
    bpy.context.scene.render.filepath = yol
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    kur()
    ham = os.path.join(OUT, '_tekne_ham.png')
    render(ham)
    from pikselle import pikselle
    pikselle(ham, os.path.join(OUT, 'tekne.png'), (HEDEF_W, HEDEF_H), renk=40)
