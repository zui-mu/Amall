import math

import studio as S


def build_107(variant):
    case_mat = S.gloss('EarbudCaseWhite', '#F0ECE3', roughness=0.22, coat=0.35)
    bud_mat = S.gloss('EarbudWhite', '#F5F1E8', roughness=0.2, coat=0.35)
    tip_mat = S.matte('EarTipGray', '#54585C', roughness=0.62)
    cavity = S.matte('CaseCavity', '#C9C4B9', roughness=0.5)
    seam = S.matte('CaseSeam', '#A8A196', roughness=0.55)
    hinge = S.metal('CaseHinge', '#C4C7C6', roughness=0.22)
    led = S.emit('CaseLed', '#DCE8C8', strength=1.6)

    def make_earbud(prefix, x, y, angle=0.0, lying=True):
        before = S.snapshot_objects()
        if lying:
            S.cube(f'{prefix}Stem', (0.42, 0.105, 0.105), (-0.12, 0, 0.06), bud_mat, bevel=0.045)
            S.sphere(f'{prefix}Head', 0.17, (0.14, 0, 0.13), bud_mat, scale=(1.0, 0.95, 0.92))
            S.sphere(f'{prefix}Tip', 0.09, (0.25, 0, 0.13), tip_mat, scale=(0.88, 0.9, 0.9))
        else:
            S.cube(f'{prefix}Stem', (0.105, 0.11, 0.43), (0, 0, 0.215), bud_mat, bevel=0.045)
            S.sphere(f'{prefix}Head', 0.17, (0, -0.02, 0.46), bud_mat, scale=(0.95, 0.9, 0.98))
            S.sphere(f'{prefix}Tip', 0.09, (0.12, -0.02, 0.45), tip_mat, scale=(0.85, 0.85, 0.9))
        S.transform_since(before, loc=(x, y, 0.0), rot=(0, 0, angle))

    if variant == 1:
        S.cube('CaseBottom', (1.35, 0.92, 0.4), (0.22, 0.18, 0.22), case_mat, bevel=0.17)
        S.cube('CaseLid', (1.35, 0.92, 0.17), (0.22, 0.18, 0.49), case_mat, bevel=0.1)
        S.cube('CaseSeam', (1.32, 0.89, 0.022), (0.22, 0.18, 0.405), seam, bevel=0.008)
        S.cylinder('CaseLed', 0.035, 0.014, (0.22, -0.29, 0.235), led, rot=(90, 0, 0), bevel=0.004)
        S.sphere('CaseHinge', 0.055, (0.22, 0.64, 0.44), hinge, scale=(1.6, 0.7, 0.8))
        make_earbud('LeftBud', -0.62, -0.55, angle=28.0, lying=True)
        make_earbud('RightBud', 0.55, -0.62, angle=-32.0, lying=True)
        S.rotate_asset_z(-8)
        return {'direction': (0.48, -1.0, 0.82), 'lens': 66.0}
    else:
        S.cube('CaseBottom', (1.35, 0.92, 0.42), (0, 0.1, 0.23), case_mat, bevel=0.17)
        S.cube('Cavity', (1.0, 0.62, 0.16), (0, 0.1, 0.45), cavity, bevel=0.1)
        S.cube('CaseLidOpen', (1.35, 0.92, 0.17), (0, 0.72, 0.8), case_mat, rot=(-105, 0, 0), bevel=0.09)
        S.cube('OpenCavityRim', (1.04, 0.66, 0.045), (0, 0.1, 0.445), seam, bevel=0.03)
        S.sphere('CaseHinge', 0.065, (0, 0.55, 0.47), hinge, scale=(5.0, 0.8, 0.85))
        make_earbud('LeftBud', -0.26, 0.1, angle=0.0, lying=False)
        make_earbud('RightBud', 0.26, 0.1, angle=0.0, lying=False)
        S.rotate_asset_z(-10)
        return {'direction': (0.38, -1.0, 0.68), 'lens': 64.0, 'zoom': 0.8, 'target': (0.0, 0.15, 0.5), 'margin': 0.88}


