"""Original wooden miniatures. blender -b -t 4 -P scripts/art/winter.py -- slice"""
import bpy as b, bmesh, sys, os, math, random
from math import pi, sin, cos, radians as rad
from mathutils import Vector, Matrix
from pathlib import Path
root=Path(__file__).resolve().parents[2]
mode=sys.argv[-1]
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=6
s.cycles.use_denoising=True
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.view_settings.view_transform='Khronos PBR Neutral'
s.world=b.data.worlds.new('Twilight')
s.world.color=(.38,.48,.74)
snow='E3F5FF'; berry='DA253B'; wine='932339'; spruce='156054'; fir='234951'; brass='FDB442'
teal='379193'; ice='8ECDFF'; navy='193454'; cocoa='703C36'; cream='FFE2AE'; amber='FFA335+'; glow='FFCD55+'
paints={}
def paint(color):
 if color not in paints:
  m=b.data.materials.new(color);m.use_nodes=True
  p=m.node_tree.nodes.get('Principled BSDF')
  rgb=[(int(color[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
  p.inputs['Base Color'].default_value=rgb
  p.inputs['Roughness'].default_value=.38
  if color==brass:p.inputs['Metallic'].default_value=.45
  if '+' in color:
   p.inputs['Emission Color'].default_value=rgb;p.inputs['Emission Strength'].default_value=2.2
  paints[color]=m
 return paints[color]
def obj(data,pos):
 o=b.data.objects.new(data.name,data);s.collection.objects.link(o);o.location=pos
 return o
camera=obj(b.data.cameras.new('Winter orthographic'),(0,0,10))
camera.data.type='ORTHO';s.camera=camera
for pos,energy,col in [((-6,-7,10),1450,(1,.86,.68)),((2,6,8),1050,(.59,.77,1))]:
 light=obj(b.data.lights.new('Softbox','AREA'),pos);light.data.energy=energy;light.data.color=col;light.data.shape='DISK';light.data.size=6
 light.rotation_euler=(-light.location).to_track_quat('-Z','Y').to_euler()
parts=[]
def solid(pos,dims,color,shape='box',r=.05,rot=(0,0,0),n=24,top=1):
 mesh=b.data.meshes.new(color);bm=bmesh.new()
 if shape=='box': bmesh.ops.create_cube(bm,size=1)
 if shape=='ball': bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=.5)
 if shape=='cone':bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=n,radius1=.5,radius2=.5*top,depth=1)
 bmesh.ops.scale(bm,vec=Vector(dims),verts=list(bm.verts))
 if r and shape!='ball':bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(r,min(dims)*.36),segments=3,affect='EDGES',clamp_overlap=True)
 bm.to_mesh(mesh);bm.free()
 if shape=='ball':
  for f in mesh.polygons:f.use_smooth=True
 mesh.materials.append(paint(color));o=obj(mesh,pos);o.rotation_euler=rot;parts.append(o)
 return o
box=solid
def ball(x,y,z,a,c,d,m):return solid((x,y,z),(a,c,d),m,'ball')
def cyl(x,y,z,d,h,m,t=1,n=32):return solid((x,y,z),(d,d,h),m,'cone',.035,n=n,top=t)
def line(a,z,r,m):
 a=Vector(a);z=Vector(z);v=z-a
 o=cyl(*((a+z)/2),r,v.length,m);o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
def group(start,xyz,scale=1,yaw=0,pitch=0):
 mat=Matrix.Translation(xyz)@Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(pitch,4,'X')@Matrix.Scale(scale,4)
 for p in parts[start:]:p.matrix_world=mat@p.matrix_basis
def render(name,px=256,angle=19,yaw=-20,margin=1.09,samples=6):
 s.cycles.samples=samples
 camera.rotation_euler=(rad(angle),0,rad(yaw))
 mat=camera.rotation_euler.to_matrix()
 b.context.view_layer.update()
 pts=[mat.inverted()@(o.matrix_world@v.co) for o in parts for v in o.data.vertices]
 bounds=[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)]
 camera.location=mat@Vector([sum(v)/2 for v in bounds[:2]]+[16])
 camera.data.ortho_scale=max(y-x for x,y in bounds[:2])*margin
 s.render.resolution_x=s.render.resolution_y=px
 out=root/'Shared/Art'/(name+'.png');out.parent.mkdir(exist_ok=True,parents=True);s.render.filepath=str(out)
 b.ops.render.render(write_still=True)
 for p in parts:b.data.meshes.remove(p.data,do_unlink=True)
 parts.clear()
