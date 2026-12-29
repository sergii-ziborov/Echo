"""Production miniatures, executed by winter.py. Blender 5.x / Cycles, orthographic.

SANTA_ART_OUTPUT=build/miniatures blender -b -t 4 -P scripts/art/winter.py -- models
Pass team, cargo, gallop, buildings, warm or aviation for a subset. The actor is authored
moving along local +X. Keep the normalized centers aligned between paired PNGs.
"""
s.cycles.max_bounces = 5
s.cycles.diffuse_bounces = 2
s.cycles.transparent_max_bounces = 2
s.world.color = (.39, .52, .76)
s.view_settings.exposure = -.36
for lamp in s.objects:
    if lamp.type == 'LIGHT':
        lamp.data.energy = 1490 if lamp.location.y > 0 else 1240
        lamp.data.size = 5.3
rim = obj(b.data.lights.new('Winter edge', 'AREA'), (4.8, -2.8, 5.8))
rim.data.energy = 395
rim.data.size = 4.4
rim.data.color = (1, .84, .67)
rim.rotation_euler = (-rim.location).to_track_quat('-Z', 'Y').to_euler()

redcoat = 'CC223C'
ruby = 'AB1533'
maroon = '641829'
gilt = 'F6C267'
pale = 'FFF0D3'
wool = 'FFF7E6'
steel = '345278'
silver = 'A6DAEF'
pearl = 'EAFBFF'
frost = '78BEDF'
ink = '132742'
nut = '733C28'
cookie = 'A85A30'
chestnut = 'A95827'
for tint in (gilt, brass, silver):
    shader = paint(tint).node_tree.nodes.get('Principled BSDF')
    shader.inputs['Metallic'].default_value = .48
    shader.inputs['Roughness'].default_value = .29
for tint in (snow, wool, pearl, redcoat, cookie, spruce):
    shader = paint(tint).node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .62
    shader.inputs['Sheen Weight'].default_value = .16


def surface(points, faces, tint, smooth=True, bevel=0):
    mesh = b.data.meshes.new(tint)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    if bevel:
        edit = bmesh.new()
        edit.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
        bmesh.ops.bevel(edit, geom=list(edit.edges), offset=bevel,
                        segments=3, affect='EDGES', clamp_overlap=True)
        edit.to_mesh(mesh)
        edit.free()
    for polygon in mesh.polygons:
        polygon.use_smooth = smooth
    mesh.materials.append(paint(tint))
    parts.append(obj(mesh, (0, 0, 0)))


def sweep(path, tint, n=12, steps=4, flat=1):
    """Catmull-Rom profile with parallel-transport frames and varying radii."""
    knots = [Vector(k) for k in path]
    keys = [knots[0]] + knots + [knots[-1]]
    rings = []
    for i in range(1, len(keys)-2):
        a, c, d, e = keys[i-1:i+3]
        for j in range(steps):
            t = j / steps
            rings.append((2*c + (-a+d)*t + (2*a-5*c+4*d-e)*t*t + (-a+3*c-3*d+e)*t*t*t)*.5)
    rings.append(knots[-1])
    vertices, faces = [], []
    u = Vector((0, 1, 0))
    for i, k in enumerate(rings):
        tangent = (rings[min(i+1, len(rings)-1)].xyz - rings[max(i-1, 0)].xyz).normalized()
        if abs(tangent.dot(u)) > .999:
            u = tangent.orthogonal()
        v = tangent.cross(u).normalized()
        u = v.cross(tangent).normalized()
        for j in range(n):
            angle = 2*pi*j/n
            vertices.append(k.xyz + max(.001, k.w) * (u*cos(angle) + v*sin(angle)*flat))
            if i:
                a = i*n + j
                d = i*n + (j+1) % n
                faces.append((a-n, d-n, d, a))
    faces.extend((list(reversed(range(n))), list(range(len(vertices)-n, len(vertices)))))
    surface(vertices, faces, tint)


def plank(profile, y, thickness, tint, edge=.02):
    points = [(x, y+d, z) for d in (-thickness/2, thickness/2) for x, z in profile]
    n = len(profile)
    faces = [(j, (j+1) % n, (j+1) % n + n, j+n) for j in range(n)]
    faces.extend((tuple(range(n)), tuple(reversed(range(n, n*2)))))
    surface(points, faces, tint, smooth=False, bevel=edge)


def glint(x, y, z, r, tint):
    profile = []
    for j in range(8):
        a = j*pi/4
        q = r if j % 2 == 0 else r*.31
        profile.append((x+q*sin(a), z+q*cos(a)))
    plank(profile, y, .032, tint, .006)


def package(center, size, wrapping, ribbon, angle=0, elegant=False):
    i = len(parts)
    box((0,0,.43), (1,.95,.86), wrapping, r=.083)
    box((0,0,.84), (1.08,1.03,.22), wrapping, r=.055)
    for x in [-1, 1]:
        box((x*.504,0,.427), (.035,.19,.82), ribbon, r=.014)
        box((0,x*.477,.427), (.19,.035,.82), ribbon, r=.014)
    for j in [0, 1]:
        box((0,0,.853), (.19 if j else 1.09,1.045 if j else .19,.229), ribbon, r=.026)
    for side in [-1, 1]:
        sweep([(0,0,1,.066), (.26*side,.04,1.232,.089), (.435*side,.08,1.17,.09),
               (.398*side,.055,1.045,.08), (.06*side,0,1,.07)], ribbon, flat=.64)
        if elegant:
            sweep([(0,0,1,.083),(.18*side,-.23,1.05,.09),(.33*side,-.44,.985,.06)],
                  ribbon, flat=.44)
            glint(.302*side,-.497,.47,.11,ribbon)
            for j in range(3):
                ball(.16*side,-.497,.2+j*.242,.048,.037,.048,ribbon)
    ball(0,0,1.073,.25,.235,.229,ribbon)
    group(i,center,size,angle)