def build_108(variant):
    graphite = S.matte('PowerBankGraphite', '#3A3E43', roughness=0.48, bump={'scale': 95.0, 'strength': 0.12, 'detail': 2.0, 'distance': 0.012})
    graphite_light = S.gloss('PowerBankTop', '#4A4F55', roughness=0.42, coat=0.12)
    port_dark = S.matte('PortDark', '#101214', roughness=0.75)
    metal = S.metal('PortMetal', '#BFC2C0', roughness=0.2)
    led = S.emit('PowerLed', '#DDE9CF', strength=2.0)
    button = S.gloss('PowerButton', '#60666C', roughness=0.35, coat=0.2)

    def strip_leds(z_value=0.32):
        for index in range(4):
            S.cylinder(f'Led_{index}', 0.032, 0.012, (0.48 - index * 0.12, -0.92, z_value), led, bevel=0.003)
            S.cylinder(f'LedRing_{index}', 0.045, 0.016, (0.48 - index * 0.12, -0.92, z_value - 0.004), graphite_light, bevel=0.004)

    if variant == 1:
        S.cube('Body', (1.35, 2.1, 0.28), (0, 0, 0.15), graphite, bevel=0.09)
        S.cube('TopPanel', (1.23, 1.98, 0.03), (0, 0, 0.295), graphite_light, bevel=0.025)
        strip_leds(0.32)
        S.cube('UsbcPort', (0.3, 0.05, 0.075), (0.32, -1.045, 0.155), port_dark, bevel=0.025)
        S.cube('UsbaPort', (0.46, 0.05, 0.12), (-0.26, -1.045, 0.155), port_dark, bevel=0.02)
        S.cube('UsbaTongue', (0.34, 0.035, 0.035), (-0.26, -1.06, 0.155), metal, bevel=0.01)
        S.cube('PowerButton', (0.32, 0.09, 0.045), (0.0, 0.82, 0.315), button, bevel=0.02)
        S.rotate_asset_z(8)
        return {'direction': (0.55, -1.0, 0.88), 'lens': 66.0}
    else:
        S.cube('Body', (1.35, 2.1, 0.28), (0, 0, 0.15), graphite, bevel=0.09)
        S.cube('TopPanel', (1.23, 1.98, 0.03), (0, 0, 0.295), graphite_light, bevel=0.025)
        strip_leds(0.32)
        S.cube('UsbcPort', (0.3, 0.055, 0.08), (0.32, -1.045, 0.155), port_dark, bevel=0.025)
        S.cube('UsbcPlug', (0.25, 0.28, 0.075), (0.32, -1.16, 0.155), S.gloss('CablePlugWhite', '#ECE6DA', roughness=0.3, coat=0.2), bevel=0.03)
        S.cube('UsbcPlugMetal', (0.2, 0.12, 0.06), (0.32, -0.99, 0.155), metal, bevel=0.02)
        S.cube('UsbaPort', (0.46, 0.055, 0.12), (-0.26, -1.045, 0.155), port_dark, bevel=0.02)
        S.cube('UsbaTongue', (0.34, 0.04, 0.035), (-0.26, -1.065, 0.155), metal, bevel=0.01)
        curve_points = [
            (0.32, -1.28, 0.155),
            (0.38, -1.55, 0.11),
            (0.66, -1.78, 0.065),
            (1.06, -1.8, 0.06),
            (1.38, -1.62, 0.06),
        ]
        S.tube('Cable', curve_points, 0.055, S.fabric('CableSage', '#8FA08D', scale=160.0, strength=0.35))
        S.rotate_asset_z(-10)
        return {'direction': (0.35, -0.95, 0.72), 'lens': 64.0, 'zoom': 0.72, 'target': (0.05, -0.65, 0.18), 'margin': 0.92}


