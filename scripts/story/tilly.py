"""Tilly at her bench. All poses in seconds, no dependency on frame history."""
from math import exp, tau, sqrt
import random
tr = random.Random(408)

def hinge(name, anchor=(0,0,0), parent=None):
    p=b.data.objects.new(name,None)
    s.collection.objects.link(p)
    p.parent=parent
    p.location=anchor
    return p

def bind(i,p):
    for ob in parts[i:]:
        if ob.parent is None: ob.parent=p

def ell(x,y,z,w,d,h,c,roll=0):
    o=ball(x,y,z,w,d,h,c)
    o.rotation_euler.y=roll
    return o

def finish(c,rough=.53,metal=0,sheen=0,glow=0):
    sh=paint(c).node_tree.nodes.get('Principled BSDF')
    sh.inputs['Roughness'].default_value=rough
    sh.inputs['Metallic'].default_value=metal
    sh.inputs['Sheen Weight'].default_value=sheen
    if glow:sh.inputs['Emission Strength'].default_value=glow

def starlet(x,y,z,r,color):
    q=[(x+sin(i*pi/5)*(r if i%2==0 else r*.43),z+cos(i*pi/5)*(r if i%2==0 else r*.43)) for i in range(10)]
    plank(q,y,.045,color,min(.011,r*.09))

def bezel(x,y,z,d,h,m):
    return solid((x,y,z),(d,d,h),m,'cone',.018,(pi/2,0,0),n=48)

def watch_pin(x,y,z,r):
    bezel(x,y,z,r*2,.109,'BC6425')
    bezel(x,y-.061,z,r*1.88,.073,gilt)
    bezel(x,y-.103,z,r*1.58,.036,pale)
    for i in range(12):
        a=i*tau/12
        box((x+.65*r*sin(a),y-.126,z+.65*r*cos(a)),(.056*r,.016,.158*r),maroon,r=.003,rot=(0,-a,0))
    for a,length in [(-pi/360,.427),(-pi/30,.59)]:
        line((x,y-.14,z),(x+r*length*sin(a),y-.14,z+r*length*cos(a)),r*.087,ink)
    ball(x,y-.155,z,r*.154,.028,r*.154,ruby)

skin='FFB586'; rose='F37465'; auburn='A13B22'; copperHair='C35122'; cocoaHair='6B261B'
pupil='21111C'; pinecoat='007465'; velour='0B5750'; edging='D7F1C9'; cuff='FFF1CF'
for c in [pinecoat,velour,cuff,edging,'C41D37',wool,redcoat]:
    finish(c,.74,sheen=.18)
    m=paint(c); nodes=m.node_tree.nodes
    noise=nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value=67
    noise.inputs['Detail'].default_value=2
    bump=nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.31
    bump.inputs['Distance'].default_value=.017
    m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
    m.node_tree.links.new(bump.outputs['Normal'],nodes.get('Principled BSDF').inputs['Normal'])
finish(skin,.58)
finish(gilt,.29,.54)
finish(pupil,.22)
finish('FFDB75+',glow=6.0)
finish('FFAA39+',glow=8.2)
finish('A6D8FF+',glow=1.05)
finish('FFFFFF+',glow=2.0)
finish('193F77+',glow=1.04)
finish('306392+',glow=1.05)
finish('71B9D5+',glow=1.18)

