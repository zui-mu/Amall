import math

import studio as S


def build_113(variant):
    cotton = S.fabric('TeeCotton', '#F1E8DA', scale=130.0, strength=0.28)
    rib = S.fabric('TeeRib', '#E4D8C5', scale=150.0, strength=0.36)
    seam = S.matte('TeeSeam', '#D2C4AF', roughness=0.82)

    outline = [
        (-0.26, 1.12), (-0.62, 1.12), (-1.16, 0.76), (-1.32, 0.26), (-1.02, 0.14),
        (-0.76, 0.56), (-0.74, -1.22), (0.74, -1.22), (0.76, 0.56), (1.02, 0.14),
        (1.32, 0.26), (1.16, 0.76), (0.62, 1.12), (0.26, 1.12),
        (0.22, 0.98), (0.12, 0.88), (0.0, 0.85), (-0.12, 0.88), (-0.22, 0.98),
    ]
    S.poly_extrude('TeeBody', outline, 0.085, (0, 0, 0.046), cotton, bevel=0.065)
    S.cube('ChestPocket', (0.32, 0.36, 0.022), (0.32, 0.44, 0.095), rib, bevel=0.09)
    S.cube('ChestPocketStitch', (0.25, 0.03, 0.012), (0.32, 0.28, 0.11), seam, bevel=0.01)
    S.cube('HemBand', (1.38, 0.11, 0.04), (0, -1.15, 0.094), seam, bevel=0.018)
    S.cube('SleeveHemLeft', (0.38, 0.08, 0.035), (-1.22, 0.27, 0.096), seam, rot=(0, 0, 62), bevel=0.018)
    S.cube('SleeveHemRight', (0.38, 0.08, 0.035), (1.22, 0.27, 0.096), seam, rot=(0, 0, -62), bevel=0.018)
    collar_points = [
        (-0.26, 1.11, 0.1), (-0.22, 0.97, 0.105), (-0.11, 0.87, 0.108),
        (0.0, 0.84, 0.11), (0.11, 0.87, 0.108), (0.22, 0.97, 0.105), (0.26, 1.11, 0.1),
    ]
    S.tube('CollarRib', collar_points, 0.033, rib, closed_caps=True)

    if variant == 1:
        S.rotate_asset_z(-7)
        return {'direction': (0.18, -0.62, 1.0), 'lens': 66.0, 'margin': 0.93}
    else:
        S.rotate_asset_z(5)
        return {'direction': (0.3, -0.58, 1.0), 'lens': 66.0, 'zoom': 0.48, 'target': (0.16, 0.62, 0.1), 'margin': 0.92}