def build_109(variant):
    base_mat = S.matte('KeyboardBase', '#3C4146', roughness=0.48, bump={'scale': 110.0, 'strength': 0.12, 'detail': 2.0, 'distance': 0.01})
    ivory = S.matte('KeyIvory', '#EDE5D6', roughness=0.52)
    taupe = S.matte('KeyTaupe', '#B9B0A2', roughness=0.55)
    terracotta = S.matte('KeyTerracotta', '#B44E3F', roughness=0.5)
    switch_dark = S.matte('SwitchHousing', '#3A3D40', roughness=0.4)
    stem = S.matte('SwitchStem', '#D9C7A8', roughness=0.55)
    metal = S.metal('KeyboardScrew', '#B9BAB8', roughness=0.25)

    if variant == 1:
        S.cube('KeyboardCase', (3.36, 1.36, 0.22), (0, 0, 0.12), base_mat, bevel=0.07)
        S.cube('KeyboardPlate', (3.2, 1.2, 0.035), (0, 0, 0.225), S.matte('KeyboardPlate', '#2E3236', roughness=0.5), bevel=0.025)
        unit = 0.2
        rows = [
            (0.49, [1] * 13 + [2], 'function'),
            (0.3, [1.5] + [1] * 12 + [1.5], 'main'),
            (0.11, [1.75] + [1] * 11 + [2.25], 'main'),
            (-0.08, [2.25] + [1] * 10 + [2.75], 'main'),
            (-0.27, [2.75] + [1] * 7 + [2.25, 3.0], 'main'),
            (-0.46, [1.25, 1.25, 1.25, 6.25, 1.25, 1.25, 1.25, 1.25], 'main'),
        ]
        for row_index, (row_y, widths, row_kind) in enumerate(rows):
            total_width = sum(widths) * unit
            x_cursor = -total_width / 2.0
            for key_index, w_units in enumerate(widths):
                key_width = w_units * unit - 0.034
                key_x = x_cursor + w_units * unit / 2.0
                x_cursor += w_units * unit
                if row_kind == 'function':
                    material = taupe
                    key_depth = 0.115
                else:
                    is_accent = (row_index == 1 and key_index in (0, len(widths) - 1)) or (row_index == 4 and key_index == len(widths) - 1)
                    is_modifier = (key_index == 0 or key_index == len(widths) - 1) or w_units > 1.4
                    material = terracotta if is_accent else (taupe if is_modifier else ivory)
                    key_depth = 0.155
                S.cube(
                    f'Key_{row_index}_{key_index}',
                    (key_width, key_depth, 0.105),
                    (key_x, row_y, 0.295),
                    material,
                    bevel=0.032,
                )
        S.cylinder('StatusLed', 0.018, 0.01, (1.48, 0.55, 0.232), S.emit('KeyboardLed', '#D8E5C4', strength=1.4), bevel=0.003)
        S.rotate_asset_z(-8)
        return {'direction': (0.42, -1.0, 0.78), 'lens': 64.0, 'margin': 0.88}
    else:
        S.cube('KeyboardSection', (1.85, 1.42, 0.16), (0, 0, 0.09), base_mat, bevel=0.06)
        S.cube('SectionPlate', (1.72, 1.28, 0.03), (0, 0, 0.18), S.matte('KeyboardPlate', '#2E3236', roughness=0.5), bevel=0.02)
        key_size = 0.39
        positions = [(-0.44, 0.28, ivory), (0.02, 0.28, ivory), (0.48, 0.28, taupe), (-0.44, -0.22, ivory), (0.48, -0.22, terracotta)]
        for index, (key_x, key_y, material) in enumerate(positions):
            S.cube(f'KeyCap_{index}', (key_size, key_size, 0.24), (key_x, key_y, 0.33), material, bevel=0.07)
        # Remove the middle front key and reveal the mechanical switch.
        S.cube('SwitchHousing', (0.31, 0.31, 0.12), (0.02, -0.22, 0.25), switch_dark, bevel=0.035)
        S.cube('SwitchTop', (0.18, 0.18, 0.045), (0.02, -0.22, 0.325), switch_dark, bevel=0.02)
        S.cube('SwitchStemA', (0.085, 0.03, 0.06), (0.02, -0.22, 0.37), stem, bevel=0.012)
        S.cube('SwitchStemB', (0.03, 0.085, 0.06), (0.02, -0.22, 0.37), stem, bevel=0.012)
        S.cube('LooseKeyCap', (key_size, key_size, 0.24), (0.0, 0.05, 0.48), ivory, rot=(0, -18, 12), bevel=0.07)
        for screw_x, screw_y in ((-0.78, 0.58), (0.78, 0.58), (-0.78, -0.58), (0.78, -0.58)):
            S.cylinder(f'Screw_{screw_x}_{screw_y}', 0.025, 0.012, (screw_x, screw_y, 0.2), metal, bevel=0.004)
        S.rotate_asset_z(-6)
        return {'direction': (0.42, -0.95, 0.95), 'lens': 64.0, 'margin': 0.88}


