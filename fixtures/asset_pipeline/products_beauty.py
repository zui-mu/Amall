import math

import studio as S


def build_131(variant):
    tube_mat = S.matte('CleanserTube', '#D9E2D5', roughness=0.46, bump={'scale': 75.0, 'strength': 0.08, 'detail': 2.0, 'distance': 0.008})
    cap_mat = S.gloss('CleanserCap', '#8E9F8B', roughness=0.34, coat=0.25)
    label = S.paper('CleanserLabel', '#F6F0E3')
    leaf = S.matte('CleanserLeaf', '#6F866C', roughness=0.65)
    foam = S.matte('CleanserFoam', '#FAF6ED', roughness=0.72, bump={'scale': 120.0, 'strength': 0.3, 'detail': 2.0, 'distance': 0.015})

    def foam_cluster(prefix, x, y, z, scale=1.0):
        before = S.snapshot_objects()
        S.sphere(f'{prefix}Base', 0.24, (0, 0, 0.1), foam, scale=(1.35, 1.0, 0.62))
        S.sphere(f'{prefix}Swirl', 0.19, (0.03, 0.02, 0.22), foam, scale=(1.25, 0.95, 0.72))
        S.sphere(f'{prefix}Peak', 0.13, (0.06, -0.02, 0.34), foam, scale=(1.1, 0.9, 0.85))
        S.sphere(f'{prefix}Side', 0.12, (-0.16, 0.06, 0.16), foam, scale=(1.0, 0.9, 0.65))
        S.transform_since(before, loc=(x, y, z), pivot=(0, 0, 0))

    if variant == 1:
        tube_profile = [
            (0.0, 0.18), (0.25, 0.18), (0.33, 0.3), (0.34, 1.28), (0.36, 1.42),
            (0.32, 1.54), (0.2, 1.6), (0.0, 1.6),
        ]
        S.lathe('CleanserTube', tube_profile, tube_mat, loc=(0, 0, 0), scale=(1.0, 0.63, 1.0))
        S.cube('TubeCrimp', (0.43, 0.09, 0.11), (0, 0, 1.59), tube_mat, bevel=0.035)
        S.cylinder('CleanserCap', 0.245, 0.21, (0, 0, 0.105), cap_mat, bevel=0.035)
        S.cylinder('CleanserCapTop', 0.19, 0.03, (0, 0, 0.225), cap_mat, bevel=0.01)
        S.cylinder('CleanserLabelBand', 0.343, 0.42, (0, 0, 0.72), label, bevel=0.005).scale = (1.0, 0.63, 1.0)
        S.bpy.context.view_layer.objects.active = S.bpy.data.objects['CleanserLabelBand']
        S.bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for index, (x_value, z_value, rot) in enumerate(((-0.05, 0.74, 28), (0.05, 0.66, -32))):
            S.sphere(f'LabelLeaf_{index}', 0.08, (x_value, -0.218, z_value), leaf, scale=(0.45, 0.22, 1.25), rot=(0, rot, 0))
        foam_cluster('Foam', 0.62, -0.38, 0.0, 0.85)
        S.rotate_asset_z(-7)
        return {'direction': (0.48, -1.0, 0.58), 'lens': 66.0, 'margin': 0.86}
    else:
        # Macro: rich foam swirl on a small dish with the cap in the background.
        S.lathe('FoamDish', [(0.0, 0.0), (0.45, 0.0), (0.52, 0.04), (0.78, 0.12), (0.84, 0.18), (0.78, 0.2), (0.5, 0.1), (0.0, 0.09)], S.ceramic('FoamDishCeramic', '#EFE5D4', roughness=0.25, coat=0.35))
        foam_cluster('DetailFoam', 0.0, 0.0, 0.12, 1.65)
        S.cylinder('CapDetail', 0.3, 0.26, (0.95, 0.25, 0.13), cap_mat, rot=(0, 0, 18), bevel=0.045)
        S.torus('Bubble1', 0.09, 0.012, (-0.72, -0.32, 0.09), S.gloss('BubbleMat', '#F4F8F1', roughness=0.05, alpha=0.45), major_segments=32, minor_segments=10)
        S.torus('Bubble2', 0.06, 0.01, (0.7, -0.4, 0.07), S.gloss('BubbleMat2', '#F4F8F1', roughness=0.05, alpha=0.45), major_segments=32, minor_segments=10)
        S.rotate_asset_z(5)
        return {'direction': (0.34, -0.9, 0.76), 'lens': 66.0, 'zoom': 0.9, 'margin': 0.9}