def build_114(variant):
    canvas = S.fabric('CanvasShoe', '#EFE5D3', scale=150.0, strength=0.32)
    canvas_dark = S.fabric('CanvasShoeTongue', '#DED1BC', scale=150.0, strength=0.34)
    rubber = S.matte('ShoeRubber', '#F4EFE4', roughness=0.55)
    foxing = S.matte('ShoeFoxing', '#B45B49', roughness=0.58)
    lace = S.fabric('ShoeLace', '#FBF5E8', scale=200.0, strength=0.25)
    eyelet = S.metal('ShoeEyelet', '#B7B4AB', roughness=0.26)
    interior = S.matte('ShoeInterior', '#665C50', roughness=0.85)

    if variant == 1:
        S.cube('Sole', (0.62, 1.78, 0.13), (0, 0, 0.095), rubber, bevel=0.07)
        S.cube('FoxingStripe', (0.635, 1.78, 0.035), (0, 0, 0.12), foxing, bevel=0.016)
        S.sphere('ToeCap', 0.3, (0, -0.64, 0.23), rubber, scale=(1.02, 1.22, 0.62))
        S.cube('Upper', (0.54, 1.16, 0.48), (0, 0.14, 0.38), canvas, bevel=0.17)
        S.torus('CollarPad', 0.27, 0.072, (0, 0.38, 0.62), canvas, scale=(0.9, 1.08, 0.72), major_segments=48, minor_segments=14)
        S.sphere('OpeningShadow', 0.22, (0, 0.38, 0.63), interior, scale=(0.84, 1.0, 0.24))
        S.cube('Tongue', (0.26, 0.5, 0.08), (0, -0.09, 0.67), canvas_dark, rot=(26, 0, 0), bevel=0.035)
        S.cube('HeelTab', (0.16, 0.045, 0.18), (0, 0.745, 0.55), foxing, bevel=0.03)
        for lace_index in range(4):
            y_value = -0.46 + lace_index * 0.12
            z_value = 0.61 + lace_index * 0.025
            S.tube(f'LaceA_{lace_index}', [(-0.23, y_value, z_value + 0.015), (0, y_value + 0.02, z_value + 0.075), (0.23, y_value + 0.05, z_value + 0.02)], 0.021, lace)
            S.tube(f'LaceB_{lace_index}', [(0.23, y_value, z_value + 0.035), (0, y_value + 0.02, z_value + 0.08), (-0.23, y_value + 0.05, z_value + 0.04)], 0.021, lace)
            for side_x in (-0.24, 0.24):
                S.torus(f'Eyelet_{lace_index}_{side_x}', 0.045, 0.012, (side_x, y_value + 0.03, z_value + 0.01), eyelet, rot=(90, 0, 0), major_segments=24, minor_segments=8)
        S.rotate_asset_z(-12)
        return {'direction': (0.72, -1.0, 0.64), 'lens': 66.0, 'margin': 0.86}
    else:
        S.cube('CanvasPanel', (1.05, 0.92, 0.16), (-0.08, 0.05, 0.095), canvas, rot=(0, 0, -8), bevel=0.09)
        S.cube('TongueDetail', (0.36, 0.95, 0.06), (-0.08, 0.05, 0.195), canvas_dark, rot=(0, 0, -8), bevel=0.045)
        S.sphere('ToeCapDetail', 0.32, (-0.66, 0.0, 0.18), rubber, scale=(0.72, 1.3, 0.58))
        S.cube('FoxingDetail', (0.18, 1.05, 0.06), (-0.88, 0.03, 0.12), foxing, rot=(0, 0, -8), bevel=0.025)
        for lace_index in range(3):
            y_value = -0.3 + lace_index * 0.28
            S.tube(f'LaceCrissA_{lace_index}', [(-0.4, y_value, 0.245), (-0.08, y_value + 0.1, 0.275), (0.24, y_value + 0.16, 0.24)], 0.032, lace)
            S.tube(f'LaceCrissB_{lace_index}', [(0.24, y_value, 0.26), (-0.08, y_value + 0.1, 0.28), (-0.4, y_value + 0.18, 0.25)], 0.032, lace)
            S.torus(f'EyeletDetailL_{lace_index}', 0.055, 0.015, (-0.42, y_value + 0.03, 0.235), eyelet, rot=(0, 0, 0), major_segments=24, minor_segments=8)
            S.torus(f'EyeletDetailR_{lace_index}', 0.055, 0.015, (0.26, y_value + 0.04, 0.235), eyelet, rot=(0, 0, 0), major_segments=24, minor_segments=8)
        return {'direction': (0.25, -0.62, 1.0), 'lens': 66.0, 'margin': 0.9, 'zoom': 0.9}


