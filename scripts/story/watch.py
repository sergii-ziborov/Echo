"""Sequence 02. Back at the watchmaker's bench, the last minute is tied in a loop."""
include(here.parent/'art/heirlooms.py')
from random import Random
rng=Random(78212)
def ease(a,b,t):
    u=max(0,min(1,(t-a)/(b-a)))
    return u*u*(3-2*u)

def setGroup(seq,name,pivot):
    pivot=Vector(pivot)
    ctl=b.data.objects.new(name,None)
    s.collection.objects.link(ctl)
    ctl.location=pivot
    for thing in seq:
        thing.parent=ctl
        thing.location-=pivot
    return ctl

def luster(tint,power):
    p=paint(tint).node_tree.nodes.get('Principled BSDF')
    p.inputs['Emission Strength'].default_value=power
    p.inputs['Roughness'].default_value=.38
    return p

lid()
hinge=setGroup(parts[:],'Enamel • hinge',(-2.49,0,-.04))
for m in list(s.objects):
    if m.type=='LIGHT':
        m.data.energy*=.43
        if m.location.y<0: m.data.color=(1,.69,.39)
        else: m.data.color=(.47,.74,1.0)
s.world.color=(.074,.111,.224)
s.view_settings.exposure=-.15
deepGold='A95A23'; yellow='E4A64C'; light='FFE39B'; enamel='0D554F'; inkblue='102541'
deep='062642'; pearl='FFE8B3'
luster('FFD982+',4)
luster('FFBB46+',7)
luster('FFF2A4+',12)
def point(name,pos,rgb,energy,soft):
    lamp=obj(b.data.lights.new(name,'POINT'),pos)
    lamp.data.color=rgb
    lamp.data.shadow_soft_size=soft
    lamp.data.energy=energy
    return lamp
p1=point('Saffron',(-3,2,3),(1,.42,.08),155,1.3)
p2=point('Gilding',(3.4,-.5,3.1),(1,.58,.22),95,1.2)
p3=point('Polar sky',(2.2,3,4.8),(.32,.65,1),185,1.1)
# The second case half and the individual ridges in the winding crown.
for i,(r,z,h,tint) in enumerate([(4.76,-.733,.19,deepGold),(4.96,-.604,.26,yellow),
    (5.04,-.406,.233,'874720'),(5.025,-.338,.2,yellow),(4.986,-.218,.113,'874720'),
    (4.935,-.19,.092,light),(4.74,-.141,.067,enamel),(4.52,-.114,.038,pearl),
    (4.388,-.077,.038,deep)]):
    cyl(0,0,z,r,h,tint,n=128)
for r,z,w,c in [(2.46,-.172,.056,yellow),(2.324,-.111,.061,light),
    (2.185,-.038,.022,yellow),(2.04,-.029,.011,light),(1.508,-.043,.017,yellow),
    (1.447,-.034,.007,light),(.27,.017,.014,yellow)]:
    bead(r,z,w,c)
for i in range(90):
    a=i*tau/90
    ball(*polar(a,0,2.401),-.103,.099,.09,.083,light)
for j in range(5):
    line((-2.47,-.40+j*.17,-.005),(-2.47,-.271+j*.17,-.005),.163,light if j%2 else yellow)
line((0,2.38,-.41),(0,2.84,-.41),.246,deepGold)
index=len(parts)
for j in range(13):
    o=solid((0,2.58+.031*j,-.393),(.52-.004*(6-j)**2,)*2+(.034,),yellow if j%2 else light,'cone',.008,rot=(pi/2,0,0),n=32)
for j in range(14):
    a=j*tau/14
    line((.218*cos(a),2.641,-.393+.218*sin(a)),(.218*cos(a),2.913,-.393+.218*sin(a)),.051,deepGold)
crown=setGroup(parts[index:],'Crown',(0,2.76,-.393))
i=len(parts);bead(.48,0,.079,yellow);bead(.401,0,.023,light)
group(i,(0,3.254,-.405),pitch=.15)
for j in range(20):
    a=j/19
    x=4.48*a; y=3.663+.66*sin(4.5*a-.1)+.84*a
    i=len(parts)
    bead(.139,0,.031,yellow)
    group(i,(x,y,-.492-.23*a),yaw=.5*sin(a*4),pitch=.15+.99*(j%2))