def build_132(variant):
    jar_glass = S.glass('CreamJarGlass', '#DCE5DF', roughness=0.18, transmission=0.48, ior=1.45)
    cream = S.matte('CreamFill', '#F7F2E7', roughness=0.42, bump={'scale': 65.0, 'strength': 0.16, 'detail': 2.0, 'distance': 0.015})
    cream_gloss = S.gloss('CreamSwirl', '#FBF7EE', roughness=0.28, coat=0.1)
    lid = S.matte('CreamJarLid', '#B86655', roughness=0.42, coat=0.18, bump={'scale': 80.0, 'strength': 0.06, 'detail': 2.0, 'distance': 0.008})
    gold = S.metal('CreamJarGold', '#C8A05B', roughness=0.25)
    label = S.paper('CreamJarLabel', '#F5EDDD')

    jar_profile = [
        (0.0, 0.0), (0.44, 0.0), (0.5, 0.05), (0.52, 0.5), (0.5, 0.56),
        (0.46, 0.58), (0.44, 0.54), (0.44, 0.14), (0.36, 0.1), (0.0, 0.1),
    ]
    S.lathe('CreamJar', jar_profile, jar_glass)
    S.cylinder('CreamInnerFill', 0.41, 0.38, (0, 0, 0.32), cream, bevel=0.02)
    S.cylinder('CreamJarLabelBand', 0.523, 0.24, (0, 0, 0.3), label, bevel=0.006)
    S.torus('CreamJarLabelLine', 0.525, 0.008, (0, 0, 0.43), gold, major_segments=64, minor_segments=8)

    def make_lid(x, y, z, rotation_z=0.0, open_side=False):
        before = S.snapshot_objects()
        S.lathe('LidBody', [(0.0, 0.0), (0.5, 0.0), (0.53, 0.04), (0.53, 0.17), (0.49, 0.23), (0.4, 0.26), (0.0, 0.26)], lid)
        S.torus('LidGoldRing', 0.523, 0.018, (0, 0, 0.055), gold, major_segments=64, minor_segments=10)
        S.torus('LidTopEmboss', 0.16, 0.012, (0, 0, 0.262), gold, major_segments=48, minor_segments=8)
        S.transform_since(before, loc=(x, y, z), rot=(0, 0, rotation_z))

    if variant == 1:
        make_lid(0, 0, 0.56)
        S.rotate_asset_z(-7)
        return {'direction': (0.5, -1.0, 0.68), 'lens': 66.0, 'margin': 0.85}
    else:
        # Open jar with a soft cream swirl.
        S.lathe('CreamSwirlBase', [(0.0, 0.5), (0.35, 0.5), (0.42, 0.55), (0.36, 0.62), (0.24, 0.68), (0.1, 0.78), (0.0, 0.82)], cream_gloss)
        S.torus('CreamSwirlRidge', 0.17, 0.055, (0.02, -0.02, 0.64), cream_gloss, scale=(1.1, 0.88, 0.75), major_segments=40, minor_segments=12)
        S.sphere('CreamSwirlPeak', 0.11, (0.06, -0.04, 0.79), cream_gloss, scale=(0.8, 0.8, 1.35), rot=(12, -10, 0))
        make_lid(1.0, -0.25, 0.03, rotation_z=24, open_side=True)
        S.rotate_asset_z(6)
        return {'direction': (0.42, -0.94, 0.72), 'lens': 66.0, 'zoom': 0.74, 'target': (0.16, -0.05, 0.5), 'margin': 0.9}


