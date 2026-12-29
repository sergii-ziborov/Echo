"""Hand-built architectural miniatures for winter.py's orthographic rig.

The pin is the centre of the local block. The camera looks from -Y.
The roof edges, glass and shadows are solid geometry at every angle.
"""
def cathedral(n):
    slate, deep, tile = '35334B', '26394D', 'A03236'
    jade, jade_hi = '18555A', '33847A'
    ivory, ochre, honey = 'F2D5A4', 'B97850', 'EBAF68'
    bronze, recess, brick = '805037', '352B40', 'A84736'
    sandstone, white, dark = 'D2A179', 'FFF0CC', '513442'
    front = -1 if n % 2 else 1
    cold = n in (2, 6, 9, 12, 13, 15, 16, 28)
    edging = snow if cold else ivory

    def block(x, y, z, w, d, h, col, bevel=.035):
        return box((x, y, z), (w, d, h), col, r=bevel)

    def ring(x, y, z, w, h, col, top=1, sides=16):
        return solid((x, y, z), (w, w, h), col, 'cone', .012, n=sides, top=top)

    def pin(x, y, z, h=.30):
        ring(x, y, z + h*.46, .043, h, brass, .52, 8)
        ball(x, y, z + h*.32, .145, .145, .157, brass)
        ball(x, y, z + h, .06, .06, .072, glow)

    def rod(a, end, w, col):
        a, end = Vector(a), Vector(end)
        v = end - a
        o = solid((a + end) * .5, (w, w, v.length), col, 'cone', 0, n=8)
        o.rotation_euler = v.to_track_quat('Z', 'Y').to_euler()

    def prism(section, y, d, col):
        # Counterclockwise X/Z contour. Extrude towards the back wall.
        m = b.data.meshes.new('Carved stone')
        count = len(section)
        vertices = [(x, edge, z) for edge in (y-d/2, y+d/2) for x, z in section]
        faces = [tuple(range(count)), tuple(reversed(range(count, count*2)))]
        for i in range(count):
            j = (i+1) % count
            faces.append((i, i+count, j+count, j))
        m.from_pydata(vertices, [], faces)
        m.materials.append(paint(col))
        parts.append(obj(m, (0, 0, 0)))

    def tympanum(x, y, z, w, h, d, col):
        prism([(x-w*.5, z), (x+w*.5, z), (x, z+h)], y, d, col)

    def arch(x, y, z, w, h, glass=amber, frame=ivory, pointed=False, bars=False):
        def fill(a, low, height, col, plane):
            rise = min(height * .44, a*(.90 if pointed else .5))
            lineZ = low + height - rise
            curve = [(x + a*.5*cos(i*pi/8), lineZ + rise*sin(i*pi/8)**(1.65 if pointed else 1))
                     for i in range(9)]
            prism([(x-a*.5, low), (x+a*.5, low)] + curve, plane, .042, col)
        fill(w, z, h, frame, y-.016)
        fill(w*.75, z+.028, h-.086, recess, y-.047)
        if glass:
            fill(w*.51, z+.06, h-.17, glass, y-.079)
        if bars:
            block(x, y-.11, z+h*.42, .032, .028, h*.66, bronze, .004)
            block(x, y-.11, z+h*.51, w*.59, .028, .033, bronze, .004)
        block(x, y-.066, z, w*1.06, .16, .064, edging, .017)

    def side_windows(x, y, z, d, h, w=.16):
        for j in (-1, 0, 1):
            v = y+j*d*.29
            block(x, v, z, .055, w*1.38, h, dark, .018)
            block(x+front*.034, v, z, .046, w*.74, h*.73, amber if j else glow)
            block(x, v, z-h/2, .135, w*1.54, .054, edging)

    def ledge(x, y, z, w, d, col=bronze):
        block(x, y, z-.061, w+.07, d+.07, .145, col)
        block(x, y, z+.033, w+.18, d+.18, .099, edging)

    def coping(x, y, z, w, d, h, col, snowcap=True):
        # Real rectangular hip with a separate top covering and bright seams.
        for t, mat in ((0, col), (.69, snow)) if snowcap else ((0, col),):
            width = w*(1-t)+.025
            o = solid((x, y, z+h*(1+t)*.5 + .046*t), (width*2**.5,)*2+(h*(1-t),),
                      mat, 'cone', .009, n=4, top=.024/width)
            o.rotation_euler.z = pi/4
            # Scale in object-local axes after turning the diamond to a square.
            if abs(d-w) > .001:
                for v in o.data.vertices:
                    a = (v.co.x+v.co.y)*.5*(d/w - 1)
                    v.co.x += a
                    v.co.y += a
        for k in (-1, 1):
            rod((x+k*w*.5, y-d*.5, z+.006), (x, y, z+h+.024), .038, honey)
        pin(x, y, z+h+.02, .23)

    def gable(x, y, z, w, d, h, col, powdered=True, dormers=0):
        # Roof ridge runs across X. The visible pitch faces the front.
        slope = math.atan2(h, d/2)
        length = math.hypot(d/2, h)
        a = len(parts)
        tympanum(0, 0, 0, d, h, w-.19, bronze)
        group(a, (x, y, z), yaw=pi/2)
        for k in (-1, 1):
            box((x, y+k*d*.25, z+h/2), (w, length+.065, .104), col,
                rot=(-k*slope, 0, 0), r=.023)
        block(x, y, z+h+.056, w+.03, .13, .125, snow if powdered else brass)
        block(x, y-d*.50, z+.025, w+.05, .14, .119, snow if powdered else ochre)
        for k in (-1, 1):
            rod((x+k*w*.50, y-d*.5, z), (x+k*w*.50, y, z+h+.035), .073, edging)
        for j in range(dormers):
            dx = x + w*((j+.5)/dormers-.5)*.84
            block(dx, y-d*.386, z+.28, .31, .28, .38, ivory)
            block(dx, y-d*.536, z+.32, .155, .036, .22, amber)
            tympanum(dx, y-d*.4, z+.466, .43, .206, .37, edging)
            tympanum(dx, y-d*.595, z+.462, .31, .149, .04, col)

    def rose(x, y, z, radius, clock=False):
        for i, (ratio, mat) in enumerate(((1, ochre), (.88, ivory), (.78, deep), (.65, glow if clock else 'D83728+'))):
            o = ring(x, y-i*.034, z, 2*radius*ratio, .084, mat, sides=28)
            o.rotation_euler.x = pi/2
        if clock:
            for a in (.46, -1.09):
                rod((x, y-.17, z), (x+sin(a)*radius*.57, y-.17, z+cos(a)*radius*.57), .055, deep)
        else:
            for j in range(8):
                a = j*pi/4
                ball(x+cos(a)*radius*.45, y-.16, z+sin(a)*radius*.45, radius*.29, .07, radius*.29, glow)
        ball(x, y-.187, z, radius*.30, .096, radius*.30, brass if not clock else deep)

    def plinth(w, d, col=slate, entry=0):
        block(0, 0, .10, w, d, .205, col, .102)
        block(0, 0, .201, w-.07, d-.065, .118, edging, .055)
        for j in range(3):
            block(entry, -d/2+.06-j*.128, .199-.058*j, 1.09+.18*j, .235, .101, ivory if j%2 else honey)

    def lantern(x, y, z, h=.59):
        ring(x, y, z+h*.40, .065, h*.79, dark, sides=8)
        ring(x, y, z+h*.75, .18, .088, brass, sides=8)
        ring(x, y, z+h*.97, .16, .227, glow, 1.23, 8)
        ring(x, y, z+h*1.22, .27, .147, slate, .06, 8)
        ball(x, y, z+h*1.32, .076, .076, .095, edging)

    def pinnacle(x, y, z, w, h, col=slate):
        ring(x, y, z+h*.5, w, h, col, .07, 8)
        ring(x, y, z+.03, w*1.2, .093, ivory, sides=8)
        for j in range(4):
            a = (j-3.5)*pi*.25
            rod((x+cos(a)*w*.519, y+sin(a)*w*.519, z), (x+.044*cos(a), y+.044*sin(a), z+h), .034, honey)
        for j in (1, 2):
            ring(x, y, z+h*.28*j, w*(1.19-.295*j), .056, edging if j==2 else bronze, sides=8)
        pin(x, y, z+h, .255)

    def gothic_tower(x, y, w, top, h, wall=ochre, roof=slate):
        d = w*.93
        block(x, y, (top+.22)/2, w, d, top-.22, wall)
        for j in (-1, 1):
            a = x+j*w*.42
            block(a, y-d*.52, top*.47, .182, .214, top*.93, sandstone)
            for k in (.39, .66, .85):
                block(a, y-d*.55, top*k, .225, .248, .094, edging)
            pinnacle(a, y-d*.52, top-.14, .247, h*.30, roof)
        for k in (.40, .69, 1):
            ledge(x, y, top*k, w, d)
        for k in (.46, .745):
            for j in (-1, 1):
                arch(x+j*w*.153, y-d*.50, top*k, w*.27, top*.204, glow if j==1 else amber, ivory, True)
            side_windows(x+front*w/2, y, top*(k+.093), d, top*.19, .115)
        arch(x, y-d/2, .29, w*.53, top*.278, amber, ivory, True, True)
        for j in (-1, 1):
            a = x+j*w*.154
            tympanum(a, y-d*.57, top+.046, w*.449, .39, .085, sandstone)
            tympanum(a, y-d*.636, top+.047, w*.253, .22, .08, dark)
        pinnacle(x, y, top+.094, w*.955, h, roof)

    def merlons(x, y, z, width, count, col):
        step = width/count
        for j in range(count):
            a = x-width/2+step*(j+.5)
            block(a, y, z+.104, step*.62, .211, .266, col)
            block(a, y, z+.249, step*.676, .242, .093, edging)

    def flag(x, y, z, col, sign=1):
        ring(x, y, z+.41, .051, .885, bronze, sides=8)
        ball(x, y, z+.884, .094, .094, .103, brass)
        for j in range(6):
            block(x+sign*(j+.46)*.135, y-.067*sin(j*1.2),
                  z+.666+.038*sin(j*1.23), .16, .086, .331-.027*j, col)

    def bastion(x, y, radius, z, height, wall, cap, roofed=False):
        ring(x, y, z+height*.49, radius*2, height, wall, .94)
        for dz in (.136, .635, .989):
            ring(x, y, z+height*dz, radius*2.064, .124, ivory)
        for j in range(-2, 3):
            a = j*.718
            idx = len(parts)
            arch(0, -radius*.954, z+height*.67, radius*.53, height*.282, glow, ochre)
            group(idx, (x, y, 0), yaw=a)
        ring(x, y, z+height+.106, radius*2.23, .143, cap)
        ring(x, y, z+height+.185, radius*2.29, .09, edging)
        if roofed:
            return
        for j in range(9):
            a = j*2*pi/9
            dx, dy = x+sin(a)*radius*.954, y+cos(a)*radius*.954
            ring(dx, dy, z+height+.31, radius*.36, .235, wall, sides=8)
            ring(dx, dy, z+height+.461, radius*.434, .087, edging, sides=8)

    if n == 15:
        # St Stephen's. Broad lozenge-tiled nave, tall south tower and the
        # sister tower's much lower copper lantern.
        plinth(5.45, 2.28, entry=-.65)
        block(0, .22, 1.082, 4.75, 1.565, 1.68, sandstone)
        ledge(0, .22, 1.84, 4.8, 1.59)
        gable(-.13, .22, 1.92, 4.84, 1.95, 1.34, jade, True)
        # Contrasting rows of chevrons, modelled on the actual roof pitch.
        for j in range(16):
            for row in range(3):
                x = -2.475+j*.286
                def stitch(k):
                    t = .104 + row*.27 + ((k+j)%2)*.135
                    return (x+k*.286, -.818+t*.975, 1.974+t*1.34)
                rod(stitch(0), stitch(1), .09, (brass, snow, brass)[row])
        for j in range(-3, 4):
            arch(j*.571, -.566, .526, .43, 1.087, amber if j%3 else glow, ivory, True, True)
            block(j*.571-.279, -.622, 1.01, .107, .212, 1.5, ochre)
        gothic_tower(1.527, -.611, 1.18, 3.56, 2.137, 'C38655', jade)
        block(-1.995, -.55, 1.38, .88, .92, 2.36, ochre)
        ledge(-1.995, -.55, 2.53, .89, .92)
        for j in (-1, 1):
            arch(-1.995+j*.18, -1.02, 1.53, .34, .801, glow, ivory, True)
        arch(-1.995, -1.02, .33, .60, 1.03, amber, ivory, True, True)
        ring(-1.995, -.55, 2.82, 1.08, .52, jade, .52, 8)
        ring(-1.995, -.55, 3.14, .445, .311, ivory, sides=8)
        ball(-1.995, -.55, 3.381, .61, .61, .438, jade_hi)
        pin(-1.995, -.55, 3.61)
        for j in (-1, 1):
            arch(-.65+j*.275, -.755, .3, .49, 1.29, None, ivory, True)
        tympanum(-.65, -.788, 1.45, 1.11, .472, .125, tile)
        for j in (-1, 1):
            rod((-.65+j*.58, -.897, 1.45), (-.65, -.897, 1.936), .069, snow)
        rose(-.65, -.847, 1.58, .20, True)
        for x in (-1.29, .064):
            lantern(x, -1.01, .24)
    elif n == 12:
        # Cologne Cathedral, west front with two openwork spires.
        plinth(4.94, 2.49)
        block(0, .25, 1.45, 4.46, 1.72, 2.48, '88604D')
        gable(0, .26, 2.70, 4.32, 1.85, .91, deep)
        block(0, -.7, 1.675, 1.92, .46, 2.92, ochre)
        tympanum(0, -.71, 3.09, 1.95, 1.39, .53, sandstone)
        for k in (-1, 1):
            rod((k*.983, -1.004, 3.099), (0, -1.004, 4.51), .082, edging)
        pin(0, -.71, 4.50, .252)
        rose(0, -.996, 2.563, .647)
        arch(0, -.93, .23, 1.041, 1.63, amber, ivory, True, True)
        for j in (-1, 0, 1):
            arch(j*.287, -.983, 3.26, .23, .465 if j else .913, glow, ochre, True)
        for side in (-1, 1):
            gothic_tower(1.535*side, -.347, 1.343, 3.96, 2.31, '9E7057', deep)
            for v in (.18, .62):
                pinnacle(2.17*side, v, 2.71, .24, .587)

    elif n in (2, 9, 13, 28):
        # North European civic buildings. Each has its own roof line.
        plinth(5.32, 2.45, entry=.24 if n == 28 else 0)
        wall = {2: 'DBAC79', 9: 'A35340', 13: 'B45A3C', 28:'AC5034'}[n]
        roof = {2: tile, 9: slate, 13:'99303B', 28: jade}[n]
        height = {2: 2.09, 9: 1.71, 13:1.86, 28:2.52}[n]
        block(0, .18, .5*height+.1, 4.74, 1.55, height-.2, wall)
        ledge(0, .18, 1.14, 4.79, 1.58)
        ledge(0, .18, height, 4.82, 1.62)
        gable(0, .18, height+.08, 4.97, 1.91, 1.03, roof, True, 0 if n == 28 else 7)
        for j in range(-4, 5):
            x = j*.511
            arch(x, -.597, .261, .493, .834, amber if j%3 else None, ivory, True, True)
            if n != 9:
                arch(x, -.597, 1.339, .32, height-1.46, amber if j%2 else glow, ivory, n != 28)
        side_windows(front*2.381, .18, .67, 1.55, .49)
        side_windows(front*2.381, .18, height-.354, 1.55, .426)
        if n == 2:
            # Tallinn's slender belfry and its copper weather vane.
            x = 1.709
            block(x, -.64, 1.585, .775, .756, 2.718, sandstone)
            for z in (1.09, 2.141, 2.94):
                ledge(x, -.64, z, .784, .748)
            for z in (.359, 1.362, 2.283):
                arch(x, -1.019, z, .429, .586, glow, ivory, True)
            ring(x, -.64, 3.189, .907, .362, jade, .67, 8)
            ring(x, -.64, 3.553, .517, .408, amber, sides=8)
            for j in range(6):
                a = j*pi/3
                ring(x+.26*cos(a), -.64+.26*sin(a), 3.575, .059, .464, deep, sides=8)
            ring(x, -.64, 3.779, .72, .089, snow, sides=8)
            ball(x, -.64, 3.938, .631, .631, .407, jade_hi)
            pinnacle(x, -.64, 4.016, .435, 1.161, jade)
            rod((x-.26, -.64, 5.406), (x+.28, -.64, 5.406), .046, brass)
            ball(x+.209, -.64, 5.479, .205, .062, .151, brass)
            for x in (-2.185, -.888):
                lantern(x, -1.051, .219)
            for x in (-2.28, -1.31):
                ring(x, .435, 2.896, .29, .898, ochre, sides=8)
                ring(x, .435, 3.341, .39, .117, snow, sides=8)
        elif n == 9:
            # Belfort's two square stone stages and octagonal bell chamber.
            block(0, -.253, 1.701, 1.731, 1.54, 3.094, wall)
            for z in (1.54, 3.19):
                ledge(0, -.253, z, 1.787, 1.60)
            for k in (-1, 1):
                block(k*.736, -1.029, 1.826, .196, .19, 3.236, ochre)
                coping(k*.736, -1.029, 3.41, .33, .33, .52, slate)
                arch(k*.517, -1.035, 1.833, .234, 1.062, amber, ivory, True)
            arch(0, -1.03, .284, .978, 1.138, None, ivory, True)
            rose(0, -1.045, 2.465, .444, True)
            ring(0, -.205, 3.849, 1.812, 1.222, 'CF8F62', sides=8)
            for j in range(8):
                a = (j+.5)*pi/4
                idx = len(parts)
                arch(0, -.844, 3.485, .475, .85, glow if j%3 else amber, ivory, True, True)
                group(idx, (0, -.205, 0), yaw=a)
            ring(0, -.205, 4.452, 1.96, .132, snow, sides=8)
            for j in range(8):
                a = j*pi/4
                dx, dy = .819*sin(a), -.205+.819*cos(a)
                ring(dx, dy, 4.609, .239, .37, ochre, sides=8)
                ring(dx, dy, 4.813, .295, .128, snow, sides=8)
                pin(dx, dy, 4.873, .176)
        elif n == 13:
            # The Frauenkirche's brick gable, stepped finials and gold clock.
            block(0, -.588, 1.32, 2.827, .917, 2.178, wall)
            tympanum(0, -.588, 2.401, 2.831, 1.896, .917, wall)
            for j in range(-3, 4):
                x = j*.458
                dz = 4.29-abs(j)*.531
                block(x, -1.055, (dz+1.41)*.5, .177, .215, dz-1.41, ochre)
                block(x, -1.05, dz, .24, .316, .127, snow)
                pinnacle(x, -1.047, dz, .277, .52 if j else .888, jade)
                if j:
                    arch(x-.225*(1 if j>0 else -1), -1.047, 1.641,
                         .31, dz-1.69, amber if j%2 else glow, ivory, True)
            ledge(0, -.615, 1.443, 2.96, .966)
            for j in (-1, 0, 1):
                arch(j*.803, -1.059, .29, .757, 1.084, amber if j else None, ivory, True, True)
            rose(0, -1.213, 2.632, .679, True)
        else:
            # Château Frontenac, steep verdigris roof and round corner towers.
            block(.24, .006, 2.33, 2.032, 1.73, 4.07, wall)
            for k in range(5):
                z = 1.235+k*.62
                for j in (-1, 0, 1):
                    arch(.24+j*.49, -.864, z, .286, .479, glow if (k+j)%3 else amber, ivory)
                side_windows(1.26, 0, z+.237, 1.75, .405, .17)
            ledge(.24, .006, 4.357, 2.045, 1.751)
            gable(.24, .006, 4.434, 2.28, 2.043, 1.052, jade, True, 3)
            for side in (-1, 1):
                x = side*1.91
                ring(x, -.706, 1.648, .99, 2.828, wall)
                for z in (.944, 2.561, 3.023):
                    ring(x, -.706, z, 1.084, .113, snow)
                for a in (-.91, 0, .91):
                    idx = len(parts)
                    for z in (1.138, 1.847):
                        arch(0, -.479, z, .27, .54, amber, ivory)
                    group(idx, (x, -.706, 0), yaw=a)
                pinnacle(x, -.706, 3.101, 1.26, 1.224, jade_hi)
            for j in (-1, 1):
                ring(.24+j*.796, -.636, 4.064, .318, 1.727, 'C77048', sides=8)
                pinnacle(.24+j*.796, -.636, 4.892, .387, .723, jade)
            arch(.24, -.862, .265, .867, .926, None, ivory)
    elif n in (6, 16):
        # Crag of Castle Rock and the stepped walls of Hohensalzburg.
        hall = n == 16
        wall = 'EAD6AF' if hall else 'A97656'
        roof = tile if hall else slate
        rng = random.Random(100+n)
        ring(0, 0, .38, 5.93, .829, '5A4A51', .815, 12).scale.y = .61
        ring(0, 0, .821, 5.354, .135, edging, .975, 12).scale.y = .607
        for j in range(11):
            a = (j-5)*pi/10
            x, y = 2.419*sin(a), -1.443*cos(a)
            h = .27+rng.uniform(.10, .60)
            width = rng.uniform(.676, 1.073)
            if j == 5:
                continue  # Keep the stair landing clear of the cliff.
            ring(x, y, h*.50, width, h, ('574C59', '745D57', '65586A')[j%3], .653, 7)
            ring(x, y, h, width*.72, .097, snow, .86, 7)
        block(.26, .376, 1.859, 3.334, 1.55, 2.034, wall)
        ledge(.26, .376, 2.842, 3.375, 1.553)
        gable(.486, .376, 2.937, 3.146, 1.775, .887, roof, True, 3)
        for j in range(6):
            arch(-1.066+j*.53, -.405, 2.079, .275, .583, amber if j%2 else glow, bronze, True)
        side_windows(1.93, .38, 2.406, 1.49, .409)
        block(-1.294, .393, 2.178, 1.112, 1.221, 2.717, wall)
        ledge(-1.294, .393, 3.452, 1.148, 1.221)
        if hall:
            coping(-1.294, .393, 3.531, 1.36, 1.39, .836, tile)
            ring(.75, .553, 3.757, .593, .868, white, sides=8)
            ball(.75, .553, 4.265, .737, .737, .601, jade)
            pin(.75, .553, 4.587, .428)
        else:
            merlons(-1.294, -.165, 3.527, 1.206, 4, wall)
            flag(-1.471, .298, 3.614, '3667A9')
            for j in (-1, 1):
                rod((-1.432, .218, 4.26+j*.144), (-.709, .218, 4.26-j*.094), .056, snow)
        for i in (-1, 1):
            arch(-1.294+i*.231, -.225, 2.637, .32, .692, amber, ivory)
        block(0, -.62, 1.349, 4.33, .701, 1.063, wall)
        ledge(0, -.62, 1.822, 4.413, .701)
        merlons(0, -.964, 1.899, 4.527, 12, wall)
        for j in (-1, 1):
            bastion(j*1.819, -.559, .638, .798, 1.651 if j == -1 else 1.272, wall, roof, roofed=hall)
            if hall:
                ring(j*1.819, -.559, 3.043 if j == -1 else 2.663, 1.591, .895, roof, .026)
                pin(j*1.819, -.559, 3.509 if j == -1 else 3.121)
            arch(j*.889, -.994, 1.072, .34, .532, glow, ivory)
            lantern(j*.59, -1.161, .894)
        arch(0, -.992, .801, .918, .934, None, ivory)
        for j in range(6):
            block(0, -1.102-j*.191, .792-.117*j, .955+.055*j, .272, .15, ivory if j%2 else sandstone)
    elif n == 23:
        # Galata's circular gallery, tall conical roof and masonry drum.
        ring(0, 0, .164, 3.229, .325, slate)
        ring(0, 0, .323, 3.105, .123, ivory)
        ring(0, 0, 2.115, 2.329, 3.52, 'C88053', .94, 24)
        for i, z in enumerate((.521, 1.66, 2.512, 3.263, 3.493)):
            ring(0, 0, z, 2.412-i*.036, .115, ivory if i%2 else brick, sides=24)
        for j in range(12):
            idx = len(parts)
            arch(0, -1.125, 1.922, .314, .48, glow if j%2 else amber, ivory)
            arch(0, -1.108, 2.728, .352, .445, amber, ivory)
            if j == 0:
                arch(0, -1.159, .374, .653, 1.229, None, ivory)
            else:
                arch(0, -1.159, .774, .322, .58, amber, ivory)
            block(0, -1.169, 3.451, .21, .394, .362, ivory)
            group(idx, (0, 0, 0), yaw=j*pi/6)
        for i, (width, mat) in enumerate(((2.622, brick), (2.895, ivory), (2.989, bronze))):
            ring(0, 0, 3.607+.117*i, width, .128, mat, sides=24)
        ring(0, 0, 4.25, 2.101, .909, ochre, sides=24)
        for j in range(12):
            idx = len(parts)
            arch(0, -1.036, 3.927, .459, .683, glow if j%3 else amber, ivory)
            ring(0, -1.38, 3.974, .054, .351, brass, sides=8)
            group(idx, (0, 0, 0), yaw=j*pi/6)
        for j in range(24):
            a, ang = j*pi/12, (j+1)*pi/12
            rod((1.38*cos(a), 1.38*sin(a), 4.123),
                (1.38*cos(ang), 1.38*sin(ang), 4.123), .060, brass)
            if j%2:
                ring(1.38*cos(a), 1.38*sin(a), 3.979, .049, .297, bronze, sides=8)
        ring(0, 0, 4.739, 2.641, .142, ivory, sides=32)
        ring(0, 0, 5.765, 2.765, 1.953, '344D65', .035, 24)
        for j in range(12):
            a = j*pi/6
            rod((1.39*cos(a), 1.39*sin(a), 4.799), (0, 0, 6.837), .036, honey)
        pin(0, 0, 6.731, .427)
        for j in (-1, 1):
            lantern(j*.626, -1.25, .39)
    elif n in (22, 24):
        # Manueline turrets at Belém, warm limestone at Jaffa Gate.
        portugal = n == 22
        wall = 'E7C99D' if portugal else 'CF9060'
        plinth(5.178, 2.826, bronze)
        block(0, -.299, 1.018, 4.592, 1.461, 1.548, wall)
        ledge(0, -.299, 1.616, 4.559, 1.463)
        merlons(0, -.979, 1.698, 4.5, 11, wall)
        for j in (-1, 1):
            for i in (1, 2):
                arch(j*i*.628, -1.028, .489, .325, .671, amber, ivory)
            lantern(j*.528, -1.216, .255)
        arch(0, -1.041, .25, .935, 1.229, None, ivory, not portugal)
        if portugal:
            block(0, .205, 2.108, 2.752, 1.764, 3.695, wall)
            for z in (2.143, 3.018, 3.893):
                ledge(0, .205, z, 2.791, 1.776, ochre)
            merlons(0, -.619, 3.959, 2.811, 8, wall)
            merlons(0, 1.006, 3.959, 2.811, 8, wall)
            for k in (-1, 1):
                idx = len(parts)
                merlons(0, 0, 3.959, 1.22, 4, wall)
                group(idx, (k*1.318, .291, 0), yaw=pi/2)
            block(0, -.953, 2.208, 2.05, .689, .139, ivory)
            for j in (-1, 0, 1):
                arch(.609*j, -.699, 2.252, .569, .683, amber, bronze)
                arch(.609*j, -.699, 3.214, .482, .569, amber, ochre)
            for i in range(-4, 5):
                block(i*.214, -1.209, 2.346, .083, .083, .314, ochre)
            block(0, -1.208, 2.506, 1.978, .135, .084, ivory)
            for k in (-1, 1):
                for x, y, z, r in [(k*2.073, -.887, 1.246, .483), (k*1.23, -.524, 3.515, .317)]:
                    ring(x, y, z, r*1.96, .595, sandstone, 1.33)
                    ring(x, y, z+.58, r*2.57, .698, wall)
                    ring(x, y, z+.922, r*2.76, .138, ochre)
                    ball(x, y, z+.979, r*2.52, r*2.52, r*1.564, ivory)
                    ring(x, y, z+1.32, r*.918, .464, honey, .048)
                    pin(x, y, z+1.514, .198)
                    arch(x, y-r*1.26, z+.369, r*.675, .441, glow, bronze)
        else:
            block(-.429, .043, 1.566, 2.548, 1.556, 2.829, wall)
            ledge(-.429, .043, 2.954, 2.59, 1.591)
            merlons(-.429, -.655, 3.018, 2.658, 7, wall)
            merlons(-.429, .736, 3.018, 2.658, 7, wall)
            for k in (-1, 1):
                idx = len(parts)
                merlons(0, 0, 3.018, 1.106, 3, wall)
                group(idx, (-.429+k*1.217, .028, 0), yaw=pi/2)
            for i in (-1, 0, 1):
                arch(-.429+i*.647, -.745, 2.179, .275, .589, glow, ivory, True)
            bastion(-1.974, -.737, .583, .246, 1.851, wall, ochre)
            bastion(1.944, -.657, .546, .239, 1.503, wall, ochre)
            block(1.192, .34, 1.425, .937, 1.12, 2.399, sandstone)
            ledge(1.192, .34, 2.601, .948, 1.108)
            ring(1.192, .34, 3.468, .749, 1.873, wall, .818)
            for z in (2.854, 3.819, 4.0):
                ring(1.192, .34, z, .871, .126, ivory)
            for j in (-1, 0, 1):
                idx = len(parts)
                arch(0, -.318, 3.081, .188, .519, amber, bronze)
                group(idx, (1.192, .34, 0), yaw=j*1.18)
            ball(1.192, .34, 4.34, .897, .897, .726, ivory)
            pin(1.192, .34, 4.744, .34)
    elif n == 21:
        # Sagrada Família. Four tapering bell towers with paired recesses,
        # coloured trencadís crowns, and a tiered canopy above the portals.
        plinth(5.65, 2.54)
        block(0, .12, 1.317, 4.849, 1.805, 2.202, ochre)
        for j in (-2, -1, 0, 1, 2):
            x = j*.976
            ring(x, .477, 2.848, 1.392, 1.373, 'C27038', .093, 10)
            ring(x, .477, 3.273, .592, .457, ivory, .187, 10)
        for j in (-3, -1, 1, 3):
            x = j*.666
            y = -.222 if abs(j)==1 else -.433
            height = 3.891 if abs(j)==1 else 3.106
            bottom = 2.103
            # Stepped profile of the perforated taper.
            ring(x, y, 1.231, 1.357, 2.048, 'B77445', .903, 12)
            ring(x, y, bottom+height*.5, 1.185, height, sandstone, .43, 12)
            for a in (-.962, -.326, .326, .962):
                idx = len(parts)
                for k in range(5):
                    r = .574-.0657*(k+.5)
                    z = bottom+height*(k+.51)*.2
                    length = height*.157
                    width = r*.39
                    slot = ball(0, -r, z, width, .072, length, dark)
                    slot.rotation_euler.x = -.339/height
                    if (j+k)%3:
                        ball(0, -r-.031, z-.043, width*.492, .057, length*.57, amber)
                group(idx, (x, y, 0), yaw=a)
            for k in range(3):
                r = 1.254 - .27*k
                ring(x, y, bottom+k*height*.397, r, .093, honey, sides=12)
            z = bottom+height
            ring(x, y, z+.066, .588, .279, ivory, 1.212, 10)
            ring(x, y, z+.221, .770, .085, jade_hi, sides=10)
            ring(x, y, z+.418, .636, .365, 'CE3947', .436, 8)
            for k in (-1, 0, 1):
                ball(x+k*.221, y-.198, z+.367+.158*(k==0), .168, .171, .204,
                     (glow, '5DAAC2', brass)[k+1])
            pin(x, y, z+.576, .325)
        for j in (-1, 0, 1):
            x = j*1.389
            h = 1.834 if j==0 else 1.37
            block(x, -.764, .213+h*.5, 1.26, .886, h, 'BD7743')
            arch(x, -1.219, .27, 1.211, h-.088, amber if j else None, ivory, True, True)
            tympanum(x, -.784, .175+h, 1.571, 1.496 if j==0 else 1.122, .866, 'E6A14B')
            for k in (-1, 1):
                rod((x+k*.79, -1.246, .176+h), (x, -1.246, .176+h+(1.496 if j==0 else 1.122)), .105, ivory)
            if j:
                for k in range(3):
                    ball(x, -1.235, 1.737+k*.226, .417-k*.092, .194, .243, '5D9287')
            else:
                rose(0, -1.249, 2.415, .432)
                ring(0, -.74, 3.567, .66, 1.641, jade_hi, .099, 9)
                pin(0, -.74, 4.389, .296)
        for k in (-1, 1):
            for x in (.712, 2.102):
                ring(k*x, -1.083, 1.283, .433, 2.117, ivory, .373, 8)
                ball(k*x, -1.083, 2.359, .218, .218, .278, glow)
    else:
        raise ValueError(f'No architectural miniature for city {n}')