# The elf rig is built around the bridge of the nose. The arms belong to the
# parcel so fingertips stay in contact while the parcel lags behind a head turn.
tilly=hinge('Tilly')
face=hinge('Head',parent=tilly)
i=len(parts)
ell(0,.25,-1.72,1.81,1.2,2.29,velour)
ell(0,.14,-1.01,1.55,1.19,.52,redcoat,.05)
ell(-.19,.03,-.953,1.59,1.15,.31,ruby,-.12)
ell(0,.097,-.892,1.15,1.05,.64,skin)
bind(i,tilly)
i=len(parts)
ell(0,.209,.031,2.28,1.72,2.08,auburn)
ell(0,0,0,2.155,1.806,1.89,skin)
cheeks=[]
for side in (-1,1):
    # Swept ears and a warm concha inside each pointed tip.
    sweep([(.78*side,.035,-.063,.172),(1.076*side,.013,-.122,.3),
           (1.375*side,.083,.037,.196),(1.635*side,.16,.297,.023)],skin,n=22,steps=7,flat=1.04)
    sweep([(.983*side,-.238,-.106,.048),(1.117*side,-.249,-.069,.119),
           (1.312*side,-.127,.046,.094),(1.523*side,.001,.223,.009)],'E47657',n=16)
    ell(1.121*side,-.24,-.288,.118,.122,.118,gilt)
    ell(.862*side,-.044,-.626,.536,.55,.83,cocoaHair,-.26*side)
    for j in range(3):
        ell((.841+.053*j)*side,-.175-.043*j,-.52-.146*j,.435,.405,.4,copperHair if j==1 else auburn)
    ell(.956*side,-.411,.17,.331,.479,.77,auburn,.186*side)
    # Carved cheeks, dots of raspberry paint, fine freckles.
    flush=hinge('Cheek and freckles', parent=face); cheeks.append(flush)
    first_dot=len(parts)
    cheek=ell(.71*side,-.635,-.222,.323,.083,.162,'F6806A',.11*side)
    cheek.rotation_euler.z=side*.645
    for u,v,sz in [(.63,-.197,.044),(.706,-.251,.033),(.738,-.159,.042),(.807,-.231,.034)]:
        ell(side*u,-.677+(u-.71)*.765,v,sz*.86,.023,sz*.86,'A63624')
    bind(first_dot,flush)
    for u,v in [(.236,-.129),(.307,-.154),(.333,-.101)]:
        y=-.904*sqrt(1-(u/1.077)**2-(v/.945)**2)
        ell(side*u,y-.008,v,.027,.021,.027,'C36036')
# A round warm nose and a tiny glint.
ell(0,-.902,-.109,.327,.258,.235,'F58A61')
ell(-.045,-1.025,-.062,.042,.012,.023,'FFD6B4')
# Copper fringe tucked under cap.
for a,z,r,w in [(-.8,.519,-.42,.39),(-.566,.647,.9,.436),(-.282,.665,1.063,.436),(.064,.693,1.045,.415),(.435,.644,-.925,.381),(.73,.52,-.739,.339)]:
    y=-.705+.275*abs(a)
    ell(a,y,z,w,.442,.799,copperHair if a in (-.282,.435) else auburn,r)
# Crocheted stocking, beret brim and an enamel clock on the turn-up.
sweep([(0,.078,.681,.91),(.021,.118,1.03,1.051),(.133,.137,1.384,.862),
       (.338,.148,1.786,.541),(.624,.101,1.991,.319),(.834,.033,2.016,.207)],pinecoat,n=40,steps=6,flat=.92)
for j in range(33):
    a=tau*j/33
    ell(1.027*sin(a),-.864*cos(a),.827+.081*sin(a),.303,.312,.418,cuff,.102*sin(a))
for j in range(23):
    a=tau*j/23
    ell(1.042*sin(a),-.878*cos(a),1.018+.069*sin(a),.121,.123,.086,gilt)
# Pearl stitch border across the knitted cap.
for j in range(21):
    a=(j-10)*.112
    ell(.997*sin(a)+.025,-.978*cos(a)+.111,1.085+.061*sin(a),.036,.031,.068,gilt,.418)
watch_pin(.655,-.783,1.053,.235)
for x,y,z,r in [(-.638,-.61,1.303,.092),(-.272,-.794,1.25,.083),(.156,-.769,1.404,.133),(.467,-.494,1.714,.085),(-.221,-.475,1.697,.054)]:
    starlet(x,y,z,r,gilt)
bind(i,face)
cap=hinge('Soft point',(.776,.049,2.024),face)
i=len(parts)
sweep([(-.057,.028,-.014,.255),(.185,0,-.044,.182),(.368,-.025,-.194,.122),(.436,-.039,-.407,.036)],pinecoat,n=23)
ell(.436,-.054,-.402,.219,.216,.14,gilt)
ell(.436,-.058,-.548,.432,.427,.45,redcoat)
for j in range(8):
    a=j*tau/8
    ell(.436+.159*cos(a),-.068,-.555+.162*sin(a),.156,.286,.154,redcoat)