def build_115(variant):
    charcoal = S.fabric('BackpackNylon', '#3D444C', scale=165.0, strength=0.22, sheen=0.25)
    charcoal_light = S.fabric('BackpackPocket', '#444C55', scale=165.0, strength=0.22, sheen=0.25)
    charcoal_dark = S.fabric('BackpackTrim', '#2F353B', scale=165.0, strength=0.22, sheen=0.22)
    leather = S.matte('BackpackLeather', '#B08055', roughness=0.58, bump={'scale': 120.0, 'strength': 0.18, 'detail': 2.0, 'distance': 0.01})
    metal = S.metal('BackpackZipper', '#B9AE97', roughness=0.28)
    brass = S.metal('BackpackBrass', '#C79B56', roughness=0.25)

    def zipper_teeth(prefix, y_value, z_value, width, count=21):
        for index in range(count):
            x_value = -width / 2 + 0.08 + index * (width - 0.16) / (count - 1)
            S.cube(f'{prefix}_{index}', (0.045, 0.035, 0.028), (x_value, y_value, z_value), metal, bevel=0.008)

    def backpack(detail=False):
        S.cube('MainBody', (1.45, 0.78, 1.82), (0, 0.02, 0.98), charcoal, bevel=0.22)
        S.cube('TopLid', (1.34, 0.8, 0.42), (0, 0.02, 1.72), charcoal_dark, bevel=0.19)
        S.cube('FrontPocket', (1.02, 0.26, 0.82), (0, -0.45, 0.56), charcoal_light, bevel=0.14)
        S.cube('FrontPocketZipTape', (0.98, 0.05, 0.055), (0, -0.575, 0.93), charcoal_dark, bevel=0.022)
        zipper_teeth('PocketTooth', -0.607, 0.935, 0.88, 21)
        S.cube('ZipPullBase', (0.12, 0.075, 0.13), (0.27, -0.62, 0.905), leather, bevel=0.022)
        S.cube('ZipPullTab', (0.085, 0.045, 0.27), (0.30, -0.65, 0.76), leather, rot=(-8, 0, 0), bevel=0.02)
        S.cube('LeatherPatch', (0.34, 0.045, 0.17), (0.0, -0.58, 0.68), leather, bevel=0.025)
        S.cube('FrontStrap', (0.72, 0.05, 0.085), (0.0, -0.595, 0.34), leather, bevel=0.025)
        S.cube('StrapBuckle', (0.18, 0.07, 0.12), (0.16, -0.61, 0.34), brass, bevel=0.025)
        # top handle
        S.tube('TopHandle', [(-0.27, 0.04, 1.91), (-0.2, 0.04, 2.03), (0.0, 0.04, 2.08), (0.2, 0.04, 2.03), (0.27, 0.04, 1.91)], 0.055, charcoal_dark)
        # shoulder straps peeking behind
        S.tube('StrapLeft', [(-0.38, 0.34, 1.72), (-0.62, 0.46, 1.35), (-0.68, 0.46, 0.75), (-0.5, 0.42, 0.3)], 0.085, charcoal_dark)
        S.tube('StrapRight', [(0.38, 0.34, 1.72), (0.62, 0.46, 1.35), (0.68, 0.46, 0.75), (0.5, 0.42, 0.3)], 0.085, charcoal_dark)
        if not detail:
            S.cube('SidePocket', (0.2, 0.55, 0.62), (-0.73, 0.02, 0.54), charcoal_dark, bevel=0.09)
        else:
            S.cube('PocketSeamDetail', (0.96, 0.028, 0.018), (0, -0.59, 1.0), charcoal_dark, bevel=0.008)

    if variant == 1:
        backpack(False)
        S.rotate_asset_z(-9)
        return {'direction': (0.56, -1.0, 0.5), 'lens': 68.0, 'margin': 0.86}
    else:
        backpack(True)
        S.rotate_asset_z(6)
        return {'direction': (0.34, -1.0, 0.44), 'lens': 68.0, 'zoom': 0.55, 'target': (0.03, -0.52, 0.9), 'margin': 0.92}


