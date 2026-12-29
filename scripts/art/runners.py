"""Multi-angle reindeer gallop, in the same flight plane as driver.py.

SANTA_RUNNERS=build/39/runners blender -b -t 3 -P scripts/art/runners.py -- all
swift scripts/art/pack_flight.swift build/39 runners
Use 'preview' to render selected views first. Strip packing is a separate step.
"""
from pathlib import Path
import os
import sys

art = Path(__file__).resolve().parent
preview = sys.argv[-1] == 'preview'
sys.argv.append('noop')
exec((art / 'winter.py').read_text())
exec((art / 'miniatures.py').read_text())
outdir = Path(os.environ.get('SANTA_RUNNERS', root / 'build/38/runners'))
outdir.mkdir(parents=True, exist_ok=True)
s.render.resolution_x = s.render.resolution_y = 96
s.render.resolution_percentage = 100
s.render.image_settings.file_format = 'PNG'
s.cycles.samples = 14
s.cycles.max_bounces = 3
s.cycles.diffuse_bounces = 1
s.view_settings.exposure = -0.21
camera.data.ortho_scale = 4.45
camera.rotation_euler = (rad(44), 0, 0)
camera.location = Vector((0, 0, 1.1)) + camera.rotation_euler.to_matrix() @ Vector((0, 0, 16))

# At full reach the animal floats. The first forehoof lands and sweeps
# back, the hind feet gather underneath it, then fire on the next leap.
# Each key is a set of joint angles relative to the ground in degrees.
front_angles = [
    (8, 12, 18), (27, 17, 26), (47, 38, 53), (65, 65, 80),
    (95, 96, 108), (108, 133, 160), (70, 145, 185), (35, 144, 202),
    (15, 120, 191), (-6, 80, 160), (-8, 45, 94), (-3, 20, 39),
]
hind_angles = [
    (51, 2, 7, 22), (79, 13, 16, 49), (113, 23, 49, 100), (132, 34, 87, 138),
    (153, 54, 115, 153), (147, 62, 125, 152), (134, 58, 112, 127), (121, 45, 92, 108),
    (100, 31, 72, 91), (79, 17, 46, 62), (63, 8, 30, 41), (50, 2, 15, 24),
]


def cyclic(keys, phase):
    # C1 interpolation for the staggered left and right legs across the seam.
    i = math.floor(phase)
    t = phase - i
    for a, c, d, e in zip(*(keys[(i + j) % len(keys)] for j in (-1, 0, 1, 2))):
        yield rad(c + 0.5*t*((d-a) + t*((2*a-5*c+4*d-e) + t*(-a+3*c-3*d+e))))


def running_leg(phase, side, fore, pivot, coat):
    # A foreleg and its diagonal hind leg gather together. The two hooves
    # in each pair touch down about one sixth of a cycle apart.
    beat = phase + side * (.92 if fore else -.81)
    reach = cos(beat * pi / 6)
    x, z = pivot
    if fore:
        x += .061*reach
        sign = 1
        angles = cyclic(front_angles, beat)
        lengths = (.475, .485, .258)
        radii = (.222, .128, .091, .075)
    else:
        x -= .045*reach
        sign = -1
        angles = cyclic(hind_angles, beat)
        lengths = (.372, .414, .352, .158)
        radii = (.267, .183, .128, .092, .079)
    y = side * (.304 if fore else .337)
    leg = [(x, y, z, radii[0])]
    for j, (angle, length) in enumerate(zip(angles, lengths)):
        x += sign*length*cos(angle)
        z -= length*sin(angle)
        # The hind legs pass just outside the folded front knees.
        y += side * (.018 + .021*reach + (.022 if not fore else 0))
        leg.append((x, y, z, radii[j+1]))
    skin = coat if side < 0 else '793726'
    ball(leg[0][0], leg[0][1]*.69, leg[0][2],
         .634 if fore else .784, .556, .741 if fore else .823, skin)
    sweep(leg, skin, n=12)
    # Dark hocks, white fetlocks and a glossy hoof are separate pieces,
    # so the kick survives the high camera angle and reduction to Watch size.
    hock = leg[-3]
    ankle = leg[-2]
    sweep([(*hock[:3], .122), (*ankle[:3], .098), (x, y, z, .082)], '60312A', n=10)
    x0, y0, z0, _ = ankle
    sweep([(x0*.68+x*.32, y0*.68+y*.32, z0*.68+z*.32, .106),
           (x, y, z, .088)], 'FFDE9B', n=10, steps=2)
    hoof = ball(x, y, z, .278, .218, .197, '271D2B')
    hoof.rotation_euler.y = math.atan2(z0-z, x-x0) - sign*.39


