import math

import studio as S


def build_101(variant):
    cover = S.fabric('CoverTerracotta', '#A84938', scale=140.0, strength=0.16)
    spine = S.fabric('SpineTerracotta', '#7E3329', scale=140.0, strength=0.16)
    pages = S.paper('PaperCream', '#F5ECD9')
    rule = S.matte('RuleInk', '#8D9CA1', roughness=0.65)
    elastic = S.matte('ElasticBrown', '#3C2D27', roughness=0.6)
    ribbon = S.matte('RibbonOchre', '#D0A052', roughness=0.55)

    if variant == 1:
        S.cube('BackCover', (1.68, 2.28, 0.035), (0, 0, 0.0225), cover, bevel=0.04)
        S.cube('Pages', (1.58, 2.16, 0.15), (0.0, 0, 0.095), pages, bevel=0.025)
        S.cube('TopCover', (1.68, 2.28, 0.035), (0, 0, 0.188), cover, bevel=0.04)
        S.cube('Spine', (0.095, 2.28, 0.205), (-0.79, 0, 0.105), spine, bevel=0.035)
        S.cube('ElasticBand', (0.055, 2.30, 0.215), (0.48, 0, 0.108), elastic, bevel=0.02)
        S.cube('Bookmark', (0.055, 0.62, 0.012), (0.03, -1.42, 0.012), ribbon, bevel=0.005)
        S.cube('PageEdgeTop', (1.52, 0.02, 0.12), (0.0, -1.085, 0.105), pages, bevel=0.008)
        S.rotate_asset_z(-12)
        return {'direction': (0.62, -1.0, 0.78), 'lens': 66.0}
    else:
        S.cube('OpenCover', (2.58, 1.94, 0.055), (0, 0, 0.032), cover, bevel=0.04)
        S.cube('LeftPages', (1.15, 1.78, 0.09), (-0.63, 0, 0.105), pages, bevel=0.02)
        S.cube('RightPages', (1.15, 1.78, 0.09), (0.63, 0, 0.105), pages, bevel=0.02)
        S.cube('CenterCrease', (0.07, 1.79, 0.085), (0, 0, 0.108), spine, bevel=0.02)
        for side_x in (-0.63, 0.63):
            for line_index in range(8):
                line_y = -0.6 + line_index * 0.17
                S.cube(f'Rule_{side_x}_{line_index}', (0.9, 0.014, 0.005), (side_x, line_y, 0.155), rule, bevel=0.002)
        S.cube('LeftMargin', (0.012, 1.55, 0.005), (-1.02, 0, 0.156), S.matte('MarginRed', '#C28C7B', roughness=0.7), bevel=0.002)
        S.cube('RibbonTail', (0.055, 0.62, 0.012), (0.18, -1.13, 0.012), ribbon, bevel=0.005)
        S.cube('ElasticSide', (0.055, 1.98, 0.07), (1.35, 0, 0.045), elastic, bevel=0.018)
        return {'direction': (0.16, -0.58, 1.0), 'lens': 60.0}


def _pen_materials():
    body = S.gloss('PenBlack', '#222426', roughness=0.2, coat=0.45)
    grip = S.gloss('PenGripSmoke', '#555B60', roughness=0.36, coat=0.2, alpha=0.92)
    metal = S.metal('PenMetal', '#C9C8C2', roughness=0.18)
    gold = S.metal('PenGold', '#C79A55', roughness=0.22)
    clip = S.gloss('PenClip', '#2B2D2F', roughness=0.24, coat=0.2)
    return body, grip, metal, gold, clip


