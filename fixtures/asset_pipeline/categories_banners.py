import math
import os

import studio as S


def _camera_manual(lens, location, target):
    data = S.bpy.data.cameras.new('BannerCamera')
    data.lens = lens
    data.sensor_width = 36.0
    camera = S.bpy.data.objects.new('BannerCamera', data)
    S.bpy.context.scene.collection.objects.link(camera)
    S.bpy.context.scene.camera = camera
    camera.location = location
    from mathutils import Vector
    direction = Vector(target) - Vector(location)
    camera.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()


def _icon_digital():
    slate = S.matte('IconDigitalSlate', '#6D8596', roughness=0.42, bump={'scale': 80.0, 'strength': 0.08, 'detail': 2.0, 'distance': 0.01})
    slate_dark = S.matte('IconDigitalDark', '#405666', roughness=0.5)
    cushion = S.fabric('IconDigitalCushion', '#E8DCC8', scale=100.0, strength=0.25)
    gold = S.metal('IconDigitalGold', '#C79A56', roughness=0.24)
    points = []
    for index in range(33):
        angle = math.pi * index / 32.0
        points.append((0.64 * math.cos(angle), 0.0, 0.62 + 0.66 * math.sin(angle)))
    S.tube('Headband', points, 0.075, slate, closed_caps=True)
    for side in (-1, 1):
        S.cylinder(f'EarCup_{side}', 0.29, 0.2, (side * 0.62, 0, 0.36), slate, rot=(0, 90, 0), bevel=0.07)
        S.torus(f'Cushion_{side}', 0.22, 0.095, (side * 0.51, 0, 0.36), cushion, rot=(0, 90, 0), major_segments=48, minor_segments=14)
        S.cylinder(f'CupCenter_{side}', 0.14, 0.215, (side * 0.62, 0, 0.36), slate_dark, rot=(0, 90, 0), bevel=0.04)
        S.torus(f'CupGold_{side}', 0.2, 0.018, (side * 0.725, 0, 0.36), gold, rot=(0, 90, 0), major_segments=48, minor_segments=10)
    return {'direction': (0.42, -1.0, 0.55), 'lens': 68.0, 'margin': 0.84}


def _icon_apparel():
    rose = S.fabric('IconApparelRose', '#C88070', scale=110.0, strength=0.34)
    rib = S.fabric('IconApparelRib', '#B56B5D', scale=150.0, strength=0.38)
    outline = [
        (-0.26, 1.12), (-0.62, 1.12), (-1.16, 0.76), (-1.32, 0.26), (-1.02, 0.14),
        (-0.76, 0.56), (-0.74, -1.22), (0.74, -1.22), (0.76, 0.56), (1.02, 0.14),
        (1.32, 0.26), (1.16, 0.76), (0.62, 1.12), (0.26, 1.12),
        (0.22, 0.98), (0.12, 0.88), (0.0, 0.85), (-0.12, 0.88), (-0.22, 0.98),
    ]
    S.poly_extrude('IconTee', outline, 0.19, (0, 0, 0.095), rose, bevel=0.12)
    collar_points = [
        (-0.26, 1.11, 0.19), (-0.22, 0.97, 0.2), (-0.11, 0.87, 0.205),
        (0.0, 0.84, 0.21), (0.11, 0.87, 0.205), (0.22, 0.97, 0.2), (0.26, 1.11, 0.19),
    ]
    S.tube('IconCollar', collar_points, 0.045, rib, closed_caps=True)
    S.cube('IconPocket', (0.34, 0.36, 0.025), (0.33, 0.42, 0.195), rib, bevel=0.09)
    return {'direction': (0.2, -0.66, 1.0), 'lens': 66.0, 'margin': 0.87}