bind(i,cap)
pendants=[]; eyes=[]; irises=[]; brows=[]; lashes=[]
for side in (-1,1):
    pend=hinge('Shooting star',(side*1.121,-.241,-.286),face); pendants.append(pend)
    i=len(parts)
    line((0,0,0),(0,0,-.167),.031,gilt)
    starlet(0,-.019,-.212,.123,gilt)
    bind(i,pend)
    eye=hinge('Blink',(.432*side,-.785,.059),face); eyes.append(eye)
    eye.rotation_euler.z=side*.30
    i=len(parts)
    ell(0,0,0,.45,.209,.493,'FFF1CC')
    sweep([(-side*.2,-.054,.035,.006),(-side*.154,-.058,.162,.016),
           (side*.002,-.057,.228,.024),(side*.159,-.052,.17,.028),
           (.234*side,-.048,.099,.022),(.283*side,-.051,.145,.006)],cocoaHair,n=10)
    bind(i,eye)
    iris=hinge('Gaze',(0,-.061,0),eye); irises.append(iris)
    i=len(parts)
    ell(0,-.015,0,.342,.147,.405,pupil)
    ell(0,-.073,-.005,.279,.061,.322,'9F4D21')
    ell(0,-.092,.023,.238,.067,.267,pupil)
    ell(-.055,-.133,.085,.084,.029,.079,'FFFFFF+')
    ell(.069,-.128,-.049,.035,.018,.035,'FFFFFF+')
    bind(i,iris)
    # A closed eye should read as a curved eyelash, not a squeezed iris.
    lash=hinge('Closed eyelid',(.432*side,-.835,.045),face); lashes.append(lash)
    lash.rotation_euler.z=.30*side
    i=len(parts)
    sweep([(-.20*side,.023,.019,.006),(-.109*side,-.02,-.031,.014),
           (.051*side,-.032,-.051,.021),(.189*side,-.01,-.004,.024),
           (.244*side,.004,.053,.004)],cocoaHair,n=10)
    bind(i,lash)
    brow=hinge('Brow',(.427*side,-.73,.376),face); brows.append(brow)
    brow.rotation_euler.z=.32*side
    i=len(parts)
    sweep([(-.149*side,-.044,-.008,.018),(-.099*side,-.051,.023,.039),
           (.034*side,-.052,.036,.036),(.151*side,-.038,-.002,.008)],cocoaHair)
    bind(i,brow)
# The three ribbons hug the curved face. The two lip corners, tongue and
# front teeth share the same jaw, so that a closed consonant seals cleanly.
mouth=[]
columns=32
for tint in ('57162B','F47877','FFF2D7'):
    surface([(j/columns,0,k) for j in range(columns+1) for k in (0,1)],
            [(2*j,2*j+2,2*j+3,2*j+1) for j in range(columns)],tint)
    parts[-1].parent=face
    mouth.append(parts[-1])

def articulate(width,opening,curl,tilt,teeth):
    for layer,strip in enumerate(mouth):
        strip.hide_render = (layer==1 and opening<.059) or (layer==2 and teeth<.013)
        for j in range(columns+1):
            u=(2*j/columns-1)*[1,.78,.81][layer]
            x=width*u
            taper=sqrt(max(.0001,1-u*u))
            mid=-.35+curl*u*u+tilt*u-.16*opening
            top=mid+.43*opening*taper
            bottom=mid-.57*opening*taper
            arc=max(0,1-(2*j/columns-1)**2)
            if layer==1:
                bottom+=.008
                top=bottom+.37*opening*arc
            if layer==2:
                top-=.005
                bottom=top-teeth*arc**.4
            for k,z in enumerate((bottom,top)):
                y=-.903*sqrt(1-(x/1.0775)**2-(z/.945)**2)
                strip.data.vertices[2*j+k].co=(x,y-.013-.005*layer,z)
        strip.data.update()

parcelRig=hinge('The last box')
i=len(parts)
package((0,0,-.897),1.675,'C41D37',gilt,0,True)
for side in (-1,1):
    for iz in [-.519,-.042,.396]:
        glint(.632*side,-.807,iz,.073, 'F79B58')
    sweep([(.623*side,1.403,-.128,.272),(.938*side,.839,-.281,.322),
          (1.037*side,.25,-.151,.269),(.955*side,-.055,-.091,.206)],pinecoat,n=22)
    ell(.984*side,-.163,-.073,.468,.385,.551,cuff)
    ell(.917*side,-.478,-.072,.444,.573,.547,velour)
    ell(.875*side,-.723,.007,.28,.295,.319,velour)
    glint(1.004*side,-.731,-.099,.106,edging)
bind(i,parcelRig)

