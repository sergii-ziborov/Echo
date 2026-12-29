"""Miniatures for the waterfronts, bridges and skyline. Loaded by winter.py.

The deck altitude is explicit for the orthographic map projection. Window
frames, arches and antialiasing are sized for a roughly 90-point landmark.
"""

def _facade(poly, y, depth, tone):
    """A watertight extrusion of a front elevation, with real openings."""
    mesh = b.data.meshes.new('Masonry')
    count = len(poly)
    faces = [tuple(range(count)), tuple(reversed(range(count, count*2)))]
    for i in range(count):
        j = (i + 1) % count
        faces.append((i, i+count, j+count, j))
    mesh.from_pydata([(x, v, z) for v in (y-depth/2, y+depth/2) for x,z in poly], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(paint(tone))
    parts.append(obj(mesh, (0,0,0)))


def _glazing(x, y, z, w, h, light=amber, trim=cream, divided=True):
    box((x,y-.016,z), (w+.09,.074,h+.089), trim, r=.018)
    box((x,y-.053,z), (w+.024,.05,h+.032), '482935', r=.012)
    box((x,y-.083,z), (w,.03,h), light, r=.009)
    if divided:
        box((x,y-.103,z+h*.12), (w,.022,.027), cocoa, r=.004)
        box((x,y-.105,z), (.028,.023,h), '723838', r=.005)
    box((x,y-.064,z-h/2-.046), (w+.124,.17,.055), snow, r=.018)


def _lamp(x, y, base, size=1):
    cyl(x,y,base+.106*size,.062*size,.26*size, '303143', n=8)
    cyl(x,y,base+.27*size,.135*size,.165*size, glow, n=8)
    cyl(x,y,base+.38*size,.18*size,.093*size, '333047', .22, 8)
    ball(x,y,base+.43*size,.06*size,.06*size,.068*size,brass)


def _arcade_span(x, y, z, width, rise, top, depth, tone, edge, segments=12):
    """Fit wedge-shaped voussoirs around a clear waterway."""
    for i in range(segments):
        a, c = pi*(1-i/segments), pi*(1-(i+1)/segments)
        def pt(t, d):
            return x+(width/2+d)*cos(t), z+(rise+d)*sin(t)
        p,q = pt(a,0),pt(c,0)
        _facade([p,q,(q[0],top),(p[0],top)], y, depth, tone)
        _facade([p,q,pt(c,.109),pt(a,.109)], y-depth/2-.019, .083,
                edge if i%2 else 'F7D199')


def _hip(x,y,z,w,d,h,tone,cap=True):
    def section(low, high, lower_width, upper_width, color):
        k = cyl(x,y,(low+high)*.5,lower_width*2**.5,high-low,color,upper_width/lower_width,4)
        k.rotation_euler.z = pi/4
        k.scale.y = d/w
    section(z,z+h,w,.038,tone)
    if cap:
        section(z+h*.64,z+h+.038,w*.404,.028,snow)
    ball(x,y,z+h+.047,.095,.095,.135,brass)


def _gable_roof(x,y,z,w,d,h,roof,wall,white=True):
    _facade([(x-w*.474,z-.04),(x+w*.474,z-.04),(x,z+h)],y,d*.92,wall)
    a = math.atan2(h,w*.5)
    slope = math.hypot(w*.5,h)
    for side in (-1,1):
        box((x+side*w*.25,y,z+h*.5), (slope+.1,d,.106),roof,rot=(0,side*a,0),r=.025)
        if white:
            box((x+side*w*.223,y-.006,z+h*.55+.07), (slope*.93,d+.026,.083),snow,
                rot=(0,side*a,0),r=.031)
        line((x,y-d*.51,z+h+.022),(x+side*w*.505,y-d*.51,z),.06,cream)


def _parapet(x,y,z,width,posts,lanterns=(),metal='614134',white=True):
    for i in range(posts+1):
        u=x-width*.5+i*width/posts
        box((u,y,z+.093),(.06,.062,.187),metal,r=.009)
        if i in lanterns:
            _lamp(u,y,z+.14,.72)
    box((x,y,z+.18),(width+.071,.071,.061),metal,r=.016)
    if white:
        box((x,y,z+.218),(width+.068,.073,.036),snow,r=.013)


def _tower_bridge():
    blue, slate, stone = '3A92BF', '26425A', 'C79B7B'
    box((0,0,.475),(5.3,.85,.15),slate)
    for side in (-1,1):
        y=side*.396
        box((0,y,.453),(5.3,.11,.087),blue)
        _parapet(0,y,.535,5.13,22,(0,9,13,22),slate)
        for sign in (-1,1):
            # Two swooping suspension chains and vertical steel hangers.
            for i in range(6):
                def cable(t):return (sign*(1.51+1.09*t),y,2.42-1.69*t**.73)
                line(cable(i/6),cable((i+1)/6),.095,blue)
                if i>0:
                    p=cable(i/6)
                    line((p[0],y,.57),p,.037,'B8DAEE')
    box((0,0,2.261),(2.44,.49,.284),slate)
    for z,c in [(2.108,blue),(2.42,snow)]:
        box((0,0,z),(2.48,.58,.072),c)
    for i in range(-4,5):
        box((i*.205,-.253,2.265),(.144,.042,.17), glow if i%3 else '6FA0B6')
        line((i*.205-.084,-.284,2.151),(i*.205+.084,-.284,2.373),.026,brass)
    for x in (-1.314,1.314):
        box((x,0,.17),(1.06,1.16,.34),'6C5560')
        box((x,0,.34),(1.096,1.174,.082),'E2BD94')
        box((x,0,1.465),(.805,.939,2.294),stone)
        for z,thick,c in [(.58,.072,cream),(1.52,.1,cream),(2.07,.09,cream),
                          (2.54,.13,'684854'),(2.625,.081,snow)]:
            box((x,0,z),(.979,1.05,thick),c)
        for dx in (-.16,.16):
            for z,h in [(1.10,.53),(1.798,.26),(2.31,.26)]:
                _glazing(x+dx,-.47,z,.115,h,glow if dx*z<.31 else navy,cream,False)
        for sign in (-1,1):
            for dy in (-.365,.365):
                u=x+.345*sign
                box((u,dy,1.636),(.163,.164,2.573),'E0B88F')
                box((u,dy,2.875),(.234,.242,.093),cream)
                _hip(u,dy,2.915,.266,.266,.466,blue)
            for i in range(3):
                box((x+sign*.409,(i-1)*.225,1.21),(.034,.114,.425),glow if i==1 else slate)
        _hip(x,0,2.65,.847,.889,.942,'23728A')
        line((x,0,3.54),(x,0,3.934),.041,brass)
        _facade([(x,3.934),(x+.259,3.862),(x,3.784)],0,.034,berry)


def _magere():
    white, beam = 'FAE4BC','633937'
    box((0,0,.455),(5.34,.933,.17),beam)
    for i in range(18):
        box(((i-8.5)*.29,0,.552),(.285,.917,.057),'986350',r=.015)
    for y in (-.415,.415):
        for side in (-1,1):
            for x in (.93,1.34,2.35):
                box((side*x,y,.224),(.127,.128,.45),beam)
                box((side*x,y,.253),(.16,.163,.082),white)
            line((1.14*side,y,.06),(2.33*side,y,.39),.101,beam)
            line((2.33*side,y,.06),(1.14*side,y,.39),.092,beam)
            _parapet(side*1.75,y,.566,1.625,6,(2,6),white)
            box((side*.945,y,1.43),(.151,.148,1.805),white)
            for z in (.65,.84,2.183):
                box((side*.945,y,z),(.173,.165,.073),'304F61')
            line((side*.933,y,1.459),(side*1.475,y,.583),.112,white)
            line((side*.112,y,2.038),(side*1.863,y,2.401),.171,white)
            line((side*.109,y,2.066),(side*.112,y,.553),.042,'624940')
            line((side*1.823,y,2.367),(side*2.044,y,.697),.046,'82554D')
            ball(side*.949,y-.04,2.191,.159,.174,.159,brass)
            box((side*1.788,y,2.294),(.338,.193,.238),spruce,r=.03)
            for i in range(5):
                ball(side*(1.073+.155*i),y-.102,2.057+.03*i,
                     .082,.082,.097,glow if i%2 else amber)
        _parapet(0,y,.548,1.729,7,(),white)
        box((0,y,.435),(5.34,.106,.107),white)
    for side in (-1,1):
        box((side*.95,0,2.152),(.167,1.126,.166),white)
        box((side*1.785,0,2.324),(.253,1.033,.282),spruce,r=.04)
        box((side*1.785,0,2.495),(.286,1.069,.067),snow)
        box((side*.957,0,1.912),(.147,1.133,.159),white)


def _charles_bridge():
    wall, ash, roof='B8805B','69505A','2B364C'
    for x in (-1.955,-.665,.625,1.915):
        _arcade_span(x,0,.012,1.14,.38,.62,.89,wall,'CB9C6E',9)
    for x in (-2.6,-1.31,-.02,1.27,2.56):
        box((x,0,.315),(.18,1.046,.63),ash)
        cyl(x,-.394,.219,.428,.439,wall,n=4)
        cyl(x,-.394,.435,.446,.063,snow,n=4)
    box((0,0,.652),(5.36,.958,.123),'AE825E')
    for y in (-.422,.422):
        box((0,y,.76),(5.342,.123,.173),wall)
        box((0,y,.871),(5.34,.132,.057),snow)
        for x in (-2.35,-1.78,-1.21,-.64,-.07,1.76,2.328):
            box((x,y,.931),(.178,.158,.198),ash)
            if abs(x)>2 or x==-.64:
                _lamp(x,y,.983,.82)
            else:
                cyl(x,y,1.121,.179,.307,'41323A',.42,8)
                ball(x,y,1.314,.119,.116,.129,'604333')
    x=.812
    box((x,0,1.66),(1.133,1.082,2.302),wall)
    for z,c in [(.72,ash),(1.682,cream),(2.27,ash),(2.662,cream),(2.801,roof),(2.869,snow)]:
        box((x,0,z),(1.226,1.181,.101),c)
    for side in (-1,1):
        box((x+.497*side,-.548,1.79),(.144,.11,2.17),'D7AB82')
        for dy in (-.406,.406):
            u=x+.495*side
            cyl(u,dy,2.866,.19,.594,wall,n=8)
            cyl(u,dy,3.281,.264,.429,roof,.025,8)
            ball(u,dy,3.528,.098,.098,.12,brass)
        for j in range(3):
            box((x+.57*side,(j-1)*.255,2.01),(.03,.116,.321),glow if j%2 else roof)
    for y,d,c in [(-.56,.637,cream),(-.59,.52,roof),(-.618,.397,'4D2930')]:
        box((x,y,.993),(d,.056,.602),c)
        ball(x,y,1.275,d,.06,d*.861,c)
    for j in (-1,0,1):
        _glazing(x+j*.277,-.56,1.971,.129,.327,amber if j else navy,cream,False)
        box((x+j*.276,-.568,2.452),(.202,.085,.215),wine if j else '336979',r=.06)
        ball(x+j*.276,-.623,2.456,.097,.07,.139,brass)
    _hip(x,0,2.868,1.138,1.138,1.071,roof)
    for i in (-1,0,1):
        ball(x+i*.249,-.396,3.182,.115,.101,.141,glow)


def _chapel_bridge():
    timber, russet, stone='70402F','9D3B2D','D8AB7A'
    for i in range(10):
        x=(i-4.5)*.554
        for y in (-.367,.367):
            box((x,y,.853),(.083,.08,1.219),timber)
            box((x,y,.23),(.118,.117,.565),'583432')
            if i<9:
                line((x,y,.219),(x+.55,y,.549),.065,timber)
                line((x,y,.754),(x+.467,y,1.36),.065,timber)
                ball(x+.272,y,1.279,.098,.103,.14,glow)
    box((0,0,.551),(5.28,.845,.146),timber)
    for y in (-.396,.396):
        for z,c in [(.69,'A2623C'),(.846,cream),(1.441,timber)]:
            box((0,y,z),(5.296,.094,.134),c)
        for i in range(26):
            box(((i-12.5)*.198,y,.745),(.171,.099,.222),'9A5540',r=.014)
        a = .658 if y<0 else -.658
        box((0,y*.643,1.588),(5.429,.731,.116),russet,rot=(a,0,0))
        box((0,y*.542,1.681),(5.471,.625,.091),snow,rot=(a,0,0))
    x,y=.609,-.308
    cyl(x,y,.235,1.153,.47,'684545',n=8)
    cyl(x,y,1.337,1.126,2.178,stone,.917,8)
    for z,d,c in [(.464,1.184,'B1805C'),(2.101,1.118,'965638'),(2.344,1.226,timber),
                  (2.48,1.354,cream),(2.548,1.416,russet)]:
        cyl(x,y,z,d,.12,c,n=8)
    for j in range(8):
        a=j*pi/4+pi/8
        for z,d,h,c in [(1.66,.49,.223,navy),(2.249,.532,.169,amber)]:
            box((x+sin(a)*d,y-cos(a)*d,z),(.122,.043,h),c,rot=(0,0,a),r=.018)
        line((x+.7*sin(a),y-.7*cos(a),2.606),(x+.026*sin(a),y-.026*cos(a),3.697),.035,'E46A3B')
    cyl(x,y,3.121,1.55,1.166,russet,.052,8)
    cyl(x,y,3.511,.643,.493,snow,.06,8)
    cyl(x,y,3.794,.048,.31,brass)
    ball(x,y,3.916,.13,.13,.155,brass)


def _rialto():
    stone,wall,tiles='DFB483','FFE4B3','AA4332'
    _arcade_span(0,0,.042,3.615,.698,1.017,1.162,stone,cream,19)
    for side in (-1,1):
        box((side*2.191,0,.409),(.804,1.181,.818),stone)
        box((side*2.175,0,.137),(.918,1.27,.231),'866058')
        for j in range(4):
            box((side*(1.85+.202*j),0,.855-.085*j),(.259,1.248,.176),wall)
        for j in range(4):
            x=side*(.598+.356*j)
            z=1.258-.086*j
            box((x,0,z),(.378,.953,.83),wall)
            box((x,-.487,z-.029),(.239,.059,.483),cocoa)
            ball(x,-.49,z+.204,.239,.068,.233,cocoa)
            box((x,-.532,z-.049),(.173,.042,.423),amber if j%2==1 else '426772')
            box((x,-.537,z+.142),(.165,.056,.081),brass)
            box((x,0,z+.409),(.443,1.05,.128),tiles,r=.035)
            line((x-.192,-.536,z+.425),(x+.192,-.536,z+.425),.052,cream)
        for y in (-.56,.56):
            line((0,y,1.383),(2.609*side,y,.688),.096,wall)
            for j in range(12):
                u=j*.211
                box((side*u,y,1.299-.269*u),(.056,.063,.194),cream)
        _lamp(side*1.999,-.568,.821,.763)
    for side in (-1,1):
        box((side*.319,0,1.503),(.185,1.126,.957),wall)
    _arcade_span(0,0,1.741,.49,.224,2.054,1.083,wall,'DBB782',8)
    _gable_roof(0,0,2.103,.928,1.313,.292,tiles,wall,False)
    ball(0,-.582,2.178,.144,.087,.129,brass)
    x,y=1.52,.689
    box((x,y,1.727),(.552,.582,3.322),'AD4937')
    for dx in (-.24,-.082,.082,.24):
        box((x+dx,y-.291,2.091),(.052,.067,2.061),'D2754A')
    for z,c,d in [(3.155,cream,.69),(3.25,'A78D72',.696),(3.459,cream,.644),
                  (3.697,'81513B',.721),(3.765,wall,.717),(3.916,'E4AB68',.569)]:
        box((x,y,z),(d,d,.49 if z==3.459 else .155),c)
    for j in (-1,0,1):
        _glazing(x+j*.175,y-.326,3.467,.078,.235,glow if j else navy,'C4915D',False)
    _hip(x,y,3.973,.746,.746,.956,'25867A',False)
    line((x,y,4.916),(x,y,5.135),.041,brass)
    ball(x,y,5.107,.127,.128,.194,brass)


def _gabled_quay(n):
    # Rows of houses with different local building types, not a generic
    # recolouring. Width and number of storeys follow the historic frontage.
    colors = {
        3: ['DDA253','AD403A','E2A746','B48565'],
        4: ['D4853C','B93734','F0B14A','2B7B82','B94C3F'],
        5: ['99332F','DAA247','943434','C97C35','ECBA7C'],
        17:['497E83','A34A47','DED2AB','CE763E','9C4A3C'],
    }[n]
    heights = {
        3: (1.88,2.72,2.441,1.944), 4: (1.941,2.301,2.074,2.36,1.898),
        5: (2.024,2.183,2.081,2.194,2.037), 17: (2.062,2.376,2.707,2.439,2.028),
    }[n]
    w = 1.215 if n==3 else .998
    h_roof = .61 if n==5 else .33 if n in (4,17) else .426
    base=.165
    box((0,.08,.062),(5.192,1.878,.139),'6A5152',r=.075)
    box((0,.08,.142),(5.196,1.811,.077),snow,r=.031)
    for j,(tone,h) in enumerate(zip(colors,heights)):
        x=(j-(len(colors)-1)/2)*w
        f=-.443+.048*sin(j*3.41)
        d=1.191+.091*cos(j*3.19)
        box((x,f+d/2,(h+base)*.5),(w-.026,d,h-base),tone,r=.027)
        box((x,f-.026,.276),(w,.099,.209),'77504B',r=.018)
        frame='E6C8A0' if n!=5 else '502A32'
        for k in (-1,1):
            box((x+k*(w/2-.066),f-.016,(h+.291)/2),(.058,.071,h-.291),frame,r=.01)
            for i in range(3):
                box((x+k*(w/2-.072),f-.06,.445+i*.483),(.121,.048,.096),frame,r=.014)
        levels=3 if h>2.32 else 2
        for floor in range(levels):
            z=.93+(h-1.004)*(floor+.399)/levels
            for k in (-1,1):
                _glazing(x+k*w*.196,f,z,w*.147,.233 if levels==3 else .268,
                         '23384F' if (j+floor*2+k)%3==1 else amber,frame,n!=5)
            if n==5:
                box((x,f-.031,z-.211),(w,.094,.076),frame,r=.014)
        # Two arcaded storefronts and an individual canopy on each house.
        for k in (-1,1):
            u=x+k*w*.194
            box((u,f-.046,.51),(.271,.092,.527),frame,r=.034)
            box((u,f-.105,.509),(.186,.047,.435),'44313B' if k>0 else glow)
            ball(u,f-.087,.729,.263,.099,.236,frame)
            ball(u,f-.15,.717,.187,.054,.184,amber)
            if k<0:
                box((u,f-.147,.509),(.033,.047,.429),cocoa,r=.004)
        box((x,f-.105,.897),(w,.267,.094),wine if j%2==0 else spruce,rot=(.26,0,0))
        for k in range(5):
            ball(x+(k-2)*w*.171,f-.237,.849+.041*(k-2)**2/4,.067,.071,.074,glow if k%2 else 'FD6C36+')
        box((x,f,h-.024),(w+.035,.157,.071),frame,r=.018)
        roof = '6C3544' if n==5 or j%2 else '37516B'
        if n in (4,17):
            # Nyhavn and the Inn quay have ridges parallel to the street.
            for side in (-1,1):
                a=math.atan2(h_roof,d/2)
                for elev,material in [(0,roof),(.073,snow)]:
                    box((x,f+d/2+side*d*.25,h+h_roof/2+elev),
                        (w+.025,math.hypot(d*.5,h_roof)+.097,.107),material,rot=(-side*a,0,0))
            for side in (-1,1):
                u=x+w*.188*side
                box((u,f+.143,h+.17),(.175,.246,.235),tone)
                _gable_roof(u,f+.116,h+.268,.216,.269,.128,roof,tone)
                box((u,f+.009,h+.167),(.092,.061,.138),navy)
        elif n==3 and j in (1,2):
            # Stortorget's stepped red gable with light dressed-stone bands.
            _gable_roof(x,f+d*.535,h,w*.984,d,.551,roof,tone)
            for i in range(4):
                span=w*(.97-.176*i)
                z=h+.071+i*.189
                box((x,f,z),(span,.171,.211),tone,r=.028)
                box((x,f-.014,z+.114),(span+.047,.211,.045),snow)
            _glazing(x,f-.112,h+.251,.139,.214,navy,cream,False)
            ball(x,f,h+.862,.127,.129,.138,brass)
        else:
            _gable_roof(x,f+d*.5,h,w*1.02,d+.163,h_roof,roof,tone)
            _glazing(x,f-.073,h+.147,.138,.148,navy,frame,False)
        if n==5:
            # The projecting warehouse hoist and dark gable tie distinguish Bryggen.
            box((x,f-.111,h+.327),(.14,.446,.098),cocoa)
            box((x,f-.044,h+.055),(.74,.1,.063),cream)
            box((x,f-.041,h-.503),(.224,.078,.652),'713A35')
            for k in (-1,1):
                line((x-k*.079,f-.087,h-.253),(x+k*.079,f-.087,h-.747),.039,cream)
        if n==17 and j==2:
            # The gilded oriel is the landmark's focal point.
            box((x,f-.227,1.561),(1.153,.643,1.177),'DFA355',r=.052)
            for k in range(-2,3):
                _glazing(x+k*.212,f-.535,1.688,.118,.526,amber if k%2 else cocoa,brass,False)
                box((x+k*.212,f-.578,1.189),(.164,.084,.179),wine if k%2 else spruce,r=.034)
            for row in range(4):
                for col in range(8):
                    box((x+(col-3.5)*.166,f-.679+row*.169,2.062+row*.1),
                        (.173,.233,.074),brass if (row+col)%3 else 'FFCF55',r=.028,rot=(.508,0,0))
            for k in (-1,1):
                line((x+k*.608,f-.761,2.042),(x+k*.608,f-.031,2.492),.081,brass)
        if j%2==0:
            box((x-.192,f+d*.673,h+.497),(.187,.204,.357),'944939')
            box((x-.192,f+d*.673,h+.693),(.252,.253,.081),snow)
        if j==0 or j==len(colors)-1:
            side=-1 if j==0 else 1
            for u in (.255,.644,1.011):
                for v in (.634,1.394):
                    box((x+side*w*.5,f+u,v),(.047,.184,.286),cream)
                    box((x+side*(w*.5+.028),f+u,v),(.039,.121,.224),glow if u>.5 else navy)
    for x in (-2.399,2.399):
        _lamp(x,-.733,.166,1.001)
    if n==4:
        # A pair of rigged wooden ships built around curved keels.
        for x,width in [(-1.14,1.865),(1.156,1.637)]:
            y=-1.312
            # A raked bow and stern lift above a string of brass portholes.
            _facade([(x-width*.475,.39),(x-width*.338,.072),(x+width*.291,.041),
                     (x+width*.492,.413),(x+width*.149,.312),(x-width*.292,.314)],
                    y,.416,'255063' if x>0 else '8F352F')
            for side in (-1,1):
                rail=[(x-width*.475,y+.22*side,.404),(x-width*.222,y+.22*side,.314),
                      (x+width*.172,y+.22*side,.311),(x+width*.492,y+.22*side,.421)]
                for begin,end in zip(rail,rail[1:]):
                    line(begin,end,.048,'EDB670')
            for i in range(-2,3):
                ball(x+width*i*.122,y-.21,.191,.072,.052,.073,glow)
            box((x,y,.31),(.629*width,.422,.096),'C78447')
            box((x-.234,y,.412),(.301,.281,.174),'E3BC8D')
            box((x-.234,y,.51),(.331,.316,.06),wine)
            line((x+.262*width,y,.341),(x+.594*width,y,.578),.044,cocoa)
            line((x-.106,y,.302),(x-.106,y,2.061),.049,'5D3628')
            _facade([(x-.06,.612),(x+.581,.535),(x-.06,1.889)],y,.045,'FDE4BE')
            _facade([(x-.197,.678),(x-.67,.632),(x-.197,1.494)],y,.045,snow)
            _facade([(x-.09,2.05),(x+.313,1.937),(x-.09,1.805)],y,.055,berry)
            for k in (-1,1):
                line((x-.106,y,1.856),(x+width*.453*k,y,.304),.023,cocoa)
                for i in range(1,7):
                    t=i/7
                    ball(x-.106+(width*.453*k+.106)*t,y-.038,1.856-1.552*t,.071,.075,.083,glow)
    elif n in (3,17):
        for x in (-2.384,2.38):
            pine(x,-.785,.614)


def _palace():
    adobe,plaster,wood='B55938','E69761','632A27'
    for x,w,h,d in [(-1.738,1.832,1.26,1.5),(1.738,1.832,1.26,1.5),(0,1.876,1.709,1.707)]:
        box((x,0,h/2),(w,d,h),plaster,r=.117)
        box((x,0,h-.014),(w+.01,d+.015,.126),adobe,r=.044)
        box((x,0,h+.031),(w-.156,d-.14,.09),'D7804D',r=.045)
        for j in range(-2,3):
            u=x+j*w*.178
            ball(u,-d*.5,h+.083,.127,.137,.174,glow)
            end = cyl(u,-d*.5-.079,h-.197,.089,.162,wood,n=10)
            end.rotation_euler.x = pi/2
        for k in (-1,1):
            for j in (-1,1):
                box((x+k*w*.493,j*.35,.651),(.084,.347,.462),teal)
                box((x+k*(w*.5+.026),j*.35,.651),(.058,.207,.317),glow)
        box((x+.523,.295,h+.157),(.301,.272,.397),adobe,r=.05)
        box((x+.523,.295,h+.348),(.373,.327,.085),'853627',r=.025)
        for k in (-1,0,1):
            u=x+k*w*.273
            _glazing(u,-d*.5,.592,.217,.491,glow if k else '234755','1B7574')
        if x==0:
            for k in (-1,0,1):
                _glazing(k*.391,-.867,1.336,.159,.216,'303242','278E88',False)
    box((0,-1.094,1.013),(5.409,1.066,.156),wood,r=.042)
    box((0,-1.085,1.107),(5.515,1.092,.071),'A45A37',r=.035)
    box((0,-1.218,.051),(5.532,1.076,.109),'AD6744')
    for j in range(-5,6):
        x=j*.485
        box((x,-1.511,.529),(.102,.122,.957),wood)
        box((x,-1.511,.89),(.264,.159,.106),'8A4C2D')
        box((x,-1.511,.151),(.168,.164,.129),'E0AD72')
        box((x,-1.579,1.196),(.126,.136,.184),glow,r=.035)
        if j<5:
            ball(x+.24,-1.541,.874,.103,.101,.121,amber)
    # An adobe roof ladder, holiday boughs and small lanterns crowd the arcade.
    for u in (-1.958,-1.723):
        line((u,-1.664,.09),(u,-1.219,1.624),.059,'783F24')
    for j in range(7):
        t=.11+.128*j
        y,z=-1.664+.445*t,.09+1.534*t
        line((-1.96,y,z),(-1.72,y,z),.045,'EDD49B')
    for j in range(-2,3):
        x=j*.965
        for k in range(-3,4):
            ball(x+k*.113,-1.627,1.012+.014*k*k,.181,.112,.136,
                 '294D43' if k else berry)
        ball(x,-1.683,.982,.101,.082,.112,brass)
    for j in range(3):
        box((0,-1.819-.12*j,.103-.027*j),(1.291+.104*j,.174,.106),plaster)
    for x in (-2.331,2.252):
        cyl(x,-1.883,.188,.324,.269,'984027',1.372,16)
        for k in (-1,0,1):
            ball(x+k*.099,-1.876,.364,.236,.242,.278,'17685C')


def _lattice_tower(tokyo):
    iron = 'E8442B' if tokyo else 'C27B36'
    edge = 'FFF1D8' if tokyo else 'F4A743'
    under = 'A42826' if tokyo else '783826'
    sections = ([(1.411,.184),(.835,1.415),(.542,2.281),(.385,3.152),
                 (.251,4.561),(.157,5.067)] if tokyo else
                [(1.511,.187),(1.032,.961),(.701,1.757),(.418,2.962),
                 (.297,3.627),(.138,5.729)])
    for u in (-1,1):
        for v in (-1,1):
            r=sections[0][0]
            box((u*r,v*r,.106),(.431,.432,.212),'CE9F76',r=.04)
            box((u*r,v*r,.217),(.461,.46,.093),cream)
            for j,((d,z),(e,h)) in enumerate(zip(sections,sections[1:])):
                color=edge if tokyo and j in (1,3) else iron
                thickness=[.245,.218,.177,.137,.105][j]
                line((u*d,v*d,z),(u*e,v*e,h),thickness,color)
                line((u*(d-.119),v*(d-.119),z),(u*(e-.119),v*(e-.119),h),thickness*.51,under)
                for step in range(1,5):
                    t=step/5
                    s=d*(1-t)+e*t
                    line((u*s,v*s,z+(h-z)*t),(u*(s-.122),v*(s-.122),z+(h-z)*t),.049,color)
    for axis in (0,1):
        for side in (-1,1):
            for j,((d,z),(e,h)) in enumerate(zip(sections,sections[1:])):
                def point(u,t):
                    radius=d*(1-t)+e*t
                    p=(u*radius,side*radius,z+(h-z)*t)
                    return p if axis==0 else (p[1],p[0],p[2])
                if j==0:
                    # Curved main arch and spandrels under the first deck.
                    def arch(k): return point(k,.084+.907*math.sqrt(max(0,1-k*k)))
                    for step in range(16):
                        t=step/8-1
                        line(arch(t),arch(t+.125),.103,edge)
                        if not step%2:
                            line(arch(t),point(t,1),.05,iron)
                    continue
                for k in range(2 if j<4 else 5):
                    count=2 if j<4 else 5
                    for u in (-1,1):
                        line(point(u,k/count),point(-u,(k+1)/count),
                             .059 if j<3 else .043,edge if tokyo and j in (1,3) else iron)
                    line(point(-1,k/count),point(1,k/count),.053,edge)
    for j in ([1,2,4] if tokyo else [2,3,5]):
        d,z=sections[j]
        w=2*d+.371
        h=.428 if tokyo and j==2 else .219
        box((0,0,z),(w,w,h),'49343B',r=.029)
        for t,c in [(-1,under),(1,edge)]:
            box((0,0,z+t*h*.54),(w+.076,w+.076,.078),c,r=.019)
        for i in range(8):
            for side in (-1,1):
                m=w*(i-3.5)/8.5
                glass=amber if i%3 else glow
                box((m,side*w*.506,z),(.082*w,.045,h*.607),glass,r=.008)
                box((side*w*.506,m,z),(.045,.082*w,h*.607),glass,r=.008)
    if tokyo:
        cyl(0,0,5.061,.475,.335,iron,n=12)
        cyl(0,0,5.216,.523,.099,cream,n=12)
        for j in range(8):
            cyl(0,0,5.333+j*.147,.211-.016*j,.163,iron if j%2 else snow,n=12)
        ball(0,0,6.47,.111,.111,.173,'FF3821+')
    else:
        cyl(0,0,5.953,.389,.271,'AF6027',.82,16)
        cyl(0,0,6.088,.352,.128,brass,.41,16)
        cyl(0,0,6.427,.072,.623,'F5CF88',n=12)
        ball(0,0,6.741,.084,.084,.106,glow)


def _colosseum():
    # Build the ambulatory and its elliptical façade in one mesh. The
    # openings remain transparent where the southern tiers have collapsed.
    verts,faces,indices=[],[],[]
    masonry=['A05436','D59659','C27C4A','F1BA79','FFD29A','74413A','E2AF6E']
    bays=25
    def point(t,r,z):
        return (2.437*r*sin(t),-1.846*r*cos(t),z)
    def course(a,beta,r1,r2,lo1,lo2,hi1,hi2,mat):
        idx=len(verts)
        for r in (r1,r2):
            verts.extend([point(a,r,lo1),point(beta,r,lo2),point(beta,r,hi2),point(a,r,hi1)])
        for f in ((0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(3,2,6,7),(0,3,7,4)):
            faces.append(tuple(idx+k for k in f))
            indices.append(mat)
    for i in range(bays):
        a=2*pi*i/bays
        span=2*pi/bays
        mid=a+span*.5
        levels=3 if 5<=i<=20 else (2 if i in (3,4,21,22) else 1)
        course(a,a+span,.879,1.043,.02,.02,.165,.165,0)
        course(a,a+span,.729,.931,.126,.126,.225,.225,1)
        for k in range(levels):
            z=.151+k*.769
            course(a,a+span,.899,1.021,z,z,z+.092,z+.092,4)
            course(a,a+.156*span,.888,1,z+.063,z+.063,z+.749,z+.749,1)
            course(a+.844*span,a+span,.888,1,z+.063,z+.063,z+.749,z+.749,1)
            for j in range(9):
                def corner(idx):
                    phi=pi*(1-idx/9)
                    return mid+.344*span*cos(phi),z+.431+.179*sin(phi)
                u,h=corner(j)
                v,h2=corner(j+1)
                course(u,v,.888,1,h,h2,z+.773,z+.773,2)
                course(u,v,.999,1.016,h,h2,h+.08,h2+.08,4 if j%2 else 3)
            # Classical engaged columns and stepped capitals.
            p=point(a,1.012,z+.384)
            cyl(*p,.107,.56,'DDA46A',.921,10)
            for altitude in (z+.114,z+.673):
                cyl(*point(a,1.014,altitude),.158,.104,'F9CD90',n=10)
            course(a,a+span,.883,1.041,z+.702,z+.702,z+.772,z+.772,3)
            if (i+k)%3==1:
                ball(*point(mid,.91,z+.16),.097,.097,.186,amber)
        for level in range(4):
            r=.44+.092*level
            course(a,a+span,r,r+.093,0,0,.07+level*.059,.07+level*.059,6 if level%2 else 2)
        if levels==3:
            z=.151+.769*3
            course(a,a+span,.899,1.002,z,z,z+.234,z+.234,2)
            course(a,a+span,.892,1.02,z+.227,z+.227,z+.302,z+.302,4)
            course(a+.321*span,a+.683*span,1.002,1.012,z+.063,z+.063,z+.178,z+.178,5)
    mesh=b.data.meshes.new('Flavian arcades')
    mesh.from_pydata(verts,[],faces)
    for color in masonry:
        mesh.materials.append(paint(color))
    for p,index in zip(mesh.polygons,indices):
        p.material_index=index
    parts.append(obj(mesh,(0,0,0)))
    arena=cyl(0,0,.026,2.241,.078,'A97154',n=48)
    arena.scale.y=.757
    for i in range(-2,3):
        box((i*.329,0,.112),(.112,1.147-.138*abs(i),.102),'F3CC98')


def _yasaka():
    # Layered, flared irimoya eaves. Each edge curves in two directions
    # and lifts toward its corners, leaving a slit of light below.
    red,wood,tiles='AD3323','542326','25435D'
    box((0,0,.143),(2.586,2.55,.286),'846253')
    box((0,0,.309),(2.686,2.637,.132),'DFC89C')
    for layer in range(5):
        w=3.31-layer*.337
        z=.953+layer*.834
        box((0,0,z-.194),(.539*w,.537*w,.849),wood)
        for side in (-1,1):
            for j in range(-2,3):
                d=w*.267
                k=j*.11*w
                for axis in [0,1]:
                    p=(k,side*d) if axis==0 else (side*d,k)
                    dims=(.079*w,.042,.267) if axis==0 else (.042,.079*w,.267)
                    box((*p,z-.261),dims,amber if (j+layer)%3 else 'BF4929',r=.012)
                    box((p[0]*1.044,p[1]*1.044,z-.261),(.048,.048,.283),red)
            for j in (-1,1):
                box((side*w*.264,j*w*.265,z-.212),(.119,.118,.744),red)
            # A row of suspended akachochin reads under the projecting eaves
            # even at the high map camera angle.
            for j in (-2,-1,0,1,2):
                distance=w*.46
                x=j*w*.142
                for u,v in [(x,side*distance),(side*distance,x)]:
                    line((u,v,z-.04),(u,v,z-.191),.024,'B68744')
                    ball(u,v,z-.236,.117,.117,.171,glow if j%2 else 'FF6C24+')
                    cyl(u,v,z-.319,.079,.033,'923224',n=8)
            for axis in [0,1]:
                def eave(u,t):
                    r=(.522-.31*t)*w
                    height=z+.106*u*u*(1-t)+.068*t+.331*t*t
                    q=(u*r,side*r,height)
                    return q if axis==0 else (q[1],q[0],q[2])
                verts=[eave((i-8)/8,j/4) for j in range(5) for i in range(17)]
                faces=[(i,i+1,i+18,i+17) for j in range(4) for i in range(j*17,j*17+16)]
                mesh=b.data.meshes.new('Kyoto roof')
                mesh.from_pydata(verts,[],faces)
                mesh.materials.append(paint(tiles))
                roof=obj(mesh,(0,0,0))
                parts.append(roof)
                for i in range(8):
                    p=eave((i-4)/4,0)
                    q=eave((i-3)/4,0)
                    line(p,q,.079,'93ACC1')
                    line((p[0],p[1],p[2]-.073),(q[0],q[1],q[2]-.073),.091,red)
                    if i%2==0:
                        line(p,eave((i-4)/4,.832),.036,'517086')
                p=eave(1,0)
                ball(*p,.127,.127,.147,brass)
                ball(p[0],p[1],p[2]-.158,.109,.111,.194,glow)
        box((0,0,z-.078),(w*.753,w*.753,.121),red)
        box((0,0,z+.305),(w*.534,w*.534,.092),wood)
    cyl(0,0,4.966,.235,.752,brass,.353,12)
    for k in range(7):
        cyl(0,0,4.796+k*.093,.527-k*.046,.052,brass,n=22)
    ball(0,0,5.472,.151,.15,.223,brass)
    for j in (-1,1):
        for i in (-1,1):
            ball(j*.717,i*.94,.654,.184,.179,.274,'FF4C24+')


def _canada_place():
    # Five tensile sails, with low corners attached to the quay and high
    # corners pulled up to individual masts. The roof is open on the sides.
    box((0,0,.231),(5.214,1.886,.439),'43536C')
    box((0,0,.459),(5.301,1.961,.111),snow)
    for j in range(19):
        x=(j-9)*.26
        box((x,-.964,.252),(.18,.066,.238),amber if j%3==1 else '69ADC2')
    for j in range(5):
        x=(j-2)*.952
        peak=[1.985,2.199,2.461,2.286,2.132][j]
        mast=(x+.147,.138,peak+.164)
        line((x+.148,.138,.454),mast,.073,'516874')
        ball(*mast,.107,.104,.116,glow)
        def sheet(u,v):
            edge=.592+.197*abs(2*u-1)
            p=.463+.456*(1-v)
            return (x+.162*v+(u-.5)*p,-.779+.884*v,
                    edge+(peak-edge)*v**1.531+.221*abs(u-.5)*(1-v))
        verts=[sheet(i/8,j/8) for j in range(9) for i in range(9)]
        faces=[(i,i+1,i+10,i+9) for k in range(8) for i in range(k*9,k*9+8)]
        mesh=b.data.meshes.new('Canada Place sail')
        mesh.from_pydata(verts,[],faces)
        mesh.materials.append(paint('E5F1FF'))
        parts.append(obj(mesh,(0,0,0)))
        for i in range(8):
            for edge in [0,1]:
                line(sheet(edge,i/8),sheet(edge,(i+1)/8),.048,snow)
        for k in (0,1):
            line(mast,sheet(k,1),.03,cream)
            line(sheet(k,0),(x+(k-.5)*.894,-.779,.44),.079,'F0F4FA')
        _lamp(x,-.928,.5,.777)
    for j,(x,h,w) in enumerate([(-1.553,2.376,.723),(-.838,2.807,.624),(.177,3.339,1.214),(1.254,2.624,.814),(1.973,2.002,.51)]):
        box((x,.665,(h+.422)/2),(w,.639,h-.422),'2C6278')
        for k in range(5):
            z=h-.186-k*.364
            box((x,.339,z),(w-.076,.082,.185),'599EB3')
            for i in (-1,0,1):
                box((x+i*w*.266,.28,z),(.169*w,.036,.182),glow if (i+j+k)%4==0 else '295475')
        for side in (-1,1):
            box((x+side*(w-.063)*.5,.334,(h+.431)/2),(.067,.065,h-.416),'C0DFDA')
        box((x,.665,h),(.105+w,.752,.105),snow)
        box((x,.614,h+.096),(.596*w,.423,.166),'A1C9CC')
    for x in (-2.285,2.268):
        pine(x,-.287,.593)



def city_scene(n):
    if n in (3,4,5,17):
        _gabled_quay(n)
        return
    if n in (10,26):
        _lattice_tower(n==26)
        return
    scenes = {
        7: _tower_bridge, 8: _magere, 14: _charles_bridge,
        18: _chapel_bridge, 19: _rialto, 20: _colosseum,
        25: _yasaka, 27: _canada_place, 30: _palace,
    }
    scenes[n]()