def _icon_home():
    cream = S.ceramic('IconHomeCream', '#EFE5D4', roughness=0.24, coat=0.42, speckle=True)
    amber = S.glass('IconHomeAmber', '#C37D45', roughness=0.08, transmission=0.75)
    wax = S.matte('IconHomeWax', '#EFE1C9', roughness=0.55)
    wick = S.matte('IconHomeWick', '#332B25', roughness=0.9)
    gold = S.metal('IconHomeGold', '#C69A56', roughness=0.25)
    mug_profile = [(0.0, 0.0), (0.3, 0.0), (0.35, 0.03), (0.38, 0.1), (0.41, 0.6), (0.415, 0.72), (0.39, 0.74), (0.35, 0.69), (0.33, 0.18), (0.24, 0.1), (0.0, 0.1)]
    before = S.snapshot_objects()
    S.lathe('IconMug', mug_profile, cream)
    S.tube('IconMugHandle', [(0.36, 0, 0.58), (0.56, 0, 0.58), (0.69, 0, 0.46), (0.66, 0, 0.28), (0.48, 0, 0.19), (0.34, 0, 0.17)], 0.055, cream, closed_caps=True)
    S.transform_since(before, loc=(-0.34, -0.18, 0.0))
    before = S.snapshot_objects()
    jar_profile = [(0.0, 0.0), (0.27, 0.0), (0.31, 0.03), (0.32, 0.48), (0.3, 0.56), (0.27, 0.58), (0.25, 0.54), (0.25, 0.08), (0.0, 0.07)]
    S.lathe('IconCandleJar', jar_profile, amber)
    S.cylinder('IconCandleWax', 0.235, 0.4, (0, 0, 0.36), wax, bevel=0.015)
    S.cylinder('IconCandleWick', 0.012, 0.09, (0, 0, 0.6), wick, bevel=0.003)
    S.cylinder('IconCandleLid', 0.28, 0.045, (0, 0, 0.6), S.wood('IconCandleWood', '#B58A5D', '#8C6544'), rot=(0, 0, 0), bevel=0.012)
    S.transform_since(before, loc=(0.55, 0.28, 0.0))
    return {'direction': (0.48, -1.0, 0.65), 'lens': 68.0, 'margin': 0.86}


def _icon_food():
    cream = S.ceramic('IconFoodCream', '#F0E6D5', roughness=0.25, coat=0.4)
    coffee = S.liquid('IconFoodCoffee', '#4B2D1B', roughness=0.1, transmission=0.08)
    cookie = S.matte('IconFoodCookie', '#C89254', roughness=0.82, bump={'scale': 45.0, 'strength': 0.4, 'detail': 3.0, 'distance': 0.02})
    oat = S.matte('IconFoodOat', '#E8D4AC', roughness=0.8)
    bean = S.matte('IconFoodBean', '#5E402D', roughness=0.6)
    S.lathe('IconSaucer', [(0.0, 0.0), (0.45, 0.0), (0.52, 0.025), (0.72, 0.09), (0.74, 0.12), (0.68, 0.13), (0.42, 0.06), (0.0, 0.055)], cream)
    cup_profile = [(0.0, 0.05), (0.26, 0.05), (0.31, 0.08), (0.35, 0.16), (0.39, 0.56), (0.395, 0.66), (0.37, 0.68), (0.33, 0.63), (0.3, 0.16), (0.0, 0.12)]
    S.lathe('IconCup', cup_profile, cream)
    S.cylinder('IconCoffee', 0.33, 0.016, (0, 0, 0.615), coffee, bevel=0.003)
    S.tube('IconCupHandle', [(0.34, 0, 0.56), (0.55, 0, 0.55), (0.68, 0, 0.44), (0.62, 0, 0.27), (0.41, 0, 0.18)], 0.055, cream, closed_caps=True)
    before = S.snapshot_objects()
    S.cylinder('IconCookie', 0.26, 0.09, (0, 0, 0.045), cookie, bevel=0.035, vertices=48)
    for index in range(5):
        angle = index * 1.3
        S.sphere(f'IconCookieOat_{index}', 0.032, (math.cos(angle) * 0.13, math.sin(angle) * 0.13, 0.092), oat, scale=(1.35, 0.65, 0.3), rot=(0, 0, index * 45))
    S.transform_since(before, loc=(0.78, -0.25, 0.02), rot=(0, 0, 20))
    for index, (x_value, y_value, rot_value) in enumerate(((0.62, 0.45, 20), (0.78, 0.5, 65), (-0.68, 0.38, 40))):
        S.sphere(f'IconBean_{index}', 0.065, (x_value, y_value, 0.07), bean, scale=(1.35, 0.85, 0.62), rot=(0, 0, rot_value))
    return {'direction': (0.46, -1.0, 0.7), 'lens': 68.0, 'margin': 0.86}


