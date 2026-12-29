"""Render Santa's articulated driving cycle for the directional sleigh.

blender -b -t 4 -P scripts/art/driver.py -- driver
Select a subset with DRIVER_VIEWS=0,9,18 DRIVER_PHASES=0,5 for a quick proof.
All shots use the same world pivot. Never recentre a single view or motion phase.
Stack chassis, cargo, driver for directions 0–11. For rear views 12–18 the sack
moves in front of the rider. +X is the local forward direction. The fixed gold
rings at (1.53, ±0.46, 1.26) anchor the animated traces in the game.
"""
from pathlib import Path
import os

here = Path(__file__).resolve().parent
exec((here / 'winter.py').read_text())
exec((here / 'miniatures.py').read_text())

out = Path(os.getenv('SANTA_DRIVER_OUTPUT', root / 'build/38/driver'))
out.mkdir(parents=True, exist_ok=True)
camera.rotation_euler = (rad(44), 0, 0)
camera.location = Vector((0, 0, 1.42)) + camera.rotation_euler.to_matrix() @ Vector((0, 0, 15))
camera.data.ortho_scale = 4.65
s.render.resolution_x = s.render.resolution_y = 192
s.render.resolution_percentage = 100
s.cycles.samples = 10
s.render.image_settings.file_format = 'PNG'
s.render.image_settings.compression = 36
s.cycles.use_denoising = True
s.view_settings.exposure = -.22

# High key for the face below the brim, warm fill on the side of the boots.
key = obj(b.data.lights.new('Fill the face', 'AREA'), (1, -6, 3))
key.data.energy, key.data.size, key.data.color = 320, 4.5, (1, .81, .64)
key.rotation_euler = (-key.location).to_track_quat('-Z', 'Y').to_euler()


def transform(start, mat):
    for item in parts[start:]:
        item.matrix_world = mat @ item.matrix_basis


def head(t, side_view, seat):
    # The eyes look up to see the lead deer. A slight turn toward the viewer
    # keeps the grin visible in profile without breaking the head/body axis.
    start = len(parts)
    nod = sin(t - .65)
    skin = 'FAAD78'
    ball(0, 0, .04, 1.21, 1.29, 1.154, skin)
    ball(.18, 0, -.276, 1.19, 1.485, .938, wool)
    beard = sin(t - 1.35)
    for side in [-1, 1]:
        ball(.277, .51*side, -.23, .66, .59, .80, wool)
        ball(.48 - .068*beard, .34*side, -.44 + .043*beard, .59, .55, .72, wool)
        ball(-.145, .54*side, .068, .56, .394, .58, wool)
        ball(.075, .63*side, .001, .275, .19, .27, skin)
        ball(.465, .36*side, .008, .206, .322, .22, 'FB8361')
        ball(.568, .245*side, .172, .172, .164, .211, ink)
        ball(.64, .231*side, .216, .053, .066, .061, pearl)
        lift = .016*cos(t-.3)
        sweep([(.572, .114*side, .321+lift, .027), (.545, .255*side, .357+lift, .05),
               (.46, .403*side, .292+lift, .02)], wool)
    ball(.539-.092*beard, 0, -.612+.056*beard, .605, .698, .621, wool)
    # Open smile and ruddy upturned nose.
    ball(.779, 0, -.316, .184, .406, .245+.033*nod, maroon)
    ball(.854, 0, -.355, .056, .205, .088, 'F7626A')
    for side in [-1, 1]:
        sweep([(.79,.012*side,-.134,.117),(.799,.172*side,-.141,.136),
               (.778,.357*side,-.188,.102),(.704,.559*side,-.10+.043*beard,.015)],
              wool, steps=6)
    ball(.726, 0, .008, .403, .405, .334, 'F7825E')
    ball(.887, -.038, .079, .074, .075, .044, pale)
    # A knitted crown, a soft trailing tip, and a heavier pom suspended from
    # it. The wind drives the tip later than the head and the pom later still.
    swing = sin(t-1.36)
    drag = sin(t-1.95)
    end = (-1.15-.10*drag, (-.56+.08*sin(t-.8))*side_view, .66+.238*drag)
    sweep([(.009,0,.411,.695),(-.113,-.02,.754,.594),
           (-.475,-.133*side_view,.95+.055*swing,.386),
           (-.86,-.326*side_view,.92+.156*swing,.222),
           (*end,.079)], redcoat, n=25, steps=6)
    ball(-.044,0,.473,1.49,1.571,.338,wool)
    for j in range(16):
        a = j*pi/8
        ball(-.04+.624*cos(a), .652*sin(a), .484, .31, .329, .267, wool)
    ball(*end,.58,.56,.57,wool)
    for j in range(7):
        u = j*2*pi/7
        ball(end[0]+.192*cos(u),end[1]-.108,end[2]+.183*sin(u),.211,.213,.20,wool)
    yaw = rad((-36 + 5.7*sin(t-1.08))*side_view)
    pitch = rad(-17 + 7.5*nod)
    roll = rad(4.2*sin(t+.45)*side_view)
    transform(start, Matrix.Translation(seat) @ Matrix.Rotation(yaw, 4, 'Z') @
              Matrix.Rotation(pitch, 4, 'Y') @ Matrix.Rotation(roll, 4, 'X') @ Matrix.Scale(.97, 4))


