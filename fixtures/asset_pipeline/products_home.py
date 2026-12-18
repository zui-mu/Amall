import math

import studio as S


def build_119(variant):
    ceramic = S.ceramic('MugCreamCeramic', '#EFE5D4', roughness=0.22, coat=0.45, speckle=True)
    coffee = S.liquid('MugCoffee', '#4A2C1B', roughness=0.12, transmission=0.08)

    profile = [
        (0.0, 0.0), (0.42, 0.0), (0.48, 0.035), (0.52, 0.14), (0.56, 0.82),
        (0.575, 0.98), (0.555, 1.02), (0.52, 1.01), (0.50, 0.94),
        (0.47, 0.24), (0.38, 0.14), (0.0, 0.14),
    ]
    S.lathe('MugBody', profile, ceramic)
    handle_points = [
        (0.52, 0, 0.84), (0.76, 0, 0.84), (0.94, 0, 0.7),
        (0.92, 0, 0.48), (0.74, 0, 0.32), (0.5, 0, 0.27),
    ]
    S.tube('MugHandle', handle_points, 0.072, ceramic, closed_caps=True)

    if variant == 1:
        S.rotate_asset_z(-8)
        return {'direction': (0.58, -1.0, 0.62), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cylinder('CoffeeSurface', 0.495, 0.018, (0, 0, 0.79), coffee, bevel=0.004)
        S.torus('CremaSwirl', 0.19, 0.008, (0.08, 0.02, 0.805), S.matte('Crema', '#C79B72', roughness=0.45), scale=(1.0, 0.7, 1.0), major_segments=40, minor_segments=8)
        S.rotate_asset_z(8)
        return {'direction': (0.72, -0.88, 0.58), 'lens': 66.0, 'zoom': 0.68, 'target': (0.18, 0.0, 0.76), 'margin': 0.9}


def build_120(variant):
    amber = S.glass('CandleAmberGlass', '#C07A42', roughness=0.07, transmission=0.78, ior=1.45)
    wax = S.matte('CandleWax', '#EFE1C9', roughness=0.56, bump={'scale': 40.0, 'strength': 0.06, 'detail': 2.0, 'distance': 0.01})
    wax_melted = S.gloss('CandleMeltedWax', '#E3D2B6', roughness=0.35, coat=0.2)
    wick = S.matte('CandleWick', '#302A25', roughness=0.9)
    lid_wood = S.wood('CandleLidWood', '#B58B5F', '#8B6342', rough=0.55)
    label = S.paper('CandleLabel', '#F3E8D4')
    flame_outer = S.emit('CandleFlameOuter', '#FF9B3D', strength=7.0)
    flame_inner = S.emit('CandleFlameInner', '#FFE6A6', strength=12.0)

    jar_profile = [
        (0.0, 0.0), (0.4, 0.0), (0.45, 0.045), (0.475, 0.58), (0.46, 0.68),
        (0.47, 0.72), (0.445, 0.745), (0.41, 0.7), (0.40, 0.09), (0.0, 0.09),
    ]
    S.lathe('CandleJar', jar_profile, amber)
    S.cylinder('CandleWaxFill', 0.385, 0.59, (0, 0, 0.385), wax, bevel=0.02)
    S.cube('CandleLabel', (0.34, 0.016, 0.24), (0, -0.469, 0.37), label, bevel=0.015)
    S.torus('CandleLabelBorder', 0.078, 0.008, (0, -0.482, 0.37), S.matte if False else S.matte('LabelInk', '#A57951', roughness=0.7), rot=(90, 0, 0), major_segments=32, minor_segments=8)

    if variant == 1:
        S.cylinder('CandleWick', 0.016, 0.13, (0, 0, 0.74), wick, bevel=0.004)
        S.cylinder('WoodLid', 0.44, 0.075, (0.93, -0.12, 0.0375), lid_wood, bevel=0.02)
        S.cylinder('LidBrassRing', 0.09, 0.02, (0.93, -0.12, 0.08), S.metal('LidBrass', '#C39455', roughness=0.28), bevel=0.005)
        S.rotate_asset_z(-7)
        return {'direction': (0.5, -1.0, 0.65), 'lens': 66.0, 'margin': 0.85}
    else:
        S.cylinder('MeltedPool', 0.34, 0.025, (0, 0, 0.69), wax_melted, bevel=0.01)
        S.cylinder('CandleWick', 0.016, 0.15, (0, 0, 0.75), wick, bevel=0.004)
        S.sphere('FlameOuter', 1.0, (0, 0, 0.93), flame_outer, scale=(0.055, 0.055, 0.15), segments=32, rings=16)
        S.sphere('FlameInner', 1.0, (0, 0, 0.9), flame_inner, scale=(0.028, 0.028, 0.085), segments=24, rings=12)
        # Warm glow on wax and glass from the flame.
        light_data = S.bpy.data.lights.new('FlameLight', 'POINT')
        light_data.energy = 18
        light_data.color = (1.0, 0.62, 0.3)
        light_data.shadow_soft_size = 0.12
        light_obj = S.bpy.data.objects.new('FlameLight', light_data)
        S.bpy.context.scene.collection.objects.link(light_obj)
        light_obj.location = (0, 0, 0.92)
        S.rotate_asset_z(8)
        return {'direction': (0.38, -0.9, 0.72), 'lens': 66.0, 'zoom': 0.65, 'target': (0.0, 0.0, 0.74), 'margin': 0.88}


def build_121(variant):
    linen = S.fabric('CushionLinen', '#B78259', scale=135.0, strength=0.42, sheen=0.35)
    linen_seam = S.fabric('CushionPiping', '#9E6C47', scale=135.0, strength=0.4)
    zipper = S.matte('CushionZipper', '#6F523E', roughness=0.62)
    metal = S.metal('CushionZipperMetal', '#C4B79F', roughness=0.25)

    def cushion(detail=False):
        before = S.snapshot_objects()
        S.cube('CushionBody', (1.5, 0.42, 1.5), (0, 0, 0), linen, bevel=0.38)
        S.cube('CushionZipTape', (1.1, 0.045, 0.035), (0, -0.19, -0.61), zipper, bevel=0.012)
        S.cube('CushionZipPull', (0.08, 0.05, 0.16), (0.32, -0.22, -0.61), metal, bevel=0.02)
        if detail:
            for index in range(19):
                x_value = -0.5 + index * 0.055
                S.cube(f'CushionTooth_{index}', (0.025, 0.02, 0.03), (x_value, -0.235, -0.61), metal, bevel=0.005)
        S.transform_since(before, loc=(0, 0, 0.84), rot=(-10, 0, 7))

    if variant == 1:
        cushion(False)
        return {'direction': (0.5, -1.0, 0.45), 'lens': 66.0, 'margin': 0.86}
    else:
        cushion(True)
        return {'direction': (0.48, -1.0, 0.35), 'lens': 66.0, 'zoom': 0.52, 'target': (0.36, -0.26, 0.18), 'margin': 0.92}


def build_122(variant):
    walnut = S.wood('LampWalnut', '#B68B60', '#8D6544', rough=0.5)
    brass = S.metal('LampBrass', '#C99B56', roughness=0.22)
    globe = S.gloss('LampGlobe', '#F4D9A9', roughness=0.28, coat=0.2, emission='#FFD494', emission_strength=2.6)
    knob = S.gloss('LampSwitch', '#A64C3C', roughness=0.38, coat=0.25)

    def lamp(detail=False):
        S.cylinder('LampBase', 0.46, 0.085, (0, 0, 0.043), walnut, bevel=0.03)
        S.cylinder('BaseCollar', 0.17, 0.045, (0, 0, 0.105), brass, bevel=0.012)
        S.rod('LampStem', (0, 0, 0.1), (0, 0, 1.18), 0.033, brass, vertices=24, bevel=0.008)
        S.tube('LampNeck', [(0, 0, 1.16), (0.04, 0, 1.29), (0.18, 0, 1.38), (0.35, 0, 1.38), (0.44, 0, 1.32)], 0.034, brass, closed_caps=True)
        S.cylinder('GlobeSocket', 0.115, 0.15, (0.47, 0, 1.37), brass, bevel=0.025)
        S.sphere('LampGlobe', 0.27, (0.47, 0, 1.14), globe, segments=64, rings=32)
        S.cylinder('GlobeFinial', 0.055, 0.08, (0.47, 0, 1.48), brass, bevel=0.018)
        S.cylinder('LampSwitch', 0.07, 0.04, (0.24, -0.12, 0.097), knob, bevel=0.012)
        S.cylinder('SwitchCap', 0.028, 0.035, (0.24, -0.12, 0.12), brass, bevel=0.008)
        if detail:
            S.torus('CollarRidge', 0.12, 0.012, (0.47, 0, 1.385), brass, scale=(1.0, 1.0, 0.8), major_segments=40, minor_segments=10)
        light_data = S.bpy.data.lights.new('GlobeLight', 'POINT')
        light_data.energy = 32 if not detail else 42
        light_data.color = (1.0, 0.72, 0.45)
        light_data.shadow_soft_size = 0.25
        light_obj = S.bpy.data.objects.new('GlobeLight', light_data)
        S.bpy.context.scene.collection.objects.link(light_obj)
        light_obj.location = (0.47, -0.18, 1.08)

    if variant == 1:
        lamp(False)
        S.rotate_asset_z(-6)
        return {'direction': (0.55, -1.0, 0.45), 'lens': 66.0, 'margin': 0.86}
    else:
        lamp(True)
        S.rotate_asset_z(4)
        return {'direction': (0.68, -1.0, 0.32), 'lens': 66.0, 'zoom': 0.55, 'target': (0.4, 0.0, 1.22), 'margin': 0.92}


def build_123(variant):
    linen = S.fabric('BasketLinen', '#D7C0A0', scale=125.0, strength=0.44, sheen=0.4)
    linen_dark = S.fabric('BasketRim', '#BFA47F', scale=110.0, strength=0.42, sheen=0.35)
    throw = S.fabric('BasketThrow', '#EFE5D4', scale=140.0, strength=0.32)

    basket_profile = [
        (0.0, 0.0), (0.62, 0.0), (0.68, 0.035), (0.78, 0.86), (0.815, 0.96),
        (0.795, 1.0), (0.745, 0.955), (0.71, 0.88), (0.62, 0.13), (0.52, 0.085), (0.0, 0.085),
    ]
    S.lathe('BasketBody', basket_profile, linen)
    S.torus('BasketRolledRim', 0.785, 0.062, (0, 0, 0.945), linen_dark, major_segments=64, minor_segments=16)
    handle_left = [
        (-0.75, -0.2, 0.86), (-0.86, -0.22, 0.99), (-0.94, 0.0, 1.07),
        (-0.86, 0.22, 0.99), (-0.75, 0.2, 0.86),
    ]
    handle_right = [(-x, y, z) for x, y, z in handle_left]
    S.tube('BasketHandleL', handle_left, 0.048, linen_dark, closed_caps=True)
    S.tube('BasketHandleR', handle_right, 0.048, linen_dark, closed_caps=True)
    if variant == 1:
        S.cube('FoldedThrow', (0.78, 0.48, 0.28), (0.02, 0.02, 0.93), throw, rot=(0, 0, -6), bevel=0.12)
        S.cube('ThrowSecondFold', (0.55, 0.34, 0.17), (-0.08, 0.0, 1.08), throw, rot=(0, 0, 13), bevel=0.08)
        S.rotate_asset_z(-7)
        return {'direction': (0.48, -1.0, 0.58), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cube('ThrowEdge', (0.55, 0.34, 0.15), (0.1, 0.02, 0.94), throw, rot=(0, 0, 9), bevel=0.08)
        S.rotate_asset_z(6)
        return {'direction': (0.92, -0.72, 0.52), 'lens': 66.0, 'zoom': 0.6, 'target': (0.78, 0.0, 0.92), 'margin': 0.92}


def build_124(variant):
    glass = S.glass('PitcherGlass', '#FFFFFF', roughness=0.015, transmission=1.0, ior=1.45)
    water = S.liquid('PitcherWater', '#E7F1EE', roughness=0.025, transmission=0.92)
    lemon_rind = S.matte('LemonRind', '#E6BD4D', roughness=0.48)
    lemon_pith = S.matte('LemonPith', '#F4E8B8', roughness=0.55)
    lemon_flesh = S.matte('LemonFlesh', '#EED779', roughness=0.48)
    mint = S.matte('MintLeaf', '#6D8C68', roughness=0.62)

    pitcher_profile = [
        (0.0, 0.0), (0.34, 0.0), (0.43, 0.065), (0.47, 0.22), (0.46, 0.9),
        (0.425, 1.26), (0.405, 1.48), (0.405, 1.62), (0.435, 1.68), (0.41, 1.7),
        (0.375, 1.64), (0.38, 1.5), (0.4, 1.26), (0.42, 0.9), (0.43, 0.22),
        (0.40, 0.105), (0.0, 0.105),
    ]
    S.lathe('PitcherBody', pitcher_profile, glass)
    water_profile = [(0.0, 0.105), (0.395, 0.105), (0.415, 0.25), (0.425, 0.92), (0.41, 0.99), (0.0, 0.99)]
    S.lathe('PitcherWater', water_profile, water)
    handle_points = [
        (0.36, 0, 1.36), (0.63, 0, 1.3), (0.86, 0, 1.06), (0.88, 0, 0.68),
        (0.68, 0, 0.44), (0.4, 0, 0.38),
    ]
    S.tube('PitcherHandle', handle_points, 0.055, glass, closed_caps=True)
    spout_points = [(-0.24, 0, 1.57), (-0.34, 0, 1.64), (-0.45, 0, 1.7)]
    S.tube('PitcherSpout', spout_points, 0.055, glass, closed_caps=True)
    # Two lemon slices floating near the water surface.
    for index, (x_value, y_value, angle) in enumerate(((0.13, -0.12, 14), (-0.18, 0.1, -20))):
        S.cylinder(f'LemonRind_{index}', 0.19, 0.045, (x_value, y_value, 1.0), lemon_rind, rot=(0, 0, angle), bevel=0.012)
        S.cylinder(f'LemonPith_{index}', 0.155, 0.05, (x_value, y_value, 1.0), lemon_pith, rot=(0, 0, angle), bevel=0.008)
        S.cylinder(f'LemonFlesh_{index}', 0.132, 0.054, (x_value, y_value, 1.0), lemon_flesh, rot=(0, 0, angle), bevel=0.006)
    S.sphere('MintLeaf1', 0.1, (-0.02, 0.22, 1.01), mint, scale=(1.1, 0.55, 0.16), rot=(0, 0, 25))
    S.sphere('MintLeaf2', 0.085, (0.07, 0.26, 1.015), mint, scale=(1.0, 0.5, 0.15), rot=(0, 0, -28))

    if variant == 1:
        S.rotate_asset_z(-6)
        return {'direction': (0.55, -1.0, 0.55), 'lens': 66.0, 'margin': 0.85}
    else:
        S.rotate_asset_z(-4)
        return {'direction': (0.46, -0.86, 0.78), 'lens': 66.0, 'zoom': 0.56, 'target': (0.02, 0.0, 1.38), 'margin': 0.9}


BUILDERS = {
    119: build_119,
    120: build_120,
    121: build_121,
    122: build_122,
    123: build_123,
    124: build_124,
}