# A warm, cluttered clockmaker's bench against a cold moonlit window.
darkwood='482332'; wood='7B3B2D'; goldwood='BC6B33'
box((0,6.24,1.1),(24,.23,16),darkwood)
for k in range(26):
    box((k*.73-9.92,5.97,1.65),(.713,.27,13),'592833' if k%3 else '77392C')
# Deep blue night beyond the casement and powder over the distant spruce.
box((1.45,5.78,2.58),(5.07,.085,6.02),'193F77+')
box((1.45,5.66,1.44),(5.05,.085,3.54),'306392+')
ell(2.25,5.537,4.121,1.25,.111,1.25,'A6D8FF+')
for j in range(10):
    cx=-.645+j*.536
    zh=1.127+tr.random()*1.96
    for k in range(3):
        cyl(cx,5.17,zh-.539*k,.568+k*.248,1.078,'144267',.023,10)
        cyl(cx,5.17,zh-.539*k+.172,.454+k*.217,.871,'71B9D5+',.02,10)
for x in [-1.129,1.284,3.961]:
    box((x,4.708,2.569),(.238,.331,6.283),wood)
    box((x-.043,4.498,2.569),(.088,.125,6.283),goldwood)
for z in [-.459,3.311,5.623]:
    box((1.378,4.701,z),(5.39,.382,.219),wood)
    box((1.378,4.458,z+.052),(5.4,.113,.071),goldwood)
drift=[]
for k in range(78):
    size=tr.uniform(.018,.073)
    p=ell(0,tr.uniform(4.776,5.104),0,size,.032,size,'A6D8FF+')
    drift.append((p,tr.uniform(-.916,3.775),tr.uniform(0,6.1),tr.uniform(.273,.695)))
# Clock, open shelves and spools on the wall opposite the window.
for z in [.394,2.133,4.307,6.14]:
    box((-3.28,4.62,z),(4.366,1.13,.167),wood)
    box((-3.28,4.018,z-.051),(4.424,.112,.118),goldwood)
for j in range(9):
    col=[pinecoat,gilt,ruby,redcoat,'3B9785'][j%5]
    x=-3.535+j*.28
    h=.645+.667*tr.random()
    box((x,4.349,.49+h*.5),(.248,.62,h),col)
    for off in [-.383,.211,.28]:
        box((x,4.031,.49+h*(.5+off)),(.251,.036,.037),gilt)
watch_pin(-2.136,4.004,3.111,.871)
for side in (-1,1):
    ell(-2.136+side*.648,3.944,3.916,.587,.584,.316,gilt,side*.53)
for j in range(7):
    x=-3.842+j*.449
    c=[gilt,ruby,pinecoat,'C65A32','76C2B1'][j%5]
    for z,d,h,cl in [(4.473,.418,.127,goldwood),(4.778,.368,.531,c),(5.102,.411,.092,goldwood)]:
        cyl(x,4.493,z,d,h,cl)
# Two strings of lights drape across the workshop. Larger bulbs behind the
# focus plane become pools of honey and ruby when the camera glides closer.
def bulbs(y,base_z,left,right,count,rise,depth=0):
    def at(a):
        return (left+(right-left)*a,y+depth*a,base_z+rise*(2*a-1)**2)
    sweep([(*at(i/12),.025) for i in range(13)],'233936')
    for k in range(count):
        x,y0,z=at((k+.5)/count)
        line((x,y0,z),(x,y0,z-.144),.082,'704D23')
        r=tr.uniform(.127,.198)
        ell(x,y0,z-.16,r,r,r*1.27,['FFAA39+','FFDB75+','FFAA39+','FFCD55+'][k%4])
bulbs(2.417,4.388,-3.941,3.957,17,1.169)
bulbs(2.192,1.004,-3.512,3.913,14,1.068)
for x,z in [(-1.862,3.828),(1.828,3.551)]:
    line((x,2.617,5.913),(x,2.617,z),.022,gilt)
    starlet(x,2.618,z,.233,'FFDB75+')
# Pine boughs and ornaments to one side.
for xi,yi,zz,scale in [(2.721,2.821,1.249,1.13),(-3.004,3.297,-.473,.96)]:
    for k in range(4):
        hh=zz+(.773*k-1.524)*scale
        rr=(1.358-.242*k)*scale
        cyl(xi,yi,hh,2*rr,2.068*scale,'164C44',.022,16)
        for j in range(7):
            ph=j*.511-.065
            dx=xi-rr*.85*cos(ph)
            dy=yi-rr*.85*sin(ph)
            dz=hh-.656+.134*sin(ph*3)
            tint=['FFAA39+',gilt,'FFDB75+',redcoat][(j+k)%4]
            ell(dx,dy,dz,.193,.193,.198,tint)
    starlet(xi,yi,zz+1.918*scale,.326,'FFAA39+')