def pine(x=0,y=0,h=1):
 i=len(parts);cyl(0,0,.25,.24,.5,cocoa)
 for j in range(3):
  z=.62+j*.42;d=1.22-.24*j
  cyl(0,0,z,d,.95,spruce,.08,12);cyl(0,0,z+.14,d*.91,.81,snow,.05,12)
  for k in range(6):
   a=k*pi/3+j
   ball(d*.32*cos(a),d*.32*sin(a),z-.16,d*.29,d*.29,.18,snow)
 group(i,(x,y,0),h)
def home(k=0,lit=False):
 start=len(parts)
 wall=[berry,teal,'CC753A','6174A9'][k%4];roof=[wine,fir,'8A3537',navy][k%4]
 box((0,0,.72),(2.35,1.68,1.44),wall,r=.11)
 for side in [-1,1]:
  for t in [-1,1]:box((side*1.11,t*.82,.75),(.13,.12,1.49),cream)
  for y in [-.37,.37]:
   box((side*1.185,y,.76),(.09,.45,.6),cream)
   box((side*1.24,y,.76),(.05,.34,.49),amber if lit else navy)
  for n,m in enumerate([roof,snow]):
   box((0,side*.46,1.77+n*.107),(2.62,1.18,.18),m,r=.09,rot=(-side*.57,0,0))
  box((side*.76,-.88,.77),(.5,.11,.62),cream)
  box((side*.76,-.95,.77),(.38,.09,.49),amber if lit else navy)
  box((side*.76,-1,.77),(.045,.05,.5),cream)
  box((side*.76,-1,.77),(.4,.05,.045),cream)
  for j in range(6):
   ball(side*(.1+.22*j),-1.1,1.33+.055*cos(j),.16,.17,.17,(glow if j%2 else 'F14526+') if lit else roof)
 box((0,-.86,.51),(.54,.16,1.03),roof)
 ball(.15,-.96,.54,.105,.105,.105,brass)
 box((0,.08,2.2),(.55,.56,.91),wine)
 box((0,.08,2.67),(.7,.71,.18),cream)
 box((0,.08,2.78),(.48,.48,.08),navy)
 for j in range(9):ball(-1.06+.26*j,-.88,1.62,.36,.27+.08*sin(j),.22,snow)
 for x in (-.77,.77):
  box((x,-.63,1.96),(.49,.48,.23),roof,rot=(.56,0,0))
  box((x,-.70,2.06),(.33,.36,.12),amber if lit else navy,rot=(.56,0,0))
 group(start,(0,0,0),pitch=rad(22))
def santa(past=False):
 red=ice if past else berry;metal=snow if past else brass; shade=teal if past else wine
 for side in (-1,1):
  y=.48*side;line((-1.2,y,.09),(1.05,y,.09),.115,metal)
  line((1.05,y,.09),(1.3,y,.45),.12,metal)
  ball(1.3,y,.45,.21,.17,.21,metal)
  for x in [-.7,.65]:line((x,y,.1),(x,y,.5),.105,metal)
  box((0,y,.6),(2,.15,.46),red,r=.07)
  box((0,y,.85),(2.06,.18,.1),metal)
  for x in [-.99,.99]:ball(x,y,.77,.46,.22,.58,red)
 box((0,0,.44),(2.1,1.12,.38),shade,r=.14)
 box((-.84,0,.79),(.47,1.09,.81),red,r=.18)
 ball(-.73,.01,1.13,.89,.94,.89,teal if past else cocoa)
 for i in [-1,1]:
  box((-.86,i*.28,1.39),(.47,.46,.48),metal if i>0 else spruce)
  box((-.86,i*.28,1.63),(.12,.47,.05),red)
 ball(.16,0,1,.95,1.08,1,red)
 ball(.32,0,1.43,.89,.91,.91,cream)
 ball(.62,0,1.19,.66,.93,.8,snow)
 for side in [-1,1]:
  ball(.7,side*.214,1.55,.126,.12,.145,navy)
  line((.14,side*.39,1.08),(.66,side*.5,1.03),.3,red)
  ball(.68,side*.5,1.03,.32,.31,.31,shade)
 ball(.84,0,1.45,.31,.28,.27,'F58A6B')
 ball(.23,0,1.89,1.1,1.09,.68,red)
 ball(.32,0,1.75,1.17,1.19,.26,snow)
 ball(-.15,0,2.06,.74,.61,.39,red)
 ball(-.51,0,2,.42,.42,.42,snow)