def driver(t, angle):
    # Feet are planted in the sleigh. Hips and shoulders absorb the canter,
    # the head counters the torso, the elbows gather and release the traces.
    spring = sin(t) + .19*sin(2*t-.6)
    pull = cos(t-.25)
    lean = .14*pull
    rise = .106*spring
    side_view = cos(angle)
    leather = '542734'
    for side in [-1, 1]:
        ball(.753,.272*side,.87,.746,.424,.438,leather)
    ball(.03+.53*lean,0,1.243+.63*rise,1.269,1.224,1.358+rise,redcoat)
    ball(.106+.3*lean,0,.986+.21*rise,1.308,1.25,.303,leather)
    box((.717+.3*lean,0,.99+.21*rise),(.114,.336,.24),gilt,r=.05)
    # Folded lapels and white piping above the belt.
    for side in [-1, 1]:
        sweep([(.619+.4*lean,.143*side,1.11+.48*rise,.05),
               (.609+.7*lean,.15*side,1.39+rise,.067),
               (.416+lean,.241*side,1.62+rise,.045)],wool)
        beat = t+.21*side*side_view
        hand_x = .855+.182*cos(beat+.42)
        hand_z = 1.436+.175*sin(beat-.53)+.38*rise
        elbow_x = .12+.115*cos(beat-.32)
        elbow_z = 1.12+.48*rise+.111*sin(beat-.93)
        sweep([(-.02+.89*lean,.41*side,1.52+rise,.245),
               (elbow_x,.651*side,elbow_z,.218),
               (hand_x-.226,.752*side,hand_z-.10,.168)],redcoat,n=17,steps=7)
        cuff = ball(hand_x-.212,.742*side,hand_z-.091,.265,.421,.439,wool)
        cuff.rotation_euler.y = -math.atan2(hand_z-elbow_z,hand_x-elbow_x)
        ball(hand_x,.711*side,hand_z,.438,.37,.377,leather)
        ball(hand_x+.052,.659*side,hand_z+.115,.20,.205,.209,leather)
        # The fixed terminal rings match the beginnings of the live reins.
        sweep([(hand_x+.075,.71*side,hand_z,.032),
               (1.255,.641*side,1.237+.063*sin(beat-.15),.027),
               (1.53,.46*side,1.26,.026)],gilt)
        ball(1.53,.46*side,1.26,.11,.105,.115,gilt)
        cyl(1.348,.411*side,1.184,.187,.237,'FFAA34+')
        cyl(1.348,.411*side,1.313,.265,.105,gilt,.52)
    # Two fluttering knitted scarf tails, visible from the side and rear.
    for i in range(2):
        k = t - .92*i
        # The scarf streams straight back on end-on views.
        wind = .7 + .3*side_view
        size = 1-.21*i
        y = (-.46 + .13*i)*side_view
        z = 1.68+.094*i
        sweep([(-.175+lean,y*.70,z+rise,.131),(-.555,y,z+.104*sin(k-.33),.135),
               (-.972*size*wind,y-.19*side_view,z+.13*sin(k-1.38),.125),
               (-1.487*size*wind,y-.276*side_view,z+.154*sin(k-2.1),.119),
               (-1.825*size*wind,y-.172*side_view,z+.229*sin(k-2.81),.089)],'D93235',flat=.56,n=14)
        sweep([(-1.825*size*wind,y-.172*side_view,z+.229*sin(k-2.81),.091),
               (-1.911*size*wind,y-.159*side_view,z+.233*sin(k-2.96),.088)],gilt,flat=.56)
    head(t,side_view,(.161+lean, .025*sin(t)*side_view, 2.04+rise))


def photo(name):
    s.render.filepath = str(out / (name+'.png'))
    b.ops.render.render(write_still=True)


def clear():
    for p in parts:
        b.data.meshes.remove(p.data, do_unlink=True)
    parts.clear()


def selection(env, n):
    return [int(i) for i in os.environ[env].split(',')] if env in os.environ else range(n)


for view in selection('DRIVER_VIEWS',19):
    angle = rad(view*10-90)
    orient = Matrix.Rotation(angle, 4, 'Z')
    gift_sack()
    transform(0, orient)
    photo(f'cargo-{view:02}')
    clear()
    # The empty hull is constant within each direction. Use it as a holdout
    # for the animated driver so the boots disappear behind the front rail.
    sleigh(False, loaded=False, hull_only=True)
    # The padded rear seat supports the bag as it empties. Narrow gold trim
    # outlines the otherwise hidden deck after the final delivery.
    box((-1.03, 0, .736), (.978, 1.133, .231), '792934', r=.106)
    box((-1.03, 0, .811), (.926, 1.073, .165), 'C43942', r=.084)
    line((-1.43, -.463, .871), (-1.43, .463, .871), .034, gilt)
    transform(0, orient)
    split = len(parts)
    photo(f'chassis-{view:02}')
    for piece in parts:
        piece.is_holdout = True
    for frame in selection('DRIVER_PHASES', 10):
        theta = frame*2*pi/10
        driver(theta, angle)
        transform(split, orient)
        photo(f'driver-{view:02}-{frame:02}')
        for p in parts[split:]:
            b.data.meshes.remove(p.data, do_unlink=True)
        del parts[split:]
    clear()