# Foreground presents framing the bench and leaving the centre for Tilly.
box((0,-.71,-1.662),(9.368,5.358,.253),wood)
for k in range(10):
    box((0,-3.026+.51*k,-1.521),(9.29,.489,.072),['82422B','723523','71342A'][k%3])
for x,y,z,w,c1,c2,az in [
    (-1.975,-.769,-1.486,1.359,velour,gilt,-.25),(-1.913,-.59,-.188,.868,goldwood,'B41135',-.28),
    (2.142,-.91,-1.492,1.328,'245B64','FBFAE2',.196),(2.057,-.935,-.232,.938,ruby,gilt,.119),
    (-1.436,-2.37,-1.483,.964,ruby,gilt,.284),(1.441,-2.474,-1.481,.852,pinecoat,gilt,-.169)]:
    package((x,y,z),w,c1,c2,az,True)
# Warm window-side key, cool moonlit edge, amber rim. Move the original soft
# boxes instead of leaving bright, flat catalogue lighting above the set.
scene_lights=[ob for ob in s.objects if ob.type=='LIGHT']
def aim_lamp(ob,location,power,size,color,target):
    ob.location=location
    ob.data.energy=power
    ob.data.shape='DISK'
    ob.data.size=size
    ob.data.color=color
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
aim_lamp(scene_lights[0],(-3.42,-4.23,5.275),443,3.14,(1,.706,.497),(0,0,1.55))
aim_lamp(scene_lights[1],(2.33,1.773,4.12),726,2.36,(.41,.706,1),(0,0,1.66))
aim_lamp(scene_lights[2],(2.755,-3.724,1.619),148,3.45,(1,.819,.736),(0,0,1.573))
def accent(pos,power,size,color,target):
    ob=obj(b.data.lights.new('Warm bench','AREA'),pos)
    aim_lamp(ob,pos,power,size,color,target)
accent((-2.93,1.18,3.859),475,1.844,(1,.468,.166),(0,0,1.857))
accent((-.5,-2.611,-.759),32,1.292,(1,.439,.197),(0,0,1.046))
s.world.color=(.052,.08,.15)
s.view_settings.exposure=-.23
camera.data.type='PERSP'
camera.data.sensor_fit='VERTICAL'
camera.data.sensor_height=36
camera.data.lens=52
camera.data.dof.use_dof=True
camera.data.dof.aperture_fstop=.267
camera.data.dof.aperture_blades=8
camera.data.dof.aperture_ratio=1

def herm(time,a,c):
    u=max(0,min(1,(time-a)/(c-a)))
    return u*u*(3-2*u)