def sleigh(old, loaded=True, hull_only=False):
    scarlet, velvet, lining = (frost, '4786B4', steel) if old else (redcoat, ruby, maroon)
    metal, snowfur = (pearl, pearl) if old else (gilt, wool)
    wood = '285780' if old else '782230'
    leather = steel if old else '542734'
    # A double brass runner, a continuous lacquered hull and the high curled prow.
    for side in (1, -1):
        y = side*.611
        sweep([(-1.74,y,.268,.025),(-1.58,y,.16,.062),(-1.35,y,.115,.069),
               (1.17,y,.115,.069),(1.52,y,.25,.069),(1.73,y,.56,.07),
               (1.65,y,.782,.066),(1.46,y,.747,.061),(1.49,y,.602,.049)],
              metal, steps=8)
        ball(1.50,y,.604,.141,.14,.14,metal)
        for x in [-1.06,.8]:
            sweep([(x-.18,y,.12,.052),(x,y,.2,.066),(x+.106,y,.45,.087)], metal)
        # A lowered rail on the far side leaves room for the separate sack.
        low = not loaded and (side == 1 or hull_only)
        stern = [(-.839,.776),(-1.15,.784),(-1.392,.824)] if low else [
            (-.839,.887),(-1.15,1.228),(-1.392,1.408)]
        plank([(-1.63,.83 if low else 1.37),(-1.43,.55),(-1.16,.36),(1.088,.36),(1.35,.64),
               (1.423,1.02),(1.23,1.06),(.994,.832),(.67,.765),(-.454,.765),
               *stern], y,.144,velvet,.049)
        rail = [(-1.62,y,.832,.055),(-1.44,y,.825,.064),(-1.18,y,.804,.059)] if low else [
            (-1.62,y,1.283,.055),(-1.44,y,1.398,.083),(-1.18,y,1.292,.076)]
        sweep([*rail,(-.78,y,.8 if low else .873,.06),(-.4,y,.8,.054),(.72,y,.802,.054),
               (1,y,.895,.064),(1.285,y,1.102,.077),(1.45,y,1.042,.071)],metal)
        sweep([(-1.435,y*1.09,.591,.03),(-1.21,y*1.09,.384,.045),(.862,y*1.09,.384,.044),
               (1.218,y*1.09,.469,.034)],metal)
        for x in [-1.22,-.815,.843,1.164]:
            ball(x, y*1.116, .591 if abs(x)<1 else .748,.116,.079,.116,metal)
        glint(0, y*1.146, .598, .173, metal)
        for x in [-.395, .395]: glint(x, y*1.146,.59,.085,metal)
    box((-.036,0,.51),(2.56,1.219,.326),lining,r=.12)
    box((1.245,0,.868),(.269,1.229,.376),scarlet,r=.119)
    line((1.333,-.63,1.055),(1.333,.63,1.055),.129,metal)
    box((-1.36,0,.94 if loaded else .664),(.374,1.204,.843 if loaded else .358),velvet,r=.153,rot=(0,-.212,0))
    if loaded:
        ball(-1.014,.04,1.24,1.27,1.118,1.188,'648CB0' if old else '955023')
        package((-1.27,-.216,1.45),.606,steel if old else '176054',metal,-.134)
        package((-.937,.192,1.624),.582,metal if old else 'F6B348',velvet,.162)
    if hull_only:
        return
    # Seat, coat, boots and driving mitts.
    ball(.023,0,1.249,1.293,1.21,1.353,scarlet)
    ball(.13,0,.99,1.31,1.245,.329,leather)
    for side in (-1,1):
        ball(.754,.276*side,.862,.75,.423,.419,leather)
        sweep([(-.06,.445*side,1.522,.234),(.115,.61*side,1.214,.215),
               (.518,.676*side,1.316,.163)],scarlet)
        ball(.542,.676*side,1.329,.255,.397,.407,snowfur)
        ball(.747,.652*side,1.381,.427,.352,.368,leather)
        ball(.795,.59*side,1.491,.198,.19,.194,leather)
        sweep([(.794,.65*side,1.42,.024),(1.273,.54*side,1.249,.026),
               (1.66,.273*side,1.349,.018)],metal)
    # The face turns toward the lens without turning the sleigh's +X travel axis.
    start = len(parts)
    skin = 'C3E5F4' if old else 'F49B6B'
    blush = '91CDEC' if old else 'F58A66'
    ball(0,0,.02,1.198,1.303,1.155,skin)
    ball(.231,0,-.266,1.118,1.481,.979,snowfur)
    for side in [-1,1]:
        ball(.271,.509*side,-.244,.648,.583,.794,snowfur)
        ball(.479,.341*side,-.478,.585,.544,.701,snowfur)
        ball(-.162,.538*side,.079,.553,.391,.571,snowfur)
        ball(.067,.628*side,.018,.27,.186,.268,skin)
        ball(.434,.394*side,.025,.198,.236,.188,blush)
        ball(.566,.256*side,.198,.163,.153,.217,ink)
        ball(.636,.248*side,.249,.061,.055,.068,pearl)
        sweep([(.564,.119*side,.349,.03),(.552,.252*side,.363,.052),
               (.468,.417*side,.293,.023)],snowfur)
    ball(.572,0,-.609,.591,.666,.607,snowfur)
    sweep([(.811,-.186,-.302,.012), (.844,-.114,-.369,.038), (.858,0,-.382,.062),
           (.844,.114,-.369,.038),(.811,.186,-.302,.012)],lining)
    for side in [-1,1]:
        sweep([(.791,.017*side,-.146,.119),(.804,.183*side,-.147,.142),
               (.782,.367*side,-.188,.12),(.757,.559*side,-.124,.018)],snowfur,steps=6)
    ball(.746,0,.028,.426,.418,.337,'8DCFEF' if old else 'FA8764')
    ball(.918,-.06,.103,.084,.081,.045,pale if not old else pearl)
    # Curled knit cap with a broad ivory band and a soft white bobble.
    sweep([(.009,0,.41,.704),(-.108,-.048,.725,.599),(-.461,-.221,.935,.379),
           (-.815,-.424,.896,.207),(-.995,-.581,.618,.075)],scarlet,n=28,steps=6)
    ball(-.044,0,.495,1.499,1.571,.347,snowfur)
    for j in range(16):
        a = j*pi/8
        ball(-.04+.624*cos(a),.652*sin(a),.504,.31,.329,.267,snowfur)
    ball(-1.007,-.609,.573,.506,.519,.511,snowfur)
    group(start,(.143,-.015,2.015),.941,rad(-51),rad(-8))
    # Lantern on the bow.
    cyl(1.369,-.391,1.202,.188,.239,'B1EDFF+' if old else 'FFAD39+')
    cyl(1.369,-.391,1.343,.282,.107,metal,.52)


