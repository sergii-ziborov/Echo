# Executed from winter.py after setting the common camera, light and materials.
def span(kind=0):
 # Jätkänkynttilä has a pair of illuminated log-shaped piers. Brooklyn
 # Bridge has twin stone archways and a continuous sagging suspension cable.
 copper,steel,sandstone='A65432','32435D','B17D59'
 box((0,0,.19),(5.12,1.08,.24),steel)
 box((0,0,.31),(5.12,1.1,.08),'76859A')
 for i in range(12):
  box((-2.29+i*.415,0,.36),(.19,.035,.02),cream)
 for side in (-1,1):
  y=.52*side
  for z,w,m in [(.12,.14,copper),(.22,.075,brass),(.345,.11,snow),(.55,.07,snow)]:
   box((0,y,z),(5.14,.09,w),m)
  for j in range(27):
   x=(j-13)*.19
   box((x,y,.44),(.036,.065,.18),steel)
   if j%4==1:
    cyl(x,y,.55,.053,.4,steel)
    ball(x,y,.76,.105,.105,.155,glow)
    cyl(x,y,.848,.15,.075,steel,.2)
  if not kind:
   box((-.38,y,.29),(.57,.42,.54),steel)
   box((-.38,y,.57),(.62,.45,.08),snow)
   for i in (-1,1):
    x=-.38+i*.114
    cyl(x,y,1.93,.201,2.84,copper,n=12)
    for j in range(8):
     cyl(x,y,.78+j*.337,.219,.035,brass if j%2==0 else wine,n=12)
    cyl(x,y,3.46,.179,.427,amber)
    cyl(x,y,3.72,.211,.11,snow)
    for dx in [-.061,.061]: line((x+dx,y-.078,3.26),(x+dx,y-.078,3.7),.018,copper)
   for i in range(7):
    line((-.27,y,3.15-i*.23),(2.41-i*.34,y,.38),.047,cream)
    if i<4:line((-.47,y,3.18-i*.31),(-2.43+i*.41,y,.38),.04,'F5CB88')
  else:
   for x in (-1.2,1.2):
    for y0 in (-.56,0,.56):
     box((x,y0,1.17),(.54,.22,2.28),sandstone)
     for k in range(6):
      box((x,y0,.66+.278*k),(.57,.245,.069),'DAAC81')
     for dy in (-1,1):
      line((x,y0,1.65),(x,y0+.26*dy,2.06),.19,sandstone)
    for z,w,m in [(2.21,.29,sandstone),(2.38,.09,cream),(2.48,.105,snow)]:
     box((x,0,z),(.665,1.44,w),m)
    if side<0:
     for k in range(3): box((x+.16*(k-1),-.701,1.72),(.085,.065,.41),amber if k!=1 else navy)
     box((x,-.7,1.038),(.38,.08,.51),steel)
     ball(x,-.7,1.278,.38,.08,.34,steel)
   for i in range(-12,13):
    x=i*.204
    def cable(a):
     return 1.08+1.39*(a/1.20)**2 if abs(a)<1.2 else 2.47-(abs(a)-1.2)*1.52
    if i<12:line((x,y,cable(x)),(x+.204,y,cable(x+.204)),.057,'F2B659')
    line((x,y,.38),(x,y,cable(x)),.026,'FFDB99')
    if i%2==0:ball(x,y,cable(x),.067,.071,.068,glow)