def build_102(variant):
    body, grip, metal, gold, clip = _pen_materials()
    ink = S.matte('InkLine', '#262B33', roughness=0.5)
    paper = S.paper('WritingPaper', '#F7F1E4')

    if variant == 1:
        S.cylinder('Barrel', 0.075, 1.5, (0.0, 0, 0.082), body, rot=(0, 90, 0), bevel=0.01)
        S.cylinder('Grip', 0.084, 0.32, (-0.55, 0, 0.082), grip, rot=(0, 90, 0), bevel=0.01)
        S.cone('TipCone', 0.02, 0.075, 0.19, (-0.805, 0, 0.082), body, rot=(0, -90, 0), bevel=0.008)
        S.cylinder('TipMetal', 0.022, 0.11, (-0.94, 0, 0.082), metal, rot=(0, 90, 0), bevel=0.005)
        S.cylinder('GoldRing', 0.081, 0.028, (-0.385, 0, 0.082), gold, rot=(0, 90, 0), bevel=0.004)
        S.cylinder('ClickButton', 0.056, 0.13, (0.82, 0, 0.082), clip, rot=(0, 90, 0), bevel=0.01)
        S.cube('PocketClip', (0.55, 0.05, 0.045), (0.48, 0.0, 0.172), clip, bevel=0.018)
        S.cube('ClipRidge', (0.11, 0.062, 0.055), (0.24, 0.0, 0.172), clip, bevel=0.016)
        S.rotate_asset_z(-22)
        return {'direction': (0.42, -1.0, 1.0), 'lens': 70.0, 'margin': 0.9}
    else:
        S.cube('PaperSheet', (1.72, 1.05, 0.012), (0.0, 0.0, 0.006), paper, bevel=0.01)
        S.cylinder('BarrelCut', 0.075, 0.96, (0.39, 0, 0.085), body, rot=(0, 90, 0), bevel=0.01)
        S.cylinder('Grip', 0.087, 0.36, (-0.30, 0, 0.085), grip, rot=(0, 90, 0), bevel=0.01)
        S.cone('TipCone', 0.018, 0.075, 0.20, (-0.58, 0, 0.085), body, rot=(0, -90, 0), bevel=0.008)
        S.cylinder('TipMetal', 0.021, 0.11, (-0.72, 0, 0.085), metal, rot=(0, 90, 0), bevel=0.005)
        S.sphere('InkDrop', 0.018, (-0.795, 0, 0.085), ink, segments=24, rings=12)
        S.cylinder('GoldRing', 0.083, 0.03, (-0.11, 0, 0.085), gold, rot=(0, 90, 0), bevel=0.004)
        S.cube('PocketClip', (0.45, 0.052, 0.05), (0.45, 0.0, 0.176), clip, bevel=0.018)
        S.cube('ClipRidge', (0.1, 0.064, 0.06), (0.21, 0, 0.176), clip, bevel=0.016)
        points = [
            (-1.02 + 1.7 * t, 0.3 - 0.62 * t + 0.11 * math.sin(t * math.pi * 2.2), 0.022)
            for t in [i / 20.0 for i in range(21)]
        ]
        S.tube('InkLineDetail', points, 0.011, ink, closed_caps=True)
        S.rotate_asset_z(-6)
        return {'direction': (0.28, -0.72, 1.0), 'lens': 66.0, 'margin': 0.92, 'zoom': 0.84}


