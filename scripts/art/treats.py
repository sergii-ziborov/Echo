"""Render the two Christmas pickups for iPhone and Watch.

blender -b -t 3 -P scripts/art/treats.py

Both use the camera, materials and lighting from the town miniatures.
"""
from pathlib import Path
import sys

art = Path(__file__).resolve().parent
sys.argv.append('noop')
exec((art / 'winter.py').read_text())
exec((art / 'miniatures.py').read_text())

s.render.resolution_percentage = 100
s.render.image_settings.file_format = 'PNG'
s.cycles.samples = 36
s.view_settings.exposure = -.20
# Broad, cool fill keeps the milk white and the icing readable against
# dark streets, while the warm key still picks out the toasted crust.
fill = obj(b.data.lights.new('Ice bounce', 'AREA'), (3.8, -5.5, .8))
fill.data.energy = 368
fill.data.color = (.78, .93, 1)
fill.data.shape = 'DISK'
fill.data.size = 6
fill.rotation_euler = (-fill.location).to_track_quat('-Z', 'Y').to_euler()

icing = 'FFFBE9'
crust = '9D4117'
dough = 'E38A32'
cinnamon = '6E2F17'
chocolate = '341625'
cherry = 'EB1432'
berryJam = '9C0929'
pistachio = '12B47C'
butter = 'FFBE20'


def shader(material):
    return paint(material).node_tree.nodes.get('Principled BSDF')


# A matte, fine-pored crumb with a little irregularity in the bake.
nodes = paint(dough).node_tree.nodes
links = paint(dough).node_tree.links
grain = nodes.new('ShaderNodeTexNoise')
grain.inputs['Scale'].default_value = 70
grain.inputs['Detail'].default_value = 4
bump = nodes.new('ShaderNodeBump')
bump.inputs['Strength'].default_value = .46
bump.inputs['Distance'].default_value = .027
links.new(grain.outputs['Fac'], bump.inputs['Height'])
links.new(bump.outputs['Normal'], shader(dough).inputs['Normal'])
shader(dough).inputs['Roughness'].default_value = .77
for colour in [cherry, pistachio, chocolate, butter]:
    shader(colour).inputs['Roughness'].default_value = .22
    shader(colour).inputs['Coat Weight'].default_value = .21


def outline(half, steps=5):
    """Smooth a symmetrical cutter, clockwise from the top."""
    points = [Vector(pt) for pt in half] + [Vector((-x, z)) for x, z in half[-2:0:-1]]
    for i in range(len(points)):
        a, c, d, e = [points[(i+j) % len(points)] for j in (-1, 0, 1, 2)]
        for k in range(steps):
            t = k/steps
            yield (2*c + (-a+d)*t + (2*a-5*c+4*d-e)*t*t + (-a+3*c-3*d+e)*t*t*t)*.5


def dough_body():
    ring = list(outline([
        (0, 1.88), (.35, 1.81), (.65, 1.60), (.83, 1.29), (.85, .97),
        (.75, .68), (.57, .45), (.73, .41), (1.20, .51), (1.46, .48),
        (1.64, .33), (1.68, .09), (1.59, -.13), (1.41, -.25), (.90, -.35),
        (.71, -.46), (.77, -.71), (1.03, -1.22), (1.05, -1.48),
        (.89, -1.72), (.61, -1.83), (.35, -1.75), (.15, -1.50), (0, -1.39)
    ]))
    count = len(ring)
    normals = []
    for k in range(count):
        dx, dz = ring[(k+1) % count] - ring[k-1]
        normals.append(Vector((dz, -dx)).normalized())

    def inset(amount):
        return [p + n * amount for p, n in zip(ring, normals)]

    verts, faces = [], []
    # Rolled edge profiles, from the bottom of the cookie to the iced side.
    for i, (shrink, y) in enumerate([(.087, .21), (.025, .17), (0, .11),
                                     (0, -.06), (.018, -.125), (.056, -.175),
                                     (.116, -.202), (.159, -.207)]):
        verts += [(x, y, z) for x, z in inset(shrink)]
        if i:
            for k in range(count):
                j, l = i*count+k, i*count+(k+1) % count
                faces.append((j-count, l-count, l, j))
    faces += [tuple(range(count)), tuple(range(len(verts)-count, len(verts)))]
    surface(verts, faces, dough)
    mesh = parts[-1].data
    mesh.materials.append(paint(crust))
    mesh.materials.append(paint(cinnamon))
    edit = bmesh.new()
    edit.from_mesh(mesh)
    for f in edit.faces:
        depth = f.calc_center_median().y
        f.material_index = 2 if depth > .10 else 1 if depth > -.13 else 0
        if len(f.verts) > 4:
            f.smooth = False
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(mesh)
    edit.free()
    icing_path = [(x, -.222, z, .046) for x, z in inset(.144)]
    sweep(icing_path + icing_path[:2], icing, n=10, steps=1)


