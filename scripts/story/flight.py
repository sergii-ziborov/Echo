"""Moonlit tracking shot. Distances in miniature stage units, time in seconds."""
import numpy as np
rng = random.Random(39)
def ease(x):
    x = max(0., min(1., x))
    return x*x*(3-2*x)
def rig(name, parent=None, point=(0,0,0)):
    o = b.data.objects.new(name,None)
    s.collection.objects.link(o)
    o.parent = parent
    o.location = point
    return o
def pivot(name,group_,root_,point=(0,0,0)):
    arm=rig(name,root_,point)
    for part in group_:
        part.parent=arm
        part.location -= Vector(point)
    return arm
def luminous(c,energy):
    m=paint(c)
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Emission Color'].default_value=p.inputs['Base Color'].default_value
    p.inputs['Emission Strength'].default_value=energy
    if hasattr(m.cycles,'emission_sampling'):m.cycles.emission_sampling='NONE'
    return c

# A luminous painted cyclorama with a broad ribbon of aurora and a moon.
def sky_dome():
    W,H=960,1600
    x,y=np.meshgrid(np.linspace(-.52,.52,W),np.linspace(-.92,.92,H))
    sky=np.zeros((H,W,4),dtype=np.float32)
    sky[:,:,3]=1
    def dab(a,c):
        for index,v in enumerate(c):
            sky[:,:,index]+=a*v
    dab(1,(.004,.014,.062))
    dab(np.exp(-((y+.15)*2.3)**2),(.019,.118,.24))
    for i in range(2):
        h=(y-.21-.14*i+.17*np.cos(x*5+1.35)+x*.13+.025*np.sin(19*x+4*y))
        q=x-.24*y
        arc=np.exp(-np.maximum(0,-h)*57-np.maximum(0,h)*9)
        folds=.75+.13*np.sin(87*q)+.062*np.cos(q*153)+.04*np.sin(q*418)
        dab(arc*folds*((.63+.35*np.sin(q*8+2*i))),[(.022,.38,.27),(.09,.11,.32)][i])
    for i in range(740):
        j=rng.randint(8,W-9); k=rng.randint(620,H-9)
        r=rng.uniform(.24,1.58)
        Y,X=np.mgrid[-6:7,-6:7]
        dot=np.exp(-(X*X+Y*Y)/r**2)
        if i%12==0: dot+=.83*np.exp(-((X*Y)**2+X*X*.13+Y*Y*.12)/r**2)
        sky[k-6:k+7,j-6:j+7,:3]+=dot[:,:,None]*np.array([.84,1.,1.36])*rng.uniform(.25,2)
    d=np.hypot(x+.152,y-.352)
    dab(np.exp(-np.maximum(0,d-.08)*21),(.32,.39,.44))
    dab(np.clip((.081-d)*870,0,1),(1.26,1.07,.72))
    image=b.data.images.new('A northern sky', W,H,float_buffer=True)
    image.colorspace_settings.name='Non-Color'
    image.pixels.foreach_set(sky.ravel())
    mesh=b.data.meshes.new('Infinity')
    mesh.from_pydata([(-52,-92,0),(52,-92,0),(52,92,0),(-52,92,0)],[],[(0,1,2,3)])
    uv=mesh.uv_layers.new()
    for i,pt in enumerate([(0,0),(1,0),(1,1),(0,1)]):uv.data[i].uv=pt
    m=b.data.materials.new('Aurora');m.use_nodes=True
    if hasattr(m.cycles,'emission_sampling'):m.cycles.emission_sampling='NONE'
    shader=m.node_tree.nodes.new('ShaderNodeEmission')
    bitmap=m.node_tree.nodes.new('ShaderNodeTexImage');bitmap.image=image
    m.node_tree.links.new(bitmap.outputs[0],shader.inputs[0])
    m.node_tree.links.new(shader.outputs[0],m.node_tree.nodes['Material Output'].inputs[0])
    mesh.materials.append(m)
    skyplane=obj(mesh,(0,0,-100));skyplane.parent=camera
    skyplane.visible_shadow=False;skyplane.visible_diffuse=False
    return skyplane

camera.data.type='PERSP'
camera.data.sensor_fit='VERTICAL'
camera.data.sensor_height=36
camera.data.lens=35
camera.data.clip_end=260
camera.data.dof.use_dof=True
camera.data.dof.aperture_blades=7
camera.data.dof.aperture_fstop=.55
dome=sky_dome()
s.world.color=(.15,.24,.46)
s.view_settings.exposure=-.26
for lamp in [o for o in s.objects if o.type=='LIGHT']:
    if lamp.location.x<0: lamp.data.energy=480;lamp.data.color=(.77,.84,1.)
    elif lamp.location.y>0: lamp.data.energy=2070;lamp.data.color=(.49,.8,1.)
    else: lamp.data.energy=620;lamp.data.color=(1.,.78,.53)