def build_103(variant):
    blue = S.matte('BinderBlue', '#4A6D8C', roughness=0.58, bump={'scale': 85.0, 'strength': 0.15, 'detail': 2.0, 'distance': 0.012})
    blue_dark = S.matte('BinderSpine', '#36536C', roughness=0.6)
    pages = S.paper('BinderPages', '#F5EDDD')
    silver = S.metal('RingSilver', '#BFC5C8', roughness=0.16)
    tab_red = S.matte('TabTerracotta', '#B85A49', roughness=0.65)
    tab_sage = S.matte('TabSage', '#7C957F', roughness=0.65)
    tab_gold = S.matte('TabMustard', '#D2A44F', roughness=0.65)
    hole = S.matte('PunchHole', '#A89A84', roughness=0.9)

    if variant == 1:
        S.cube('LeftCover', (1.18, 2.55, 0.055), (-0.7, 0, 0.035), blue, bevel=0.04)
        S.cube('RightCover', (1.18, 2.55, 0.055), (0.7, 0, 0.035), blue, bevel=0.04)
        S.cube('Spine', (0.22, 2.55, 0.075), (0, 0, 0.045), blue_dark, bevel=0.025)
        S.cube('LeftPages', (1.06, 2.34, 0.13), (-0.62, 0, 0.13), pages, bevel=0.02)
        S.cube('RightPages', (1.06, 2.34, 0.13), (0.62, 0, 0.13), pages, bevel=0.02)
        for ring_index, y_value in enumerate((-0.78, 0.0, 0.78)):
            S.torus(f'Ring_{ring_index}', 0.145, 0.018, (0.0, y_value, 0.18), silver, rot=(0, 90, 0), major_segments=48, minor_segments=12)
            S.cube(f'LeftHole_{ring_index}', (0.085, 0.14, 0.006), (-0.18, y_value, 0.199), hole, bevel=0.03)
            S.cube(f'RightHole_{ring_index}', (0.085, 0.14, 0.006), (0.18, y_value, 0.199), hole, bevel=0.03)
        S.cube('Tab1', (0.13, 0.36, 0.03), (1.32, 0.75, 0.15), tab_red, bevel=0.02)
        S.cube('Tab2', (0.13, 0.36, 0.03), (1.32, 0.25, 0.15), tab_sage, bevel=0.02)
        S.cube('Tab3', (0.13, 0.36, 0.03), (1.32, -0.25, 0.15), tab_gold, bevel=0.02)
        S.rotate_asset_z(-8)
        return {'direction': (0.45, -0.9, 0.95), 'lens': 64.0}
    else:
        S.cube('LeftCoverEdge', (0.75, 2.1, 0.055), (-0.72, 0, 0.035), blue, bevel=0.04)
        S.cube('RightCoverEdge', (0.75, 2.1, 0.055), (0.72, 0, 0.035), blue, bevel=0.04)
        S.cube('Spine', (0.24, 2.1, 0.075), (0, 0, 0.045), blue_dark, bevel=0.025)
        S.cube('LeftPages', (0.66, 1.92, 0.13), (-0.66, 0, 0.13), pages, bevel=0.02)
        S.cube('RightPages', (0.66, 1.92, 0.13), (0.66, 0, 0.13), pages, bevel=0.02)
        for ring_index, y_value in enumerate((-0.62, 0.0, 0.62)):
            S.torus(f'Ring_{ring_index}', 0.16, 0.023, (0.0, y_value, 0.2), silver, rot=(0, 90, 0), major_segments=56, minor_segments=14)
            S.cube(f'PageHoleL_{ring_index}', (0.11, 0.16, 0.008), (-0.2, y_value, 0.2), hole, bevel=0.04)
            S.cube(f'PageHoleR_{ring_index}', (0.11, 0.16, 0.008), (0.2, y_value, 0.2), hole, bevel=0.04)
        S.cube('TabRed', (0.22, 0.82, 0.045), (1.02, 0.5, 0.14), tab_red, bevel=0.025)
        S.cube('TabSage', (0.22, 0.82, 0.045), (1.02, -0.3, 0.14), tab_sage, bevel=0.025)
        return {'direction': (0.2, -0.55, 1.0), 'lens': 62.0}