def build_133(variant):
    tube = S.gloss('LipstickTube', '#9A4945', roughness=0.36, coat=0.25)
    tube_dark = S.matte('LipstickTubeDark', '#7C3835', roughness=0.45)
    gold = S.metal('LipstickGold', '#C9A15A', roughness=0.22)
    silver = S.metal('LipstickInnerMetal', '#C7C4BD', roughness=0.2)
    velvet = S.matte('LipstickVelvet', '#B55B56', roughness=0.68, sheen=0.35, bump={'scale': 130.0, 'strength': 0.16, 'detail': 2.0, 'distance': 0.01})

    def slanted_bullet(name, radius, height, slant, loc, mat):
        segments = 48
        vertices = []
        for index in range(segments):
            angle = 2.0 * math.pi * index / segments
            vertices.append((radius * math.cos(angle), radius * math.sin(angle), 0.0))
        for index in range(segments):
            angle = 2.0 * math.pi * index / segments
            x_value = radius * math.cos(angle)
            y_value = radius * math.sin(angle)
            vertices.append((x_value, y_value, height + slant * (x_value / radius)))
        faces = []
        for index in range(segments):
            next_index = (index + 1) % segments
            faces.append([index, next_index, segments + next_index, segments + index])
        faces.append(list(range(segments - 1, -1, -1)))
        faces.append(list(range(segments, segments * 2)))
        mesh = S.bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        obj = S.bpy.data.objects.new(name, mesh)
        S.bpy.context.scene.collection.objects.link(obj)
        obj.location = loc
        if mat is not None:
            mesh.materials.append(mat)
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        modifier = obj.modifiers.new('Bevel', 'BEVEL')
        modifier.width = 0.015
        modifier.segments = 3
        modifier.limit_method = 'ANGLE'
        modifier.angle_limit = math.radians(35)
        modifier.harden_normals = True
        obj['asset'] = True
        return obj

    if variant == 1:
        S.lathe('LipstickBase', [(0.0, 0.0), (0.18, 0.0), (0.22, 0.03), (0.22, 0.58), (0.2, 0.64), (0.16, 0.68), (0.16, 0.78), (0.0, 0.78)], tube)
        S.torus('LipstickBaseRing', 0.215, 0.018, (0, 0, 0.56), gold, major_segments=48, minor_segments=10)
        S.cylinder('LipstickCollar', 0.155, 0.15, (0, 0, 0.85), gold, bevel=0.02)
        S.cylinder('LipstickCollarInner', 0.135, 0.08, (0, 0, 0.94), silver, bevel=0.012)
        slanted_bullet('LipstickBullet', 0.13, 0.36, 0.11, (0, 0, 0.95), velvet)
        # Cap standing beside the tube.
        S.lathe('LipstickCap', [(0.0, 0.0), (0.205, 0.0), (0.225, 0.03), (0.225, 0.62), (0.2, 0.68), (0.0, 0.7)], tube_dark, loc=(0.72, 0.2, 0.0))
        S.torus('LipstickCapRing', 0.222, 0.016, (0.72, 0.2, 0.06), gold, major_segments=48, minor_segments=10)
        S.rotate_asset_z(-8)
        return {'direction': (0.52, -1.0, 0.55), 'lens': 66.0, 'margin': 0.86}
    else:
        S.lathe('LipstickBaseDetail', [(0.0, 0.0), (0.2, 0.0), (0.23, 0.03), (0.23, 0.62), (0.21, 0.7), (0.17, 0.76), (0.0, 0.78)], tube)
        S.torus('LipstickDetailRing', 0.225, 0.02, (0, 0, 0.58), gold, major_segments=48, minor_segments=10)
        S.cylinder('LipstickDetailCollar', 0.16, 0.16, (0, 0, 0.84), gold, bevel=0.02)
        S.cylinder('LipstickDetailInner', 0.138, 0.09, (0, 0, 0.93), silver, bevel=0.012)
        slanted_bullet('LipstickDetailBullet', 0.135, 0.36, 0.115, (0, 0, 0.94), velvet)
        S.rotate_asset_z(12)
        return {'direction': (0.62, -0.9, 0.62), 'lens': 66.0, 'zoom': 0.56, 'target': (0.0, 0.0, 1.12), 'margin': 0.9}