glowAmber=luminous('FFD658+',5.8)
glowWhite=luminous('FFFAD9+',8)
glowBlue=luminous('84EBFF+',4.8)
glowLemon=luminous('FFB839+',3.9)
luminous('FFA532+',4.9)
luminous('FFAE3C+',4.8)

# Articulate the existing hand-modelled miniatures at the hips, neck and eyes.
def team(blue):
    anchor=rig('Christmas past' if blue else 'Present')
    k=len(parts);sleigh(blue)
    model=parts[k:]
    head_begin=next(i for i,o in enumerate(model) if o.data.materials[0]==paint('C3E5F4' if blue else 'F49B6B'))
    for piece in model:piece.parent=anchor
    face=pivot('Santa · neck',model[head_begin:-2],anchor,(.143,-.015,2.015))
    eyes=[o for o in model[head_begin:-2] if o.data.materials[0]==paint(ink)]
    eyes=[o for eye in eyes for o in (eye,model[model.index(eye)+1])]
    deer=[]
    for side in (-1,1):
        k=len(parts);reindeer(blue)
        animal=parts[k:]
        torso=rig('Gallop',anchor)
        for o in animal:o.parent=torso
        legs=[]
        for i in range(4):
            p=(.374 if i%2==0 else -.66,.254 if i<2 else -.254,.76)
            legs.append(pivot('Gallop · leg',animal[3*i:3*i+3],torso,p))
        head=pivot('Stag · neck',animal[29:],torso,(.876,0,1.404))
        k=len(parts)
        sweep([(1.5,.27*side,1.34,.021),(2.2,.43*side,.93,.022),
               (2.92,.62*side,.84,.022),(3.67,.73*side,1.03,.023)],pearl if blue else gilt)
        parts[-1].parent=anchor
        deer.append((side,torso,legs,head))
    return anchor,face,eyes,deer
teams=[team(False),team(True)]
pastLight=obj(b.data.lights.new('Frozen time','POINT'),(-6,-2,0))
pastLight.data.shadow_soft_size=1.8
pastLight.data.color=(.38,.73,1.)
pastLight.data.energy=320
for icy in [steel,pearl,frost,'80B5D6','C3E5F4','C9EBF8','4786B4']:
    shade=paint(icy).node_tree.nodes.get('Principled BSDF')
    shade.inputs['Emission Color'].default_value=shade.inputs['Base Color'].default_value
    shade.inputs['Emission Strength'].default_value=.29
    paint(icy).cycles.emission_sampling='NONE'

# Linked snow-covered scenery moves as a single scrolling section of track.
street=rig('Snowy streets')
def block(start,name):
    meshes=parts[start:]
    b.ops.object.select_all(action='DESELECT')
    for p in meshes:p.select_set(True)
    b.context.view_layer.objects.active=meshes[0]
    b.ops.object.join()
    single=b.context.view_layer.objects.active
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    del parts[start:]
    single.name=name;single.parent=street
    return single
protos=[]
for j in (0,3):
    start=len(parts);lights=cottage(j,True)
    for lamp in lights:b.data.objects.remove(lamp,do_unlink=True)
    protos.append(block(start,'Snowy timber'))
start=len(parts);pine()
protos.append(block(start,'Fir'))
for j,o in enumerate(protos):o.location=(0,100+j,-100)
def place(proto,x,y,z,size,yaw=0):
    p=obj(protos[proto].data,(x,y,z));p.parent=street
    p.scale=(size,)*3;p.rotation_euler.z=yaw
for row in range(4):
    y=-3+5.5*row
    for i in range(-11,14):
        x=i*4.65+2.2*(row%2); z=-8-.3*row
        if row and rng.random()<.78:
            place(rng.randrange(2),x,y,z,rng.uniform(.93,1.41),rng.uniform(-.45,.49))
        place(2,x+2.13,y-rng.random(),z,rng.uniform(1.7,2.8) if row==0 else rng.uniform(1.2,2.05))
for j in range(-7,8):
    x=j*8.5
    h=4.1+1.1*sin(j*3.4)+1.24*cos(j*1.67)
    hill=ball(x,24+1.6*sin(j*2.31),-9.4,24,13,h*1.88,'6E9BBC')
    hill.parent=street
    for i in range(7):
        size=rng.uniform(.59,1.74)
        if (i+3*j)%5!=1:
            place(2,x-3.4+1.4*i+.49*cos(i*j),19.4+2.1*sin(2*i+j),-8+h*.48-.33*cos(i+j),size)
ground=box((0,-3,-8.25),(166,58,.6),'9FC9E2',r=0)
ground.parent=street

