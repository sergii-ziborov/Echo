"""Additional one-off miniatures, lit and projected by the common Blender rig."""
def arcade(x,y,w,h,wall,roof,levels=2):
 box((x,y,h/2),(w,.98,h),wall)
 box((x,y,h),(w+.14,1.14,.14),roof)
 for k in range(levels):
  for j in range(max(1,int(w*2.4))):
   a=x-w/2+(j+.5)*w/int(w*2.4)
   box((a,y-.51,h*(k+.52)/levels),(.18,.06,h*.57/levels),navy if (j+k)%3 else amber)
def turret(x,y,h,w,c,cap,capH,round=False):
 if round:
  cyl(x,y,h/2,w,h,c,n=12)
  cyl(x,y,h,w*1.14,.24,cream,n=12)
 else:arcade(x,y,w,h,c,c,3)
 if capH:
  if round:
   cyl(x,y,h+capH*.5,w*1.41,capH,cap,.02,10)
  else:
   # The square cap must cover all four corners of the rectangular cornice.
   roof=cyl(x,y,h+capH*.5,(w+.22)*2**.5,capH,cap,.02,4)
   roof.rotation_euler.z=pi/4
   roof.scale.y=1.22/(w+.22)
  ball(x,y,h+capH,.12,.12,.17,brass)
 else:
  for j in range(3):box((x+(j-1)*w*.37,y-.4,h+.15),(w*.22,.25,.36),c)
 if round:
  for j in [-1,0,1]:
   box((x+j*w*.29,y-w*(.49-abs(j)*.09),h*.79),(.105,.07,.37),amber)

def ponts_couverts():
 # Two open waterways, with the centre guard tower directly over the map pin.
 sandstone,quoin,brick,slate='C48162','F0B87F','9F4532','343247'
 def arch_block(section,front,back,colour):
  # Extruded stone segments leave the canal and passing boats visible below.
  mesh=b.data.meshes.new('Ponts Couverts')
  vertices=[(x,y,z) for y in (front,back) for x,z in section]
  faces=[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)]
  mesh.from_pydata(vertices,[],faces)
  mesh.materials.append(paint(colour))
  parts.append(obj(mesh,(0,0,0)))
 for x in (-1,1):
  for j in range(9):
   a,beta=pi*(1-j/9),pi*(1-(j+1)/9)
   def arc(t,r):return x+r*cos(t),.07+r*.92*sin(t)
   arch_block([arc(a,.52),arc(beta,.52),(x+.52*cos(beta),.75),(x+.52*cos(a),.75)],-.32,.32,sandstone)
   arch_block([arc(a,.52),arc(beta,.52),arc(beta,.68),arc(a,.68)],-.36,-.31,cream if j==4 else (quoin if j%2 else 'DB9466'))
 box((0,0,.76),(5.44,.69,.16),brick)
 box((0,0,.86),(5.44,.72,.09),snow)
 for y in (-.32,.32):
  box((0,y,.95),(5.44,.09,.16),cocoa)
  box((0,y,1.035),(5.44,.12,.06),snow)
  for x in (-1,1):
   for j in (-1,0,1):
    dx=x+j*.31
    box((dx,y,1.04),(.075,.075,.34),slate)
    box((dx,y,1.22),(.102,.102,.14),glow)
    box((dx,y,1.31),(.15,.15,.055),slate)
 for x in (-2,0,2):
  middle=x==0
  w=.94 if middle else .78
  h=3.21 if middle else 2.53
  # Broad waterline, stepped plinth and a snow-capped triangular cutwater.
  box((x,0,.14),(w+.15,1.06,.28),slate)
  box((x,0,.4),(w+.09,.96,.38),sandstone)
  box((x,0,.59),(w+.14,1,.12),quoin)
  for z,d,m in [(.30,.57,brick),(.58,.60,snow)]:
   cyl(x,-.35,z,d,.56 if z<.5 else .08,m,n=4)
  box((x,0,(h+.61)/2),(w,.81,h-.61),sandstone,r=.038)
  for side in (-1,1):
   box((x+side*(w/2-.042),-.4,(h+.66)/2),(.085,.072,h-.66),quoin)
   for j in range(4):
    box((x+side*(w/2-.082),-.43,.84+j*.48),(.15,.048,.10),'DE966A')
  # Recessed portal and paired warm lancets below the eaves.
  for y,d,m in [(-.427,.34,quoin),(-.464,.25,slate),(-.493,.17,cocoa)]:
   box((x,y,.91),(d,.06,.52),m)
   ball(x,y,1.15,d,.06,d,m)
  for row in range(2 if middle else 1):
   z=h-.43-row*.76
   for side in (-1,1):
    dx=x+side*w*.19
    box((dx,-.427,z),(.208,.08,.406),slate)
    box((dx,-.476,z),(.115,.04,.31),amber if row or side*x<=0 else glow)
    box((dx,-.49,z+.033),(.142,.026,.029),cocoa)
    box((dx,-.463,z-.213),(.236,.145,.062),snow)
  box((x,0,h-.083),(w+.096,.93,.117),brick)
  box((x,0,h+.008),(w+.203,1.02,.105),slate)
  # A true square hip roof. The upper layer of snow follows the same slope.
  height=1.22 if middle else .97
  for t,colour in [(0,'9B2429'),(.14,'C93731'),(.63,snow)]:
   radius=(w+.2)*(1-t)+(.14*t)
   roof=cyl(x,0,h+.052+height*(1+t)*.5+.05*t,radius*2**.5,height*(1-t),colour,.052/radius,4)
   roof.rotation_euler.z=pi/4
  for side in [-1,1]:
   eave=(w+.2)*.50
   line((x+side*eave,-eave,h+.052),(x,0,h+height+.06),.033,'E59154')
  tip=h+.052+height
  cyl(x,0,tip,.055,.24,brass)
  ball(x,0,tip+.068,.144,.144,.18,brass)

# The first city and New York use multi-piece sets in town.py.
churches = (2, 6, 9, 12, 13, 15, 16, 21, 22, 23, 24, 28)
selection = os.getenv('SANTA_CITY')
cities = [int(k) for k in selection.split(',')] if selection else range(2, 31)
if any(n in churches for n in cities):
 exec((Path(__file__).parent / 'cathedrals.py').read_text())
if any(n not in churches and n not in (1, 11, 29) for n in cities):
 exec((Path(__file__).parent / 'city_scenes.py').read_text())

def city(n):
 if n == 11: ponts_couverts()
 elif n in churches: cathedral(n)
 else: city_scene(n)

for number in cities:
 if number in (1, 29): continue
 city(number)
 # Only orbit the camera, keeping the architecture vertical.
 yaw = {7:5, 10:23, 11:0, 14:6, 18:6, 19:-7, 26:23}.get(number, -14 if number%2 else 14)
 render(f'Towns/city{number:02d}a', 480, 55, yaw, 1.08, 16)
