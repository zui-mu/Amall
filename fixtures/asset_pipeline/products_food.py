import math

import studio as S


def build_125(variant):
    kraft = S.paper('CoffeeKraft', '#C49A6A', scale=45.0, strength=0.22)
    kraft_dark = S.paper('CoffeeKraftDark', '#A97E51', scale=45.0, strength=0.22)
    cream = S.ceramic('CoffeeCupCream', '#F0E6D5', roughness=0.25, coat=0.35, speckle=True)
    filter_paper = S.paper('DripFilterPaper', '#F4EFE6', scale=60.0, strength=0.18)
    grounds = S.matte('CoffeeGrounds', '#3D271B', roughness=0.85, bump={'scale': 60.0, 'strength': 0.4, 'detail': 2.0, 'distance': 0.02})
    coffee = S.liquid('DripCoffeeLiquid', '#3C2316', roughness=0.1, transmission=0.08)
    emblem = S.matte('CoffeeBeanEmblem', '#6E4A31', roughness=0.65)
    stream = S.glass('WaterStream', '#DFECE8', roughness=0.05, transmission=0.92)
    steel = S.metal('GooseneckSteel', '#BFC2BE', roughness=0.24)

    def cup(prefix, x, y, scale=1.0, with_handle=True):
        before = S.snapshot_objects()
        profile = [
            (0.0, 0.0), (0.34, 0.0), (0.39, 0.035), (0.42, 0.12), (0.44, 0.62),
            (0.445, 0.74), (0.425, 0.76), (0.39, 0.73), (0.375, 0.2), (0.28, 0.1), (0.0, 0.1),
        ]
        S.lathe(f'{prefix}Body', profile, cream)
        if with_handle:
            handle = [(0.41, 0, 0.6), (0.62, 0, 0.6), (0.75, 0, 0.48), (0.72, 0, 0.28), (0.52, 0, 0.18), (0.39, 0, 0.16)]
            S.tube(f'{prefix}Handle', handle, 0.058, cream, closed_caps=True)
        S.transform_since(before, loc=(x, y, 0), pivot=(0, 0, 0))

    if variant == 1:
        cup('Cup', 0.15, -0.05)
        # Drip bag mounted on the cup rim.
        S.cube('DripBag', (0.66, 0.3, 0.44), (0.15, -0.05, 0.9), filter_paper, rot=(0, 0, 8), bevel=0.07)
        S.cube('DripBagTop', (0.58, 0.24, 0.045), (0.15, -0.05, 1.125), filter_paper, rot=(0, 0, 8), bevel=0.025)
        S.cube('CoffeeGroundsTop', (0.5, 0.18, 0.03), (0.15, -0.05, 1.15), grounds, rot=(0, 0, 8), bevel=0.02)
        S.cube('HangerLeft', (0.28, 0.05, 0.18), (-0.22, -0.08, 1.08), filter_paper, rot=(0, 0, 8), bevel=0.035)
        S.cube('HangerRight', (0.28, 0.05, 0.18), (0.55, 0.03, 1.08), filter_paper, rot=(0, 0, 8), bevel=0.035)
        # Kraft outer packet standing behind.
        S.cube('KraftPacket', (0.86, 0.25, 1.22), (-1.05, 0.32, 0.63), kraft, rot=(0, -4, 12), bevel=0.07)
        S.cube('KraftCrimp', (0.88, 0.21, 0.075), (-1.05, 0.32, 1.28), kraft_dark, rot=(0, -4, 12), bevel=0.03)
        for index, (dx, dz, rot) in enumerate(((-0.12, 0.08, 25), (0.06, -0.09, -35), (0.16, 0.12, 55))):
            S.sphere(f'BeanEmblem_{index}', 0.055, (-1.05 + dx, 0.17, 0.68 + dz), emblem, scale=(1.0, 0.4, 1.45), rot=(0, rot, 0))
        S.rotate_asset_z(-4)
        return {'direction': (0.5, -1.0, 0.68), 'lens': 66.0, 'margin': 0.88}
    else:
        cup('CupDetail', -0.12, 0.0, with_handle=False)
        S.lathe('DripBagDetail', [(0.0, 0.72), (0.28, 0.72), (0.34, 0.78), (0.42, 1.18), (0.36, 1.2), (0.26, 1.02), (0.0, 1.0)], filter_paper)
        S.cylinder('GroundsPool', 0.24, 0.04, (-0.12, 0.0, 1.015), grounds, bevel=0.02)
        S.cube('HangerDetailL', (0.3, 0.06, 0.2), (-0.46, 0.0, 1.13), filter_paper, rot=(0, 12, 0), bevel=0.035)
        S.cube('HangerDetailR', (0.3, 0.06, 0.2), (0.22, 0.0, 1.13), filter_paper, rot=(0, -12, 0), bevel=0.035)
        # Gooseneck kettle spout pouring a thin water stream.
        spout_points = [(1.15, 0.05, 1.72), (0.75, 0.04, 1.78), (0.42, 0.03, 1.68), (0.2, 0.02, 1.48), (0.11, 0.0, 1.34)]
        S.tube('KettleSpout', spout_points, 0.075, steel, closed_caps=True)
        S.tube('WaterStream', [(0.12, 0.0, 1.34), (0.115, 0.0, 1.2), (0.11, 0.0, 1.05)], 0.018, stream, closed_caps=True)
        S.torus('CoffeeBloom', 0.13, 0.025, (0.11, 0.0, 1.045), S.matte('BloomFoam', '#7E5A3F', roughness=0.7), major_segments=32, minor_segments=8)
        S.rotate_asset_z(-4)
        return {'direction': (0.3, -0.9, 0.86), 'lens': 66.0, 'zoom': 0.84, 'target': (0.0, 0.0, 1.0), 'margin': 0.9}


