"""v5.6: devriye teknesi - hücumbotu (speedboat) tarzında, Blender'da (bpy,
başsız) 3B modellenip önceden-render edilmiş 16-bit sprite'a çevrilir
(Donkey Kong Country / Metal Slug yöntemi).

    python3 tekne_3d.py            -> ../../../assets/v56/tekne.png (+ tekne.json)

Model (pruva +x, iskele -y, yukarı +z; 1 birim = 16 oyun pikseli):
  * derin V gövde: keskin pruva, çine kırığı, dışa açılan bordalar, pruvaya
    doğru yükselen küpeşte çizgisi; lacivert boya, beyaz üst borda, kırmızı
    ve ince beyaz yarış şeritleri, paslanmaz sürtünme rayı
  * düz güverte (oyuncular üstünde yürür), kenarlarında koyu kaymaz bant
  * arkada konsol: rüzgârlık camı, gösterge, direksiyon, T-top ve radar
  * pruvada paslanmaz korkuluk, seyir fenerleri (kırmızı / yeşil)
  * kıçta ikiz dıştan takma motor, yan usturmaçalar, bayrak
Kamera 3/4 (hafif yukarıdan, hafif önden). Güverte oyunda 132 px olacak
ölçekte render edilir; güvertenin ön-sol köşesinin resimdeki yeri
tekne.json'a yazılır, oyun resmi buna göre yerleştirir.
"""
import json
import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, '..', '..', '..', 'assets', 'v56')

KAT = 6                          # render bu kadar büyük, sonra küçültülür
PX = 1.0 / 16.0
GUVERTE_X0 = -66 * PX            # yürünen güverte: 132 px
GUVERTE_X1 = 66 * PX
GUVERTE_Z = 0.0


def temizle():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def malzeme(ad, renk, puruz=0.5, metal=0.0, doku=None, isik=0.0, renk2=None):
    m = bpy.data.materials.new(ad)
    if m.node_tree is None:
        m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*renk, 1.0)
    b.inputs['Roughness'].default_value = puruz
    b.inputs['Metallic'].default_value = metal
    if isik > 0:
        b.inputs['Emission Color'].default_value = (*renk, 1)
        b.inputs['Emission Strength'].default_value = isik
    tc = nt.nodes.new('ShaderNodeTexCoord')
    if doku in ('boya', 'tahta', 'kaymaz'):
        nz = nt.nodes.new('ShaderNodeTexNoise')
        cr = nt.nodes.new('ShaderNodeValToRGB')
        r2 = renk2 or tuple(c * 0.72 for c in renk)
        kaynak = tc.outputs['Object']
        if doku == 'boya':
            nz.inputs['Scale'].default_value = 2.5
            nz.inputs['Detail'].default_value = 10.0
            cr.color_ramp.elements[0].position = 0.42
            cr.color_ramp.elements[1].position = 0.62
        elif doku == 'tahta':
            mp = nt.nodes.new('ShaderNodeMapping')
            mp.inputs['Scale'].default_value = (1.0, 22.0, 1.0)
            nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
            kaynak = mp.outputs['Vector']
            nz.inputs['Scale'].default_value = 5.0
            nz.inputs['Detail'].default_value = 6.0
        else:
            nz.inputs['Scale'].default_value = 40.0
            nz.inputs['Detail'].default_value = 2.0
        cr.color_ramp.elements[0].color = (*r2, 1)
        cr.color_ramp.elements[1].color = (*renk, 1)
        nt.links.new(kaynak, nz.inputs['Vector'])
        nt.links.new(nz.outputs['Fac'], cr.inputs['Fac'])
        nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
        if doku == 'kaymaz':
            bump = nt.nodes.new('ShaderNodeBump')
            bump.inputs['Strength'].default_value = 0.35
            nt.links.new(nz.outputs['Fac'], bump.inputs['Height'])
            nt.links.new(bump.outputs['Normal'], b.inputs['Normal'])
    return m


def obje(ad, me, mat, yumusak=False):
    o = bpy.data.objects.new(ad, me)
    bpy.context.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    if yumusak:
        for p in o.data.polygons:
            p.use_smooth = True
    return o


def kutu(ad, merkez, boyut, mat, pah=0.0, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * boyut[0], v.co.y * boyut[1], v.co.z * boyut[2]))
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    o = obje(ad, me, mat)
    o.location = merkez
    o.rotation_euler = rot
    if pah > 0:
        bv = o.modifiers.new('pah', 'BEVEL')
        bv.width = pah
        bv.segments = 3
        for p in o.data.polygons:
            p.use_smooth = True
    return o


def silindir(ad, merkez, r, boy, mat, rot=(0, 0, 0), seg=20, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=boy)
    me = bpy.data.meshes.new(ad)
    bm.to_mesh(me)
    bm.free()
    o = obje(ad, me, mat, True)
    o.location = merkez
    o.rotation_euler = rot
    return o