def build_116(variant):
    knit = S.fabric('CardiganKnit', '#D5C0A3', scale=72.0, strength=0.46, sheen=0.45)
    knit_rib = S.fabric('CardiganRib', '#C4AD8E', scale=95.0, strength=0.42, sheen=0.4)
    button = S.wood('CardiganButton', '#A47851', '#735135', rough=0.48)

    outline = [
        (-0.42, 1.12), (-0.76, 1.07), (-1.43, -0.5), (-1.12, -0.63), (-0.67, 0.25),
        (-0.67, -1.24), (0.67, -1.24), (0.67, 0.25), (1.12, -0.63), (1.43, -0.5),
        (0.76, 1.07), (0.42, 1.12), (0.0, 0.32),
    ]
    S.poly_extrude('CardiganBody', outline, 0.095, (0, 0, 0.052), knit, bevel=0.068)
    S.cube('HemRib', (1.22, 0.17, 0.045), (0, -1.15, 0.105), knit_rib, bevel=0.028)
    S.cube('Placket', (0.16, 1.36, 0.04), (0, -0.29, 0.104), knit_rib, bevel=0.035)
    for index, y_value in enumerate((0.14, -0.16, -0.46, -0.76, -1.02)):
        S.cylinder(f'Button_{index}', 0.068, 0.035, (0, y_value, 0.135), button, bevel=0.012)
        S.cylinder(f'ButtonHole_{index}', 0.022, 0.04, (0, y_value, 0.145), S.matte('ButtonHole', '#5F4633', roughness=0.8), bevel=0.008)
    S.tube('VNeckRib', [(-0.42, 1.1, 0.11), (-0.26, 0.78, 0.125), (-0.11, 0.52, 0.13), (0.0, 0.31, 0.135), (0.11, 0.52, 0.13), (0.26, 0.78, 0.125), (0.42, 1.1, 0.11)], 0.04, knit_rib, closed_caps=True)
    S.cube('CuffRibLeft', (0.4, 0.12, 0.045), (-1.28, -0.56, 0.105), knit_rib, rot=(0, 0, 66), bevel=0.025)
    S.cube('CuffRibRight', (0.4, 0.12, 0.045), (1.28, -0.56, 0.105), knit_rib, rot=(0, 0, -66), bevel=0.025)

    if variant == 1:
        S.rotate_asset_z(-6)
        return {'direction': (0.18, -0.58, 1.0), 'lens': 66.0, 'margin': 0.87}
    else:
        S.rotate_asset_z(4)
        return {'direction': (0.24, -0.52, 1.0), 'lens': 66.0, 'zoom': 0.44, 'target': (0.02, -0.18, 0.1), 'margin': 0.92}


def build_117(variant):
    navy = S.fabric('CapNavy', '#2E4054', scale=145.0, strength=0.32)
    navy_dark = S.fabric('CapNavyDark', '#233242', scale=145.0, strength=0.3)
    navy_seam = S.matte('CapSeam', '#1E2B39', roughness=0.8)
    metal = S.metal('CapEyelet', '#B8B1A2', roughness=0.28)
    leather = S.matte('CapStrapLeather', '#A9784D', roughness=0.55)
    brass = S.metal('CapBuckle', '#C49A56', roughness=0.25)

    def cap(detail=False):
        S.sphere('Crown', 1.0, (0, 0, 0.6), navy, scale=(0.71, 0.78, 0.56), segments=64, rings=32)
        S.torus('SweatBand', 0.65, 0.062, (0, 0, 0.33), navy_dark, scale=(1.0, 1.06, 0.62), major_segments=56, minor_segments=14)
        S.sphere('Brim', 0.55, (0, -0.66, 0.25), navy_dark, scale=(1.0, 1.34, 0.095), rot=(-6, 0, 0), segments=64, rings=24)
        S.sphere('TopButton', 0.07, (0, 0, 1.165), navy_dark, scale=(1.0, 1.0, 0.55))
        for phi in (-90.0, -30.0, 30.0, 90.0, 150.0, 210.0):
            seam_points = []
            for step in range(13):
                t = 0.02 + (2.05 * step / 12.0)
                radius_scale = math.sin(t) if t <= math.pi / 2 else 1.0
                z_value = 0.6 + 0.56 * math.cos(t)
                seam_points.append((0.71 * radius_scale * math.cos(math.radians(phi)), 0.78 * radius_scale * math.sin(math.radians(phi)), max(z_value, 0.33)))
            S.tube(f'PanelSeam_{phi}', seam_points, 0.012, navy_seam)
        for side_x in (-0.51, 0.51):
            S.torus(f'Eyelet_{side_x}', 0.045, 0.012, (side_x, -0.35, 0.7), metal, rot=(90, 0, 0), major_segments=24, minor_segments=8)
        S.cube('BackStrap', (0.5, 0.08, 0.15), (0, 0.76, 0.4), leather, bevel=0.03)
        S.cube('BackStrapNavy', (0.82, 0.055, 0.19), (0, 0.725, 0.41), navy_dark, bevel=0.035)
        S.torus('Buckle', 0.12, 0.025, (0.1, 0.79, 0.4), brass, rot=(90, 0, 0), scale=(1.15, 0.85, 1.0), major_segments=32, minor_segments=10)
        S.cube('BuckleBar', (0.035, 0.03, 0.24), (0.1, 0.81, 0.4), brass, bevel=0.01)

    if variant == 1:
        cap(False)
        S.rotate_asset_z(-8)
        return {'direction': (0.62, -1.0, 0.48), 'lens': 68.0, 'margin': 0.86}
    else:
        cap(True)
        S.rotate_asset_z(15)
        return {'direction': (0.35, 1.0, 0.42), 'lens': 68.0, 'zoom': 0.58, 'target': (0.05, 0.42, 0.46), 'margin': 0.9}