# Two streams of hot sparks. Their positions are sampled from the same flight
# curve as the second team so that the silver runners follow the gold ones.
def fly(u):
    return Vector((3.65*u,.67*sin(u*1.5),-.4+3.24*math.tanh((u-3)*1.13)+.2*sin(3*u)))
def bead(c):
    return solid((0,0,0),(1,1,1),c,'cone',r=0,n=6,top=.77)
def streak():
    palette=[glowAmber,glowBlue]
    beams=[]
    for j in range(2):
        for side in (-1,1):
            for i in range(24):
                beams.append((j,side,i,bead(palette[j])))
    return beams
beams=streak()
dust=[]
for j in range(183):
    c=rng.choice([glowAmber,glowWhite,glowLemon]) if j<120 else glowBlue
    dust.append((int(j>=120),rng.choice([-1,1]),rng.random(),rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(.033,.148),bead(c)))
snowdust=[]
for j in range(175):
    snowdust.append((rng.uniform(-15,15),rng.uniform(-6,14),rng.uniform(-10,15),rng.uniform(.014,.086),bead('C3EAFF+')))
def ray(t,u,side):
    angle=.052*sin(u*4)+.36*math.exp(-((u-2.7)**2))
    return fly(u)-fly(t)+Vector((-1.16,.557*side,.117+.109*cos(5.5*u)-1.16*sin(angle)))
def pose(t):
    far=ease((t-.38)/2.48)-ease((t-4.74)/2.14)
    axis=(.18*far+.47*(1-far))
    target=Vector((.06+1.12*math.sin(pi*far)-1.56*far,-.081,1.82-2.68*far))
    width=3.54+13.42*far
    dist=width*35/36*16/9
    camera.location=target+Vector((axis,-1,.14+.122*far)).normalized()*dist
    camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.dof.focus_distance=dist-.35
    camera.data.dof.aperture_fstop=.54+far*.84
    dome.location=(-2+4*far,1.96+2*far,-100)
    street.location=-fly(t)+Vector((0,0,-3.9*far))
    delay=2.0
    for j,(anchor,face,eyes,deer) in enumerate(teams):
        u=t-j*delay
        scale=(.005+.995*ease((t-1.43)/.76)) if j else 1
        anchor.scale=(scale,)*3
        anchor.location=fly(u)-fly(t)+Vector((0,0,.109*cos(5.5*u)))
        if j:
            pastLight.location=anchor.location+Vector((.28,-3.45,3.56))
            pastLight.data.energy=scale*385
        anchor.rotation_euler=(.057*sin(3*u),-.052*sin(u*4)-.36*math.exp(-((u-2.7)**2)),.026*sin(u*3.7))
        face.rotation_euler=(.064*sin(6*u),.09*cos(5.5*u),-.26+.19*sin(u*3.38)-.29*ease((u-5.51)/.53))
        for n,eye in enumerate(eyes):
            blink=math.exp(-((u-.59)/.077)**2)+(math.exp(-((u-6.46)/.114)**2) if n<2 else 0)
            eye.scale.z=.941*(1-.91*blink)
        for side,body,legs,head in deer:
            a=8.8*u+side*.58
            body.location=(3.84+side*.29,.713*side,.256+.113*sin(a))
            body.scale=(.77,)*3
            body.rotation_euler.y=.094*cos(a)
            head.rotation_euler.y=.118*sin(a-.27)
            for n,leg in enumerate(legs):
                leg.rotation_euler.y=(.19 if n%2==0 else -.19)+.39*sin(a+(n%2)*2.24+(n//2)*.68)
    for j,side,i,o in beams:
        u=t-delay*j
        offset=.084 if j else .046
        here=ray(t,u-i*offset,side);there=ray(t,u-(i+1)*offset,side)
        o.location=(here+there)*.5
        o.rotation_euler=(there-here).to_track_quat('Z','Y').to_euler()
        w=(1-i/24)**.6*.064*(ease((t-1.49)/.61) if j else 1)
        o.scale=(w,w,(there-here).length*1.12)
    for j,side,seed,a,h,size,o in dust:
        age=(seed+.48*t)%1
        p=ray(t,t-delay*j-age*2.46,side)
        p+=Vector((.36*a*age,.92*h*age,1.86*a*age-.42*age*age))
        radius=size*(1-age*.85)*(.98+.46*cos(t*9+seed*28))*(ease((t-1.49)/.66) if j else 1)
        o.location=p
        o.scale=(radius,radius,radius*1.36)
    for x,y,z,r,o in snowdust:
        o.location=((x-4.7*t+15)%30-15,y,(z-.88*t-fly(t).z+12.5)%25-12.5)
        o.scale=(r,r,r)