def rova(n):
 if n==0:span()
 if n==1:
  for side in [-1,1]:
   x=side*1.08
   box((x,.37,.52),(1.05,2.24,1.04),'A3553F')
   for z,h,m in [(.12,.22,'744239'),(.36,.09,cream),(.94,.135,'783F39'),(1.055,.14,snow)]:
    box((x,.37,z),(1.16,2.34,h),m)
   for j in (-1,0,1):
    box((x+j*.3,-.77,.62),(.214,.07,.405),navy)
    box((x+j*.3,-.82,.66),(.135,.037,.27),amber)
   for j in range(5):box((side*1.61,-.48+j*.41,.66),(.04,.27,.39),glow if j%2 else navy)
   for k in range(7):
    p=side*.34
    box((p,-1.66+k*.54,.98),(.935,.53,.12),'6DB9D4' if k%2 else '467B9E',rot=(0,side*.77,0))
    box((p,-1.89+k*.54,1.038),(.961,.065,.11),snow,rot=(0,side*.77,0))
   line((0,-1.99,1.356),(0,1.92,1.356),.10,snow)
   box((0,0,.39),(1.23,3.88,.73),'2A5A72')
   for j in (-1,0,1):box((j*.34,-1.955,.4),(.266,.05,.5),glow)
   pine(side*1.23,-1.16,.73)
 if n==2:
  for x in [-1.5,1.5]:pine(x,.32,1.42)
  for x in [-1,1]:
   cyl(x,0,1.28,.22,2.56,berry)
   for j in range(5):cyl(x,0,.36+j*.42,.24,.22,cream)
   cyl(x,0,2.56,.417,.16,brass)
   ball(x,0,2.79,.32,.29,.41,glow)
   cyl(x,0,3.05,.5,.2,snow,.05)
  box((0,0,2.13),(2.33,.3,.67),berry)
  box((0,-.015,2.485),(2.42,.41,.13),snow)
  for x in [-.68,.68]:ball(x,-.16,2.13,.235,.18,.235,glow)
  for i in range(4):
   a=i*pi/4
   line((-.291*cos(a),-.18,2.13-.291*sin(a)),(.291*cos(a),-.18,2.13+.291*sin(a)),.05,cream)
  for i in range(-5,6):
   x=i*.18; ball(x,-.065,1.47+.26*x*x,.185,.18,.18,fir)
   if i%2:ball(x,-.155,1.44+.26*x*x,.095,.092,.12,glow)
  box((0,0,.04),(3.1,.33,.08),brass)

def liberty():
 jade,lit,shade='57A893','91D3B7','206458'
 for z,d,h,m in [(0,2.36,.22,navy),(.15,2.31,.13,snow),(.33,2.04,.36,'A06E54'),(.52,2.13,.096,cream),
                 (.86,1.77,.61,'C89868'),(1.18,1.96,.15,'956441'),(1.28,2.03,.10,snow),(1.42,1.45,.19,'9C734E')]:
  box((0,0,z),(d,d*.87,h),m)
 for side in [-1,1]:
  for i in range(-2,3):
   for x,y in [(i*.298,-.782),(side*.902,i*.245)]:
    box((x,y,.85),(.139,.08,.342) if y<-.72 else (.058,.142,.34),navy)
    box((x,y,.92),(.086,.104,.149) if y<-.72 else (.09,.096,.146),glow)
 cyl(0,0,2.56,1.36,2.19,jade,.55,24)
 ball(-.03,0,3.39,1.08,.946,.891,jade)
 for i in range(13):
  a=-pi/2+i*pi/12
  line((.625*sin(a),-.607*cos(a),1.51),(.306*sin(a)-.057,-.365*cos(a),3.22),.115,lit if i%3==0 else jade)
 for i in range(5):
  z=2.42+i*.19
  line((-.48,-.32,z+.47),(.52,-.25,z-.05),.145,shade)
  line((-.48,-.37,z+.56),(.52,-.32,z+.02),.105,lit)
 # A sculpted face, the seven rays, and a pierced diadem.
 ball(0,0,4.13,.873,.83,1.003,shade)
 ball(-.015,-.241,4.08,.715,.672,.87,'82BDA4')
 for sign in (-1,1):
  ball(sign*.17,-.54,4.11,.094,.08,.112,navy)
  line((sign*.07,-.57,4.213),(sign*.30,-.513,4.204),.053,lit)
  for k in range(3):ball(sign*(.306+.035*k),-.157,4.26-.205*k,.203,.48,.371,jade)
 ball(0,-.58,4.032,.131,.143,.168,lit)
 line((-.097,-.539,3.889),(.097,-.539,3.889),.043,shade)
 cyl(0,-.085,4.403,1.007,.213,jade,1.125)
 cyl(0,-.085,4.337,1.146,.055,lit)
 for i in range(-4,5):
  a=i*.315
  ball(.532*sin(a),-.08-.533*cos(a),4.429,.086,.084,.135,shade)
 for i in range(-3,4):
  a=i*.496
  o=cyl(.759*sin(a),-.083,4.37+.683*cos(a),.207,.718,lit,.04,7)
  o.rotation_euler.y=a
 # Torch arm, gathered sleeve, tablet and a raised gold flame.
 line((-.31,-.024,3.33),(-.81,-.038,4.16),.437,jade)
 line((-.76,-.038,4.02),(-.945,-.095,5.045),.262,lit)
 ball(-.945,-.117,5.046,.354,.313,.33,jade)
 cyl(-.95,-.112,5.135,.21,.853,'805330')
 cyl(-.95,-.112,5.422,.27,.348,brass,1.89)
 cyl(-.95,-.112,5.597,.606,.099,brass)
 ball(-.96,-.12,5.878,.394,.39,.544,amber)
 fire=cyl(-.887,-.117,6.091,.325,.455,glow,.02)
 fire.rotation_euler.y=.322
 line((.3,-.022,3.46),(.678,-.14,2.87),.364,jade)
 box((.54,-.422,3.09),(.62,.245,.906),shade,rot=(0,-.23,.08))
 for i in range(3):box((.566-i*.03,-.551,3.20-i*.117),(.335,.041,.04),lit,rot=(0,-.23,0))
 ball(.642,-.546,2.895,.273,.236,.308,lit)