def _icon_beauty():
    glass = S.glass('IconBeautyGlass', '#DCE5DF', roughness=0.18, transmission=0.5)
    cream = S.matte('IconBeautyCream', '#F7F2E7', roughness=0.42)
    lid = S.matte('IconBeautyLid', '#B86655', roughness=0.4, coat=0.2)
    gold = S.metal('IconBeautyGold', '#C8A05B', roughness=0.24)
    tube = S.gloss('IconBeautyTube', '#9A4945', roughness=0.35, coat=0.25)
    velvet = S.matte('IconBeautyVelvet', '#B55B56', roughness=0.66, sheen=0.35)
    before = S.snapshot_objects()
    S.lathe('IconJar', [(0.0, 0.0), (0.4, 0.0), (0.45, 0.04), (0.46, 0.44), (0.44, 0.5), (0.4, 0.52), (0.38, 0.48), (0.38, 0.12), (0.0, 0.1)], glass)
    S.cylinder('IconJarCream', 0.36, 0.34, (0, 0, 0.3), cream, bevel=0.02)
    S.lathe('IconJarLid', [(0.0, 0.5), (0.45, 0.5), (0.48, 0.54), (0.48, 0.66), (0.44, 0.72), (0.36, 0.75), (0.0, 0.75)], lid)
    S.torus('IconJarRing', 0.47, 0.016, (0, 0, 0.545), gold, major_segments=56, minor_segments=10)
    S.transform_since(before, loc=(-0.38, 0.15, 0.0))
    before = S.snapshot_objects()
    S.lathe('IconLipstickBase', [(0.0, 0.0), (0.14, 0.0), (0.17, 0.025), (0.17, 0.48), (0.15, 0.54), (0.13, 0.58), (0.0, 0.58)], tube)
    S.cylinder('IconLipstickCollar', 0.13, 0.12, (0, 0, 0.64), gold, bevel=0.016)
    S.cylinder('IconLipstickBullet', 0.11, 0.32, (0, 0, 0.84), velvet, bevel=0.035)
    S.sphere('IconLipstickTip', 0.11, (0, 0, 1.0), velvet, scale=(1.0, 1.0, 0.7), rot=(12, 8, 0))
    S.transform_since(before, loc=(0.58, -0.32, 0.0))
    return {'direction': (0.45, -1.0, 0.62), 'lens': 68.0, 'margin': 0.86}


def _icon_stationery():
    cover = S.fabric('IconStationeryCover', '#A84938', scale=120.0, strength=0.18)
    spine = S.fabric('IconStationerySpine', '#7E3329', scale=120.0, strength=0.18)
    pages = S.paper('IconStationeryPages', '#F5ECD9')
    elastic = S.matte('IconStationeryElastic', '#3C2D27', roughness=0.6)
    ribbon = S.matte('IconStationeryRibbon', '#D0A052', roughness=0.55)
    body = S.gloss('IconStationeryPen', '#242628', roughness=0.22, coat=0.4)
    gold = S.metal('IconStationeryGold', '#C79A55', roughness=0.22)
    before = S.snapshot_objects()
    S.cube('IconBookBack', (1.3, 1.75, 0.035), (0, 0, 0.025), cover, bevel=0.035)
    S.cube('IconBookPages', (1.22, 1.65, 0.13), (0, 0, 0.1), pages, bevel=0.025)
    S.cube('IconBookFront', (1.3, 1.75, 0.035), (0, 0, 0.18), cover, bevel=0.035)
    S.cube('IconBookSpine', (0.085, 1.75, 0.19), (-0.61, 0, 0.105), spine, bevel=0.03)
    S.cube('IconBookElastic', (0.05, 1.77, 0.2), (0.36, 0, 0.105), elastic, bevel=0.018)
    S.cube('IconBookRibbon', (0.05, 0.48, 0.012), (0.02, -1.08, 0.012), ribbon, bevel=0.005)
    S.transform_since(before, loc=(-0.16, 0.14, 0.0), rot=(0, 0, -10))
    before = S.snapshot_objects()
    S.cylinder('IconPenBarrel', 0.07, 1.25, (0, 0, 0.075), body, rot=(0, 90, 0), bevel=0.012)
    S.cone('IconPenTipCone', 0.018, 0.07, 0.16, (-0.705, 0, 0.075), body, rot=(0, -90, 0), bevel=0.006)
    S.cylinder('IconPenTip', 0.02, 0.1, (-0.83, 0, 0.075), gold, rot=(0, 90, 0), bevel=0.005)
    S.cylinder('IconPenRing', 0.076, 0.03, (-0.33, 0, 0.075), gold, rot=(0, 90, 0), bevel=0.004)
    S.cube('IconPenClip', (0.45, 0.045, 0.04), (0.45, 0, 0.145), body, bevel=0.015)
    S.transform_since(before, loc=(-0.1, -0.85, 0.0), rot=(0, 0, 18))
    return {'direction': (0.58, -1.0, 0.76), 'lens': 68.0, 'margin': 0.86}