def stride(frame, side, front):
    # Angles below the outward horizontal at each joint. The front knees
    # fold under the chest as the hind hocks gather under the belly. Offset
    # the far-side legs by a beat, preserving segment lengths throughout.
    if front:
        poses = [(20,104,174), (0,62,142), (0,26,76), (-3,13,26),
                 (13,15,19), (28,38,46), (44,73,98), (35,100,156)]
        lengths, radii = (.44,.392,.272), (.197,.13,.087,.082)
        x,z,sign = .38,.766,1
        frame += .55*side
    else:
        poses = [(126,43,156), (101,42,100), (73,26,68), (48,14,29),
                 (39,11,8), (54,10,13), (90,16,58), (120,32,136)]
        lengths, radii = (.358,.462,.326), (.216,.154,.093,.083)
        x,z,sign = -.65,.815,-1
        frame -= .55*side
    frame %= len(poses)
    i = int(frame)
    a,b = poses[i], poses[(i+1)%len(poses)]
    points = [(x,side*.254,z,radii[0])]
    for j,length in enumerate(lengths):
        angle = rad(a[j]+(b[j]-a[j])*(frame-i))
        x += sign*length*cos(angle)
        z -= length*sin(angle)
        points.append((x,side*.254,z,radii[j+1]))
    return points


def reindeer(old, chestnut=False, frame=None):
    fur = '80B5D6' if old else ('85432A' if chestnut else 'A4542D')
    trim = 'C9EBF8' if old else 'F5C380'
    belly = pearl if old else 'FFE1B3'
    dark = steel if old else '4B2923'
    tack = '30557E' if old else 'A61A30'
    metal = pearl if old else gilt
    # Paired, bent legs in different phases of the gallop.
    for side in (1,-1):
        y = side*.254
        lead = .201 if side == -1 else -.339
        fore = [(.374,y,.764,.197),(.671,y,.475,.126),
                (1.069+lead,y,.347,.085),(1.28+lead,y,.197-side*.158,.082)]
        rear = [(-.66,y,.774,.214),(-.9,y,.44,.153),(-1.337-lead,y,.351,.082),
                (-1.472-lead,y,.107-side*.131,.083)]
        if frame is not None:
            fore,rear = stride(frame,side,True),stride(frame,side,False)
        for leg, direction in ((fore,1),(rear,-1)):
            sweep(leg,fur,n=12,steps=4)
            x,y,z,_ = leg[-1]
            ball(x,y,z,.253,.196,.206,dark)
            ball(x-.052*direction,y,z+.112,.213,.19,.143,trim)
    ball(-.28,0,.779,1.89,.839,.855,fur)
    ball(-.299,0,.556,1.398,.731,.496,belly)
    flick = 0 if frame is None else .108*sin(frame*pi/4-.45)
    sweep([(-1.003,0,.899,.139),(-1.254,0,1.083+flick*.4,.159),
           (-1.431,0,1.232+flick,.02)],belly)
    sweep([(.343,0,.704,.382),(.596,0,1.051,.327),(.849,0,1.381,.284)],fur,n=20)
    ball(.712,-.013,.879,.477,.714,.645,belly)
    for side in (1,-1):
        y = side*.403
        sweep([(-.537,y,.973,.043),(-.089,y*1.064,.827,.05),(.49,y,.931,.044)],dark)
        sweep([(-.274,0,1.214,.082),(-.241,y*.78,1.093,.079),(-.195,y*1.119,.856,.081),
               (-.143,y,.54,.073),(-.101,y*.6,.441,.063)],tack)
        ball(-.201,y*1.159,.805,.196,.079,.201,metal)
        sweep([(.397,y*.334,1.243,.083),(.537,y*.901,1.143,.094),(.795,y*.805,1.024,.09),
               (.916,0,1.018,.079)],tack)
        ball(.638,y*1.071,.917,.267,.221,.256,metal)
        ball(.647,y*1.332,.913,.059,.064,.069,dark)
    start = len(parts)
    for side in (1,-1):
        ear = ball(-.219,side*.371,.187,.482,.233,.249,fur)
        ear.rotation_euler=(0,.279,-side*.594)
        ball(-.246,side*.39,.226,.295,.185,.137,trim)
        # Golden branching antlers, deliberately thick enough at watch scale.
        y = side*.234
        sweep([(-.084,y,.229,.093),(-.312,y*1.29,.511,.073),
               (-.677,y*1.781,.61,.068),(-.944,y*2.264,.82,.041)],trim,n=9)
        for px,py,pz,qx,qy,qz in [(-.262,1.22,.443,-.243,1.38,.779),
                                    (-.49,1.557,.556,-.485,1.88,.899),
                                    (-.733,1.887,.656,-.807,2.31,.99)]:
            sweep([(px,y*py,pz,.062),(qx,y*qy,qz,.041)],trim,n=9)
            ball(qx,y*qy,qz,.082,.082,.082,trim)
    ball(.075,0,.047,1.018,.908,.896,fur)
    ball(.461,0,-.007,.762,.717,.482,belly)
    for side in [-1,1]:
        ball(.321,.339*side,.162,.16,.151,.193,ink)
        ball(.371,.39*side,.208,.057,.061,.065,pearl)
    nose = '63C5EF+' if old else ('54271D' if chestnut else 'DB1B30')
    ball(.737,0,.072,.369,.422,.367,nose)
    ball(.817,-.135,.17,.083,.077,.066,pearl)
    if frame is not None:
        nod = Matrix.Rotation(rad(5.5)*cos(frame*pi/4-.48),4,'Y')
        for part in parts[start:]:
            part.matrix_world = nod @ part.matrix_basis
    group(start,(.876,0,1.404),1,rad(-22))