def aircraft(heli=False):
 ball(0,0,.37,2.52,.91,.88,cream);ball(.67,0,.52,1.15,.88,.73,teal)
 box((-1.25,0,.37),(1.55,.26,.33),berry)
 box((-1.87,0,.48),(.53,1.12,.14),brass)
 if heli:
  cyl(0,0,.88,.27,.33,brass)
  for i in [-1,1]:box((0,.49*i,.1),(1.98,.13,.14),navy)
 else:
  box((.1,0,.36),(.84,3.61,.19),berry,r=.16)
  for i in [-1,1]:box((.1,1.32*i,.37),(.86,.2,.2),cream)
  ball(1.25,0,.39,.45,.46,.47,brass)
def dial():
 for j,(r,c) in enumerate([(4.72,cocoa),(4.64,brass),(4.37,'A45325'),(4.26,'FFE5A0'),(4.08,navy),(3.93,cream),(3.82,'FFF1C6')]):
  cyl(0,0,j*.065,r,.13,c,n=112)
 for i in range(60):
  a=i*pi/30;major=i%5==0;d=1.68 if major else 1.77
  box((d*sin(a),d*cos(a),.487),(.082 if major else .031,.32 if major else .115,.058),navy if major else cocoa,r=.014,rot=(0,0,-a))
  if major:ball(1.34*sin(a),1.34*cos(a),.5,.1,.1,.08,brass)
 cyl(0,0,.51,.38,.11,brass)
if mode in ['slice','buildings']:
 for i in range(4):
  for lit in [False,True]:
   home(i,lit);render(('Lights/lit' if lit else 'Village/cottage')+str(i+1),256,yaw=[-25,16,34,-12][i])
if mode=='slice':
 pine();render('Village/pine',180)
 for past in (False,True):
  santa(past);render('Flight/'+('past' if past else 'sleigh'),384,19,0,1.04,10)
 for heli in (False,True):aircraft(heli);render('Flight/'+('heli' if heli else 'plane'),180,15,0)
 dial();render('Time/watchface',840,0,0,1.004,12)
if mode in ['slice','sites','cities','hero','icon']:
 exec((Path(__file__).parent/'town.py').read_text())
if mode=='stable':
 for old in [False,True]:
  fur=ice if old else '9E5A35'; tan=snow if old else 'E8B978'
  ball(0,0,.48,1.56,.73,.75,fur);ball(-.72,0,.64,.32,.32,.32,cream)
  for x in [-.48,.46]:
   for side in [-1,1]:
    line((x,side*.22,.52),(x+.23*(1 if x>0 else -1),.37*side,-.04),.15,fur)
  ball(.61,0,.82,.52,.59,.83,fur)
  ball(.94,0,1.06,.88,.68,.65,fur);ball(1.28,0,1.1,.4,.43,.32,red if False else berry)
  for side in [-1,1]:
   ball(1,side*.21,1.31,.115,.115,.11,navy)
   line((.78,side*.14,1.24),(.25,side*.64,1.53),.092,tan)
   for k in range(3):
    line((.68-k*.15,side*(.24+.13*k),1.31+.085*k),(.69-k*.12,side*(.53+.13*k),1.49+.085*k),.07,tan)
  render('Flight/'+('frostDeer' if old else 'deer'),160,15,0)
 for kind in ['jet','float']:
  if kind=='jet':
   solid((0,0,.55),(.87,.91,3.36),teal,'cone',.06,rot=(0,pi/2,0),top=.13)
   for side in (1,-1):
    box((-.28,.77*side,.43),(.63,1.98,.21),berry,rot=(0,0,side*.6))
    box((-1.24,.35*side,.7),(.52,.13,.52),brass)
   ball(.41,0,.8,.91,.46,.46,cream)
  else:
   aircraft()
   for side in [-1,1]:
    ball(.2,side*.79,.16,3.1,.39,.32,cream)
  render('Flight/'+kind,180,19,0)
 box((0,0,.42),(1.09,1.07,.83),berry,r=.12)
 box((0,0,.81),(1.2,1.19,.23),wine)
 for k in range(2):
  box((0,0,.72),(.18 if k else 1.23,1.23 if k else .18,.47),glow)
  ball(-.21 if k else .21,0,1.01,.49,.26,.25,brass)
 render('Flight/parcel',140,31,-23)
 for i in range(2):
  m='B96041' if i else 'DBAB73';box((0,0,.72),(2.4,1.83,1.41),m,r=.2)
  for side in [-1,1]:
   box((0,side*.87,1.48),(2.48,.15,.25),cream)
   box((side*1.15,0,1.48),(.15,1.81,.25),cream)
   for j in range(2):box((side*(.43+j*.43),-.93,.79),(.27,.12,.45),amber if i else navy)
  box((0,0,1.72),(.54,.54,.54),wine);box((0,0,2),(.62,.62,.1),cream)
  group(0,(0,0,0),pitch=rad(-16));render('Village/'+('sunlit' if i else 'adobe'),256,21,-19)