CATEGORY_BUILDERS = [
    ('digital', _icon_digital),
    ('apparel', _icon_apparel),
    ('home', _icon_home),
    ('food', _icon_food),
    ('beauty', _icon_beauty),
    ('stationery', _icon_stationery),
]


def render_categories(args):
    output_dir = os.path.join(args.out, '_raw_categories')
    os.makedirs(output_dir, exist_ok=True)
    ids = [int(item) for item in args.ids.split(',') if item.strip()] if args.ids else [1, 2, 3, 4, 5, 6]
    for index in ids:
        slug, builder = CATEGORY_BUILDERS[index - 1]
        S.reset_scene()
        S.setup_studio(res=(480, 480), samples=args.samples)
        camera_config = builder() or {}
        S.set_camera(
            direction=camera_config.get('direction', (0.45, -1.0, 0.7)),
            lens=camera_config.get('lens', 68.0),
            margin=camera_config.get('margin', 0.86),
        )
        output_path = os.path.join(output_dir, f'{slug}.png')
        S.render_to(output_path)
        print(f'RENDERED category {slug} -> {output_path}', flush=True)


def _box_notebook(x, y, angle, cover_color='#A84938', scale=0.72):
    cover = S.fabric(f'BannerBookCover_{x}', cover_color, scale=120.0, strength=0.16)
    spine = S.fabric(f'BannerBookSpine_{x}', '#7E3329', scale=120.0, strength=0.16)
    pages = S.paper('BannerBookPages', '#F5ECD9')
    elastic = S.matte('BannerBookElastic', '#3C2D27', roughness=0.6)
    ribbon = S.matte('BannerBookRibbon', '#D0A052', roughness=0.55)
    before = S.snapshot_objects()
    S.cube('BannerBookBack', (1.68 * scale, 2.28 * scale, 0.035), (0, 0, 0.025), cover, bevel=0.04)
    S.cube('BannerBookPages', (1.58 * scale, 2.16 * scale, 0.15), (0, 0, 0.095), pages, bevel=0.025)
    S.cube('BannerBookFront', (1.68 * scale, 2.28 * scale, 0.035), (0, 0, 0.188), cover, bevel=0.04)
    S.cube('BannerBookSpine', (0.095 * scale, 2.28 * scale, 0.205), (-0.79 * scale, 0, 0.105), spine, bevel=0.03)
    S.cube('BannerBookElastic', (0.055 * scale, 2.3 * scale, 0.215), (0.48 * scale, 0, 0.108), elastic, bevel=0.018)
    S.cube('BannerBookRibbon', (0.05, 0.55 * scale, 0.012), (0.03 * scale, -1.35 * scale, 0.012), ribbon, bevel=0.005)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle))


def _box_pen(x, y, angle, scale=0.7):
    body = S.gloss('BannerPenBlack', '#222426', roughness=0.2, coat=0.45)
    gold = S.metal('BannerPenGold', '#C79A55', roughness=0.22)
    before = S.snapshot_objects()
    S.cylinder('BannerPenBarrel', 0.075 * scale, 1.5 * scale, (0, 0, 0.082 * scale), body, rot=(0, 90, 0), bevel=0.01)
    S.cone('BannerPenCone', 0.02 * scale, 0.075 * scale, 0.19 * scale, (-0.805 * scale, 0, 0.082 * scale), body, rot=(0, -90, 0), bevel=0.006)
    S.cylinder('BannerPenTip', 0.022 * scale, 0.11 * scale, (-0.94 * scale, 0, 0.082 * scale), gold, rot=(0, 90, 0), bevel=0.005)
    S.cylinder('BannerPenRing', 0.081 * scale, 0.03 * scale, (-0.385 * scale, 0, 0.082 * scale), gold, rot=(0, 90, 0), bevel=0.004)
    S.cylinder('BannerPenButton', 0.056 * scale, 0.13 * scale, (0.82 * scale, 0, 0.082 * scale), body, rot=(0, 90, 0), bevel=0.008)
    S.cube('BannerPenClip', (0.55 * scale, 0.05 * scale, 0.045 * scale), (0.48 * scale, 0, 0.172 * scale), body, bevel=0.015)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle))