def boru(ad, noktalar, r, mat):
    cu = bpy.data.curves.new(ad, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    sp = cu.splines.new('POLY')
    sp.points.add(len(noktalar) - 1)
    for i, p in enumerate(noktalar):
        sp.points[i].co = (*p, 1)
    o = bpy.data.objects.new(ad, cu)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return o


def kesit(t):
    """t (0 kıç .. 1 pruva): (küpeşte yarı genişliği, çine yarı genişliği,
    küpeşte z, çine z, omurga z)."""
    if t < 0.6:
        g = 1.0
    else:
        u = (t - 0.6) / 0.4
        g = max(math.cos(u * math.pi / 2), 0.0) ** 0.8
    yari = 0.78 * max(g, 0.02)
    cine = 0.6 * g ** 1.25
    kupeste = 0.1 + 0.34 * (max(0.0, t - 0.55) / 0.45) ** 1.6
    omurga = -0.95 + 0.9 * (max(0.0, t - 0.5) / 0.5) ** 2
    omurga = min(omurga, kupeste - 0.05)
    cine_z = omurga + (kupeste - omurga) * 0.42
    return yari, cine, kupeste, cine_z, omurga


def govde(boya_ust, boya_alt, beyaz):
    L = 150 * PX
    x0 = -L / 2 - 0.15
    N = 40
    bm = bmesh.new()
    satirlar = []
    for i in range(N + 1):
        t = i / N
        x = x0 + t * L
        yari, cine, kup, cz, om = kesit(t)
        yarim = [(yari, kup), (yari * 1.02, kup - (kup - cz) * 0.35), (yari * 0.98, cz + 0.06),
                 (cine, cz), (cine * 0.5, om + (cz - om) * 0.45), (0.0, om)]
        pts = [(x, -y, z) for (y, z) in yarim] + [(x, y, z) for (y, z) in reversed(yarim[:-1])]
        satirlar.append([bm.verts.new(p) for p in pts])
    n = len(satirlar[0])
    for i in range(N):
        for k in range(n - 1):
            bm.faces.new((satirlar[i][k], satirlar[i][k + 1], satirlar[i + 1][k + 1], satirlar[i + 1][k]))
    bm.faces.new(list(satirlar[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('govde')
    bm.to_mesh(me)
    bm.free()
    o = obje('govde', me, boya_alt, True)
    o.data.materials.append(boya_ust)
    o.data.materials.append(beyaz)
    for p in o.data.polygons:
        c = Vector((0, 0, 0))
        for v in p.vertices:
            c += o.data.vertices[v].co
        c /= len(p.vertices)
        t = min(max((c.x - x0) / L, 0.0), 1.0)
        yari, cine, kup, cz, om = kesit(t)
        if c.z > kup - (kup - cz) * 0.3:
            p.material_index = 2
        elif c.z > cz:
            p.material_index = 1
    sub = o.modifiers.new('yumusat', 'SUBSURF')
    sub.levels = 1
    sub.render_levels = 2
    return o, x0, L


def kur():
    temizle()
    sc = bpy.context.scene
    lacivert = malzeme('lacivert', (0.03, 0.07, 0.17), 0.35, 0.1, 'boya')
    gri_mavi = malzeme('gri_mavi', (0.09, 0.16, 0.3), 0.35, 0.1, 'boya')
    beyaz = malzeme('beyaz', (0.8, 0.82, 0.85), 0.3, 0.0, 'boya', renk2=(0.72, 0.74, 0.78))
    kirmizi = malzeme('kirmizi', (0.7, 0.06, 0.03), 0.3)
    paslanmaz = malzeme('paslanmaz', (0.8, 0.82, 0.86), 0.18, 1.0)
    guverte_m = malzeme('guverte', (0.45, 0.34, 0.2), 0.8, 0.0, 'tahta')
    bant = malzeme('bant', (0.06, 0.06, 0.07), 0.7, 0.0, 'kaymaz')
    siyah = malzeme('siyah', (0.025, 0.025, 0.03), 0.4, 0.2)
    kaucuk = malzeme('kaucuk', (0.02, 0.02, 0.02), 0.85)
    cam = malzeme('cam', (0.12, 0.3, 0.42), 0.05, 0.3)
    yesil_f = malzeme('yesil_fener', (0.1, 1.0, 0.3), 0.2, 0.0, None, 8.0)
    kirmizi_f = malzeme('kirmizi_fener', (1.0, 0.1, 0.05), 0.2, 0.0, None, 8.0)
    ekran = malzeme('ekran', (0.2, 0.9, 0.6), 0.2, 0.0, None, 3.0)

    g, x0, L = govde(gri_mavi, lacivert, beyaz)
    # şeritler: kalın kırmızı + ince beyaz
    for (dz, kal, mat) in ((-0.2, 0.1, kirmizi), (-0.32, 0.035, beyaz)):
        pts = []
        for i in range(30):
            t = 0.04 + i / 29 * 0.84
            yari, cine, kup, cz, om = kesit(t)
            pts.append((x0 + t * L, -yari * 1.03 - 0.01, kup + dz - max(0.0, t - 0.6) * 0.3))
        boru('serit', pts, kal / 2, mat)
    # sürtünme rayı
    for yan in (-1, 1):
        pts = []
        for i in range(30):
            t = i / 29 * 0.99
            yari, cine, kup, cz, om = kesit(t)
            pts.append((x0 + t * L, yan * (yari + 0.03), kup + 0.02))
        boru('ray', pts, 0.045, paslanmaz)
    # güverte
    kutu('guverte', ((GUVERTE_X0 + GUVERTE_X1) / 2, 0, GUVERTE_Z - 0.05),
         (GUVERTE_X1 - GUVERTE_X0, 1.42, 0.1), guverte_m, 0.02)
    for yan in (-1, 1):
        kutu('bant', ((GUVERTE_X0 + GUVERTE_X1) / 2, yan * 0.66, GUVERTE_Z + 0.01),
             (GUVERTE_X1 - GUVERTE_X0, 0.1, 0.05), bant)
    # konsol (arkada, sancak tarafında: oyuncunun arkasında kalır)
    kx = -1.9
    kutu('konsol', (kx, 0.25, 0.42), (1.3, 0.75, 0.85), beyaz, 0.08)
    kutu('konsol_ust', (kx + 0.12, 0.25, 0.9), (1.0, 0.7, 0.14), siyah, 0.04, (0, math.radians(-14), 0))
    kutu('gosterge', (kx + 0.45, 0.25, 0.92), (0.05, 0.4, 0.18), ekran, 0.0, (0, math.radians(-30), 0))
    kutu('ruzgarlik', (kx + 0.62, 0.25, 1.18), (0.06, 0.8, 0.42), cam, 0.02, (0, math.radians(-32), 0))
    boru('cam_cerceve', [(kx + 0.48, -0.15, 0.98), (kx + 0.76, -0.15, 1.36), (kx + 0.76, 0.65, 1.36),
                         (kx + 0.48, 0.65, 0.98)], 0.025, paslanmaz)
    silindir('direksiyon', (kx + 0.62, -0.05, 1.02), 0.16, 0.03, siyah, (0, math.radians(58), 0), 24)
    for yy in (-0.1, 0.6):
        boru('ttop', [(kx - 0.45, yy, 0.85), (kx - 0.45, yy, 1.9), (kx + 0.6, yy, 1.9)], 0.05, paslanmaz)
    kutu('ttop_tavan', (kx + 0.05, 0.25, 1.95), (1.25, 0.95, 0.06), beyaz, 0.03)
    silindir('radar', (kx + 0.05, 0.25, 2.1), 0.22, 0.12, beyaz, (0, 0, 0), 24)
    silindir('anten', (kx - 0.5, 0.6, 2.3), 0.035, 0.8, paslanmaz)
    # pruva korkuluğu
    pts_o, pts_a = [], []
    for i in range(10):
        t = 0.66 + i / 9 * 0.31
        yari, cine, kup, cz, om = kesit(t)
        pts_o.append((x0 + t * L, -yari * 0.92, kup + 0.42))
        pts_a.append((x0 + t * L, yari * 0.92, kup + 0.42))
    boru('korkuluk', pts_o + list(reversed(pts_a)), 0.055, paslanmaz)
    for i in (0, 4, 8):
        p = pts_o[i]
        boru('dikme', [p, (p[0], p[1], p[2] - 0.4)], 0.045, paslanmaz)
    # seyir fenerleri
    t = 0.86
    yari, cine, kup, cz, om = kesit(t)
    silindir('fener_k', (x0 + t * L, -yari - 0.04, kup + 0.05), 0.06, 0.1, kirmizi_f, (math.radians(90), 0, 0))
    silindir('fener_y', (x0 + t * L, yari + 0.04, kup + 0.05), 0.06, 0.1, yesil_f, (math.radians(90), 0, 0))
    # usturmaçalar
    for xx in (-2.6, -0.6, 1.4):
        silindir('usturmaca', (xx, -0.86, -0.12), 0.12, 0.38, kaucuk, (0, 0, 0), 16)
        boru('ip', [(xx, -0.86, 0.06), (xx, -0.78, 0.1)], 0.012, beyaz)
    # ikiz dıştan takma motor
    for yy in (-0.35, 0.35):
        mx = x0 - 0.35
        kutu('motor', (mx, yy, 0.3), (0.62, 0.42, 0.7), siyah, 0.12)
        kutu('motor_serit', (mx, yy, 0.2), (0.64, 0.43, 0.06), kirmizi)
        kutu('motor_kapak', (mx - 0.04, yy, 0.7), (0.56, 0.38, 0.18), lacivert, 0.08)
        kutu('motor_ayak', (mx + 0.05, yy, -0.45), (0.2, 0.12, 1.0), siyah, 0.04)
        kutu('antikav', (mx + 0.05, yy, -0.62), (0.42, 0.22, 0.03), siyah)
        silindir('pervane', (mx - 0.1, yy, -0.88), 0.18, 0.05, paslanmaz, (0, math.radians(90), 0), 12)
    # bayrak
    boru('bayrak_dir', [(x0 + 0.25, -0.5, 0.1), (x0 + 0.25, -0.5, 1.75)], 0.045, paslanmaz)
    bm = bmesh.new()
    vs = []
    for i in range(9):
        for j in range(2):
            vs.append(bm.verts.new((i * 0.08, 0.04 * math.sin(i * 0.9), j * 0.36)))
    for i in range(8):
        bm.faces.new((vs[i * 2], vs[i * 2 + 2], vs[i * 2 + 3], vs[i * 2 + 1]))
    me = bpy.data.meshes.new('bayrak')
    bm.to_mesh(me)
    bm.free()
    by = obje('bayrak', me, kirmizi, True)
    by.location = (x0 + 0.26, -0.5, 1.36)

    # --------------------------------------------------- kamera, ışık
    camd = bpy.data.cameras.new('kam')
    camd.type = 'ORTHO'
    co = bpy.data.objects.new('kam', camd)
    sc.collection.objects.link(co)
    sc.camera = co
    co.rotation_euler = (math.radians(70), 0, 0)   # sapma yok: güverte ekranda yatay kalsın
    bpy.context.view_layer.update()
    R = co.matrix_world.to_3x3()
    yon, sag, yuk = R @ Vector((0, 0, -1)), R @ Vector((1, 0, 0)), R @ Vector((0, 1, 0))
    noktalar = []
    deps = bpy.context.evaluated_depsgraph_get()
    for o in sc.objects:
        if o.type in ('MESH', 'CURVE'):
            oe = o.evaluated_get(deps)
            me = oe.to_mesh()
            noktalar += [oe.matrix_world @ v.co for v in me.vertices]
            oe.to_mesh_clear()
    xs = [p.dot(sag) for p in noktalar]
    ys = [p.dot(yuk) for p in noktalar]
    birim_px = 132.0 / ((GUVERTE_X1 - GUVERTE_X0) * sag.x)
    W = int(math.ceil((max(xs) - min(xs)) * birim_px)) + 4
    H = int(math.ceil((max(ys) - min(ys)) * birim_px)) + 4
    camd.sensor_fit = 'HORIZONTAL' if W >= H else 'VERTICAL'
    camd.ortho_scale = max(W, H) / birim_px
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    merkez = sag * cx + yuk * cy
    co.location = merkez - yon * 40
    sol_on = Vector((GUVERTE_X0, -0.15, GUVERTE_Z))   # ayakların bastığı çizgi: güvertenin ortasına yakın
    capa = (W / 2 + (sol_on.dot(sag) - cx) * birim_px, H / 2 - (sol_on.dot(yuk) - cy) * birim_px)

    def isik(ad, guc, rot, renk, aci=4):
        l = bpy.data.lights.new(ad, 'SUN')
        l.energy = guc
        l.color = renk
        l.angle = math.radians(aci)
        o = bpy.data.objects.new(ad, l)
        sc.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
    isik('gunes', 4.5, (48, -28, -42), (1.0, 0.95, 0.85))
    isik('kenar', 2.2, (-55, 25, 150), (0.55, 0.75, 1.0), 10)
    isik('dolgu', 0.6, (110, 0, 20), (0.6, 0.7, 0.6), 30)
    w = bpy.data.worlds.new('gok')
    sc.world = w
    if w.node_tree is None:
        w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.3, 0.4, 0.45, 1)
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = 0.55

    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.resolution_x = W * KAT
    sc.render.resolution_y = H * KAT
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    return W, H, capa


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    W, H, capa = kur()
    ham = os.path.join(OUT, '_tekne_ham.png')
    bpy.context.scene.render.filepath = ham
    bpy.ops.render.render(write_still=True)
    from pikselle import pikselle
    pikselle(ham, os.path.join(OUT, 'tekne.png'), (W, H), renk=40, dither=False)
    json.dump({"capa": [capa[0] + 1, capa[1] + 1], "boyut": [W + 2, H + 2]},
              open(os.path.join(OUT, 'tekne.json'), 'w'))
    print('capa', capa, 'boyut', W, H)