def build_104(variant):
    navy = S.fabric('CanvasNavy', '#2F4358', scale=190.0, strength=0.35)
    navy_dark = S.fabric('CanvasNavyDark', '#233444', scale=190.0, strength=0.3)
    lining = S.fabric('CanvasLining', '#E7D9C4', scale=150.0, strength=0.25)
    zip_metal = S.metal('ZipperMetal', '#B9A78E', roughness=0.28)
    leather = S.matte('ZipPullLeather', '#A66B46', roughness=0.55)
    wood_pen = S.gloss('PencilOchre', '#D6A24A', roughness=0.35, coat=0.2)
    pen_dark = S.gloss('PenSlate', '#34404A', roughness=0.3, coat=0.3)
    eraser = S.matte('EraserCream', '#EFE1CB', roughness=0.85)

    def pouch(opened=False, detail=False):
        body_w = 2.15 if not detail else 2.0
        S.cube('PouchBody', (body_w, 0.72, 0.52), (0, 0, 0.27), navy, bevel=0.16)
        S.cube('PouchBottom', (body_w - 0.1, 0.62, 0.16), (0, 0, 0.1), navy_dark, bevel=0.07)
        if opened:
            S.cube('Lining', (body_w - 0.34, 0.22, 0.06), (0, -0.05, 0.545), lining, bevel=0.025)
            S.cube('ZipTapeLeft', (body_w - 0.1, 0.1, 0.045), (0, -0.29, 0.545), navy_dark, bevel=0.02)
            S.cube('ZipTapeRight', (body_w - 0.1, 0.1, 0.045), (0, 0.26, 0.545), navy_dark, bevel=0.02)
            for tooth_index in range(18):
                tooth_x = -body_w / 2 + 0.16 + tooth_index * (body_w - 0.32) / 17
                S.cube(f'ToothL_{tooth_index}', (0.045, 0.035, 0.03), (tooth_x, -0.225, 0.56), zip_metal, bevel=0.008)
                S.cube(f'ToothR_{tooth_index}', (0.045, 0.035, 0.03), (tooth_x, 0.20, 0.56), zip_metal, bevel=0.008)
            S.cube('ZipPullBase', (0.12, 0.09, 0.05), (0.78, -0.2, 0.575), leather, bevel=0.02)
            S.cube('ZipPullTab', (0.09, 0.28, 0.035), (0.86, -0.33, 0.56), leather, bevel=0.018)
            S.rod('Pencil1', (-0.45, -0.02, 0.62), (0.32, 0.03, 0.66), 0.045, wood_pen, vertices=16, bevel=0.008)
            S.cone('PencilTip', 0.045, 0.008, 0.11, (0.39, 0.034, 0.665), S.matte('PencilWoodTip', '#D9BC92', roughness=0.7), rot=(0, 90, 0), vertices=24, bevel=0.004)
            S.rod('Pen2', (-0.5, 0.1, 0.61), (0.15, 0.13, 0.64), 0.038, pen_dark, vertices=20, bevel=0.006)
            S.cube('Eraser', (0.2, 0.13, 0.1), (-0.68, 0.06, 0.61), eraser, rot=(0, 0, -8), bevel=0.02)
        else:
            S.cube('ZipBand', (body_w - 0.12, 0.085, 0.07), (0, -0.18, 0.525), navy_dark, bevel=0.03)
            S.cube('ZipTeethLine', (body_w - 0.22, 0.028, 0.035), (0, -0.145, 0.548), zip_metal, bevel=0.01)
            S.cube('ZipPullBase', (0.13, 0.085, 0.055), (0.65, -0.08, 0.55), leather, bevel=0.02)
            S.cube('ZipPullTab', (0.085, 0.25, 0.032), (0.7, -0.22, 0.535), leather, rot=(0, 0, -18), bevel=0.018)
        S.cube('FrontSeam', (body_w - 0.28, 0.014, 0.014), (0, -0.36, 0.37), navy_dark, bevel=0.005)

    if variant == 1:
        pouch(opened=False)
        S.rotate_asset_z(-6)
        return {'direction': (0.55, -1.0, 0.75), 'lens': 66.0}
    else:
        pouch(opened=True, detail=True)
        S.rotate_asset_z(4)
        return {'direction': (0.35, -0.78, 0.95), 'lens': 64.0, 'zoom': 0.78, 'target': (0.0, 0.0, 0.44)}