def cookie():
    dough_body()
    for side in [-1, 1]:
        # Dark chocolate drops with little raised sugar catches.
        x = side*.288
        ball(x, -.25, 1.19, .209, .123, .247, chocolate)
        ball(x-.032, -.313, 1.235, .067, .025, .064, icing)
        ball(.478*side, -.232, .993, .203, .045, .119, 'FF554A')
        sweep([(side*(1.181+.043*sin(k*pi/2)+k*.014), -.223, -.149+k*.084, .044)
               for k in range(7)], icing)
        sweep([(side*(.34+.082*k), -.225, -1.18-k*.036+.062*sin(k*1.55), .047)
               for k in range(7)], icing)
        # A plump loop of boiled cherry candy, pinched at the knot.
        sweep([(side*.052, -.301, .322, .094), (side*.228, -.32, .328, .153),
               (side*.333, -.315, .336, .19), (side*.402, -.296, .339, .127),
               (side*.421, -.287, .352, .02)], cherry, n=18, flat=1.18)
        sweep([(side*.108, -.431, .33, .018), (side*.233, -.471, .34, .032),
               (side*.309, -.50, .34, .008)], berryJam)
    ball(0, -.452, .32, .279, .181, .286, cherry)
    for i, col in enumerate((pistachio, butter, cherry)):
        z = -.091 - i*.389
        ball(0, -.236, z, .333, .077, .333, icing)
        ball(0, -.283, z, .282, .192, .282, col)
    smile = [(x*.36, -.242, .79+.189*x*x, .060) for x in [-1, -.72, -.38, 0, .38, .72, 1]]
    sweep(smile, icing)
    for end in [smile[0], smile[-1]]:
        ball(*end[:3], .12, .12, .12, icing)


def lathe(profile, colour, n=80):
    verts, faces = [], []
    for i, (z, radius) in enumerate(profile):
        for k in range(n):
            a = 2*pi*k/n
            verts.append((radius*sin(a), -radius*cos(a), z))
            if i:
                j, l = i*n+k, i*n+(k+1) % n
                faces.append((j-n, l-n, l, j))
    faces.extend([tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))])
    surface(verts, faces, colour)


def milk_bottle():
    porcelain = 'FFFDF1'
    glass = 'A3E0F3'
    for colour in (porcelain, glass):
        mat = shader(colour)
        mat.inputs['Roughness'].default_value = .21
        mat.inputs['Coat Weight'].default_value = .56
        mat.inputs['Coat Roughness'].default_value = .12
    # Milk-filled enamel glass, a heavy blue foot and rolled neck.
    lathe([(-1.81, .67), (-1.81, .82), (-1.78, .94), (-1.70, .993),
           (-1.62, 1.0), (-1.48, .977)], glass)
    lathe([(-1.692, .84), (-1.678, .956), (-1.61, .999), (-1.54, 1),
           (.018, 1), (.18, .99), (.34, .949), (.49, .877), (.81, .655),
           (.916, .594), (1.04, .551), (1.176, .538), (1.48, .538)], porcelain)
    lathe([(1.24, .531), (1.25, .593), (1.29, .646), (1.356, .65),
           (1.407, .604), (1.444, .54)], glass)
    lathe([(1.38, .54), (1.39, .658), (1.435, .691), (1.68, .691),
           (1.732, .681), (1.778, .626), (1.79, .557), (1.79, .17)], cherry)
    for k in range(36):
        a = k*pi/18
        cyl(.69*sin(a), -.69*cos(a), 1.568, .038, .227, 'D50B32', n=10)
    cyl(0, 0, 1.79, 1.03, .024, berryJam, n=56)
    lathe([(1.062, .54), (1.075, .586), (1.113, .59), (1.142, .546)], gilt)
    # A red paper sleeve with gold edges and a raised white heart.
    lathe([(-1.274, .99), (-1.259, 1.012), (-1.216, 1.021),
           (-.114, 1.021), (-.064, 1.012), (-.059, .991)], 'DA1032')
    for z in [-1.219, -.112]:
        lathe([(z-.026, 1.009), (z-.024, 1.027), (z+.024, 1.027), (z+.026, 1.009)], gilt)
    for side in [-1, 1]:
        for k in range(3):
            a = side*(.721+k*.30)
            ball(sin(a)*1.023, -cos(a)*1.023, -.683, .102, .102, .102, icing)
    heart = list(outline([(0, .239), (.18, .369), (.355, .339), (.432, .172),
                          (.374, -.050), (.138, -.267), (0, -.393)]))
    plank([(x*1.13, z*1.13-.656) for x, z in heart], -1.003, .115, berryJam)
    plank([(x, z-.64) for x, z in heart], -1.07, .087, icing)
    # The highlights follow the curved shoulders and the lip of the glass.
    sweep([(-.47, -.344, .889, .009), (-.627, -.458, .61, .054),
           (-.731, -.56, .387, .066), (-.779, -.604, .176, .039),
           (-.783, -.61, .066, .004)], 'FFFFFF+')
    for x in [-.753, .753]:
        ball(x, -.669, -1.517, .089, .055, .154, 'FFFFFF+')


def export(name, yaw, elevation, roll):
    camera.rotation_euler = (Matrix.Rotation(rad(yaw), 3, 'Z')
                             @ Matrix.Rotation(rad(90-elevation), 3, 'X')
                             @ Matrix.Rotation(rad(roll), 3, 'Z')).to_euler()
    frame = camera.rotation_euler.to_matrix()
    b.context.view_layer.update()
    points = [frame.inverted() @ (o.matrix_world @ v.co) for o in parts for v in o.data.vertices]
    bounds = [(min(v[i] for v in points), max(v[i] for v in points)) for i in [0, 1]]
    camera.location = frame @ Vector([sum(pair)/2 for pair in bounds] + [16])
    camera.data.ortho_scale = max(hi-lo for lo, hi in bounds)*1.065
    for folder, px in [('Echo/Christmas/Flight/Art', 192), ('EchoWatch/FlightArt', 96)]:
        s.render.resolution_x = s.render.resolution_y = px
        s.render.filepath = str(root / folder / (name + '.png'))
        b.ops.render.render(write_still=True)
    for part in parts:
        b.data.meshes.remove(part.data, do_unlink=True)
    parts.clear()


cookie()
export('gingerbread', 11, 14, -12)
milk_bottle()
export('milk', -4, 14, 13)