def gift_sack():
    # Broad lower folds taper to a gathered neck and a flared, open cuff.
    velvet = '119B73'
    shader = paint(velvet).node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value = .68
    shader.inputs['Sheen Weight'].default_value = .26
    profile = [(.91,.31,.02), (.99,.55,.025), (1.22,.68,.025),
               (1.47,.686,.03), (1.69,.64,.048), (1.87,.518,.085),
               (1.955,.432,.13), (2.024,.434,.11), (2.14,.55,.13),
               (2.235,.566,.115), (2.27,.538,.11), (2.24,.49,.09),
               (2.08,.418,.05), (2.016,.18,.03)]
    n = 72
    points, faces = [], []
    for i,(z,r,gather) in enumerate(profile):
        for j in range(n):
            a = j*2*pi/n
            fold = sin(9*a+.85*z) + .32*sin(5*a-1.4*z)
            radius = r*(1+gather*fold)
            cuff = .035*sin(5*a) if z>2.1 else 0
            points.append((-1.023+radius*cos(a),.018+.86*radius*sin(a),z+cuff))
            if i:
                first = i*n+j
                nxt = i*n+(j+1)%n
                faces.append((first-n,nxt-n,nxt,first))
    faces.append(tuple(reversed(range(n))))
    faces.append(tuple(range(len(points)-n,len(points))))
    surface(points,faces,velvet)
    # Velvet rim, gold cord, knot, loose tassel and a stitched four-point star.
    for height, radius, weight, color in [(1.985,.492,.049,gilt), (2.041,.492,.033,brass)]:
        sweep([(-1.023+radius*cos(i*pi/12),.018+.86*radius*sin(i*pi/12),
                height+.027*cos(i*pi/12),weight) for i in range(25)], color)
    ball(-1.29,-.391,1.992,.188,.155,.174,gilt)
    sweep([(-1.287,-.395,1.99,.032),(-1.401,-.432,1.9,.034),
           (-1.44,-.475,1.77,.03),(-1.432,-.493,1.672,.036)],gilt)
    ball(-1.432,-.502,1.664,.119,.12,.149,brass)
    glint(-.902,-.569,1.636,.17,gilt)
    package((-1.292,.032,2.115),.55,'D71D3A',gilt,-.192)
    package((-.855,.221,2.16),.481,'FFB12A',ruby,.19)


if mode in ('models','team','slice','stable','cargo'):
    # render() frames all meshes, including hidden ones. Keep both layers in
    # the scene for a shared projection as the sack shrinks behind the seat.
    for cargo in (False,True):
        sleigh(False,loaded=False)
        split = len(parts)
        gift_sack()
        for i,part in enumerate(parts):
            part.hide_render = (i < split) == cargo
        render('Flight/' + ('giftSack' if cargo else 'sleighEmpty'),416,68,5,1.036,20)


if mode in ('models','team','slice','stable','gallop'):
    # Keep the same camera and chest pivot as deer.png for the full stride.
    for chestnut in (True,False):
        for frame in range(8):
            reindeer(False)
            reference = list(parts)
            for part in reference:
                part.hide_render = True
            reindeer(False,chestnut,frame)
            suffix = '' if chestnut and frame==0 else str(frame)
            name = 'harnessDeer' if chestnut else 'leadDeer'
            render('Flight/'+name+suffix,224,65,2,1.039,16,framing=reference)


if mode in ('models','team','slice','stable'):
    for old in (False,True):
        sleigh(old)
        render('Flight/' + ('past' if old else 'sleigh'),416,68,5,1.036,13)
        reindeer(old)
        render('Flight/' + ('frostDeer' if old else 'deer'),272,65,2,1.039,12)
    package((0,0,0),1,'BD1732','FFC250',elegant=True)
    render('Flight/parcel',224,57,-23,1.047,11)