def _box_mug(x, y, angle=0.0, scale=0.82, handle_visible=True):
    cream = S.ceramic(f'BannerMugCream_{x}', '#EFE5D4', roughness=0.22, coat=0.42, speckle=True)
    coffee = S.liquid('BannerMugCoffee', '#4A2C1B', roughness=0.12, transmission=0.08)
    before = S.snapshot_objects()
    profile = [(0.0, 0.0), (0.42, 0.0), (0.48, 0.035), (0.52, 0.14), (0.56, 0.82), (0.575, 0.98), (0.555, 1.02), (0.52, 1.01), (0.50, 0.94), (0.47, 0.24), (0.38, 0.14), (0.0, 0.14)]
    S.lathe('BannerMugBody', profile, cream)
    if handle_visible:
        handle_points = [(0.52, 0, 0.84), (0.76, 0, 0.84), (0.94, 0, 0.7), (0.92, 0, 0.48), (0.74, 0, 0.32), (0.5, 0, 0.27)]
        S.tube('BannerMugHandle', handle_points, 0.072, cream, closed_caps=True)
    S.cylinder('BannerMugCoffee', 0.495, 0.018, (0, 0, 0.79), coffee, bevel=0.004)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def _box_hand_cream(x, y, angle=0.0, scale=0.8):
    tube_mat = S.paper('BannerHandCreamTube', '#EFE4D1', scale=70.0, strength=0.1)
    cap_mat = S.gloss('BannerHandCreamCap', '#B35A47', roughness=0.34, coat=0.25)
    gold = S.metal('BannerHandCreamGold', '#C9A059', roughness=0.25)
    before = S.snapshot_objects()
    S.cube('BannerCreamBody', (0.82, 0.4, 0.18), (0, 0, 0.1), tube_mat, bevel=0.075)
    S.cube('BannerCreamCrimp', (0.075, 0.38, 0.045), (0.44, 0, 0.1), tube_mat, bevel=0.015)
    S.cylinder('BannerCreamCap', 0.15, 0.2, (-0.53, 0, 0.085), cap_mat, rot=(0, 90, 0), bevel=0.03)
    S.torus('BannerCreamRing', 0.155, 0.016, (-0.42, 0, 0.085), gold, rot=(0, 90, 0), major_segments=40, minor_segments=10)
    S.cube('BannerCreamBand', (0.28, 0.41, 0.05), (0.02, 0, 0.1), cap_mat, bevel=0.01)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def _box_kraft_packet(x, y, angle=0.0, scale=0.8):
    kraft = S.paper('BannerKraft', '#C49A6A', scale=45.0, strength=0.22)
    kraft_dark = S.paper('BannerKraftDark', '#A97E51', scale=45.0, strength=0.22)
    bean = S.matte('BannerBean', '#6E4A31', roughness=0.65)
    before = S.snapshot_objects()
    S.cube('BannerPacket', (0.86, 0.25, 1.22), (0, 0, 0.63), kraft, bevel=0.07)
    S.cube('BannerPacketCrimp', (0.88, 0.21, 0.075), (0, 0, 1.28), kraft_dark, bevel=0.03)
    for index, (dx, dz, rot) in enumerate(((-0.12, 0.08, 25), (0.06, -0.09, -35), (0.16, 0.12, 55))):
        S.sphere(f'BannerPacketBean_{index}', 0.055, (dx, -0.145, 0.68 + dz), bean, scale=(1.0, 0.4, 1.45), rot=(0, rot, 0))
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def _box_pencil_case(x, y, angle=0.0, scale=0.64):
    navy = S.fabric('BannerCaseNavy', '#2F4358', scale=150.0, strength=0.32)
    navy_dark = S.fabric('BannerCaseNavyDark', '#233444', scale=150.0, strength=0.3)
    metal = S.metal('BannerCaseZip', '#B9A78E', roughness=0.28)
    before = S.snapshot_objects()
    S.cube('BannerCaseBody', (1.7, 0.62, 0.44), (0, 0, 0.23), navy, bevel=0.13)
    S.cube('BannerCaseZipBand', (1.6, 0.075, 0.06), (0, -0.15, 0.45), navy_dark, bevel=0.025)
    S.cube('BannerCaseZipLine', (1.5, 0.025, 0.03), (0, -0.125, 0.47), metal, bevel=0.008)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def _box_organizer(x, y, angle=0.0, scale=0.54):
    white = S.matte('BannerOrgWhite', '#EEE9E0', roughness=0.34, coat=0.15)
    note_cream = S.paper('BannerOrgNote', '#F7EFDF')
    note_red = S.paper('BannerOrgNoteRed', '#CC7864')
    before = S.snapshot_objects()
    width, depth = 2.2, 1.2
    S.cube('BannerOrgBase', (width, depth, 0.06), (0, 0, 0.03), white, bevel=0.03)
    S.cube('BannerOrgBack', (width, 0.06, 0.56), (0, depth / 2 - 0.03, 0.28), white, bevel=0.03)
    S.cube('BannerOrgFront', (width, 0.06, 0.22), (0, -depth / 2 + 0.03, 0.11), white, bevel=0.03)
    S.cube('BannerOrgLeft', (0.06, depth, 0.4), (-width / 2 + 0.03, 0, 0.2), white, bevel=0.03)
    S.cube('BannerOrgRight', (0.06, depth, 0.4), (width / 2 - 0.03, 0, 0.2), white, bevel=0.03)
    S.cube('BannerOrgMid', (0.055, depth - 0.1, 0.36), (-0.3, 0, 0.2), white, bevel=0.02)
    S.cube('BannerOrgDiv', (width - 0.2, 0.05, 0.22), (0.18, 0.12, 0.16), white, bevel=0.02)
    S.cube('BannerOrgNote', (0.5, 0.42, 0.11), (0.72, -0.2, 0.13), note_cream, bevel=0.02)
    S.cube('BannerOrgNoteRed', (0.34, 0.3, 0.08), (0.22, -0.3, 0.11), note_red, rot=(0, 0, 6), bevel=0.015)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def _box_tea_tin(x, y, angle=0.0, scale=0.68):
    sage = S.matte('BannerTinSage', '#7C9781', roughness=0.38, coat=0.22)
    cream = S.paper('BannerTinLabel', '#F2E8D4', scale=45.0, strength=0.18)
    gold = S.metal('BannerTinGold', '#C79C59', roughness=0.26)
    before = S.snapshot_objects()
    tin_profile = [(0.0, 0.0), (0.42, 0.0), (0.47, 0.035), (0.47, 1.18), (0.445, 1.27), (0.38, 1.31), (0.38, 1.43), (0.355, 1.47), (0.0, 1.47)]
    S.lathe('BannerTeaTin', tin_profile, sage)
    S.torus('BannerTinGoldRing', 0.462, 0.018, (0, 0, 1.23), gold, major_segments=64, minor_segments=10)
    S.cylinder('BannerTinLabelBand', 0.476, 0.5, (0, 0, 0.6), cream, bevel=0.01)
    S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle), scale=scale)