def build_118(variant):
    palette = [
        ('Cream', '#EFE4D2', '#E2D4BE'),
        ('Sage', '#8C9F88', '#788B75'),
        ('Terracotta', '#B96652', '#A45342'),
        ('BlueGray', '#778B9A', '#647785'),
        ('Oat', '#C9B294', '#B69D7E'),
    ]
    materials = [
        (S.fabric(f'Sock{name}', color, scale=170.0, strength=0.32), S.fabric(f'SockCuff{name}', cuff, scale=125.0, strength=0.4))
        for name, color, cuff in palette
    ]

    def folded_sock(prefix, x, y, z, width, depth, height, mat, cuff_mat, angle=0.0, detailed=False):
        before = S.snapshot_objects()
        S.cube(f'{prefix}Body', (width, depth, height), (0, 0, height / 2.0), mat, bevel=height * 0.38)
        S.cube(f'{prefix}Cuff', (width + 0.01, depth * 0.32, height * 0.96), (0, depth * 0.34, height * 0.51), cuff_mat, bevel=height * 0.3)
        rib_count = 6 if detailed else 3
        for rib_index in range(rib_count):
            y_value = depth * 0.2 + rib_index * (depth * 0.28 / max(rib_count - 1, 1))
            S.cube(f'{prefix}Rib_{rib_index}', (width + 0.02, 0.035 if detailed else 0.05, height * 0.2), (0, y_value, height * 0.94), cuff_mat, bevel=0.018)
        if detailed:
            S.cube(f'{prefix}ToeSeam', (width * 0.72, 0.03, height * 0.12), (0, -depth * 0.42, height * 0.92), cuff_mat, bevel=0.012)
        S.transform_since(before, loc=(x, y, z), rot=(0, 0, angle))

    if variant == 1:
        positions = [
            (-0.58, 0.38, 0.0, -7.0, 0), (0.0, 0.42, 0.0, 2.0, 1), (0.58, 0.36, 0.0, 8.0, 2),
            (-0.30, -0.33, 0.0, -3.0, 3), (0.30, -0.35, 0.0, 5.0, 4),
        ]
        for index, (x_value, y_value, z_value, angle, palette_index) in enumerate(positions):
            mat, cuff = materials[palette_index]
            folded_sock(f'Sock{index}', x_value, y_value, z_value, 0.46, 0.68, 0.21, mat, cuff, angle=angle, detailed=False)
        S.rotate_asset_z(-5)
        return {'direction': (0.24, -0.78, 1.0), 'lens': 66.0, 'margin': 0.87}
    else:
        stack = [
            (-0.08, 0.16, 0.0, -8.0, 0),
            (0.06, 0.02, 0.18, 4.0, 1),
            (-0.02, -0.12, 0.36, -4.0, 2),
        ]
        for index, (x_value, y_value, z_value, angle, palette_index) in enumerate(stack):
            mat, cuff = materials[palette_index]
            folded_sock(f'SockDetail{index}', x_value, y_value, z_value, 0.72, 0.98, 0.24, mat, cuff, angle=angle, detailed=True)
        S.rotate_asset_z(6)
        return {'direction': (0.35, -0.86, 0.88), 'lens': 66.0, 'zoom': 0.9, 'margin': 0.9}


BUILDERS = {
    113: build_113,
    114: build_114,
    115: build_115,
    116: build_116,
    117: build_117,
    118: build_118,
}