def build_110(variant):
    rose = S.gloss('MouseRose', '#D09290', roughness=0.34, coat=0.35)
    rose_dark = S.matte('MouseSeam', '#9E605E', roughness=0.6)
    wheel = S.matte('MouseWheel', '#44484B', roughness=0.58)
    led = S.emit('MouseLed', '#E2EAD5', strength=1.1)

    def mouse(detail=False):
        S.sphere('MouseBody', 1.0, (0, 0, 0.41), rose, scale=(0.6, 0.98, 0.41), segments=64, rings=32)
        S.sphere('MouseFront', 1.0, (0, -0.28, 0.36), rose, scale=(0.56, 0.72, 0.33), segments=64, rings=32)
        S.cube('ButtonSplit', (0.018, 0.78, 0.05), (0, -0.38, 0.735), rose_dark, rot=(-8, 0, 0), bevel=0.006)
        S.cylinder('ScrollWheelWell', 0.17, 0.05, (0, -0.37, 0.715), rose_dark, rot=(0, 90, 0), bevel=0.02)
        S.cylinder('ScrollWheel', 0.135, 0.12, (0, -0.38, 0.715), wheel, rot=(0, 90, 0), bevel=0.028)
        S.cube('SideGrip', (0.04, 0.85, 0.25), (-0.565, 0.05, 0.36), S.matte('MouseSideGrip', '#BB7D7B', roughness=0.7), bevel=0.02)

    if variant == 1:
        mouse(False)
        S.rotate_asset_z(-10)
        return {'direction': (0.52, -1.0, 0.78), 'lens': 68.0}
    else:
        mouse(True)
        S.rotate_asset_z(15)
        return {'direction': (0.78, -0.8, 0.62), 'lens': 66.0, 'zoom': 0.62, 'target': (0.02, -0.18, 0.58), 'margin': 0.9}