def ny(n):
 if n==0:liberty()
 if n==1:span(1)
 if n==2:
  for z,d,h in [(.42,2.05,.84),(1.24,1.59,.98),(2.67,1.14,2.1),(3.96,.86,.61),(4.5,.57,.51)]:
   box((0,0,z),(d,d,h),'8694A8')
   for k,m in [(-.5,'6E7387'),(.48,cream),(.55,snow)]:
    box((0,0,z+h*k),(d+.097,d+.097,.098),m)
   for j in range(5):
    for side in (-1,1):
     a=d*(j-2)/5.79
     box((a,side*d*.5,z),(.117,.069,h*.8),navy)
     box((side*d*.5,a,z),(.069,.117,h*.8),navy)
     for i in range(max(1,int(h*3.4))):
      rise=z-h*.32+(i+.5)*h*.64/max(1,int(h*3.4))
      if (i+j)%3:
       box((a,side*(d*.5+.036),rise),(.073,.04,.115),glow)
       box((side*(d*.5+.036),a,rise),(.04,.073,.115),amber)
  for z,d,c in [(4.11,.875,berry),(4.31,.77,snow),(4.59,.628,'397DE6')]:
   box((0,0,z),(d,d,.124),c)
  cyl(0,0,5.043,.275,.652,cream,.6)
  cyl(0,0,5.51,.11,.627,'7A8DAC')
  ball(0,0,5.86,.154,.154,.173,glow)
 if n==3:
  box((0,0,.1),(2.6,4.36,.2),'47786D')
  box((0,0,.196),(2.41,4.14,.029),'A9CDCA')
  for i in range(2):
   ball((i-.5)*.68,i*1.64-.72,.235,1.32,1.41,.13,'49AACD')
   ball((i-.5)*.68,i*1.64-.72,.254,1.16,1.23,.112,'89D2E8')
  for j in range(5):
   for x in [-1,1]:
    pine(x,j*.82-1.6,.52)
    ball(x*.836,-1.934+j*.82,.344,.141,.129,.139,glow)
  for j in range(10):
   y=-1.99+j*.44
   line((.54*sin(y*2),y,.26),(.54*sin((y+.44)*2),y+.44,.26),.092,cream)

if mode in ('sites','slice'):
 for num,fn,where in [(1,rova,'Rovaniemi'),(29,ny,'NewYork')]:
  for i,c in enumerate('abc' if num==1 else 'abcd'):
   fn(i)
   if (num == 1 and i == 0) or (num == 29 and i == 1):
    angle = -9 if num == 1 else 14
    mat = Matrix.Rotation(rad(angle),3,'Z') @ Matrix.Rotation(rad(57),3,'X')
    b.context.view_layer.update()
    points = [mat.inverted() @ (o.matrix_world @ v.co) for o in parts for v in o.data.vertices]
    limits = [(min(v[j] for v in points),max(v[j] for v in points)) for j in range(2)]
    width = max(high-low for low,high in limits) * 1.09
    deck = mat.inverted() @ Vector((0,0,.36))
    print('Deck',num,(sum(limits[1])*.5-deck.y)/width,-math.tan(rad(angle))*cos(rad(57)))
   render(f'{where}/city{num:02d}{c}',480,19 if i==3 else 57,[-9,14,-14,11][i],1.09,16)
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