def build_134(variant):
    tube_mat = S.paper('HandCreamTube', '#EFE4D1', scale=75.0, strength=0.1)
    tube_dark = S.matte('HandCreamCrimp', '#D7C7AE', roughness=0.65)
    cap_mat = S.gloss('HandCreamCap', '#B35A47', roughness=0.34, coat=0.25)
    gold = S.metal('HandCreamGold', '#C9A059', roughness=0.25)
    cream = S.gloss('HandCreamSwirl', '#FBF6EC', roughness=0.3, coat=0.1)

    def tube_body(with_cream=True):
        S.cube('TubeBody', (1.02, 0.5, 0.22), (0, 0, 0.12), tube_mat, bevel=0.095)
        S.cube('TubeShoulder', (0.3, 0.44, 0.17), (-0.5, 0, 0.11), tube_mat, bevel=0.07)
        S.cube('TubeCrimp', (0.09, 0.47, 0.055), (0.55, 0, 0.12), tube_dark, bevel=0.018)
        S.cylinder('TubeCap', 0.185, 0.24, (-0.68, 0, 0.1), cap_mat, rot=(0, 90, 0), bevel=0.038)
        S.torus('TubeCapRing', 0.19, 0.018, (-0.55, 0, 0.1), gold, rot=(0, 90, 0), major_segments=40, minor_segments=10)
        S.cube('TubeLabelBand', (0.38, 0.512, 0.06), (0.02, 0, 0.12), cap_mat, bevel=0.012)
        if with_cream:
            S.sphere('CreamDollop', 0.14, (-0.25, -0.48, 0.08), cream, scale=(1.3, 0.95, 0.62))
            S.sphere('CreamPeak', 0.085, (-0.21, -0.48, 0.17), cream, scale=(1.0, 0.85, 0.95))

    if variant == 1:
        tube_body(True)
        S.rotate_asset_z(13)
        return {'direction': (0.42, -1.0, 0.85), 'lens': 66.0, 'margin': 0.86}
    else:
        # Macro creamy swatch on a dish with cap detail.
        S.lathe('SwatchDish', [(0.0, 0.0), (0.36, 0.0), (0.42, 0.03), (0.62, 0.1), (0.68, 0.16), (0.62, 0.18), (0.38, 0.08), (0.0, 0.07)], S.ceramic('SwatchDishCeramic', '#EFE5D3', roughness=0.24, coat=0.35))
        S.torus('SwatchSwirl1', 0.3, 0.085, (0, 0, 0.18), cream, scale=(1.15, 0.9, 0.8), major_segments=48, minor_segments=14)
        S.torus('SwatchSwirl2', 0.19, 0.065, (0.02, 0.02, 0.28), cream, scale=(1.1, 0.9, 0.85), major_segments=40, minor_segments=12)
        S.sphere('SwatchPeak', 0.11, (0.04, 0.0, 0.36), cream, scale=(0.75, 0.75, 1.15), rot=(10, -15, 0))
        S.cylinder('CapDetail', 0.21, 0.28, (0.9, 0.28, 0.11), cap_mat, rot=(0, 0, 38), bevel=0.04)
        S.torus('CapDetailRing', 0.215, 0.018, (0.9, 0.28, 0.11), gold, rot=(0, 0, 0), major_segments=40, minor_segments=10)
        S.rotate_asset_z(-4)
        return {'direction': (0.34, -0.9, 0.78), 'lens': 66.0, 'zoom': 0.88, 'margin': 0.9}