def pose(t):
    def ease(a,z): return herm(t,a,z)
    def pulse(center,width): return exp(-((t-center)/width)**2)
    rise=ease(.035,.483)
    lift=ease(2.01,2.419)-ease(2.877,3.336)
    look=ease(.547,.972)-ease(2.105,2.462)
    count=ease(2.243,2.456)-ease(2.9,3.122)
    worry=ease(3.153,3.588)
    nod=pulse(1.371,.112)+.75*pulse(3.591,.147)+.612*pulse(4.445,.136)
    anticipation=pulse(.088,.077)
    spring=.161*pulse(.503,.132)-.051*pulse(.718,.15)
    ht=.34+rise*1.599+spring-.091*anticipation-.077*nod+.071*lift+.031*sin(t*4.9)
    x=-.204+.213*rise-.133*look+.108*lift-.065*worry+.024*sin(4.257*t)
    tilly.location=(x,0,ht)
    face.rotation_euler=(.159*look-.142*count-.056*nod+.049*worry,
                         -.102*(1-rise)+.076*look-.093*lift-.117*worry+.017*sin(4*t),
                         -.138*(1-rise)+.224*look-.12*count-.053*worry)
    cap.rotation_euler.y=.125*sin(t*4.5)+.377*pulse(.353,.102)-.34*pulse(.604,.111)+.158*pulse(.818,.151)+.127*nod
    # Tilly spots the clock before she turns her head, checks the parcel,
    # then looks up for an answer. Each eye movement leads the neck.
    call=pulse(.55,.26)
    glance=ease(.418,.602)-ease(1.881,2.079)
    down=ease(2.079,2.31)-ease(2.771,2.95)
    appeal=ease(3.086,3.462)
    startle=pulse(3.08,.23)+.8*pulse(4.278,.135)
    catch=pulse(2.76,.16)
    face.rotation_euler.z+=.092*glance-.094*appeal+.071*pulse(4.548,.22)
    face.rotation_euler.y+=.10*catch-.119*appeal+.08*pulse(4.261,.28)
    face.rotation_euler.x+=.044*call+.049*startle-.054*catch
    for ix in range(2):
        side=(-1,1)[ix]
        pendants[ix].rotation_euler.y=.19*sin(8*t+.6*side)*(.3+.691*exp(-.7*t))-.132*look+.196*worry-.25*spring
        blink=max(pulse(t0+.008*side,width) for t0,width in
                  [(.25,.062),(2,.074),(2.833,.06),(4.75,.069)])
        eyes[ix].scale.z=max(.025,(1-blink)*(.885+.12*glance+.124*appeal+.078*call-.146*down))
        for child in eyes[ix].children:
            if child.type=='MESH': child.hide_render=blink>.69
        for child in irises[ix].children: child.hide_render=blink>.69
        for child in lashes[ix].children: child.hide_render=blink<=.69
        irises[ix].location=(.054*glance-.021*down-.029*appeal-.036*side,-.050,
                             .052*glance-.061*down+.018*appeal+.012*startle)
        pupilSize=.995-.124*call-.102*startle-.081*glance+.041*appeal
        irises[ix].scale=(pupilSize,1,pupilSize)
        brows[ix].location.z=.331+.035*glance+.057*call+.036*startle+.03*appeal-.046*down+.021*side*(glance-appeal)
        brows[ix].rotation_euler.y=side*(.078+.22*glance+.53*appeal-.325*down)+.095*sin(t*5)
        cheeks[ix].location.z=.028*(down+call)-.011*startle
        cheeks[ix].location.y=-.007*(down+call)
    # Mouth shapes are timed to the Russian line, with a held intake of breath
    # between the two clauses. Mouth motion also drives the tiny chin bob.
    phonemes=[(.587,.9),(.873,.69),(1.109,.51),(1.328,.79),(1.51,.65),(1.72,.54),
              (1.937,.32),(2.16,.69),(2.35,1),(2.53,.76),(2.979,.72),(3.198,.68),
              (3.437,.8),(3.673,.9),(3.87,.73),(4.088,.66),(4.25,.72),(4.434,.94),(4.596,.44)]
    vowel=min(1,sum(amp*pulse(at,.081) for at,amp in phonemes))
    roundO=max(pulse(u,.09) for u in [1.121,1.467,2.354,3.668,4.094,4.428])
    seal=max(pulse(u,.066) for u in [1.99,2.755,3.0,4.83])
    opening=(.036+.14*vowel+.039*roundO+.032*call)*(1-.64*seal)
    width=.137+.045*vowel-.076*roundO+.038*call+.034*appeal-.031*seal
    curl=.061*call-.035*glance-.058*appeal+.021*down+.034*seal
    teeth=.032*vowel*(1-roundO)*(1-seal)
    articulate(width,opening,curl,.017*(appeal-down),teeth)
    face.rotation_euler.x-=.022*vowel
    parcelRig.location=(.045*sin(t*3.163)-.092*lift,-1.191+.07*count,
                       -.088-.414*ease(.19,.633)+.225*lift+.029*sin(t*4.54)+.037*nod)
    parcelRig.rotation_euler=(.009-.046*lift,.073-.086*rise+.064*lift+.021*sin(t*4.02),-.073+.144*lift+.03*sin(t*3.9))
    for flake,h,k,vel in drift:
        flake.location.x=h+.064*sin(t*1.2+3*h)
        flake.location.z=(k-t*vel)%5.96-.413
    push=ease(0,5)
    camera.location=(.362-.556*push,-10.491+.824*push,2.68-.302*push)
    aim=Vector((.012*look,0,1.093+.447*ease(0,.785)+.083*push))
    camera.rotation_euler=(aim-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.dof.focus_distance=(Vector((x,-.847,ht))-camera.location).length
