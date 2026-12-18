import math
import os

import bpy
from mathutils import Matrix, Vector


SENSOR_WIDTH = 36.0


def srgb(hex_color):
    value = hex_color.lstrip('#')
    channels = [int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]

    def linear(channel):
        if channel <= 0.04045:
            return channel / 12.92
        return ((channel + 0.055) / 1.055) ** 2.4

    return (linear(channels[0]), linear(channels[1]), linear(channels[2]), 1.0)


def _set_input(node, name, value):
    if name in node.inputs:
        node.inputs[name].default_value = value


def _add_noise_bump(material, scale=35.0, strength=0.18, detail=3.0, distance=0.03):
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    noise = nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = scale
    noise.inputs['Detail'].default_value = detail
    noise.inputs['Roughness'].default_value = 0.55
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = strength
    bump.inputs['Distance'].default_value = distance
    links.new(noise.outputs['Fac'], bump.inputs['Height'])
    links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])


def matte(name, color, roughness=0.72, bump=None, sheen=0.0, coat=0.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get('Principled BSDF')
    _set_input(bsdf, 'Base Color', srgb(color) if isinstance(color, str) else color)
    _set_input(bsdf, 'Roughness', roughness)
    _set_input(bsdf, 'Metallic', 0.0)
    if sheen:
        _set_input(bsdf, 'Sheen Weight', sheen)
        _set_input(bsdf, 'Sheen Roughness', 0.6)
    if coat:
        _set_input(bsdf, 'Coat Weight', coat)
        _set_input(bsdf, 'Coat Roughness', 0.18)
    if bump:
        _add_noise_bump(material, **bump)
    return material


def gloss(name, color, roughness=0.16, metallic=0.0, coat=0.35, alpha=1.0, emission=None, emission_strength=0.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get('Principled BSDF')
    _set_input(bsdf, 'Base Color', srgb(color) if isinstance(color, str) else color)
    _set_input(bsdf, 'Roughness', roughness)
    _set_input(bsdf, 'Metallic', metallic)
    if coat:
        _set_input(bsdf, 'Coat Weight', coat)
        _set_input(bsdf, 'Coat Roughness', 0.12)
    if alpha < 1.0:
        _set_input(bsdf, 'Alpha', alpha)
    if emission is not None:
        _set_input(bsdf, 'Emission Color', srgb(emission))
        _set_input(bsdf, 'Emission Strength', emission_strength)
    return material


def metal(name, color, roughness=0.22):
    return gloss(name, color, roughness=roughness, metallic=1.0, coat=0.0)


def glass(name, color='#E9F2EE', roughness=0.04, transmission=0.95, ior=1.45):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get('Principled BSDF')
    _set_input(bsdf, 'Base Color', srgb(color))
    _set_input(bsdf, 'Roughness', roughness)
    _set_input(bsdf, 'IOR', ior)
    _set_input(bsdf, 'Transmission Weight', transmission)
    return material


def fabric(name, color, scale=110.0, strength=0.28, sheen=0.55):
    return matte(name, color, roughness=0.88, bump={'scale': scale, 'strength': strength, 'detail': 2.0, 'distance': 0.015}, sheen=sheen)


def paper(name, color, scale=55.0, strength=0.12):
    return matte(name, color, roughness=0.82, bump={'scale': scale, 'strength': strength, 'detail': 2.0, 'distance': 0.01})


def ceramic(name, color, roughness=0.22, coat=0.45, speckle=False):
    material = gloss(name, color, roughness=roughness, coat=coat)
    if speckle:
        _add_noise_bump(material, scale=18.0, strength=0.08, detail=2.0, distance=0.01)
    return material


def wood(name, light='#C79A6B', dark='#7D5536', rough=0.55):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    _set_input(bsdf, 'Roughness', rough)
    texcoord = nodes.new('ShaderNodeTexCoord')
    mapping = nodes.new('ShaderNodeMapping')
    mapping.inputs['Scale'].default_value = (0.55, 5.5, 5.5)
    links.new(texcoord.outputs['Generated'], mapping.inputs['Vector'])
    noise = nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 5.5
    noise.inputs['Detail'].default_value = 5.0
    noise.inputs['Roughness'].default_value = 0.62
    noise.inputs['Distortion'].default_value = 0.35
    links.new(mapping.outputs['Vector'], noise.inputs['Vector'])
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[0].color = srgb(dark)
    ramp.color_ramp.elements[1].position = 0.7
    ramp.color_ramp.elements[1].color = srgb(light)
    links.new(noise.outputs['Fac'], ramp.inputs['Fac'])
    links.new(ramp.outputs['Color'], bsdf.inputs['Base Color'])
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = 0.12
    bump.inputs['Distance'].default_value = 0.01
    links.new(noise.outputs['Fac'], bump.inputs['Height'])
    links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])
    return material