def lantern(x, y, z, lit):
    cyl(x,y,z-.105,.167,.042,nut)
    cyl(x,y,z,.137,.193,'FFA532+' if lit else 'DF9B45',1,8)
    cyl(x,y,z+.117,.236,.092,nut,.38,8)
    ball(x,y,z+.188,.085,.085,.094,gilt)
    for side in [-1,1]:
        line((x+.064*side,y-.034,z-.104),(x+.064*side,y-.034,z+.088),.023,nut)


def window(x, y, z, w, h, lit, frame, shutters=False):
    # All openings face local -Y. Reuse this component after a quarter turn.
    glass = 'FFAE3C+' if lit else '233B56'
    box((x,y,z),(w+.124,.116,h+.143),frame,r=.045)
    box((x,y-.057,z),(w,.095,h),glass,r=.041)
    box((x,y-.115,z),(.037,.031,h+.023),frame,r=.013)
    box((x,y-.115,z+.076),(w+.017,.031,.041),frame,r=.014)
    box((x,y-.044,z-h/2-.078),(w+.197,.223,.091),nut,r=.035)
    ball(x,y-.08,z-h/2-.015,w+.201,.179,.091,snow)
    if shutters:
        for side in [-1,1]:
            box((x+side*(w/2+.132),y+.008,z),(.13,.091,h+.061),fir,r=.02)
            ball(x+side*(w/2+.132),y-.05,z+.103,.066,.025,.063,gilt)


def wreath(x, y, z, scale, lit):
    start = len(parts)
    for j in range(12):
        a = j*pi/6
        ball(.19*cos(a),0,.19*sin(a),.145,.107,.145,spruce if j%2 else fir)
        if not j%3:
            ball(.19*cos(a),-.05,.19*sin(a),.068,.068,.068,'FFAD36+' if lit else berry)
    for side in [-1,1]:
        o = ball(.082*side,-.062,.189,.189,.089,.141,ruby)
        o.rotation_euler.y = -.276*side
    ball(0,-.105,.171,.098,.067,.098,gilt)
    group(start,(x,y,z),scale)


def roof_peak(x, y, base, width, length, rise, trim, seed=0, rotated=False):
    """A pitched timber roof with a soft lip of snow and a shaped ridge."""
    start = len(parts)
    rng = random.Random(90 + seed)
    half = width*.5
    alpha = math.atan2(rise,half)
    span = math.hypot(half,rise)
    for side in [-1,1]:
        rotation = (0,alpha*side,0)
        box((side*half*.5,0,rise*.5), (span+.088,length,.183),trim,r=.055,rot=rotation)
        box((side*half*.5,0,rise*.5+.159), (span+.124,length+.056,.216),snow,r=.104,rot=rotation)
        box((side*half*.5,-length*.5-.013,rise*.5-.018),
            (span+.115,.094,.124),pale,r=.042,rot=rotation)
        # Wind-scoured side overhang and roof-edge clumps cast actual shadows.
        count = max(4,round(length/.257))
        for j in range(count):
            v = length*((j+.5)/count-.5)
            ball(side*half,v,.142+rng.uniform(-.029,.021),.236,.344,.242+rng.uniform(0,.085),snow)
        count = max(3,round(span/.242))
        for j in range(count):
            t = (j+.5)/count
            ball(half*side*t,-length*.5-.033,rise*(1-t)+.141,
                 .282,.168,.226+rng.random()*.068,snow)
    sweep([(0,-length*.5-.091,rise+.201,.065),(0,-length*.32,rise+.213,.161),
           (0,length*.27,rise+.207,.143),(0,length*.505,rise+.198,.112)],snow)
    group(start,(x,y,base),1,pi/2 if rotated else 0)


def fireplace(x,y,z,lit):
    brick = '953B34'
    box((x,y,z-.554),(.427,.442,1.11),brick,r=.034)
    for j in range(4):
        box((x,y,z-.153-j*.194),(.439,.46,.038),'D58461',r=.009)
    box((x,y,z),(.589,.597,.154),nut,r=.042)
    box((x,y,z+.085),(.593,.599,.136),snow,r=.055)
    box((x,y,z+.153),(.354,.355,.046),'6C4236' if lit else ink,r=.026)
    for side in [-1,1]:
        ball(x+.219*side,y+.131,z+.159,.133,.263,.106,snow)


def porch(x,y,wood,lit,trim=pale):
    box((x,y,.628),(.653,.173,1.192),trim,r=.079)
    box((x,y-.041,.604),(.521,.168,1.081),wood,r=.059)
    for side in [-1,1]:
        box((x+side*.104,y-.115,.397),(.167,.047,.426),wood,r=.026)
    ball(x+.17,y-.145,.641,.079,.079,.079,gilt)
    wreath(x,y-.156,.883,.791,lit)
    for j in range(2):
        box((x,y-.129-.092*j,.154-.077*j),(.756+.098*j,.41+.106*j,.125),nut,r=.038)
        box((x,y-.137-.103*j,.217-.077*j),(.783+.105*j,.405+.104*j,.081),snow,r=.037)


def garland(width,y,z,lit):
    branches = []
    for j in range(13):
        x = (j/12-.5)*width
        v = z-.104*abs(sin(j*pi/6))
        branches.append((x,y,v,.063))
        ball(x,y-.032,v-.041,.087,.087,.096,
             ('FFA933+' if j%2 else 'E64F25+') if lit else (gilt if j%2 else ruby))
    sweep(branches,spruce,n=8,steps=2)