def render_banners(args):
    output_dir = os.path.join(args.out, '_raw_banners')
    os.makedirs(output_dir, exist_ok=True)
    ids = [int(item) for item in args.ids.split(',') if item.strip()] if args.ids else [1, 2, 3]
    for banner_id in ids:
        S.reset_scene()
        if banner_id == 1:
            S.setup_studio(backdrop='#E9DBC4', res=(1200, 420), samples=args.samples, light_scale=0.95)
            S.cube('BannerPaperSheet', (1.55, 1.02, 0.012), (1.88, -0.04, 0.007), S.paper('BannerPaper', '#F5EEDF'), rot=(0, 0, -14), bevel=0.01)
            _box_notebook(1.9, 0.4, -14, scale=0.85)
            _box_pen(1.8, -0.62, -8, scale=0.82)
        elif banner_id == 2:
            S.setup_studio(backdrop='#B25344', res=(1200, 420), samples=args.samples, light_scale=1.0)
            _box_kraft_packet(2.42, 0.5, -10, scale=0.64)
            _box_mug(1.4, -0.28, -14, scale=0.85)
            _box_hand_cream(2.02, -0.46, -16, scale=0.8)
        else:
            S.setup_studio(backdrop='#667F6B', res=(1200, 420), samples=args.samples, light_scale=1.0)
            _box_organizer(1.12, 0.34, -8, scale=0.5)
            _box_mug(2.02, 0.32, 12, scale=0.58)
            _box_tea_tin(2.48, 0.24, 0, scale=0.58)
            _box_pencil_case(1.72, -0.46, -16, scale=0.6)
        _camera_manual(60.0, (0.42, -8.0, 2.45), (0.42, 0.0, 0.6))
        output_path = os.path.join(output_dir, f'banner-{banner_id}.png')
        S.render_to(output_path)
        print(f'RENDERED banner banner-{banner_id} -> {output_path}', flush=True)