def liquid(name, color, roughness=0.08, transmission=0.55):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get('Principled BSDF')
    _set_input(bsdf, 'Base Color', srgb(color))
    _set_input(bsdf, 'Roughness', roughness)
    _set_input(bsdf, 'Transmission Weight', transmission)
    _set_input(bsdf, 'IOR', 1.33)
    return material


def emit(name, color, strength=4.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get('Principled BSDF')
    _set_input(bsdf, 'Base Color', srgb(color))
    _set_input(bsdf, 'Roughness', 0.4)
    _set_input(bsdf, 'Emission Color', srgb(color))
    _set_input(bsdf, 'Emission Strength', strength)
    return material


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


def activate(obj):
    for other in bpy.context.selected_objects:
        other.select_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def _tag(obj):
    obj['asset'] = True
    return obj


def _finish_mesh(obj, mat, smooth=True, bevel=None, weighted=True):
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth and obj.type == 'MESH':
        for polygon in obj.data.polygons:
            polygon.use_smooth = True
    if bevel and bevel > 0:
        modifier = obj.modifiers.new('Bevel', 'BEVEL')
        modifier.width = bevel
        modifier.segments = 4
        modifier.limit_method = 'ANGLE'
        modifier.angle_limit = math.radians(35)
        modifier.harden_normals = True
    if weighted and obj.type == 'MESH':
        modifier = obj.modifiers.new('WeightedNormal', 'WEIGHTED_NORMAL')
        modifier.keep_sharp = True
    return _tag(obj)


def cube(name, size, loc, mat, rot=(0, 0, 0), bevel=0.025, smooth=True):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=[math.radians(a) for a in rot])
    obj = bpy.context.object
    obj.name = name
    obj.scale = (size[0], size[1], size[2])
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish_mesh(obj, mat, smooth=smooth, bevel=bevel)


def cylinder(name, radius, depth, loc, mat, rot=(0, 0, 0), vertices=64, bevel=0.012, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices,
        radius=radius,
        depth=depth,
        location=loc,
        rotation=[math.radians(a) for a in rot],
    )
    obj = bpy.context.object
    obj.name = name
    return _finish_mesh(obj, mat, smooth=smooth, bevel=bevel)


def sphere(name, radius, loc, mat, scale=(1, 1, 1), rot=(0, 0, 0), segments=48, rings=24):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segments,
        ring_count=rings,
        radius=radius,
        location=loc,
        rotation=[math.radians(a) for a in rot],
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish_mesh(obj, mat, smooth=True)


def torus(name, major_radius, minor_radius, loc, mat, rot=(0, 0, 0), scale=(1, 1, 1), major_segments=64, minor_segments=16):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major_radius,
        minor_radius=minor_radius,
        major_segments=major_segments,
        minor_segments=minor_segments,
        location=loc,
        rotation=[math.radians(a) for a in rot],
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish_mesh(obj, mat, smooth=True)


def cone(name, radius1, radius2, depth, loc, mat, rot=(0, 0, 0), vertices=64, bevel=0.01):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
        location=loc,
        rotation=[math.radians(a) for a in rot],
    )
    obj = bpy.context.object
    obj.name = name
    return _finish_mesh(obj, mat, smooth=True, bevel=bevel)


def plane(name, size, loc, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=loc, rotation=[math.radians(a) for a in rot])
    obj = bpy.context.object
    obj.name = name
    obj.scale = (size[0], size[1], 1.0)
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish_mesh(obj, mat, smooth=False, weighted=False)


def rod(name, p1, p2, radius, mat, vertices=24, bevel=0.01):
    start = Vector(p1)
    end = Vector(p2)
    delta = end - start
    length = delta.length
    midpoint = (start + end) / 2.0
    rotation = delta.to_track_quat('Z', 'Y').to_euler()
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices,
        radius=radius,
        depth=length,
        location=midpoint,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    return _finish_mesh(obj, mat, smooth=True, bevel=bevel)


def tube(name, points, radius, mat, cyclic=False, closed_caps=True, resolution=3):
    curve = bpy.data.curves.new(name + 'Curve', 'CURVE')
    curve.dimensions = '3D'
    curve.resolution_u = 16
    curve.bevel_depth = radius
    curve.bevel_resolution = resolution
    curve.use_fill_caps = closed_caps
    spline = curve.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for index, point in enumerate(points):
        spline.points[index].co = (point[0], point[1], point[2], 1.0)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, curve)
    bpy.context.scene.collection.objects.link(obj)
    curve.materials.append(mat)
    activate(obj)
    bpy.ops.object.convert(target='MESH')
    obj = bpy.context.object
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return _tag(obj)


