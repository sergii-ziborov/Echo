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

# Work in the sculptor's head coordinates (+X toward the nose). Every
# highlight travels with its eye, including through the closing lid.
def expression_rig(model,anchor,blue):
    face=rig('Santa · neck',anchor,(.143,-.015,2.015))
    skull=rig('Santa · face',face)
    basis=Matrix.Rotation(rad(-51),4,'Z') @ Matrix.Rotation(rad(-8),4,'X') @ Matrix.Scale(.941,4)
    skull.matrix_basis=basis
    for part in model:
        local=basis.inverted() @ Matrix.Translation(-face.location) @ part.matrix_basis
        part.parent=skull
        part.matrix_basis=local
    eyes=[]
    for n,side in enumerate((-1,1)):
        i=7+n*8
        assert model[i].data.materials[0]==paint(ink)
        eye=pivot('Eye and catchlight',model[i:i+2],skull,(.566,.256*side,.198))
        brow=pivot('Brow',model[i+2:i+3],skull,(.552,.252*side,.363))
        cheek=pivot('Apple cheek',model[i-1:i],skull,(.434,.394*side,.025))
        whisker=pivot('Moustache',model[20+n:21+n],skull,(.791,.017*side,-.146))
        sweep([(.626,-.088,-.022,.004),(.641,-.031,.01,.013),
               (.641,.035,.012,.015),(.62,.093,-.021,.005)],ink,n=10)
        lid=parts[-1]
        lid.parent=skull
        lid.location=(0,.25*side,.195)
        eyes.append((side,eye,brow,cheek,whisker,lid))
    # Replace the fixed carved smile. A shared curve drives both lips,
    # a moving lower jaw, receding tongue and a glimpse of the upper teeth.
    model[19].hide_render=True
    mouth=[]
    for tint in (steel if blue else '4B1529','78C4DF' if blue else 'E96568',wool):
        surface([(0,j/32,k) for j in range(33) for k in (0,1)],
                [(2*j,2*j+2,2*j+3,2*j+1) for j in range(32)],tint)
        parts[-1].parent=skull
        mouth.append(parts[-1])
    return face,(eyes,mouth)

def speak(santa,u):
    eyes,mouth=santa
    def beat(at,width): return math.exp(-((u-at)/width)**2)
    # The copy repeats the entire performance two seconds later. Turn
    # toward the echo first, then back to the camera for the punchline.
    listen=ease((u-1.75)/.48)-ease((u-3.73)/.57)
    answer=ease((u-4.06)/.45)
    grin=beat(.21,.48)+.96*beat(6.74,.56)
    wink=beat(6.50,.127)
    nod=beat(4.79,.18)+.74*beat(5.79,.15)+.81*beat(6.507,.126)
    vowels=[(4.32,.75),(4.53,.58),(4.75,1),(4.99,.65),(5.21,.61),
            (5.59,.85),(5.77,.57),(5.99,.71),(6.19,.67),(6.39,.74),(6.61,.94)]
    jaw=max(strength*beat(at,.095) for at,strength in vowels)
    oo=max(beat(at,.093) for at in (4.53,5.77,6.19))
    for side,eye,brow,cheek,whisker,lid in eyes:
        blink=max(beat(.584,.068),beat(3.97,.086),beat(5.33,.071),wink if side<0 else 0)
        eye.location.y=.256*side-.035*listen-.021*answer+.008*sin(5.47*u)
        eye.location.z=.198+.016*listen+.012*grin
        eye.scale.z=max(.045,(1-blink)*(.98+.12*listen-.155*grin))
        for child in eye.children: child.hide_render=blink>.68
        lid.hide_render=blink<=.68
        lid.location.y=eye.location.y
        lid.location.z=eye.location.z
        brow.location.z=.348+.036*listen+.018*jaw+.016*side*answer-.057*blink
        brow.location.x=.556+.019*listen
        brow.rotation_euler.x=side*(.14*answer-.34*listen+.23*blink)+.132*wink
        cheek.location.z=.025+.033*grin+.017*blink
        whisker.rotation_euler.x=side*(.135*grin+.065*jaw-.044*listen+.051*wink)
        whisker.location.z=-.146+.021*jaw+.014*grin
    opening=.028+.116*jaw+.031*grin
    width=.165+.052*jaw+.056*grin-.072*oo
    for layer,strip in enumerate(mouth):
        strip.hide_render=(layer==1 and opening<.051) or (layer==2 and jaw<.38)
        for j in range(33):
            u0=j/16-1
            v=u0*(1,.76,.81)[layer]
            y=width*v
            mid=-.348-.026*jaw+(.056+.054*grin-.028*oo)*v*v
            gap=opening*math.sqrt(max(.0001,1-v*v))
            top,bottom=mid+.45*gap,mid-.55*gap
            if layer==1:
                bottom+=.005
                top=bottom+.39*gap*(1-u0*u0)
            elif layer==2:
                top-=.003
                bottom=top-.032*jaw*(1-u0*u0)**.39
            for k,z in enumerate((bottom,top)):
                x=.878-.053*v*v+.006*layer
                strip.data.vertices[2*j+k].co=(x,y,z)
        strip.data.update()
    return (.13*wink+.075*listen,.089*nod-.083*grin,-.55*listen+.239*answer)

