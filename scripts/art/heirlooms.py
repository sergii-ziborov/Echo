"""Two orthographic close-ups. Run winter.py -- heirlooms in Blender."""
from bisect import bisect_right
from math import sqrt, tau, exp

# Broad sky reflections over the velvet. The upper-left strip doubles as a
# narrow glint in the rounded brass when viewed square-on.
strip = obj(b.data.lights.new('Silk ribbon', 'AREA'), (-3.7, 3.6, 7.2))
strip.data.energy = 320
strip.data.shape = 'RECTANGLE'
strip.data.size = 5.3
strip.data.size_y = 1.55
strip.data.color = (1, .95, .79)
strip.rotation_euler = (-strip.location).to_track_quat('-Z','Y').to_euler()
s.view_settings.exposure = -.44
s.cycles.samples = 20

velour, raised, binding = 'BC1633','C72037','9A1129'
merino, fleece, ecru = 'F7F2DB','F9F4E9','E6DCC6'
for yarn in [velour,raised,binding,merino,fleece,ecru]:
    mat = paint(yarn)
    nodes = mat.node_tree.nodes
    shader = nodes.get('Principled BSDF')
    shader.inputs['Sheen Weight'].default_value = .26
    shader.inputs['Roughness'].default_value = .79
    n = nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = 124
    n.inputs['Detail'].default_value = 2.8
    n.inputs['Roughness'].default_value = .72
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = .33
    bump.inputs['Distance'].default_value = .016
    mat.node_tree.links.new(n.outputs['Fac'],bump.inputs['Height'])
    mat.node_tree.links.new(bump.outputs['Normal'],shader.inputs['Normal'])


# Palm cross-sections: altitude, centre, half width and loft.
knots = [(-1.417,-.075,.75,.28),(-1.117,-.055,.829,.361),
         (-.733,-.042,.896,.427),(-.303,-.061,1.004,.473),
         (.25,-.119,.999,.505),(.703,-.153,.957,.49),
         (1.121,-.167,.893,.425),(1.441,-.157,.773,.339),
         (1.656,-.142,.583,.237),(1.792,-.139,.306,.127),
         (1.833,-.135,.108,.043),(1.842,-.135,.003,.003)]
axis = [k[0] for k in knots]


def cross_section(y):
    i = min(len(knots)-2,max(0,bisect_right(axis,y)-1))
    lo,hi = knots[i],knots[i+1]
    before,after = knots[max(i-1,0)],knots[min(i+2,len(knots)-1)]
    h = hi[0]-lo[0]
    f = min(1,max(0,(y-lo[0])/h))
    def hermite(j):
        p = (hi[j]-before[j])/(hi[0]-before[0])
        q = (after[j]-lo[j])/(after[0]-lo[0])
        return (lo[j]*(1+2*f)+p*h*f)*(1-f)**2 + (hi[j]*(3-2*f)+q*h*(f-1))*f*f
    return [hermite(j) for j in (1,2,3)]


def wool_top(x,y):
    centre,width,loft = cross_section(y)
    return loft*sqrt(max(.005,1-((x-centre)/width)**2))


def stitch(path,radius,tint=merino,depth=.027):
    sweep([(x,y,wool_top(x,y)+depth,radius) for x,y in path],tint,n=9,steps=3)


def star_stitch(cx,cy,size):
    for i in range(6):
        a = i*tau/6
        def at(r,t=0):
            return (cx+size*(r*sin(a)+t*cos(a)),cy+size*(r*cos(a)-t*sin(a)))
        stitch([at(.082),at(.3),at(.63),at(.971)],.046*size,depth=.049)
        for side in [-1,1]:
            stitch([at(.566),at(.718,.15*side),at(.8,.231*side)],.043*size,depth=.046)
            stitch([at(.244),at(.37,.129*side),at(.427,.215*side)],.039*size,depth=.045)
        x,y = at(.971)
        ball(x,y,wool_top(x,y)+.051,.108*size,.108*size,.091*size,merino)
        x,y = at(.884,.458)
        stitch([(x,y-.062),(x+.045,y),(x,y+.062),(x-.045,y),(x,y-.062)],.015,depth=.039)
    ball(cx,cy,wool_top(cx,cy)+.055,.188*size,.188*size,.099*size,merino)