def arc_points(center, radius, start_deg, end_deg, count=32, plane='xz', y_value=0.0):
    points = []
    cx, cy, cz = center
    for index in range(count + 1):
        angle = math.radians(start_deg + (end_deg - start_deg) * index / count)
        value = radius * math.cos(angle)
        value2 = radius * math.sin(angle)
        if plane == 'xz':
            points.append((cx + value, cy + y_value, cz + value2))
        elif plane == 'xy':
            points.append((cx + value, cy + value2, cz))
        else:
            points.append((cx + y_value, cy + value, cz + value2))
    return points


def poly_extrude(name, points2d, thickness, loc, mat, rot=(0, 0, 0), scale=1.0, bevel=0.04):
    count = len(points2d)
    half = thickness / 2.0
    vertices = []
    for x, y in points2d:
        vertices.append((x * scale, y * scale, -half))
    for x, y in points2d:
        vertices.append((x * scale, y * scale, half))
    faces = []
    faces.append(list(range(count - 1, -1, -1)))
    faces.append(list(range(count, count * 2)))
    for index in range(count):
        next_index = (index + 1) % count
        faces.append([index, next_index, count + next_index, count + index])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    return _finish_mesh(obj, mat, smooth=True, bevel=bevel)


def lathe(name, profile, mat, loc=(0, 0, 0), rot=(0, 0, 0), segments=64, scale=(1, 1, 1)):
    vertices = []
    rings = []
    for radius, z_value in profile:
        if radius <= 1e-6:
            rings.append([len(vertices)])
            vertices.append((0.0, 0.0, z_value))
        else:
            ring = []
            for index in range(segments):
                angle = 2.0 * math.pi * index / segments
                ring.append(len(vertices))
                vertices.append((radius * math.cos(angle), radius * math.sin(angle), z_value))
            rings.append(ring)
    faces = []
    for index in range(len(rings) - 1):
        lower = rings[index]
        upper = rings[index + 1]
        if len(lower) == 1 and len(upper) == 1:
            continue
        if len(lower) == 1:
            apex = lower[0]
            for j in range(segments):
                faces.append([apex, upper[(j + 1) % segments], upper[j]])
        elif len(upper) == 1:
            apex = upper[0]
            for j in range(segments):
                faces.append([lower[j], lower[(j + 1) % segments], apex])
        else:
            for j in range(segments):
                next_j = (j + 1) % segments
                faces.append([lower[j], lower[next_j], upper[next_j], upper[j]])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    obj.scale = scale
    activate(obj)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish_mesh(obj, mat, smooth=True, bevel=None, weighted=False)


def _build_cyclorama(scene, backdrop_mat):
    profile = [(-10.0, 0.0), (-4.0, 0.0), (0.0, 0.0), (1.8, 0.0)]
    curve_radius = 1.8
    curve_center_y = 1.8
    curve_center_z = 1.8
    for step in range(1, 17):
        angle = -math.pi / 2.0 + (math.pi / 2.0) * step / 16.0
        profile.append((curve_center_y + curve_radius * math.cos(angle), curve_center_z + curve_radius * math.sin(angle)))
    profile.append((curve_center_y + curve_radius, 12.0))

    vertices = []
    width = 12.0
    for y_value, z_value in profile:
        vertices.append((-width, y_value, z_value))
        vertices.append((width, y_value, z_value))
    faces = []
    for index in range(len(profile) - 1):
        base = index * 2
        faces.append([base, base + 2, base + 3, base + 1])
    mesh = bpy.data.meshes.new('StudioCyclorama')
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new('StudioCyclorama', mesh)
    scene.collection.objects.link(obj)
    mesh.materials.append(backdrop_mat)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def _add_area_light(scene, name, location, energy, size, color=(1.0, 1.0, 1.0), target=(0.0, 0.0, 0.7)):
    data = bpy.data.lights.new(name, 'AREA')
    data.energy = energy
    data.shape = 'DISK'
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    direction = Vector(target) - Vector(location)
    obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    return obj