def rack(side, lead):
    # Main beams kick outwards, then back in towards the crown. A brow
    # tine points forwards, separating the fork from the ears in profile.
    gold = 'F6B545' if lead else 'C78540'
    tips = 'FFF2AD' if lead else 'FFDC93'
    def branch(points, color):
        stem = []
        for x, y, z, r in points:
            # Above the pedicle the crown curves upwards and forward.
            # This clears the near ear when the camera sees a profile.
            curl = max(0, z - .42)
            stem.append((x + .16*curl*curl, side*(y - .17*curl), z + .25*curl, r*1.07))
        sweep(stem, color, n=10)
    beam = [(-.115,.241,.296,.12),(-.21,.34,.506,.105),
            (-.48,.554,.672,.098),(-.767,.806,.822,.083),
            (-.914,1.034,.964,.064),(-.921,1.094,1.116,.024)]
    branch(beam, gold)
    for fork in [
        [(-.21,.347,.487,.088),(.021,.50,.680,.078),(.185,.59,.877,.029)],
        [(-.464,.548,.666,.088),(-.426,.662,.907,.073),(-.277,.763,1.069,.031)],
        [(-.755,.802,.814,.079),(-.699,.895,1.029,.066),(-.614,.973,1.176,.023)],
        [(-.895,.998,.933,.058),(-1.095,1.06,1.035,.043),(-1.157,1.097,1.132,.018)],
    ]:
        branch(fork, gold)
        x0,y0,z0,r0 = fork[1]
        x1,y1,z1,r1 = fork[-1]
        branch([(x0,y0,z0,r0+.004), (x1,y1,z1,r1+.004)], tips)
    ball(-.128, .27*side, .374, .243,.226,.182, gilt)


def face(t, lead, coat, ivory, origin):
    start = len(parts)
    for side in (-1, 1):
        ear_start = len(parts)
        # The pinna opens forwards. The soft tip lags behind each nod.
        tip = .41 + .086*sin(t-.81+side*.27)
        sweep([(-.01,.31*side,.154,.095),(-.152,.559*side,.264,.182),
               (-.336,.821*side,tip,.023)], coat, n=14, flat=.72)
        sweep([(.037,.367*side,.21,.045),(-.068,.583*side,.317,.106),
               (-.262,.771*side,tip+.015,.016)], 'F5A56A', flat=.65)
        group(ear_start, (0,0,0), yaw=rad(8)*side*sin(t-.89), pitch=side*rad(8)*cos(t+.14))
        rack(side, lead)
    ball(.026, 0, .024, 1.061, 1.012, 1.006, coat)
    # A cream blaze, broad cheek patches and dark glassy eyes read from
    # the front and both three-quarter views even on the tiny leader.
    ball(.454, 0, -.062, .807, .79, .567, ivory)
    sweep([(.181,0,.47,.054),(.352,0,.36,.11),(.511,0,.167,.078)], 'FFD08B', flat=.66)
    for side in (-1, 1):
        ball(.304,.335*side,.041,.345,.233,.271,'F9B675')
        eye = ball(.324, .382*side, .19, .232, .205, .263, '241727')
        eye.rotation_euler.y = -.19
        ball(.363, .445*side, .255, .091, .082, .094, pearl)
        brow = ball(.19, .307*side, .366, .231, .126, .091, 'FFD785')
        brow.rotation_euler.y = .24
    nose = 'F00015+' if lead else '331A22'
    shader = paint(nose).node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .23
    if lead:
        shader.inputs['Emission Strength'].default_value = .73
    ball(.731, 0, .055, .433 if lead else .352, .515 if lead else .433, .423 if lead else .345, nose)
    ball(.80, -.106, .21 if lead else .17, .115, .101, .098, pearl)
    nod = Matrix.Rotation(rad(8.1)*sin(t-.18)-rad(3.1), 4, 'Y')
    for part in parts[start:]:
        part.matrix_world = nod @ part.matrix_basis
    group(start, origin, 1, rad(3.6)*sin(t-.63)-rad(2), rad(4.2)*cos(t-.19))