def mitten():
    rng = random.Random(1225)
    points,faces = [],[]
    sides = 72
    levels = [a+(d-a)*i/10 for a,d in zip(axis,axis[1:]) for i in range(10)]+[axis[-1]]
    for j,y in enumerate(levels):
        centre,width,loft = cross_section(y)
        for i in range(sides):
            a = i*tau/sides
            points.append((centre+width*cos(a),y,loft*sin(a)))
            if j:
                u = j*sides+i
                v = j*sides+(i+1)%sides
                faces.append((u-sides,u,v,v-sides))
    faces.extend([list(range(sides)),list(reversed(range(len(points)-sides,len(points))))])
    surface(points,faces,velour)
    # Thumb swells out of the palm, leaving a readable notch at its tip.
    thumb = [(.444,-.816,-.071,.203),(.761,-.497,-.012,.381),(1.077,-.101,.025,.364),
           (1.36,.302,.044,.341),(1.502,.529,.057,.289),(1.548,.643,.061,.165),
           (1.557,.684,.059,.004)]
    sweep(thumb,velour,n=36,steps=9,flat=.947)
    def thumb_point(progress, lateral):
        j = int(progress)
        t = progress-j
        a,c,d,e = [Vector(k) for k in thumb[j-1:j+3]]
        p = (2*c + (-a+d)*t + (2*a-5*c+4*d-e)*t*t + (-a+3*c-3*d+e)*t*t*t)*.5
        dt = ((-a+d) + 2*(2*a-5*c+4*d-e)*t + 3*(-a+3*c-3*d+e)*t*t).xyz.normalized()
        return (p.x-lateral*dt.y, p.y+lateral*dt.x,
                p.z+sqrt(max(.001,p.w*p.w-lateral*lateral))*.947+.001,.014)
    for j in range(10):
        position = 1.69+j*.223
        for i in range(-3,4):
            for side in [-1,1]:
                sweep([thumb_point(position+u,i*.074+side*v) for u,v in
                       [(0,.003),(.074,.014),(.162,.031)]],raised,n=8,steps=3)
    # Raised, offset strands across the palm. Stitch density is set in world
    # units so a change of output resolution does not alter the pattern.
    for j in range(29):
        y = -1.048+j*.094
        centre,width,loft = cross_section(y)
        for i in range(-11,12):
            x = centre + i*.083
            if abs(x-centre) > width*.958-.066: continue
            for side in [-1,1]:
                stitch([(x+side*.005,y-.018),(x+side*.017,y+.017),(x+side*.035,y+.061)],
                       .016,raised,.001)
    # Tidy piping along the side seam.
    sidepath = []
    for j in range(27):
        y = -1.07+j*.103
        x,w,_ = cross_section(y)
        sidepath.append((x-.976*w,y))
    stitch(sidepath,.027,binding,.002)
    star_stitch(-.13,.468,.737)
    for layer in [-.994,-.645]:
        stitch([(i*.081-.042,layer+.027*cos(i*pi/21)) for i in range(-10,11)],.027,merino,.026)
    for i in range(-5,6):
        x = -.045+i*.145
        h = .089 if i%2==0 else .048
        color = merino if i%2==0 else 'FFD582'
        stitch([(x,-.796-h),(x+.054,-.796),(x,-.796+h),(x-.054,-.796),(x,-.796-h)],
               .022,color,.036)
    # A broad rolled wool cuff, twisted strands and a soft irregular edge.
    box((-.052,-1.354,.028),(2.024,.586,.951),ecru,r=.242)
    for j in range(19):
        x = -.984+j*.104
        z = .507-.105*(x+.053)**6
        for side in [-1,1]:
            sweep([(x+.04*side*sin(2*pi*u/12),-1.611+.512*u/12,
                    z+.031*side*cos(2*pi*u/12),.047) for u in range(13)],
                  merino if side==1 else fleece,n=8,steps=2)
    for side in [-1,1]:
        for j in range(17):
            x = -1.011+j*.119
            y = -1.354+side*(.229+rng.uniform(-.027,.036))
            z = .384-.106*(x+.053)**6
            size = rng.uniform(.205,.31)
            ball(x,y,z,size,size*.914,size*.98,fleece)
            for q in range(5):
                dx = rng.uniform(-.072,.072)
                ball(x+dx,y+rng.uniform(-.062,.071),z+.091,
                     .102,.096,.085,rng.choice([merino,fleece,ecru]))
        for j in range(5):
            ball(-.051+side*.974,-1.593+j*.123,.223,.247,.24,.548,merino)