def build_105(variant):
    white = S.matte('OrganizerWhite', '#EEE9E0', roughness=0.34, coat=0.15)
    white_dark = S.matte('OrganizerShadow', '#D8D0C4', roughness=0.5)
    frosted = S.gloss('FrostedDrawer', '#E8E4DB', roughness=0.28, coat=0.2, alpha=0.82)
    note_red = S.paper('NoteTerracotta', '#CC7864')
    note_cream = S.paper('NoteCream', '#F7EFDF')
    clip_metal = S.metal('ClipMetal', '#C6BCA8', roughness=0.25)
    pen_sage = S.gloss('PenSage', '#7B9580', roughness=0.3, coat=0.25)
    pen_red = S.gloss('PenRed', '#A94B3D', roughness=0.3, coat=0.25)
    wood = S.wood('OrganizerWood', '#D0A36B', '#9B7044')

    def tray(detail=False):
        width = 2.4 if not detail else 2.2
        depth = 1.35
        S.cube('Base', (width, depth, 0.06), (0, 0, 0.03), white, bevel=0.03)
        # outer walls
        S.cube('BackWall', (width, 0.06, 0.62), (0, depth / 2 - 0.03, 0.31), white, bevel=0.03)
        S.cube('FrontWall', (width, 0.06, 0.24), (0, -depth / 2 + 0.03, 0.12), white, bevel=0.03)
        S.cube('LeftWall', (0.06, depth, 0.46), (-width / 2 + 0.03, 0, 0.23), white, bevel=0.03)
        S.cube('RightWall', (0.06, depth, 0.46), (width / 2 - 0.03, 0, 0.23), white, bevel=0.03)
        # inner dividers
        S.cube('MidWall', (0.055, depth - 0.1, 0.42), (-0.35, 0, 0.24), white, bevel=0.02)
        S.cube('RightDivider', (0.05, depth - 0.1, 0.24), (0.52, 0, 0.16), white, bevel=0.02)
        S.cube('FrontDivider', (width - 0.2, 0.05, 0.3), (0.18, 0.18, 0.2), white, bevel=0.02)
        if not detail:
            S.cube('NotePadCream', (0.56, 0.5, 0.13), (0.82, -0.24, 0.15), note_cream, bevel=0.02)
            S.cube('NotePadRed', (0.38, 0.36, 0.09), (0.22, -0.38, 0.125), note_red, rot=(0, 0, 5), bevel=0.015)
            S.rod('PenSage', (-0.92, -0.32, 0.12), (-0.7, 0.28, 0.12), 0.045, pen_sage, vertices=20, bevel=0.01)
            S.rod('PenRed', (-0.74, -0.3, 0.12), (-0.55, 0.25, 0.12), 0.04, pen_red, vertices=20, bevel=0.01)
            for clip_idx in range(5):
                S.torus(f'PaperClip_{clip_idx}', 0.055, 0.011, (0.35 + clip_idx * 0.16, -0.48, 0.1), clip_metal, rot=(0, 0, 20 + clip_idx * 17), major_segments=28, minor_segments=8)
            S.cube('WoodRuler', (1.25, 0.12, 0.035), (0.02, 0.48, 0.12), wood, rot=(0, 0, 2), bevel=0.012)
            for notch in range(8):
                S.cube(f'RulerMark_{notch}', (0.018, 0.07, 0.004), (-0.42 + notch * 0.12, 0.51, 0.14), S.matte('RulerMark', '#7A573C', roughness=0.7), bevel=0.001)
        else:
            S.cube('DrawerFront', (1.0, 0.08, 0.22), (0.63, -0.63, 0.16), frosted, bevel=0.03)
            S.torus('DrawerHandle', 0.12, 0.022, (0.63, -0.7, 0.16), clip_metal, rot=(90, 0, 0), scale=(1.0, 0.65, 1.0), major_segments=32, minor_segments=10)
            S.cube('NoteStack', (0.5, 0.44, 0.12), (0.78, -0.1, 0.14), note_cream, bevel=0.02)
            S.cube('NoteTop', (0.48, 0.4, 0.035), (0.78, -0.1, 0.215), note_red, bevel=0.012)
            for clip_idx in range(6):
                S.torus(f'PaperClip_{clip_idx}', 0.055, 0.011, (0.25 + clip_idx * 0.14, -0.33, 0.1), clip_metal, rot=(0, 0, 15 + clip_idx * 19), major_segments=28, minor_segments=8)

    if variant == 1:
        tray(False)
        S.rotate_asset_z(-5)
        return {'direction': (0.48, -1.0, 0.85), 'lens': 64.0}
    else:
        tray(True)
        S.rotate_asset_z(4)
        return {'direction': (0.32, -0.8, 0.88), 'lens': 64.0, 'zoom': 0.75, 'target': (0.1, -0.15, 0.28)}