# Chapter ring. Small stars, moonlit mountain range and a pierced dial.
font=b.data.fonts.load('/System/Library/Fonts/Supplemental/Georgia Bold.ttf')
for i in range(60):
    a=i*tau/60
    major=i%5==0
    solid((*polar(a,0,2.108),-.034),(.033 if major else .016,.103 if major else .058,.042),light if major else yellow,r=.005,rot=(0,0,-a))
    if major:
        nums=('XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI')
        label=b.data.curves.new('Ivory numeral','FONT')
        label.body=nums[i//5];label.align_x='CENTER';label.align_y='CENTER'
        label.font=font;label.size=.365 if i in (0,15,30,45) else .285
        label.extrude=.015;label.bevel_depth=.003
        ob=obj(label,(*polar(a,0,1.774),-.039))
        ob.rotation_euler.z=-a if i<20 or i>40 else pi-a
        label.materials.append(paint(pearl))
        ball(*polar(a+tau/24,0,1.779),-.028,.058,.058,.057,yellow)
    else:
        box((*polar(a,0,1.371),-.031),(.008,.08,.012),yellow,r=0,rot=(0,0,-a))
def sparkle(x,y,z,size,c):
    poly=[(x+size*cos(a*pi/4)*(1 if a%2==0 else .245),y+size*1.18*sin(a*pi/4)*(1 if a%2==0 else .245)) for a in range(8)]
    foil(poly,z,.014,c,.002)
for i in range(42):
    a=rng.uniform(-2.02,2.02);r=rng.uniform(.43,1.32)
    if i%7==0:sparkle(*polar(a,0,r),-.012,.078,light)
    else:ball(*polar(a,0,r),-.026,.029,.029,.033,pearl)
for ix in range(2):
    profile=[(-1.26,-.55),(-.93,-.21),(-.69,-.53),(-.24,-.12),(.06,-.44),(.47,-.15),(.89,-.63),(1.1,-.44),(1.27,-.538)]
    if ix:profile=[(-1.26,-.55),(-.76,-.85),(-.36,-.62),(.07,-.78),(.84,-.32),(1.27,-.55)]
    profile.extend([(1.36*cos(-.433-i*2.265/30),1.36*sin(-.433-i*2.265/30)) for i in range(31)])
    foil(profile,-.028+.018*ix,.012,('245C77','368083')[ix],.003)
for x,y in [(-.92,-.21),(-.24,-.12),(.47,-.15),(.84,-.32)]:
    foil([(x-.126,y-.125),(x,y),(x+.126,y-.145),(x+.041,y-.105),(x-.018,y-.149)],.004,.022,pearl,.003)
for j in range(14):
    x=(j-6.5)*.145;y=-1.36*math.sqrt(1-(x/1.36)**2)
    h=.17+.24*rng.random()
    foil([(x-.102,y+.09),(x,y+h+.077),(x+.102,y+.09)],.019,.019,'143C4E',.004)
for z,w,h,c in [(.05,.062,1.016,light),(.107,.046,1.547,yellow),(.173,.021,1.978,'F44228+')]:
    i=len(parts)
    foil([(-w,-.34),(-w*.69,h*.594),(-2.3*w,h*.753),(0,h),(2.3*w,h*.753),(w*.69,h*.594),(w,-.34)],z,.044,c,.009)
    ball(0,-.36,z,w*4.6,w*4.6,.053,c)
    if h>1.9:
        sparkle(0,h-.137,z+.042,.104,'FFF2A4+')
        ball(0,-.4,z,.148,.148,.062,c)
    else:ball(0,h*.758,z+.023,w*1.94,w*1.97,.029,deep)
    rig=setGroup(parts[i:],'Hands',(0,0,0))
    if h<1.1:hour=rig
    elif h<1.9:minute=rig
    else:second=rig
cyl(0,0,.17,.289,.187,yellow,n=48)
ball(0,0,.27,.201,.201,.111,'E63830')
ball(.034,.033,.315,.044,.036,.017,pearl)
# Artisans' tools, a scarlet present on a wooden desk, and a loop of fairy lights.
for i in range(-9,10):
    box((i*1.81,0,-1.166),(1.802,34,.61),rng.choice(['4D2630','46242B','542D2F']),r=.04)
box((0,-.21,-.861),(7.4,8.89,.076),'123D44',r=.042,rot=(0,0,-.164))
for side in [-1,1]:
    for v in [3.48,3.42]:
        i=len(parts)
        box((v*side,0,-.815),(.018,8.53,.01),yellow,r=0)
        group(i,(0,-.21,0),yaw=-.164)
def gear(x,y,size):
    i=len(parts)
    for a in range(14):
        j=tau*a/14
        box((*polar(j,0,.883),0),(.185,.253,.115),yellow,r=.024,rot=(0,0,-j))
    bead(.768,0,.104,light)
    bead(.205,0,.086,deepGold)
    for j in range(6):
        a=j*pi/3
        box((*polar(a,0,.492),0),(.112,.57,.104),yellow,rot=(0,0,-a))
    group(i,(x,y,-.698),scale=size,yaw=x)
for x,y,sz in [(-2.67,-3.1,.699),(-1.92,-3.76,.391),(2.52,2.646,.68),(-1.45,4.25,.47),(2.819,-3.681,.94)]:
    gear(x,y,sz)
package((-3.41,4.38,-.86),2.56,ruby,gilt,.264,True)
package((3.8,-5.63,-.86),2.51,'BD2235',gilt,-.54,True)
for j in range(32):
    a=2*pi*j/32
    x=4.3*sin(a)+.43*cos(7*a);y=5.8*cos(a)
    ball(x,y,-.25+.49*sin(3*a),.20,.20,.20,('FFD982+','FF823C+','FFBA53+')[j%3])
# Raised sweep of gold spun from a red hand. Each strand has true parallax.
def curve3(i,phase):
    a=i*tau
    x=1.89*sin(a)
    y=.831*sin(2*a)
    z=.44+.21*cos(a)+.44*i
    return Vector((x+.041*sin(6*a+phase),y+.052*cos(6*a+phase),z+.052*sin(6*a+phase)))
ribbons=[]
for phase in range(3):
    cv=b.data.curves.new('Minute silk','CURVE')
    cv.dimensions='3D';cv.bevel_depth=[.028,.012,.008][phase]
    cv.bevel_resolution=2;cv.resolution_u=3
    cv.materials.append(paint(('FFF2A4+','FFBB46+','FFD982+')[phase]))
    sp=cv.splines.new('POLY'); sp.points.add(144)
    for k,pt in enumerate(sp.points):
        pt.co=(*curve3(k/144,2.09*phase),1)
        pt.radius=.455+.58*sin(k*pi/144)
    ribbons.append(obj(cv,(0,0,0)))
lead=ball(0,0,0,.142,.142,.142,'FFF2A4+')
wand=point('Live brass',(0,0,0),(1,.40,.04),0,.49)
motes=[]
for j in range(143):
    k=rng.random()
    size=rng.uniform(.012,.067)
    p=ball(0,0,0,size,size,size,rng.choice(['FFBB46+','FFF2A4+','FFD982+']))
    drift=Vector([rng.uniform(-1.13,1.13),rng.uniform(-1.13,1.13),rng.uniform(.12,2.34)])
    motes.append((p,k,drift))
camera.data.type='PERSP';camera.data.lens=49
camera.data.dof.use_dof=True
camera.data.dof.aperture_fstop=.43
camera.data.dof.aperture_blades=8
def pose(t):
    lift=ease(.406,1.54,t)
    enter=ease(0,1.8,t)
    wind=ease(1.682,3.194,t)
    hinge.rotation_euler.y=rad(150*lift+3.21*sin(pi*ease(1.25,1.76,t)))
    hinge.location.z=.053
    crown.rotation_euler.y=wind*tau*2
    amount=60-1.46+min(1.4,t)-60*wind
    hour.rotation_euler.z=rad(1.0-amount/120)
    minute.rotation_euler.z=rad(12-amount*.10)
    second.rotation_euler.z=-amount*tau/60
    compression=ease(3.89,5.10,t)
    ride=ease(2.26,4.14,t)
    for i,o in enumerate(ribbons):
        o.data.bevel_factor_end=max(.00001,ride)
        o.hide_render=t<=2.288
        o.location.z=compression*3.1
        o.rotation_euler.z=.065*sin(t*1.39)+compression*.4
        o.scale=Vector((1,1,1))*(1+compression*.58)
    wand.data.energy=138*math.sin(ride*math.pi)+30*ride+980*compression**4
    lead.location=curve3(ride,0)+Vector((0,0,compression*3.1))
    lead.hide_render=ride<=0
    wand.location=lead.location+Vector((0,0,.31))
    for p,k,drift in motes:
        age=ride-k
        p.hide_render=age<=0
        if age<=0:continue
        p.location=curve3(k,0)+drift*(age*.74+compression*1.63)+Vector((0,0,compression*3.07))
        p.scale=(1.03+.47*sin(12*t+k*93),)*3
    target=Vector((.06+sin(.97*t)*.05,-.58+.39*enter+.169*compression,.26+2.2*compression))
    camera.location=Vector((3.6*(1-enter)+.644*cos(.8*t),-6.26+3.91*enter+1.96*compression,12.36+1.55*enter-6.73*compression))
    camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.rotation_euler.rotate_axis('Z',rad(-12+18*ease(0,4.5,t)))
    camera.data.dof.focus_distance=(camera.location-Vector((0,0,.42-.31*lift+3.25*compression))).length