def deer_model(lead, phase):
    t = phase * pi / 6
    coat = 'C8652E' if lead else 'A64823'
    ivory = 'FFEBCC'
    metal = 'FFD358' if lead else 'FFC76B'
    strap = 'CF0928' if lead else 'B71030'
    fur = paint(coat).node_tree.nodes.get('Principled BSDF')
    fur.inputs['Roughness'].default_value = .72
    fur.inputs['Sheen Weight'].default_value = .16
    # The chest sinks into the foreleg catch while the hindquarters lift.
    # On push-off the rotation reverses, with a smaller head movement.
    reach = cos(t)
    pitch = sin(t - .22)
    spine = 1.003 + .046*cos(2*t-.23) + .035*reach
    fore_x, fore_z = .321 + .076*reach, spine - .14*pitch
    hip_x, hip_z = -.627 - .079*reach, spine + .133*pitch
    for side in (1, -1):
        running_leg(phase, side, False, (hip_x, hip_z), coat)
        running_leg(phase, side, True, (fore_x, fore_z), coat)

    body = ball(-.204, 0, spine, 1.795+.147*reach, .945, .929+.044*cos(t+.55), coat)
    body.rotation_euler.y = .153*pitch
    belly = ball(-.162, 0, spine-.244, 1.396, .776, .543, ivory)
    belly.rotation_euler.y = .14*pitch
    ball(hip_x-.232, 0, hip_z, .563, .726, .582, ivory)
    flick = .153*sin(t-.87)
    sweep([(hip_x-.226, 0, hip_z+.1, .139),
           (hip_x-.459, .041*sin(t), hip_z+.245+.47*flick, .177),
           (hip_x-.723, .119*sin(t-.5), hip_z+.308+flick, .033)], ivory)
    neck = (fore_x+.171+.081*reach, 0, fore_z+.344)
    head = (fore_x+.487+.082*reach, .029*sin(t+.45), 1.547-.103*sin(t-.49)-.043*reach)
    sweep([(fore_x, 0, fore_z, .422), (*neck, .387), (*head, .33)], coat, n=16)
    # The winter ruff fans down from the jaw and moves with the brisket.
    sweep([(fore_x+.321,0,fore_z+.484,.23),(fore_x+.417,0,fore_z+.213,.373),
           (fore_x+.504,0,fore_z-.066,.239),(fore_x+.387,0,fore_z-.421,.048)], ivory, n=16)
    for side in (-1, 1):
        y = side*.487
        for off, depth, height in [(-.07,.411,.267),(.12,.415,.283),(.009,.465,.18)]:
            ball(hip_x+off,side*depth,hip_z+height,.12,.089,.095,'FFD68E')
        # Two tufts from the bib curl around the outside of the brisket.
        sweep([(fore_x+.351,y*.46,fore_z+.37,.16),
               (fore_x+.468,y*.575,fore_z+.089,.142),
               (fore_x+.421,y*.594,fore_z-.202,.018)], ivory, n=10)
        # Curved chest strap and a gold-edged girth with a broad saddle
        # buckle, around the same trace anchor as the game rig.
        sweep([(hip_x-.147, y*.74, hip_z+.174, .048), (-.264, y*1.023, spine-.042, .049),
               (fore_x+.162, y*.988, fore_z+.098, .054)], '502534')
        girth = [(-.217, 0, spine+.464, .104), (-.23, y*.772, spine+.329, .108),
                 (-.198, y*1.021, spine-.032, .103), (-.114, y*.783, spine-.313, .098),
                 (-.067, 0, spine-.451, .07)]
        sweep(girth, strap)
        for shift in (-.081,.081):
            sweep([(x+shift, v*1.016, h+.01, .034) for x,v,h,r in girth], metal, n=8)
        ball(-.20, side*.558, spine-.06, .259, .138, .254, metal)
        ball(-.20, side*.618, spine-.06, .12, .045, .111, '742230')
        sweep([(fore_x-.057, 0, fore_z+.526, .092), (fore_x+.044, y*.81, fore_z+.431, .112),
               (fore_x+.284, y*.971, fore_z+.222, .121), (fore_x+.573, 0, fore_z+.118, .092)], strap)
        chime = fore_z+.137+.047*sin(t-.61)
        ball(fore_x+.321, y*1.027, chime, .277, .234, .293, metal)
        ball(fore_x+.322, y*1.247, chime-.039, .069,.062,.073, '582428')
    ball(-.215, 0, spine+.513, .288, .332, .144, metal)
    if lead:
        ball(-.214, 0, spine+.571, .155, .161, .088, 'DB1535')
    face(t, lead, coat, ivory, head)


for lead in (False, True):
    for phase in ((0, 3, 6, 9) if preview else range(12)):
        deer_model(lead, phase)
        b.context.view_layer.update()
        bind = [part.matrix_world.copy() for part in parts]
        for view in ((0, 5, 9, 14, 18) if preview else range(19)):
            turn = Matrix.Rotation(rad(view*10-90), 4, 'Z')
            for part, rest in zip(parts, bind):
                part.matrix_world = turn @ rest
            kind = 'lead' if lead else 'deer'
            s.render.filepath = str(outdir / f'{kind}-{view:02d}-{phase:02d}.png')
            b.ops.render.render(write_still=True)
        for part in parts:
            b.data.meshes.remove(part.data, do_unlink=True)
        parts.clear()