def build_111(variant):
    braid = S.fabric('CableBraidTerracotta', '#A96A55', scale=180.0, strength=0.42)
    housing = S.gloss('CableHousing', '#EEE8DC', roughness=0.32, coat=0.22)
    metal = S.metal('CableMetal', '#C7C5BD', roughness=0.2)
    dark = S.matte('CablePortDark', '#26282A', roughness=0.7)

    def connector(prefix, x, y, angle):
        before = S.snapshot_objects()
        S.cube(f'{prefix}Housing', (0.46, 0.19, 0.13), (0, 0, 0.095), housing, bevel=0.055)
        S.cube(f'{prefix}Metal', (0.34, 0.125, 0.075), (0, -0.38, 0.085), metal, bevel=0.032)
        S.cube(f'{prefix}Port', (0.22, 0.04, 0.038), (0, -0.56, 0.085), dark, bevel=0.015)
        S.cube(f'{prefix}StrainRelief', (0.17, 0.16, 0.1), (0, 0.28, 0.075), braid, bevel=0.04)
        S.transform_since(before, loc=(x, y, 0), rot=(0, 0, angle))

    if variant == 1:
        connector('ConnA', -0.86, -0.76, 118.0)
        connector('ConnB', 0.82, 0.78, -62.0)
        points = []
        for index in range(4):
            t = index / 3.0
            points.append((-0.78 + 0.36 * t, -0.58 - 0.14 * t, 0.055))
        for index in range(49):
            t = index / 48.0
            angle = -0.9 + t * math.pi * 3.6
            radius = 0.4 + 0.15 * t
            points.append((radius * math.cos(angle), radius * math.sin(angle), 0.055))
        for index in range(4):
            t = index / 3.0
            points.append((0.5 + 0.28 * t, 0.13 + 0.38 * t, 0.055))
        S.tube('BraidedCable', points, 0.042, braid)
        S.rotate_asset_z(6)
        return {'direction': (0.45, -1.0, 0.94), 'lens': 66.0, 'margin': 0.92}
    else:
        S.cube('HousingDetail', (0.56, 0.25, 0.15), (-0.38, 0, 0.095), housing, bevel=0.055)
        S.cube('MetalDetail', (0.42, 0.165, 0.085), (-0.88, 0, 0.09), metal, bevel=0.032)
        S.cube('PortDetail', (0.26, 0.055, 0.042), (-1.09, 0, 0.09), dark, bevel=0.015)
        S.cube('StrainDetail', (0.2, 0.2, 0.12), (0.0, 0, 0.085), braid, bevel=0.045)
        points = [
            (0.0 + 1.35 * t, 0.16 * math.sin(t * math.pi * 1.1), 0.062 - 0.005 * t)
            for t in [i / 26.0 for i in range(27)]
        ]
        S.tube('CableDetail', points, 0.046, braid)
        S.rotate_asset_z(-10)
        return {'direction': (0.30, -0.92, 0.95), 'lens': 68.0, 'zoom': 0.86, 'margin': 0.92}


def build_112(variant):
    walnut = S.wood('SpeakerWalnut', '#B68A5C', '#916946', rough=0.52)
    grille = S.fabric('SpeakerGrille', '#9F8C74', scale=160.0, strength=0.5)
    brass = S.metal('SpeakerBrass', '#C69A55', roughness=0.25)
    rubber = S.matte('SpeakerFoot', '#2E2C2A', roughness=0.85)
    led = S.emit('SpeakerLed', '#E3EAD4', strength=1.4)

    def speaker(detail=False):
        width = 2.0
        S.cube('Cabinet', (width, 0.95, 1.15), (0, 0, 0.61), walnut, bevel=0.12)
        S.cube('Grille', (width - 0.28, 0.055, 0.86), (0, -0.485, 0.59), grille, bevel=0.08)
        S.cube('TopPanel', (width - 0.08, 0.87, 0.035), (0, 0, 1.195), walnut, bevel=0.04)
        S.cylinder('Knob', 0.145, 0.085, (0.58, 0.05, 1.245), brass, bevel=0.025)
        S.cylinder('KnobCap', 0.075, 0.03, (0.58, 0.05, 1.3), S.matte('KnobCapDark', '#3F3731', roughness=0.45), bevel=0.01)
        S.cylinder('TopLed', 0.022, 0.012, (-0.62, 0.05, 1.225), led, bevel=0.004)
        S.cube('TopSeam', (width - 0.34, 0.018, 0.006), (0, -0.17, 1.218), S.matte('SpeakerSeam', '#6D4B32', roughness=0.7), bevel=0.002)
        if detail:
            S.cube('SidePanelSeam', (0.018, 0.82, 0.9), (-width / 2 + 0.01, 0, 0.62), S.matte('SpeakerSeam', '#6D4B32', roughness=0.7), bevel=0.004)

    if variant == 1:
        speaker(False)
        S.rotate_asset_z(7)
        return {'direction': (0.55, -1.0, 0.62), 'lens': 68.0, 'margin': 0.88}
    else:
        speaker(True)
        S.rotate_asset_z(-6)
        return {'direction': (0.58, -1.0, 0.72), 'lens': 66.0, 'zoom': 0.7, 'target': (-0.25, -0.42, 0.82), 'margin': 0.92}


BUILDERS = {
    107: build_107,
    108: build_108,
    109: build_109,
    110: build_110,
    111: build_111,
    112: build_112,
}