def team(blue):
    anchor=rig('Christmas past' if blue else 'Present')
    k=len(parts);sleigh(blue)
    model=parts[k:]
    head_begin=next(i for i,o in enumerate(model) if o.data.materials[0]==paint('C3E5F4' if blue else 'F49B6B'))
    for piece in model:piece.parent=anchor
    face,features=expression_rig(model[head_begin:-2],anchor,blue)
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
        ears=[]
        for n,sign in enumerate((1,-1)):
            start=29+n*9
            ears.append(pivot('Listening ear',animal[start:start+2],head,(-.034,.246*sign,.144)))
        stagEyes=[]
        for eyeIndex in (-6,-4):
            eye=animal[eyeIndex]
            assert eye.data.materials[0]==paint(ink)
            stagEyes.append(pivot('Stag · eye',animal[eyeIndex:eyeIndex+2],head,eye.location.copy()))
        k=len(parts)
        sweep([(1.5,.27*side,1.34,.021),(2.2,.43*side,.93,.022),
               (2.92,.62*side,.84,.022),(3.67,.73*side,1.03,.023)],pearl if blue else gilt)
        parts[-1].parent=anchor
        deer.append((side,torso,legs,head,ears,stagEyes))
    return anchor,face,features,deer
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
    for j,(anchor,face,features,deer) in enumerate(teams):
        u=t-j*delay
        scale=(.005+.995*ease((t-1.43)/.76)) if j else 1
        anchor.scale=(scale,)*3
        anchor.location=fly(u)-fly(t)+Vector((0,0,.109*cos(5.5*u)))
        if j:
            pastLight.location=anchor.location+Vector((.28,-3.45,3.56))
            pastLight.data.energy=scale*385
        anchor.rotation_euler=(.057*sin(3*u),-.052*sin(u*4)-.36*math.exp(-((u-2.7)**2)),.026*sin(u*3.7))
        roll,pitch,yaw=speak(features,u)
        face.rotation_euler=(.064*sin(6*u)+roll,.09*cos(5.5*u)+pitch,
                             -.26+.19*sin(u*3.38)-.29*ease((u-5.51)/.53)+yaw)
        for side,body,legs,head,ears,stagEyes in deer:
            a=8.8*u+side*.58
            body.location=(3.84+side*.29,.713*side,.256+.113*sin(a))
            body.scale=(.77,)*3
            body.rotation_euler.y=.094*cos(a)
            listen=math.exp(-((u-2.88-.22*side)/.42)**2)
            head.rotation_euler.y=.118*sin(a-.27)-.105*listen
            head.rotation_euler.z=-.28*listen+.057*cos(a*.53)
            for ix,ear in enumerate(ears):
                ear.rotation_euler.x=(1-2*ix)*(.092*sin(a-ix)+.38*listen)
            for eye in stagEyes:
                eye.scale.z=1-.946*math.exp(-((u-3.92-.35*side)/.078)**2)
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