def light_pool(x,y,z):
    lamp = obj(b.data.lights.new('Open doorway','POINT'), (x,y,z))
    lamp.data.color=(1,.405,.098)
    lamp.data.shadow_soft_size=.42
    lamp.data.energy=19
    return lamp


def cottage(k,lit):
    wall = ['B4373E','207575','BE6C31','5E6090'][k]
    wood = ['7B2332','17485B','80372C','2B4164'][k]
    trim = ['FFDB95','F9E3A3','FFE5B5','F9E0BB'][k]
    width = [2.39,2.741,2.679,2.279][k]
    height = [1.599,1.576,1.525,1.796][k]
    ridge = [1.04,.889,.723,1.07][k]
    y = -.992
    box((0,0,.128),(width+.183,2.149,.228),wood,r=.089)
    box((0,0,height*.5),(width,2,height),wall,r=.075)
    for side in [-1,1]:
        for sign in [-1,1]:
            box((side*(width/2-.04),sign*.981,height*.523),
                (.132,.128,height*.97),trim,r=.032)
        # Turn the same windows towards the east and west facades.
        for j in [-1,1]:
            start = len(parts)
            window(.451*j,-width*.5,.849,.417,.615,lit,trim)
            group(start,(0,0,0),1,side*pi/2)
        window(side*(width*.31),y-.021,.861,.438 if k != 1 else .504,.683,lit,trim,k in [0,1])
    porch(0,y-.04,wood,lit,trim)
    if k in [0,3]:
        plank([(-width/2,height-.121),(0,height+ridge),(width/2,height-.121)],
              0,2,wall,.026)
        box((0,-1.038,height-.159),(width+.089,.136,.089),wood,r=.022)
        for side in [-1,1]:
            line((side*.756,-1.035,height-.086),(side*.323,-1.035,height+.322),.081,trim)
        if k == 0:
            window(0,-1.015,height+.264,.514,.488,lit,trim)
        else:
            for radius,col in [(.346,wood),(.291,pale),(.234,'FFAD48+' if lit else ink)]:
                ball(0,-1.075+.3*radius,height+.263,2*radius,.176,2*radius,col)
            line((-.233,-1.118,height+.269),(.233,-1.118,height+.269),.052,trim)
            line((0,-1.118,height+.019),(0,-1.118,height+.497),.052,trim)
        roof_peak(0,0,height-.063,width+.393,2.487,ridge+.143,wood,k)
        garland(width-.154,-1.147,height-.238,lit)
        fireplace(.739 if k==0 else -.723,.292,height+ridge+.424,lit)
        if k == 3:
            roof_peak(0,-1.209,1.244,1.029,.626,.262,wood,seed=8)
    else:
        # A long ridge supports either one broad gable or two projecting dormers.
        roof_peak(0,0,height-.051,2.429,width+.407,ridge,wood,k,True)
        for side in [-1,1]:
            start = len(parts)
            plank([(-1,height-.141),(0,height+ridge),(1,height-.141)],width*.5,.122,wall,.022)
            group(start,(0,0,0),1,side*pi/2)
        for dx in ([0] if k == 1 else [-.713,.713]):
            w = 1.154 if k == 1 else .802
            bottom = height-.026
            plank([(-w/2+dx,bottom-.045),(-w/2+dx,bottom+.462),(dx,bottom+.858),
                   (w/2+dx,bottom+.462),(w/2+dx,bottom-.045)],-.711,.928,wall,.024)
            window(dx,-1.189,bottom+.331,w*.466,.373,lit,trim)
            roof_peak(dx,-.693,bottom+.413,w+.249,1.192,.462,wood,k+8)
        fireplace(-.916 if k == 1 else .823,.485,height+ridge+.475,lit)
        garland(width-.141,-1.265,height-.198,lit)
    for side in [-1,1]:
        ball(side*(width/2-.29),-1.067,.198,.779,.38,.28,snow)
        ball(side*(width/2-.081),-.904,.138,.517,.712,.247,snow)
    lantern(.425,-1.181,1.134,lit)
    tree_side = [-1,1,-1,1][k]
    pine(tree_side*(width*.5+.066),-.903,[.683,.62,.714,.754][k])
    for j in range(4):
        ball(tree_side*(width*.5+.046)+.17*sin(2.7*j),-1.17+.031*j,.36+.143*j,
             .091,.092,.094,('FFBC41+' if j%2 else 'FA5937+') if lit else (gilt if j%2 else ruby))
    return [light_pool(.02,-1.589,.587)] if lit else []


def warm_house(lit):
    wall = 'CD784E'
    sand = 'F2B77B'
    trim = 'F6D4A2'
    wood = '633F32'
    box((0,0,.159),(2.965,2.345,.308),sand,r=.145)
    box((0,0,.824),(2.84,2.223,1.568),wall,r=.146)
    box((0,0,1.599),(2.934,2.309,.144),trim,r=.069)
    box((-.319,.166,1.859),(1.504,1.585,.68),sand,r=.117)
    box((-.319,.166,2.206),(1.562,1.652,.156),trim,r=.055)
    for a in (-1,1):
        window(a*.877,-1.126,.866,.475,.625,lit,trim)
        for j in range(2):
            start=len(parts)
            window(j-.45,-1.435,.841,.532,.611,lit,trim)
            group(start,(0,0,0),1,a*pi/2)
        for j in range(3):
            line((a*(.333+j*.401),-1.051,1.477),(a*(.333+j*.401),-1.389,1.477),.108,wood)
    porch(0,-1.116,'177378',lit,trim)
    for dx in [-.351,.351]:
        box((-.319+dx,-.661,1.908),(.405,.088,.418),wood)
        box((-.319+dx,-.717,1.908),(.27,.067,.321),'FFA335+' if lit else ink)
    for j in range(9):
        x = (j-4)*.321
        z = 2.266 if abs(x+.319)<.75 else 1.682
        y = -.51 if z>2 else -1.058
        cyl(x,y,z+.101,.181,.217,sand,.875,8)
        cyl(x,y,z+.214,.137,.044,'FFAF2D+' if lit else nut,n=8)
    for j in range(4):
        x = -1.38 if j<2 else 1.377
        cyl(x,-1.249+j%2*.442,.179,.29,.291,wood if j%2 else spruce,1.221,12)
        ball(x,-1.249+j%2*.442,.487,.259,.211,.556,spruce)
    fireplace(.885,.328,2.172,lit)
    lantern(.469,-1.289,1.182,lit)
    garland(2.369,-1.369,1.48,lit)
    return [light_pool(.03,-1.714,.731)] if lit else []