if mode in ('heirlooms','mitten'):
    mitten()
    render('mitten',512,0,0,1.094,18)


def lathe(profile, color, segments=192):
    pts, polys = [], []
    for j,(r,h) in enumerate(profile):
        for i in range(segments):
            a = i*tau/segments
            pts.append((r*cos(a),r*sin(a),h))
            if j:
                p, q = j*segments+i, j*segments+(i+1)%segments
                polys.append((p-segments,p,q,q-segments))
    surface(pts,polys,color)


def bead(r,h,wire,tint):
    lathe([(r+wire*cos(i*tau/12),h-wire*sin(i*tau/12)) for i in range(13)],tint)


def polar(angle,offset,radius):
    return (cos(angle)*offset+sin(angle)*radius,cos(angle)*radius-sin(angle)*offset)


def lid():
    yellow,light,dark,satin = 'E4A64C','FFE39B','874720','DA9342'
    enamel,deep,jade = '0D554F','0C333C','31887A'
    for color,metallic,rough in [(yellow,.78,.252),(light,.73,.226),(dark,.63,.337),
                                  (satin,.7,.328),(enamel,.18,.22),(deep,.18,.34),
                                  (jade,.47,.139)]:
        shader = paint(color).node_tree.nodes.get('Principled BSDF')
        shader.inputs['Metallic'].default_value = metallic
        shader.inputs['Roughness'].default_value = rough
        if color == enamel:
            shader.inputs['Coat Weight'].default_value = .38
            shader.inputs['Coat Roughness'].default_value = .156
    # The milled bezel has a concave groove, a raised rope border and a
    # polished rolled edge. Its outside diameter fixes the overlay scale.
    cyl(0,0,.02,5,.167,dark,n=192)
    lathe([(.01,.1),(2.016,.1),(2.069,.196),(2.124,.245),(2.164,.271),
           (2.203,.251),(2.247,.185),(2.288,.161),(2.343,.203),(2.401,.239),
           (2.446,.218),(2.479,.161),(2.497,.124),(2.499,.049)],yellow)
    bead(2.457,.217,.031,light)
    bead(2.36,.199,.021,dark)
    bead(2.305,.182,.027,light)
    bead(2.239,.195,.026,dark)
    bead(2.119,.26,.024,light)
    bead(2.071,.25,.034,dark)
    for j in range(92):
        a = tau*j/92
        x,y = polar(a,0,2.275)
        obj_bead=ball(x,y,.186,.113,.081,.105,light if j%2 else yellow)
        obj_bead.rotation_euler.z = -a+.243

    def top(r):
        return .247+.176*max(0,1-(r/2.085)**2)
    # Emerald field curves up towards the embossed centre.
    cyl(0,0,.187,4.155,.127,enamel,n=192)
    lathe([(2.083*j/48,top(2.083*j/48)) for j in range(49)],enamel)
    for r,q,m in [(2.034,.021,light),(1.988,.009,yellow),(1.817,.012,yellow)]:
        bead(r,top(r)+.019,q,m)

    def arc(degrees,coords,radius,color,raise_z=.047):
        points = []
        for x,y in coords:
            r = math.hypot(x,y)
            p = polar(degrees,x,y)
            points.append((*p,top(r)+raise_z,radius))
        sweep(points,color,n=10,steps=4)

    # Alternating wirework and faceted lozenges. The two lower lines of
    # each curl fade back into the deep green instead of filling the centre.
    for j in range(24):
        a = j*tau/24
        for side in [-1,1]:
            arc(a,[(0,1.905),(.093*side,1.957),(.149*side,1.919),(.222*side,1.866)],
                .011,yellow,.017)
        ball(*polar(a,0,1.902),top(1.902)+.035,.056,.056,.05,light)
    for j in range(6):
        a = j*tau/6
        m = a+pi/6
        # Separate curled leaves fill the valleys of the snow crystal.
        for sign in (-1,1):
            arc(m,[(sign*x,y) for x,y in [(0,1.12),(.029,1.362),(.139,1.504),
                  (.198,1.6),(.17,1.711),(.074,1.698),(.076,1.619),(.126,1.631)]],
                .021,yellow)
            arc(m,[(sign*x,y) for x,y in [(.013,1.386),(.179,1.488),(.284,1.58),
                  (.39,1.673),(.535,1.632),(.57,1.521),(.49,1.492),(.47,1.557)]],
                .016,light)
            arc(m,[(sign*x,y) for x,y in [(.246,1.554),(.235,1.404),(.15,1.263),
                  (.131,1.147),(.063,1.112)]],.013,yellow,.029)
            arc(a,[(sign*x,y) for x,y in [(.034,1.322),(.104,1.522),(.227,1.663),
                  (.339,1.687)]],.018,yellow)
        for radius,size in [(1.728,.048),(1.01,.046),(.88,.019)]:
            ball(*polar(m,0,radius),top(radius)+.054,size*2,size*2,size*1.64,light)
        # The snow crystal has a bevelled stem, forked ends and inner hollow
        # petals. Fine polished inlays run along the ridges of all six arms.
        profile = [(-.067,.193),(-.081,1.396),(-.118,1.51),(0,1.719),(.118,1.51),
                   (.081,1.396),(.067,.193)]
        foil([polar(a,x,r) for x,r in profile],.482,.167,yellow,.032)
        foil([polar(a,x,r) for x,r in [(-.031,.265),(-.029,1.406),(0,1.602),(.029,1.406),(.031,.265)]],
             .571,.041,light,.012)
        for sign in [-1,1]:
            # A swept chevron in each layer gives a clear read on a phone.
            for height,reach in [(.669,.328),(.993,.391)]:
                pattern = [(0,height-.056),(reach+.029,height+reach*.782),
                           (reach+.009,height+reach*1.132),
                           (reach-.123,height+reach*1.044),(0,height+.128)]
                foil([polar(a,x*sign,r) for x,r in pattern],.483,.14,yellow,.026)
                arc(a,[(.053*sign,height+.075),(.224*sign,height+.227),
                       ((reach-.037)*sign,height+reach*.983)],.015,light,.151 if height<.75 else .178)
            arc(a,[(sign*x,y) for x,y in [(.025,.63),(.18,.463),(.321,.413),(.393,.326)]],
                .037,light,.101)
        x,y = polar(a,0,1.51)
        gem = ball(x,y,.596,.076,.11,.058,jade)
        gem.rotation_euler.z = -a
    # Six-point socket, milled collars and a faceted green jewel.
    cyl(0,0,.551,.709,.137,satin,.928,6)
    cyl(0,0,.63,.494,.079,dark,n=64)
    bead(.216,.677,.045,light)
    cyl(0,0,.69,.357,.126,jade,.61,12)
    cyl(0,0,.754,.219,.015,'89C8AA',n=12)
    for j in range(6):
        x,y = polar(j*tau/6,0,.301)
        ball(x,y,.635,.082,.082,.071,light)


if mode in ('heirlooms','lid'):
    lid()
    render('timeLid',768,0,0,1/.90,21)