def setup_studio(backdrop='#E9DCC9', floor_color=None, res=(640, 640), samples=40, light_scale=1.0, backdrop_roughness=0.86):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'GPU'
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type = 'CUDA'
    prefs.get_devices()
    for device in prefs.devices:
        device.use = device.type == 'CUDA'
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 8
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 4
    scene.cycles.transmission_bounces = 8
    scene.cycles.transparent_max_bounces = 8
    scene.cycles.caustics_reflective = False
    scene.cycles.caustics_refractive = False
    scene.render.resolution_x = res[0]
    scene.render.resolution_y = res[1]
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    scene.render.image_settings.color_depth = '8'
    scene.render.image_settings.compression = 75
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = 'AgX'
        scene.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    scene.view_settings.exposure = -0.25

    world = bpy.data.worlds.new('StudioWorld')
    scene.world = world
    world.use_nodes = True
    background = world.node_tree.nodes.get('Background')
    background.inputs[0].default_value = srgb('#F1E6D7')
    background.inputs[1].default_value = 0.28

    backdrop_mat = matte('StudioBackdrop', backdrop, roughness=backdrop_roughness, bump={'scale': 8.0, 'strength': 0.05, 'detail': 2.0, 'distance': 0.02})
    _build_cyclorama(scene, backdrop_mat)

    _add_area_light(scene, 'KeyLight', (-4.2, -4.2, 5.2), 610 * light_scale, 4.2, (1.0, 0.92, 0.82), (0.0, 0.0, 0.6))
    _add_area_light(scene, 'FillLight', (4.8, -2.6, 3.2), 175 * light_scale, 5.0, (0.86, 0.92, 1.0), (0.0, 0.0, 0.7))
    _add_area_light(scene, 'RimLight', (1.0, 3.2, 4.8), 330 * light_scale, 3.2, (1.0, 0.94, 0.86), (0.0, 0.0, 0.8))
    return scene


def _asset_corners():
    bpy.context.view_layer.update()
    corners = []
    for obj in bpy.data.objects:
        if not obj.get('asset'):
            continue
        if obj.type not in {'MESH', 'CURVE'}:
            continue
        for corner in obj.bound_box:
            world = obj.matrix_world @ Vector(corner)
            corners.append(world)
    return corners


def snapshot_objects():
    return set(bpy.data.objects)


def transform_since(before, loc=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), pivot=(0.0, 0.0, 0.0), scale=None):
    from mathutils import Euler

    rotation = Euler([math.radians(a) for a in rot], 'XYZ').to_matrix().to_4x4()
    scale_matrix = Matrix.Identity(4)
    if scale is not None:
        if isinstance(scale, (int, float)):
            scale = (float(scale), float(scale), float(scale))
        scale_matrix = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    transform = (
        Matrix.Translation(Vector(loc))
        @ Matrix.Translation(Vector(pivot))
        @ rotation
        @ scale_matrix
        @ Matrix.Translation(-Vector(pivot))
    )
    bpy.context.view_layer.update()
    for obj in bpy.data.objects:
        if obj not in before and obj.get('asset'):
            obj.matrix_world = transform @ obj.matrix_world


def rotate_asset_z(angle_degrees, pivot=(0.0, 0.0, 0.0)):
    transform = (
        Matrix.Translation(Vector(pivot))
        @ Matrix.Rotation(math.radians(angle_degrees), 4, 'Z')
        @ Matrix.Translation(-Vector(pivot))
    )
    for obj in bpy.data.objects:
        if obj.get('asset'):
            obj.matrix_world = transform @ obj.matrix_world


def set_camera(direction=(0.55, -1.0, 0.6), target=None, lens=68.0, margin=0.84, zoom=1.0):
    corners = _asset_corners()
    if not corners:
        raise RuntimeError('No asset geometry to frame')
    minimum = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    maximum = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (minimum + maximum) / 2.0
    if target is not None:
        center = Vector(target)
    cam_dir = Vector(direction).normalized()
    forward = (-cam_dir).normalized()
    right = forward.cross(Vector((0.0, 0.0, 1.0)))
    if right.length < 1e-5:
        right = Vector((1.0, 0.0, 0.0))
    right.normalize()
    cam_up = right.cross(forward).normalized()
    tan_half = (SENSOR_WIDTH / 2.0) / lens
    required = 0.0
    for corner in corners:
        relative = corner - center
        x_value = abs(relative.dot(right))
        y_value = abs(relative.dot(cam_up))
        z_value = relative.dot(cam_dir)
        required = max(required, z_value + x_value / (tan_half * margin), z_value + y_value / (tan_half * margin))
    distance = max(required * zoom, 0.6)
    location = center + cam_dir * distance

    camera_data = bpy.data.cameras.new('StudioCamera')
    camera_data.lens = lens
    camera_data.sensor_width = SENSOR_WIDTH
    camera_data.clip_start = 0.01
    camera_data.clip_end = 100.0
    camera = bpy.data.objects.new('StudioCamera', camera_data)
    bpy.context.scene.collection.objects.link(camera)
    bpy.context.scene.camera = camera
    camera.location = location
    view_direction = center - location
    camera.rotation_euler = view_direction.to_track_quat('-Z', 'Y').to_euler()
    return camera


def render_to(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene = bpy.context.scene
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def simple_studio_object():
    return bpy.context.scene