def build_106(variant):
    leather = S.matte('JournalLeather', '#8D5A3B', roughness=0.56, bump={'scale': 120.0, 'strength': 0.22, 'detail': 3.0, 'distance': 0.018})
    leather_dark = S.matte('JournalLeatherDark', '#6F442B', roughness=0.58, bump={'scale': 120.0, 'strength': 0.2, 'detail': 3.0, 'distance': 0.015})
    pages = S.paper('JournalPages', '#F2E6CF')
    brass = S.metal('JournalBrass', '#C59A55', roughness=0.24)
    stitch = S.matte('JournalStitch', '#E8D8B8', roughness=0.8)
    ribbon = S.matte('JournalRibbon', '#B95A45', roughness=0.55)

    if variant == 1:
        S.cube('BackCover', (1.55, 2.15, 0.04), (0, 0, 0.025), leather_dark, bevel=0.05)
        S.cube('Pages', (1.45, 2.04, 0.17), (0.02, 0, 0.13), pages, bevel=0.03)
        S.cube('FrontCover', (1.55, 2.15, 0.045), (0, 0, 0.235), leather, bevel=0.055)
        S.cube('Spine', (0.1, 2.15, 0.25), (-0.74, 0, 0.135), leather_dark, bevel=0.04)
        S.cube('WrapStrap', (0.14, 2.2, 0.30), (0.46, 0, 0.135), leather_dark, bevel=0.025)
        S.cube('StrapBuckle', (0.22, 0.3, 0.08), (0.46, -0.42, 0.295), brass, bevel=0.025)
        S.cube('BuckleInner', (0.11, 0.17, 0.02), (0.46, -0.42, 0.34), leather, bevel=0.012)
        S.cube('Bookmark', (0.05, 0.55, 0.012), (-0.12, -1.34, 0.015), ribbon, bevel=0.005)
        S.cube('CoverInset', (1.05, 0.6, 0.012), (-0.15, 0.46, 0.263), leather_dark, bevel=0.03)
        S.torus('CoverEmblem', 0.11, 0.012, (-0.15, 0.46, 0.272), brass, rot=(0, 0, 0), major_segments=40, minor_segments=10)
        S.rotate_asset_z(-10)
        return {'direction': (0.6, -1.0, 0.78), 'lens': 66.0}
    else:
        S.cube('OpenCover', (2.45, 1.88, 0.055), (0, 0, 0.035), leather, bevel=0.045)
        S.cube('LeftPages', (1.05, 1.72, 0.1), (-0.58, 0, 0.115), pages, bevel=0.025)
        S.cube('RightPages', (1.05, 1.72, 0.1), (0.58, 0, 0.115), pages, bevel=0.025)
        S.cube('SpineCrease', (0.09, 1.73, 0.085), (0, 0, 0.12), leather_dark, bevel=0.025)
        for stitch_index in range(7):
            stitch_y = -0.68 + stitch_index * 0.226
            S.cube(f'Stitch_{stitch_index}', (0.016, 0.13, 0.012), (0, stitch_y, 0.166), stitch, bevel=0.005)
        S.cube('CoverEdgeLeft', (0.06, 1.88, 0.058), (-1.2, 0, 0.038), leather_dark, bevel=0.025)
        S.cube('StrapLoose', (0.16, 1.55, 0.05), (1.4, 0.08, 0.035), leather_dark, rot=(0, 0, -6), bevel=0.025)
        S.cube('StrapBuckle', (0.26, 0.28, 0.065), (1.42, -0.48, 0.075), brass, rot=(0, 0, -6), bevel=0.025)
        S.cube('BuckleSlot', (0.14, 0.15, 0.02), (1.42, -0.48, 0.115), leather_dark, rot=(0, 0, -6), bevel=0.01)
        S.tube('RibbonCurve', [(0.05, -0.95, 0.03), (-0.12, -1.12, 0.025), (0.02, -1.3, 0.02), (0.24, -1.32, 0.018)], 0.025, ribbon)
        return {'direction': (0.14, -0.62, 1.0), 'lens': 60.0}


BUILDERS = {
    101: build_101,
    102: build_102,
    103: build_103,
    104: build_104,
    105: build_105,
    106: build_106,
}