def build_126(variant):
    berry = S.matte('StrawberryFreezeDried', '#CF5E58', roughness=0.78, bump={'scale': 65.0, 'strength': 0.35, 'detail': 3.0, 'distance': 0.025})
    berry_light = S.matte('StrawberryHighlight', '#DE8178', roughness=0.78, bump={'scale': 65.0, 'strength': 0.32, 'detail': 3.0, 'distance': 0.02})
    seed = S.matte('StrawberrySeed', '#E7C78C', roughness=0.7)
    bowl = S.ceramic('StrawberryBowl', '#F0E7D8', roughness=0.25, coat=0.35)
    bowl_rim = S.matte('StrawberryBowlRim', '#B96A58', roughness=0.4)
    inner = S.matte('StrawberryInner', '#EEAFA6', roughness=0.85, bump={'scale': 85.0, 'strength': 0.5, 'detail': 3.0, 'distance': 0.03})

    def make_berry(prefix, x, y, z, scale=1.0, rot=(0, 0, 0)):
        before = S.snapshot_objects()
        S.sphere(f'{prefix}Body', 0.2, (0, 0, 0.2), berry, scale=(1.0, 0.95, 1.15), segments=32, rings=20)
        S.cone(f'{prefix}Tip', 0.15, 0.02, 0.17, (0, 0, 0.46), berry, vertices=24, bevel=0.03)
        S.sphere(f'{prefix}Shoulder', 0.16, (0, -0.02, 0.32), berry_light, scale=(1.02, 0.92, 0.9))
        S.transform_since(before, loc=(x, y, z), rot=(rot[0], rot[1], rot[2]))
        S.activate(S.bpy.data.objects[f'{prefix}Body'])
        S.rotate_asset_z(0) if False else None

    if variant == 1:
        bowl_profile = [
            (0.0, 0.0), (0.42, 0.0), (0.5, 0.035), (0.8, 0.18), (0.96, 0.4),
            (0.98, 0.47), (0.93, 0.5), (0.86, 0.42), (0.72, 0.26), (0.56, 0.15), (0.0, 0.13),
        ]
        S.lathe('Bowl', bowl_profile, bowl)
        S.torus('BowlRim', 0.945, 0.028, (0, 0, 0.48), bowl_rim, major_segments=64, minor_segments=12)
        positions = [
            (-0.38, 0.08, 0.22, 0.88, (8, 12, 15)), (-0.1, 0.22, 0.24, 0.96, (-14, 6, 45)),
            (0.22, 0.16, 0.24, 0.9, (10, -8, 120)), (0.44, -0.02, 0.22, 0.84, (-8, 15, 60)),
            (-0.22, -0.2, 0.25, 0.92, (12, -12, 80)), (0.12, -0.26, 0.25, 0.88, (-18, 8, 10)),
            (0.34, 0.32, 0.28, 0.82, (15, 10, 35)), (-0.42, 0.32, 0.27, 0.8, (-12, -10, 140)),
            (0.02, 0.42, 0.3, 0.8, (18, 0, 70)), (-0.14, 0.03, 0.39, 0.78, (-10, 18, 50)),
            (0.2, -0.04, 0.4, 0.76, (15, -15, 100)), (-0.32, -0.08, 0.36, 0.76, (12, 12, 20)),
            (0.48, 0.18, 0.3, 0.74, (18, 8, 155)), (0.03, 0.12, 0.47, 0.7, (-12, -14, 30)),
        ]
        for index, (x_value, y_value, z_value, scale_value, rot_value) in enumerate(positions):
            make_berry(f'Berry{index}', x_value, y_value, z_value, scale=scale_value, rot=rot_value)
        for index, (x_value, y_value) in enumerate(((-0.95, -0.5), (0.98, -0.46), (-1.08, 0.18))):
            make_berry(f'LooseBerry{index}', x_value, y_value, 0.0, scale=0.88, rot=(0, 20, 35 + index * 50))
        S.rotate_asset_z(-5)
        return {'direction': (0.35, -0.9, 0.85), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cube('Board', (2.05, 1.35, 0.075), (0, 0, 0.038), S.wood('BoardWood', '#B78E63', '#8F6846', rough=0.55), bevel=0.045)
        make_berry('DetailWhole1', -0.62, 0.26, 0.08, scale=1.08, rot=(18, 0, 25))
        make_berry('DetailWhole2', 0.56, 0.28, 0.08, scale=1.0, rot=(-15, 12, 90))
        # Halved freeze-dried strawberry cross-sections.
        for index, (x_value, y_value, rot_value) in enumerate(((-0.08, -0.25, 18), (0.46, -0.32, -25))):
            S.cylinder(f'HalfRind_{index}', 0.2, 0.07, (x_value, y_value, 0.12), berry, rot=(90, 0, rot_value), bevel=0.02)
            S.cylinder(f'HalfInner_{index}', 0.16, 0.076, (x_value, y_value, 0.12), inner, rot=(90, 0, rot_value), bevel=0.015)
            S.sphere(f'HalfCore_{index}', 0.045, (x_value + 0.01, y_value - 0.045, 0.12), S.matte('HalfCore', '#F7DDD2', roughness=0.8), scale=(1.0, 0.5, 1.0))
        for index in range(7):
            angle = index * 2.1
            S.sphere(f'Crumb_{index}', 0.035, (math.cos(angle) * 0.78, math.sin(angle) * 0.48, 0.085), berry, scale=(1.0, 0.8, 0.6))
        S.rotate_asset_z(5)
        return {'direction': (0.26, -0.75, 0.9), 'lens': 66.0, 'zoom': 0.86, 'margin': 0.9}


def build_127(variant):
    walnut = S.matte('WalnutKernel', '#A9784B', roughness=0.62, bump={'scale': 55.0, 'strength': 0.35, 'detail': 4.0, 'distance': 0.025})
    walnut_light = S.matte('WalnutLight', '#BE8E5E', roughness=0.62, bump={'scale': 55.0, 'strength': 0.32, 'detail': 4.0, 'distance': 0.02})
    wood_bowl = S.wood('WalnutBowl', '#B0875E', '#7F5B3E', rough=0.52)
    cloth = S.fabric('WalnutCloth', '#EFE5D3', scale=120.0, strength=0.3)

    def kernel(prefix, x, y, z, scale=1.0, rot=(0, 0, 0)):
        before = S.snapshot_objects()
        S.sphere(f'{prefix}TopLobe', 0.2, (-0.06, 0, 0.15), walnut, scale=(1.05, 0.82, 0.72), segments=32, rings=20)
        S.sphere(f'{prefix}BottomLobe', 0.17, (0.1, 0.02, 0.14), walnut_light, scale=(1.0, 0.8, 0.7), segments=32, rings=20)
        S.tube(f'{prefix}Groove', [(-0.2, -0.02, 0.24), (-0.05, 0.03, 0.27), (0.12, 0.0, 0.24), (0.23, -0.02, 0.2)], 0.025, S.matte('WalnutGroove', '#7E5638', roughness=0.75))
        S.transform_since(before, loc=(x, y, z), rot=rot)

    if variant == 1:
        S.cube('Cloth', (2.5, 1.7, 0.025), (0, 0, 0.013), cloth, rot=(0, 0, 5), bevel=0.015)
        bowl_profile = [
            (0.0, 0.0), (0.4, 0.0), (0.46, 0.03), (0.72, 0.26), (0.83, 0.48),
            (0.8, 0.52), (0.74, 0.44), (0.58, 0.22), (0.4, 0.1), (0.0, 0.09),
        ]
        S.lathe('WalnutBowl', bowl_profile, wood_bowl)
        positions = [
            (-0.32, 0.1, 0.24, 0.86, (0, 0, 20)), (0.0, 0.22, 0.25, 0.9, (12, 0, 75)),
            (0.3, 0.08, 0.25, 0.85, (0, 15, 140)), (-0.15, -0.14, 0.28, 0.86, (10, -12, 40)),
            (0.18, -0.14, 0.28, 0.82, (-10, 8, 110)), (0.0, 0.02, 0.4, 0.8, (15, 0, 55)),
            (-0.38, -0.1, 0.24, 0.76, (-12, 10, 95)), (0.36, 0.28, 0.29, 0.78, (15, 8, 15)),
            (0.05, 0.36, 0.32, 0.78, (-10, -5, 130)), (-0.2, 0.3, 0.31, 0.75, (12, 10, 65)),
        ]
        for index, (x_value, y_value, z_value, scale_value, rot_value) in enumerate(positions):
            kernel(f'Kernel{index}', x_value, y_value, z_value, scale=scale_value, rot=rot_value)
        for index, (x_value, y_value) in enumerate(((-0.9, -0.48), (0.88, -0.52), (0.98, 0.3))):
            kernel(f'LooseKernel{index}', x_value, y_value, 0.03, scale=0.8, rot=(0, 12, 35 + index * 55))
        S.rotate_asset_z(-4)
        return {'direction': (0.35, -0.9, 0.85), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cube('SpoonHandle', (1.5, 0.22, 0.08), (0.3, 0.1, 0.08), wood_bowl, rot=(0, 0, -12), bevel=0.04)
        S.sphere('SpoonBowl', 0.38, (-0.48, -0.05, 0.14), wood_bowl, scale=(1.3, 0.9, 0.36))
        S.cube('BoardDetail', (2.0, 1.3, 0.07), (0, 0, 0.035), S.wood('BoardDetailWood', '#AD845B', '#805D40', rough=0.55), rot=(0, 0, -4), bevel=0.04)
        for index, (x_value, y_value, rot_value) in enumerate(((-0.58, -0.1, 10), (-0.36, 0.18, 45), (-0.7, 0.24, 75), (0.38, 0.1, 20), (0.64, -0.18, 120))):
            kernel(f'DetailKernel{index}', x_value, y_value, 0.11, scale=0.92, rot=(8, 10, rot_value))
        # Cracked kernel showing pale interior.
        S.sphere('CrackedHalfInner', 0.15, (0.1, -0.2, 0.17), S.matte('WalnutInner', '#E0C49A', roughness=0.78), scale=(1.0, 0.65, 0.45))
        S.sphere('CrackedHalfShell', 0.16, (0.18, -0.16, 0.16), walnut, scale=(1.0, 0.62, 0.5))
        S.rotate_asset_z(5)
        return {'direction': (0.26, -0.78, 0.9), 'lens': 66.0, 'zoom': 0.86, 'margin': 0.9}


def build_128(variant):
    sage = S.matte('TeaTinSage', '#7C9781', roughness=0.38, coat=0.22)
    sage_dark = S.matte('TeaTinLid', '#6C8672', roughness=0.4, coat=0.2)
    cream = S.paper('TeaTinLabel', '#F2E8D4', scale=45.0, strength=0.18)
    gold = S.metal('TeaTinGold', '#C79C59', roughness=0.26)
    cup_mat = S.ceramic('TeaCupCream', '#EFE6D6', roughness=0.24, coat=0.4, speckle=True)
    tea = S.liquid('JasmineTea', '#D8C27A', roughness=0.07, transmission=0.65)
    petal = S.matte('JasminePetal', '#FBF7EC', roughness=0.68)
    pollen = S.matte('JasminePollen', '#E8CA67', roughness=0.65)
    leaf = S.matte('TeaLeaf', '#5D7453', roughness=0.75, bump={'scale': 45.0, 'strength': 0.3, 'detail': 2.0, 'distance': 0.015})
    wood_spoon = S.wood('TeaScoopWood', '#B68B5E', '#8B6544', rough=0.52)

    def jasmine(prefix, center, radius=0.09, normal_rot=(0, 0, 0)):
        before = S.snapshot_objects()
        for index in range(5):
            angle = index * 2.0 * math.pi / 5.0
            S.sphere(f'{prefix}Petal_{index}', radius * 0.48, (math.cos(angle) * radius * 0.55, math.sin(angle) * radius * 0.55, 0), petal, scale=(1.15, 0.7, 0.25), rot=(0, 0, math.degrees(angle)))
        S.sphere(f'{prefix}Center', radius * 0.24, (0, 0, 0.015), pollen, scale=(1.0, 1.0, 0.4))
        S.transform_since(before, loc=center, rot=normal_rot)

    if variant == 1:
        tin_profile = [
            (0.0, 0.0), (0.42, 0.0), (0.47, 0.035), (0.47, 1.18), (0.445, 1.27),
            (0.38, 1.31), (0.38, 1.43), (0.355, 1.47), (0.0, 1.47),
        ]
        S.lathe('TeaTin', tin_profile, sage)
        S.torus('TinGoldRing', 0.462, 0.018, (0, 0, 1.23), gold, major_segments=64, minor_segments=10)
        S.torus('TinLidLine', 0.378, 0.015, (0, 0, 1.32), sage_dark, major_segments=64, minor_segments=10)
        S.cylinder('TeaLabelBand', 0.476, 0.5, (0, 0, 0.6), cream, bevel=0.01)
        jasmine('TinFlower1', (0, -0.489, 0.68), radius=0.12, normal_rot=(90, 0, 0))
        jasmine('TinFlower2', (-0.12, -0.482, 0.52), radius=0.087, normal_rot=(90, 0, 20))
        jasmine('TinFlower3', (0.13, -0.482, 0.5), radius=0.075, normal_rot=(90, 0, -15))
        # Small cup of tea beside the tin.
        cup_profile = [
            (0.0, 0.0), (0.24, 0.0), (0.28, 0.025), (0.32, 0.1), (0.36, 0.42),
            (0.365, 0.52), (0.34, 0.54), (0.31, 0.49), (0.29, 0.12), (0.0, 0.08),
        ]
        S.lathe('TeaCup', cup_profile, cup_mat)
        S.cylinder('TeaSurface', 0.305, 0.015, (0.95, -0.5, 0.45), tea, bevel=0.004)
        jasmine('CupFlower', (1.02, -0.48, 0.465), radius=0.075, normal_rot=(0, 0, 10))
        S.rotate_asset_z(-5)
        return {'direction': (0.5, -1.0, 0.55), 'lens': 66.0, 'margin': 0.86}
    else:
        cup_profile = [
            (0.0, 0.0), (0.36, 0.0), (0.42, 0.035), (0.48, 0.14), (0.55, 0.68),
            (0.555, 0.84), (0.525, 0.87), (0.48, 0.82), (0.44, 0.18), (0.0, 0.12),
        ]
        S.lathe('TeaCupDetail', cup_profile, cup_mat)
        S.cylinder('TeaSurfaceDetail', 0.475, 0.02, (0, 0, 0.72), tea, bevel=0.004)
        jasmine('FloatFlower1', (-0.18, -0.12, 0.74), radius=0.13, normal_rot=(0, 0, 15))
        jasmine('FloatFlower2', (0.2, 0.1, 0.74), radius=0.1, normal_rot=(0, 0, -30))
        S.cylinder('WoodScoop', 0.22, 0.95, (0.85, 0.25, 0.16), wood_spoon, rot=(0, 90, 24), bevel=0.04)
        S.sphere('ScoopBowl', 0.3, (0.32, -0.02, 0.14), wood_spoon, scale=(1.2, 0.86, 0.34))
        for index in range(11):
            angle = index * 1.9
            x_value = 0.32 + math.cos(angle) * 0.2
            y_value = -0.02 + math.sin(angle) * 0.15
            S.sphere(f'TeaLeaf_{index}', 0.07, (x_value, y_value, 0.22 + (index % 3) * 0.025), leaf, scale=(1.3, 0.55, 0.28), rot=(0, 10, index * 31))
        jasmine('ScoopFlower', (0.18, 0.15, 0.24), radius=0.085, normal_rot=(0, 0, 40))
        S.rotate_asset_z(-5)
        return {'direction': (0.28, -0.85, 0.82), 'lens': 66.0, 'zoom': 0.84, 'margin': 0.9}


def build_129(variant):
    cookie = S.matte('OatCookie', '#C89254', roughness=0.82, bump={'scale': 48.0, 'strength': 0.42, 'detail': 4.0, 'distance': 0.025})
    cookie_dark = S.matte('OatCookieEdge', '#AD7940', roughness=0.85, bump={'scale': 48.0, 'strength': 0.35, 'detail': 3.0, 'distance': 0.02})
    oat = S.matte('OatFlake', '#E7D4AC', roughness=0.8)
    plate = S.ceramic('CookiePlate', '#F0E6D6', roughness=0.25, coat=0.4)
    board = S.wood('CookieBoard', '#B48A5E', '#8B6543', rough=0.55)
    crumb = S.matte('CookieCrumb', '#D2A56A', roughness=0.85)

    def add_oats(prefix, radius, z_value, count=12, start_angle=0.0):
        for index in range(count):
            angle = start_angle + index * 2.3
            dist = radius * (0.25 + 0.52 * ((index * 37) % 11) / 10.0)
            S.sphere(
                f'{prefix}Oat_{index}',
                0.048,
                (math.cos(angle) * dist, math.sin(angle) * dist, z_value),
                oat,
                scale=(1.35, 0.62, 0.26),
                rot=(0, 0, index * 43),
            )

    if variant == 1:
        plate_profile = [
            (0.0, 0.0), (0.4, 0.0), (0.48, 0.03), (0.7, 0.1), (0.8, 0.2),
            (0.78, 0.24), (0.7, 0.17), (0.48, 0.08), (0.35, 0.07), (0.0, 0.07),
        ]
        S.lathe('CookiePlate', plate_profile, plate)
        stack = [(-0.02, 0.02, 0.18, 0.0), (0.03, -0.01, 0.31, 14.0), (-0.01, 0.02, 0.44, -9.0), (0.02, 0.0, 0.57, 7.0)]
        for index, (x_value, y_value, z_value, angle) in enumerate(stack):
            S.cylinder(f'Cookie_{index}', 0.45, 0.135, (x_value, y_value, z_value), cookie if index % 2 == 0 else cookie_dark, rot=(0, 0, angle), vertices=56, bevel=0.055)
        add_oats('StackTop', 0.34, 0.65, count=14)
        S.cylinder('CookieLeaning', 0.43, 0.13, (0.62, -0.34, 0.27), cookie, rot=(72, 0, 28), vertices=56, bevel=0.05)
        for index in range(5):
            S.sphere(f'Crumb_{index}', 0.035, (-0.78 + index * 0.08, -0.45 + (index % 2) * 0.1, 0.04), crumb, scale=(1.0, 0.7, 0.5))
        S.rotate_asset_z(-7)
        return {'direction': (0.42, -0.95, 0.82), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cube('Board', (2.1, 1.4, 0.075), (0, 0, 0.038), board, bevel=0.045)
        half_outline = [
            (-0.42, 0.0), (-0.36, 0.16), (-0.24, 0.28), (-0.08, 0.38), (0.1, 0.36),
            (0.25, 0.24), (0.38, 0.1), (0.42, -0.04), (0.33, -0.12), (0.2, -0.08),
            (0.08, -0.3), (-0.08, -0.36), (-0.22, -0.25), (-0.33, -0.12),
        ]
        S.poly_extrude('BrokenHalfA', half_outline, 0.15, (-0.42, 0.06, 0.17), cookie, rot=(0, 0, 18), bevel=0.045)
        S.poly_extrude('BrokenHalfB', half_outline, 0.15, (0.42, -0.16, 0.17), cookie, rot=(0, 0, 205), bevel=0.045)
        add_oats('HalfA', 0.3, 0.255, count=8, start_angle=0.5)
        S.cylinder('WholeBehind', 0.42, 0.13, (0.0, 0.43, 0.19), cookie_dark, rot=(0, 0, 10), vertices=56, bevel=0.05)
        add_oats('WholeTop', 0.3, 0.26, count=10, start_angle=1.2)
        for index in range(10):
            angle = index * 2.0
            S.sphere(f'Crumb_{index}', 0.035, (math.cos(angle) * 0.55, -0.28 + math.sin(angle) * 0.32, 0.12), crumb, scale=(1.2, 0.8, 0.55))
        S.rotate_asset_z(4)
        return {'direction': (0.32, -0.86, 0.88), 'lens': 66.0, 'zoom': 0.86, 'margin': 0.9}


def build_130(variant):
    glass = S.glass('TremellaGlass', '#EEF4F0', roughness=0.04, transmission=0.94, ior=1.45)
    soup = S.liquid('TremellaSoup', '#E1C28B', roughness=0.16, transmission=0.32)
    tremella = S.matte('TremellaPiece', '#F5EEE0', roughness=0.28, bump={'scale': 30.0, 'strength': 0.2, 'detail': 2.0, 'distance': 0.02})
    goji = S.matte('GojiBerry', '#D65B3C', roughness=0.45, bump={'scale': 50.0, 'strength': 0.12, 'detail': 2.0, 'distance': 0.01})
    date = S.matte('RedDate', '#873B31', roughness=0.48, bump={'scale': 45.0, 'strength': 0.18, 'detail': 2.0, 'distance': 0.015})
    ceramic = S.ceramic('TremellaCeramic', '#EFE4D4', roughness=0.24, coat=0.4, speckle=True)
    lid_knob = S.matte('LidKnob', '#B66552', roughness=0.35, coat=0.2)

    def soup_pieces(prefix, z_base, cx=0.0, cy=0.0, spread=0.34, count=10):
        for index in range(count):
            angle = index * 2.37
            radius = spread * (0.2 + 0.65 * ((index * 29) % 13) / 12.0)
            x_value = cx + math.cos(angle) * radius
            y_value = cy + math.sin(angle) * radius * 0.82
            S.torus(
                f'{prefix}Tremella_{index}',
                0.09 + (index % 3) * 0.025,
                0.045,
                (x_value, y_value, z_base + (index % 3) * 0.025),
                tremella,
                rot=((index * 17) % 40, (index * 23) % 35, index * 31),
                scale=(1.1, 0.85, 0.58),
                major_segments=32,
                minor_segments=10,
            )
        for index in range(6):
            angle = index * 1.8 + 0.4
            radius = spread * 0.85
            S.sphere(f'{prefix}Goji_{index}', 0.07, (cx + math.cos(angle) * radius, cy + math.sin(angle) * radius * 0.8, z_base + 0.07), goji, scale=(1.35, 0.78, 0.7), rot=(0, 0, index * 40))
        for index in range(2):
            angle = index * 2.9 + 1.3
            S.sphere(f'{prefix}Date_{index}', 0.12, (cx + math.cos(angle) * spread * 0.5, cy + math.sin(angle) * spread * 0.45, z_base + 0.075), date, scale=(1.6, 0.85, 0.72), rot=(0, 0, 20 + index * 70))

    if variant == 1:
        bowl_profile = [
            (0.0, 0.0), (0.38, 0.0), (0.48, 0.045), (0.72, 0.22), (0.9, 0.48),
            (0.92, 0.58), (0.87, 0.6), (0.81, 0.48), (0.62, 0.22), (0.44, 0.11), (0.0, 0.1),
        ]
        S.lathe('TremellaBowlCover', bowl_profile, ceramic)
        S.torus('TremellaBowlRim', 0.895, 0.025, (0, 0, 0.58), lid_knob, major_segments=64, minor_segments=12)
        S.lathe('SoupFill', [(0.0, 0.12), (0.44, 0.12), (0.74, 0.32), (0.8, 0.5), (0.0, 0.5)], soup)
        soup_pieces('Jar', 0.51, 0.0, 0.0, spread=0.46, count=12)
        # Ceramic lid resting beside the bowl.
        S.cylinder('LidBase', 0.5, 0.085, (1.12, -0.26, 0.043), ceramic, bevel=0.025)
        S.sphere('LidKnob', 0.11, (1.12, -0.26, 0.11), lid_knob, scale=(1.0, 1.0, 0.55))
        S.rotate_asset_z(-6)
        return {'direction': (0.42, -0.95, 0.78), 'lens': 66.0, 'margin': 0.86}
    else:
        bowl_profile = [
            (0.0, 0.0), (0.35, 0.0), (0.44, 0.04), (0.64, 0.2), (0.78, 0.42),
            (0.8, 0.5), (0.75, 0.51), (0.69, 0.4), (0.52, 0.19), (0.38, 0.1), (0.0, 0.09),
        ]
        S.lathe('TremellaBowl', bowl_profile, ceramic)
        S.lathe('SoupDetailFill', [(0.0, 0.11), (0.4, 0.11), (0.65, 0.3), (0.69, 0.42), (0.0, 0.42)], soup)
        soup_pieces('Bowl', 0.43, 0.0, 0.0, spread=0.42, count=10)
        # Ceramic spoon lifting a translucent tremella ribbon and a goji berry.
        S.sphere('SpoonHead', 0.27, (0.3, 0.08, 0.68), ceramic, scale=(1.25, 0.8, 0.36), rot=(0, 0, -25))
        S.tube('SpoonHandle', [(0.55, 0.16, 0.69), (0.82, 0.28, 0.76), (1.12, 0.4, 0.85), (1.34, 0.48, 0.93)], 0.055, ceramic, closed_caps=True)
        S.torus('LiftedTremella', 0.15, 0.055, (0.32, 0.08, 0.83), tremella, rot=(25, 10, 20), scale=(1.2, 0.85, 0.55), major_segments=32, minor_segments=10)
        S.sphere('LiftedGoji', 0.07, (0.54, 0.13, 0.77), goji, scale=(1.3, 0.8, 0.75))
        S.rotate_asset_z(6)
        return {'direction': (0.36, -0.86, 0.86), 'lens': 66.0, 'zoom': 0.84, 'margin': 0.9}


BUILDERS = {
    125: build_125,
    126: build_126,
    127: build_127,
    128: build_128,
    129: build_129,
    130: build_130,
}
