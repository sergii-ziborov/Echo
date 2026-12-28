# Executed from winter.py after setting the common camera, light and materials.
def span(kind=0):
 box((0,0,.15),(5,1.1,.25),cocoa)
 for j in range(18):box((-2.4+j*.28,0,.31),(.24,1.08,.135),cream if kind==0 else 'AF7851')
 for side in (-1,1):
  y=side*.51
  line((-2.46,y,.51),(2.46,y,.51),.08,brass)
  if not kind:
   cyl(-.43,y,1.85,.21,3.65,'885B40')
   cyl(-.43,y,3.68,.22,.45,glow)
   for i in range(7):line((-.43,y,3.3-i*.22),(2.36-i*.35,y,.48),.047,cream)
   line((-.43,y,3.3),(-2.4,y,.4),.073,snow)
  else:
   for x in (-1,1):
    box((x,y,1.39),(.58,.21,2.18),'B9896A')
    box((x,0,2.42),(.68,1.38,.26),cream)
    for j in range(6):
     dx=j*.23
     line((x*(1+dx),y,.47),(x*(1+dx),y,2.4-dx*1.45),.04,cream)
    line((x,y,2.42),(x*2.4,y,.48),.074,navy)
    line((x,y,2.43),(0,y,1.6),.078,navy)
def rova(n):
 if n==0:span()
 if n==1:
  for side in [-1,1]:
   box((side*1.05,.4,.29),(1.15,2.12,.57),'BD654B')
   box((side*1.05,.4,.63),(1.25,2.22,.21),snow)
   for j in range(5):
    box((side*.26,-1.42+j*.74,.66),(.82,.695,.14),'479CBF',rot=(0,side*.77,0))
    box((side*.26,-1.75+j*.74,.72),(.84,.07,.135),cream,rot=(0,side*.77,0))
  box((0,0,.29),(.99,3.67,.42),amber)
 if n==2:
  for x in [-1.5,1.5]:pine(x,.32,1.42)
  for x in [-1,1]:
   cyl(x,0,1.28,.22,2.56,berry)
   for j in range(5):cyl(x,0,.36+j*.42,.24,.22,cream)
   ball(x,0,2.57,.38,.38,.38,brass)
  box((0,0,2.13),(2.33,.3,.67),berry)
  for x in [-.68,0,.68]:ball(x,-.16,2.13,.32,.18,.32,glow)
  box((0,0,.04),(3.1,.33,.08),brass)
def ny(n):
 if n==0:
  for i in range(3):box((0,0,i*.45),(2-i*.36,1.84-i*.32,.57),'C29B78')
  jade='43A790';cyl(0,0,2.34,1.25,2.61,jade,.52,10)
  for i in range(5):line((-.48+i*.24,-.43,1.27),(.24,-.32,3.36),.14,teal)
  ball(0,0,3.97,.79,.82,.98,jade)
  for i in range(-3,4):
   a=i*pi/7;line((0,.1,4.19),(1.01*sin(a),.1,4.2+.86*cos(a)),.12,jade)
  line((-.3,0,3.42),(-.93,0,5.06),.37,jade)
  cyl(-.93,0,5.21,.28,.44,jade,2)
  ball(-.93,0,5.67,.44,.44,.71,glow)
  box((.56,-.42,3),(.58,.3,.81),fir,rot=(0,-.4,0))
 if n==1:span(1)
 if n==2:
  for z,d,h in [(.4,2,.8),(1.24,1.55,.92),(2.67,1.14,2.08),(3.96,.8,.61),(4.5,.57,.51)]:
   box((0,0,z),(d,d,h),'9BACC5')
   for j in range(4):
    for m in range(2):
     a=d*(j-1.5)/5
     box((a,-d*.5,z) if not m else (d*.5,a,z),(.08,.08,h*.77),glow if (j+m)%3==0 else navy)
  cyl(0,0,5.02,.22,.96,berry,.42);ball(0,0,5.55,.17,.17,.17,glow)
 if n==3:
  box((0,0,.1),(2.6,4.36,.2),'79AF83')
  for i in range(2):ball((i-.5)*.68,i*1.64-.72,.235,1.32,1.41,.13,'49AACD')
  for j in range(5):
   for x in [-1,1]:pine(x,j*.82-1.6,.52)
if mode in ('sites','slice'):
 for num,fn,where in [(1,rova,'Rovaniemi'),(29,ny,'NewYork')]:
  for i,c in enumerate('abc' if num==1 else 'abcd'):
   fn(i);group(0,(0,0,0),pitch=rad(-38 if i!=3 else 0));render(f'{where}/city{num:02d}{c}',288,19,[-12,23,-19,11][i])
if mode=='icon':
 santa()
 for side in [-1,1]:
  ball(.75,side*.207,1.58,.125,.126,.15,navy)
  ball(.812,side*.199,1.615,.03,.03,.03,snow)
  ball(.72,side*.23,1.68,.17,.22,.072,snow)
  ball(.83,side*.142,1.36,.22,.4,.185,snow)
 group(0,(0,0,0),1,-1.05,-.03)
 start=len(parts);dial();group(start,(0,1,.92),.57,0,1.3)
 box((0,2,1),(19,.5,19),'166589')
 for l in s.objects:
  if l.type=='LIGHT' and l.location.y<0:l.location=(3,-6,6);l.rotation_euler=(-l.location).to_track_quat('-Z','Y').to_euler()
 box((0,0,-.95),(19,19,.5),'235D78')
 # A separate icon rig, with a close portrait crop and soft studio light.
 camera.rotation_euler=(rad(78),0,rad(0))
 camera.location=Vector((0,0,1.36))+camera.rotation_euler.to_matrix()@Vector((0,0,12))
 camera.data.ortho_scale=2.37
 s.render.resolution_x=s.render.resolution_y=1024
 s.cycles.samples=20;s.render.image_settings.color_mode='RGB'
 s.render.filepath=str(root/'Echo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png')
 b.ops.render.render(write_still=True)
if mode=='hero':
 rng=random.Random(13)
 for row in range(3):
  for j in range(7):
   x=(j-3)*2.23+(row%2)*.98;y=row*1.74;z=row*.42+.35*cos(x*1.4)
   start=len(parts)
   if j%3==row:
    pine(0,0,1.65)
   else: home((j+row)%4,True)
   group(start,(x,y,z),.91+rng.random()*.17,rng.uniform(-.4,.4))
   ball(x,y,z-.36,4,3.62,1.04,'B8D4F5')
 for x in [-7,-5.9,5.8,7.2]:pine(x,-1,1.6+abs(x)/12)
 render('Time/village',1456,66,0,1.01,8)
if mode=='cities':exec((Path(__file__).parent/'landmarks.py').read_text())