if mode in ('slice','models','buildings'):
    for k in range(4):
        for lit in [False,True]:
            lights = cottage(k,lit)
            render(('Lights/lit' if lit else 'Village/cottage')+str(k+1),320,
                   [54,49,52,54][k],[-25,19,29,-17][k],1.056,10)
            for light in lights: b.data.lights.remove(light.data,do_unlink=True)
if mode in ('models','warm','stable'):
    for lit in [False,True]:
        lights=warm_house(lit)
        render('Village/'+('sunlit' if lit else 'adobe'),320,50,-22,1.056,10)
        for light in lights: b.data.lights.remove(light.data,do_unlink=True)


def foil(points, z, thickness, tint, bevel=.023):
    """An airfoil cut from a rounded sheet, seen from above."""
    i = len(parts)
    plank(points,0,thickness,tint,bevel)
    group(i,(0,0,z),pitch=-pi/2)


def cabin(center, size, glass='2D7490'):
    x,y,z = center
    w,d,h = size
    ball(x,y,z,w,d,h,glass)
    for side in [-1,1]:
        # Standing rails and highlights on the curved glass.
        sweep([(x-.23*w,y+side*.42*d,z+.092*h,.031),
               (x-.179*w,y+side*.32*d,z+.338*h,.034),
               (x-.154*w,y,z+.495*h,.035)],pale)
        sweep([(x+.187*w,y+side*.32*d,z+.297*h,.018),
               (x+.246*w,y+side*.16*d,z+.403*h,.035),
               (x+.236*w,y+side*.038*d,z+.433*h,.02)],'B6E4EA',flat=.64)


def postcard_plane(floatplane):
    wing = '21847D' if floatplane else 'F0A33A'
    body = 'DB5935' if floatplane else 'A92F34'
    band = 'FFE7BD'
    fuel = '304663'
    for side in (-1,1):
        # Wide floats on separate, visibly triangulated supports.
        if floatplane:
            for x in (-.732,.763):
                line((x,.242*side,.644),(x,.947*side,.231),.117,fuel)
            line((-.674,.95*side,.224),(.697,.95*side,.224),.122,brass)
            sweep([(-1.519,side*.945,.215,.037),(-1.243,side*.945,.134,.139),
                   (.673,side*.945,.111,.207),(1.412,side*.945,.197,.168),
                   (1.602,side*.945,.335,.044)],pale,steps=7,flat=.95)
            sweep([(-1.276,side*1.045,.19,.025),(.651,side*1.123,.179,.036),
                   (1.391,side*1.074,.234,.029)],body)
        else:
            line((.427,side*.204,.628),(.529,side*.587,.18),.089,gilt)
            ball(.539,side*.586,.16,.407,.148,.405,ink)
            ball(.539,side*.638,.16,.207,.079,.206,gilt)
        foil([(-1.742,0),(-1.856,1.051*side),(-1.332,.945*side),(-1.092,0)],.646,.141,wing)
        foil([(-1.847,.926*side),(-1.852,1.034*side),(-1.338,.94*side),
              (-1.293,.825*side)],.718,.031,band,.01)
        wingtip = 2.367 if not floatplane else 2.083
        shift = -.187 if floatplane else 0
        foil([(-.419+shift,0),(-.431+shift,.425*side),
              (-.323+shift,side*(wingtip-.203)),(-.208+shift,wingtip*side),
              (.394+shift,wingtip*side),(.515+shift,side*(wingtip-.127)),
              (.727+shift,.646*side),(.752+shift,0)],.692,.194,wing,.083)
        for j,col in enumerate((band,body)):
            t = wingtip-.517+.185*j
            foil([(-.355+shift,t*side),(-.338+shift,(t+.132)*side),
                  (.529+shift,(t+.132)*side),(.552+shift,t*side)],.793,.024,col,.008)
        line((-.175+shift,1.018*side,.788),(-.123+shift,(wingtip-.633)*side,.788),.029,wooden)
        ball(.219+shift,side*(wingtip-.009),.769,.167,.092,.107,'FD6145+' if side<0 else '37CFA6+')
    sweep([(-1.921,0,.693,.111),(-1.424,0,.685,.196),(-.82,0,.672,.287),
           (.185,0,.69,.503),(.949,0,.703,.474),(1.43,0,.712,.342)],
          body,n=28,steps=6)
    for side in [-1,1]:
        sweep([(-1.667,side*.14,.728,.027),(-.639,side*.319,.769,.047),
               (.317,side*.484,.767,.074),(1.233,side*.375,.733,.056)],band,steps=8)
    plank([(-1.816,.651),(-1.941,1.303),(-1.661,1.364),(-1.24,.687)],0,.152,body,.034)
    ball(-1.847,0,1.325,.199,.185,.12,band)
    # The propeller is drawn dynamically in SpriteKit at local +46.
    for x,radial,dx,color in [(1.201,.919,.228,ink),(1.293,.936,.128,brass),
                              (1.369,.752,.178,body),(1.479,.589,.14,fuel)]:
        solid((x,0,.703),(radial,radial,dx),color,'cone',.028,(0,pi/2,0))
    ball(1.594,0,.709,.399,.442,.453,gilt)
    cabin((.368,0,.975),(1.178,.859,.706))
    for side in [-1,1]:
        for j in range(2):
            x = -.267-.293*j
            ball(x,side*(.338-.048*j),.844,.238,.142,.247,band)
            ball(x,side*(.377-.048*j),.856,.172,.116,.174,'216580')
    # A brass spar, with an unobstructed canopy down the centre.
    for side in [-1,1]:
        line((-.081,.348*side,.902),(.183,1.418*side,.787),.05,band)


