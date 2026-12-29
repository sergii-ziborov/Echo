"""Multi-angle reindeer gallop, in the same flight plane as driver.py.

blender -b -t 4 -P scripts/art/runners.py -- all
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
s.cycles.samples = 10
s.cycles.max_bounces = 3
s.cycles.diffuse_bounces = 1
s.view_settings.exposure = -0.12
camera.data.ortho_scale = 4.45
camera.rotation_euler = (rad(44), 0, 0)
camera.location = Vector((0, 0, 1.1)) + camera.rotation_euler.to_matrix() @ Vector((0, 0, 16))

# A suspended gallop has two very different silhouettes. After the long
# reach the fore hooves fold underneath the chest and the hind feet swing
# under the belly. The hocks extend again on the following push-off.
front_angles = [
    (4, 10, 21), (21, 29, 40), (49, 56, 64), (73, 78, 82),
    (97, 104, 93), (88, 137, 144), (53, 150, 190), (23, 134, 205),
    (5, 112, 189), (-7, 73, 152), (-13, 33, 97), (-7, 11, 50),
]
hind_angles = [
    (43, 2, 3, 9), (68, 5, 10, 33), (100, 13, 56, 99), (128, 23, 98, 145),
    (143, 34, 126, 149), (141, 47, 129, 150), (131, 53, 114, 139), (120, 46, 99, 114),
    (98, 35, 71, 87), (75, 24, 48, 58), (60, 17, 33, 36), (47, 7, 12, 20),
]


def cyclic(keys, phase):
    # C1 interpolation of joint angles across both the lead change and seam.
    i = math.floor(phase)
    t = phase - i
    for a, c, d, e in zip(*(keys[(i + j) % len(keys)] for j in (-1, 0, 1, 2))):
        yield rad(c + 0.5*t*((d-a) + t*((2*a-5*c+4*d-e) + t*(-a+3*c-3*d+e))))


def deer_model(lead, phase):
    t = phase * pi / 6
    coat, shadow = ('BE6030', '994221') if lead else ('974422', '743720')
    stockings, ivory, dark = 'F0AF66', 'FFE6BF', '3B2226'
    horns = 'FFD482' if lead else 'E9B370'
    metal, strap = ('FFCA45', 'B91937') if lead else ('FAC062', 'A61532')
    # Opposite rotation of the pelvis and shoulder girdle opens the spine
    # in extension. The head lags the shoulders, the ear tips lag the head.
    reach = cos(t)
    pitch = sin(t - .20)
    fore_x, fore_z = .334 + .077*reach, .875 - .111*pitch
    hip_x, hip_z = -.638 - .087*reach, .863 + .103*pitch
    for side in (1, -1):
        for fore in (False, True):
            lead_time = phase + side * (.86 if fore else -.74)
            phase_angle = lead_time*pi/6
            if fore:
                x, z = fore_x + .048*cos(phase_angle), fore_z
                sign = 1
                angles = cyclic(front_angles, lead_time)
                lengths = (.46, .415, .265)
                radii = (.185, .122, .076, .063)
            else:
                x, z = hip_x - .048*cos(phase_angle), hip_z
                sign = -1
                angles = cyclic(hind_angles, lead_time)
                lengths = (.327, .389, .29, .149)
                radii = (.217, .173, .11, .075, .063)
            y = side*(.25 if fore else .282)
            leg = [(x, y, z, radii[0])]
            for j, (angle, length) in enumerate(zip(angles, lengths)):
                x += sign*length*cos(angle)
                z -= length*sin(angle)
                y += side*(.021 + .01*cos(phase_angle))
                leg.append((x, y, z, radii[j+1]))
            # The upper muscle rolls with the joint rather than pivoting a
            # rigid branch at the animal's side.
            ball(leg[0][0], leg[0][1]*.72, leg[0][2],
                 .56 if fore else .69, .49, .65 if fore else .73, coat)
            sweep(leg, coat if side < 0 else shadow, n=10, steps=4)
            x0, y0, z0, _ = leg[-2]
            sweep([(x0*.64+x*.36, y0*.64+y*.36, z0*.64+z*.36, .087),
                   (x, y, z, .076)], stockings, n=10, steps=2)
            hoof = ball(x, y, z, .251, .19, .184, dark)
            hoof.rotation_euler.y = math.atan2(z0-z, x-x0) - sign*.49

    body = ball(-.225, 0, .873, 1.737+.151*reach, .826, .793+.056*cos(t+.55), coat)
    body.rotation_euler.y = .105*pitch
    ball(-.21, 0, .677, 1.34, .705, .476, ivory)
    # A pale patch at the rump and a soft flag-like tail read from behind.
    ball(hip_x-.228, 0, hip_z+.008, .504, .561, .518, ivory)
    flick = .159*sin(t-.77)
    sweep([(hip_x-.206, 0, hip_z+.082, .134),
           (hip_x-.428, .04*sin(t), hip_z+.206+.45*flick, .164),
           (hip_x-.702, .104*sin(t-.5), hip_z+.236+flick, .023)], ivory)
    neck = (fore_x+.184+.085*reach, 0, fore_z+.345)
    head = (fore_x+.47+.092*reach, .024*sin(t+.45), 1.503-.106*sin(t-.49)-.048*reach)
    sweep([(fore_x, 0, fore_z, .373), (*neck, .33), (*head, .278)], coat, n=16)
    ball(fore_x+.271, 0, fore_z+.132, .56, .725, .664, ivory)
    for side in (-1, 1):
        # Breast collar, jingle bell and saddle trace. Near-vertical view
        # directions still show the gold buckle and the contrasting red.
        y = side*.406
        sweep([(hip_x-.145, y*.74, hip_z+.155, .038), (-.25, y*1.054, .901, .046),
               (fore_x+.13, y*.995, fore_z+.122, .042)], dark)
        sweep([(-.223, 0, 1.276+.029*reach, .084), (-.23, y*.76, 1.155, .085),
               (-.189, y*1.11, .912, .083), (-.084, y*.853, .596, .078),
               (-.039, 0, .497, .051)], strap)
        ball(-.20, side*.449, .91, .194, .111, .184, metal)
        sweep([(fore_x-.015, 0, fore_z+.542, .078), (fore_x+.117, y*.846, fore_z+.434, .093),
               (fore_x+.391, y*.947, fore_z+.292, .097), (fore_x+.582, 0, fore_z+.217, .082)], strap)
        ball(fore_x+.351, y*1.026, fore_z+.221, .244, .199, .242, metal)
        ball(fore_x+.362, y*1.263, fore_z+.193, .055, .059, .052, dark)
    ball(-.215, 0, 1.31+.026*reach, .218, .262, .108, metal)

    start = len(parts)
    for side in (-1, 1):
        ear_start = len(parts)
        ear = ball(-.163, side*.413, .211, .549, .245, .272, coat)
        ear.rotation_euler = (0,.232,-side*.687)
        lining = ball(-.212, side*.496, .269, .375, .159, .184, stockings)
        lining.rotation_euler = (0,.204,-side*.687)
        group(ear_start, (0,0,0), yaw=rad(9)*side*sin(t-.89), pitch=side*rad(12)*cos(t+.14))
        y = side*.245
        sweep([(-.072,y,.251,.102),(-.28,y*1.54,.515,.087),
               (-.634,y*2.58,.665,.076),(-.93,y*3.87,.917,.046)], horns, n=10)
        for px,py,pz,qx,qy,qz in [(-.238,1.44,.466,-.147,1.56,.837),
                                  (-.47,2.11,.613,-.382,2.55,1.036),
                                  (-.731,2.93,.736,-.717,3.5,1.078)]:
            sweep([(px, y*py, pz, .067), (qx, y*qy, qz, .048)], horns, n=10)
            ball(qx, y*qy, qz, .075, .075, .074, horns)
    ball(.066, 0, .035, 1.057, .947, .967, coat)
    ball(.439, 0, -.032, .778, .721, .524, ivory)
    for side in (-1, 1):
        ball(.34, .337*side, .19, .19, .173, .22, ink)
        ball(.39, .391*side, .251, .067, .063, .072, pearl)
        ball(.237, .30*side, .37, .205, .122, .077, stockings)
    nose = 'E20516+' if lead else '43212A'
    if lead:
        paint(nose).node_tree.nodes.get('Principled BSDF').inputs['Emission Strength'].default_value = 0.65
    ball(.732, 0, .049, .395 if lead else .353, .436, .381, nose)
    ball(.795, -.104, .18, .097, .085, .085, pearl)
    nod = Matrix.Rotation(rad(8.4)*sin(t-.18)-rad(4.5), 4, 'Y')
    for part in parts[start:]:
        part.matrix_world = nod @ part.matrix_basis
    group(start, head, 1, rad(3)*sin(t-.63)-rad(2), rad(3)*cos(t-.19))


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