def build_135(variant):
    pad = S.fabric('CottonPad', '#F8F4EC', scale=180.0, strength=0.22, sheen=0.5)
    pad_edge = S.matte('CottonPadEdge', '#EBE3D5', roughness=0.86, bump={'scale': 180.0, 'strength': 0.25, 'detail': 2.0, 'distance': 0.012})

    if variant == 1:
        for index in range(7):
            angle = index * 11.0
            offset_x = (index % 3 - 1) * 0.03
            offset_y = ((index * 2) % 3 - 1) * 0.025
            S.cylinder(f'Pad_{index}', 0.56, 0.055, (offset_x, offset_y, 0.045 + index * 0.058), pad if index % 2 == 0 else pad_edge, rot=(0, 0, angle), vertices=64, bevel=0.022)
        S.cylinder('PadLeaning', 0.54, 0.055, (0.63, -0.42, 0.31), pad, rot=(68, 0, 24), vertices=64, bevel=0.022)
        S.cylinder('PadLoose', 0.52, 0.05, (-0.72, -0.36, 0.032), pad_edge, rot=(0, 0, -12), vertices=64, bevel=0.02)
        S.rotate_asset_z(-7)
        return {'direction': (0.4, -0.95, 0.82), 'lens': 66.0, 'margin': 0.86}
    else:
        for index in range(4):
            S.cylinder(f'DetailPad_{index}', 0.68, 0.075, ((index - 1.5) * 0.08, (index - 1.5) * 0.04, 0.055 + index * 0.078), pad if index % 2 == 0 else pad_edge, rot=(0, 0, 8 + index * 9), vertices=72, bevel=0.028)
        S.cylinder('TopPadTilt', 0.65, 0.07, (0.22, -0.16, 0.39), pad, rot=(16, 8, -18), vertices=72, bevel=0.025)
        S.torus('PadEmbossRing', 0.35, 0.012, (0.22, -0.16, 0.428), pad_edge, rot=(16, 8, -18), scale=(1.0, 1.0, 0.5), major_segments=64, minor_segments=8)
        S.rotate_asset_z(5)
        return {'direction': (0.3, -0.86, 0.74), 'lens': 66.0, 'zoom': 0.9, 'margin': 0.9}


def build_136(variant):
    casing = S.gloss('MirrorCasing', '#D3A798', roughness=0.36, coat=0.3)
    casing_dark = S.gloss('MirrorCasingInner', '#B68A7B', roughness=0.42, coat=0.2)
    mirror = S.metal('MirrorGlass', '#DCDDD8', roughness=0.025)
    brass = S.metal('MirrorBrass', '#C39A58', roughness=0.22)

    def compact(detail=False):
        hinge_pivot = (0.0, 0.5, 0.09)
        S.cylinder('BaseCasing', 0.52, 0.075, (0, 0, 0.045), casing, vertices=64, bevel=0.025)
        S.cylinder('BaseMirrorRim', 0.47, 0.022, (0, 0, 0.084), casing_dark, vertices=64, bevel=0.008)
        S.cylinder('BaseMirror', 0.43, 0.016, (0, 0, 0.096), mirror, vertices=64, bevel=0.004)
        S.torus('BaseGoldRim', 0.492, 0.018, (0, 0, 0.085), brass, major_segments=64, minor_segments=10)
        S.cylinder('HingeBarrel', 0.075, 0.36, (0, 0.505, 0.09), brass, rot=(0, 90, 0), vertices=32, bevel=0.018)
        # Build the lid closed, then rotate around the rear hinge.
        before = S.snapshot_objects()
        S.cylinder('LidCasing', 0.52, 0.075, (0, 0, 0.145), casing, vertices=64, bevel=0.025)
        S.cylinder('LidMirrorRim', 0.47, 0.022, (0, 0, 0.103), casing_dark, vertices=64, bevel=0.008)
        S.cylinder('LidMirror', 0.43, 0.016, (0, 0, 0.091), mirror, vertices=64, bevel=0.004)
        S.torus('LidGoldRim', 0.492, 0.018, (0, 0, 0.105), brass, major_segments=64, minor_segments=10)
        S.transform_since(before, rot=(-118, 0, 0), pivot=hinge_pivot)
        if detail:
            S.cylinder('HingeScrewL', 0.03, 0.03, (-0.22, 0.53, 0.1), brass, rot=(90, 0, 0), bevel=0.006)
            S.cylinder('HingeScrewR', 0.03, 0.03, (0.22, 0.53, 0.1), brass, rot=(90, 0, 0), bevel=0.006)

    if variant == 1:
        compact(False)
        S.rotate_asset_z(-6)
        return {'direction': (0.4, -1.0, 0.5), 'lens': 66.0, 'margin': 0.86}
    else:
        compact(True)
        S.rotate_asset_z(10)
        return {'direction': (0.58, -0.9, 0.52), 'lens': 66.0, 'zoom': 0.62, 'target': (0.12, 0.34, 0.28), 'margin': 0.9}


BUILDERS = {
    131: build_131,
    132: build_132,
    133: build_133,
    134: build_134,
    135: build_135,
    136: build_136,
}