def rescue_helicopter():
    orange, hull, glass = 'E87B31','F7B940','246583'
    for side in [-1,1]:
        for x in (-.229,.975):
            line((x,side*.39,.568),(x-.092,side*.656,.107),.101,ink)
        sweep([(-.936,.649*side,.103,.065),(-.62,.649*side,.098,.069),
               (1.28,.649*side,.098,.069),(1.479,.649*side,.211,.054)],ink)
    sweep([(-1.94,0,.969,.1),(-1.417,0,.91,.139),(-.584,0,.822,.221),
           (.198,0,.786,.354)],hull,n=18)
    for j in range(3):
        solid((-1.735+j*.213,0,.942-.023*j),(.29+j*.051,.29+j*.051,.103),
              ink,'cone',.021,(0,pi/2,0))
    foil([(-1.89,-.741),(-1.541,-.66),(-1.467,.659),(-1.839,.74)],1.062,.123,orange)
    plank([(-1.91,.871),(-2.019,1.589),(-1.82,1.617),(-1.416,.886)],0,.143,orange)
    line((-2.061,-.108,1.33),(-1.603,-.108,1.018),.075,ink)
    line((-1.991,-.108,.947),(-1.673,-.108,1.399),.075,ink)
    ball(-1.836,-.131,1.164,.182,.092,.181,pale)
    ball(.438,0,.774,2.272,1.371,1.287,hull)
    ball(.433,0,.462,2.106,1.232,.718,orange)
    cabin((1.023,0,.893),(1.251,1.339,1.104),glass)
    for side in [-1,1]:
        box((.185,side*.614,.842),(.7,.155,.726),orange,r=.105)
        box((.203,side*.677,.954),(.555,.091,.399),glass,r=.071)
        box((.184,side*.677,.645),(.481,.088,.068),pale,r=.023)
        for j in range(3):
            box((-.43+.091*j,side*.517,1.015),(.048,.099,.247),ink,r=.02)
    for z,d,h,c in [(1.311,.64,.172,orange),(1.474,.27,.24,ink),(1.603,.366,.094,pale)]:
        cyl(-.077,0,z,d,h,c)
    ball(-1.916,0,1.609,.146,.154,.174,'FE5B33+')


def winter_jet():
    blue = '397CAB'
    navyblue = '1B355B'
    copper = 'DE8738'
    for side in (-1,1):
        # Swept, softly rounded wings and twin exhausts. No combat markings.
        foil([(-1.09,side*.105),(-1.28,side*1.831),(-.844,side*1.772),
              (.892,side*.191)],.493,.187,blue,.073)
        foil([(-1.253,side*1.551),(-1.281,side*1.815),(-.864,side*1.753),
              (-.628,side*1.519)],.585,.046,copper,.016)
        foil([(-1.072,side*.619),(-1.14,side*1.371),(.109,side*.606)],.58,.045,'D5E6ED',.018)
        foil([(-1.851,0),(-2.061,side*.988),(-1.619,side*.957),(-.986,0)],.698,.136,navyblue)
        sweep([(-1.846,side*.373,.587,.162),(-1.186,side*.384,.601,.251),
               (-.318,side*.39,.607,.247),(.07,side*.368,.598,.151)],navyblue,n=16)
        for x,diameter,colour in [(-1.784,.384,ink),(-1.864,.363,copper),(-1.914,.261,orangeGlow)]:
            solid((x,side*.373,.587),(diameter,diameter,.123),colour,'cone',.02,(0,pi/2,0))
        plank([(-1.718,.682),(-1.935,1.532),(-1.553,1.508),(-.674,.702)],side*.361,.153,blue,.031)
        plank([(-1.931,1.512),(-1.898,1.366),(-1.428,1.344),(-1.541,1.514)],side*.361,.164,copper,.026)
    sweep([(-1.71,0,.589,.172),(-.773,0,.687,.351),(.187,0,.657,.489),
           (1.157,0,.629,.348),(1.728,0,.592,.176),(2.068,0,.568,.048)],
          'AFD1E9',n=26)
    cabin((.631,0,.937),(1.316,.614,.651),'21486E')
    ball(1.963,0,.571,.276,.231,.226,copper)


if mode in ('models','aviation','slice','stable'):
    wooden = '744235'
    orangeGlow = 'FF932E+'
    for name,tilt in [('plane',32),('float',38),('heli',36),('jet',31)]:
        if name == 'heli':
            rescue_helicopter()
        elif name == 'jet':
            winter_jet()
        else:
            postcard_plane(name == 'float')
        render('Flight/'+name,272,tilt,0,1.079,10)
