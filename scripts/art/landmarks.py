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

def city(n):
 stone=['C39077','D9BD99','B5866E','AE9E92','E1B481'][n%5]
 if n in (3,4,5,17):
  for j in range(5):
   x=(j-2)*.97;h=[1.75,2.32,2.02,1.73,2.18][(j+n)%5]
   arcade(x,0,.925,h,[wine,'E79E52','54949B',berry,'B97952'][(n+j)%5],brass if n==17 and j==2 else '693F37',3)
   if n!=17:
    for k in range(2):box((x+(.225 if k else -.225),0,h+.23),(.75,1.13,.16),wine if n==5 else navy,rot=(0,.79 if k else -.79,0))
  if n==4:
   for x in [-1.18,.8]:
    ball(x,-1.43,.15,1.7,.7,.46,cocoa);line((x,-1.4,.3),(x,-1.4,2),.055,cream)
    box((x+.24,-1.4,1.15),(.43,.08,1.19),snow,rot=(0,-.2,0))
 elif n==11:
  ponts_couverts()
 elif n in (7,8,14,18,19):
  box((0,0,.41),(5,.86,.33),stone)
  if n==8:
   for side in [-1,1]:
    for y in [-.41,.41]:
     line((side*.85,y,.51),(side*.85,y,2.21),.15,cream)
     line((side*.12,y,2.03),(side*1.68,y,2.25),.17,cream)
     line((side*.12,y,2.03),(side*.12,y,.5),.05,brass)
  elif n==19:
   for j in range(-5,6):
    z=1.2-abs(j)*.135
    arcade(.42*j,0,.44,z,cream,wine,1)
   ball(0,-.54,.05,2.34,.12,1.08,'376A88')
   turret(1.56,.3,3.6,.65,'AE5440',spruce,1.11)
  else:
   for x in ([-1.38,1.38] if n==7 else [.56]):
    turret(x,0,2.54,.87,stone,teal if n==7 else wine,1.05,n==18)
   if n==7:
    box((0,0,2.26),(2.48,.52,.35),cream)
    for side in [-1,1]:line((side*1.41,0,2.37),(side*2.5,0,.59),.115,teal)
   if n==18:box((0,0,1),(5.12,1,.19),wine)
 elif n in (10,26):
  c='CB8145' if n==10 else 'E64532'
  tiers=[(1.25,0),(.57,1.73),(.27,3.3),(.05,5.8)]
  for k in range(4):
   x=1 if k%2 else -1;y=1 if k<2 else -1
   a=(1.25*x,1.25*y,0)
   for j,(d,h) in enumerate(tiers[1:]):
    pt=(d*x,d*y,h);line(a,pt,.22 if j==0 else .14,c if n==10 or j!=1 else cream);a=pt
  for j,(d,h) in enumerate(tiers[1:]):
   box((0,0,h),(d*2+.32,d*2+.32,.17),c if j!=1 else glow)
   base,z=tiers[j]
   for side in [-1,1]:
    for axis in [0,1]:
     def face(u,t):
      r=base+(d-base)*t
      x,y=u*r,side*r
      return (x,y,z+(h-z)*t) if axis==0 else (y,x,z+(h-z)*t)
     if j==0:
      for i in range(10):
       u=i*.2-1
       line(face(u,.68*(1-u*u)),face(u+.2,.68*(1-(u+.2)**2)),.10,c)
     else:
      for i in range(3):
       for sign in [-1,1]:line(face(sign,i/3),face(-sign,(i+1)/3),.055,brass if n==10 else cream)
  cyl(0,0,6.14,.094,.78,cream)
 elif n==20:
  for j in range(26):
   a=j*pi/13;h=1.42+.59*cos(a)
   for k in range(3):
    box((2*cos(a),1.52*sin(a),h*(k+1)/3),(.31,.52,.14),stone,rot=(0,0,a))
   box((2*cos(a),1.52*sin(a),h/2),(.32,.18,h),stone,rot=(0,0,a))
 elif n==25:
  for j in range(5):
   z=j*.87;w=2.98-j*.29
   arcade(0,0,w*.56,z+.52,wine,cream,1)
  for j in range(5):
   w=2.98-j*.29;z=j*.87
   box((0,0,z+.52),(w,w,.14),navy)
   cyl(0,0,z+.79,w*1.26,.63,fir,.39,4)
   for side in [-1,1]:ball(side*w*.48,-w*.48,z+.59,.12,.13,.23,brass)
  cyl(0,0,4.94,.14,1.24,brass)
 elif n==27:
  for j in range(4):
   x=j*.7-1.35;arcade(x,.62,.62,2.7+sin(j),teal,ice,4)
   line((x,-.04,0),(x,-.04,2.1),.08,cream)
   cyl(x,-.26,.81,.89,1.91,snow,.02,5)
 elif n==30:
  for j in range(3):
   x=(j-1)*1.74;arcade(x,0,1.76,1.29+.38*(j==1),'C37C54','E5AB75',1)
  box((0,-.84,.89),(5.45,1,.14),cocoa)
  for j in range(12):
   x=-2.55+j*.46;cyl(x,-1.16,.48,.09,.96,cocoa)
   box((x,-.29,1.49+.36*(abs(x)<.85)),(.18,.18,.24),glow)
 elif n in [12,15,21]:
  arcade(0,0,2.6,1.95,stone,teal)
  for j in range(4 if n==21 else 2):
   x= (j-1.5)*.75 if n==21 else 1.02*(j*2-1)
   # Offset the towers from the nave so the windows do not share a facade.
   turret(x,0 if n==21 else -.33,3.08+sin(j+.5)*.52,.64 if n==21 else .97,stone,stone if n==21 else fir,2.4 if n!=15 else 1.48,n==21)
  if n==15:
   for k in range(10):box((k*.23-1.04,-.25,2.35),(.23,1,.15),brass if k%2 else spruce,rot=(.75,0,0))
 elif n==23:
  turret(0,0,3.15,1.55,stone,teal,1.51,True)
  for j in range(8):ball(.82*cos(j*pi/4),.82*sin(j*pi/4),2.3,.32,.32,.23,cream)
 else:
  arcade(0,0,3.3,1.53,stone,snow if n in [2,6,28] else cocoa)
  h=3.1 if n in [2,9,13,28] else 2.61
  for j,x in enumerate([-1.46,.15,1.46]):
   roof={2:fir,6:'705654',9:navy,13:wine,16:cream,22:cream,24:stone,28:spruce}[n]
   turret(x,.14,h if j==1 else 1.74+.5*(n%2),.81 if j!=1 else 1.12,stone,roof,0 if n in [6,16,22,24] else (2.04 if j==1 and n==2 else 1.09),n in [2,13,28] and j!=1)
  if n==9:ball(.15,-.44,2.42,.61,.09,.61,glow)
  if n in [22,24]:
   for j in [-1,1]:turret(j*1.51,-.58,2.24,.52,cream,stone,.48,True)
for number in range(2,31):
 if number==29:continue
 if os.getenv('SANTA_CITY') and number!=int(os.environ['SANTA_CITY']):continue
 city(number)
 # Keep towers on world Z. Orbit the camera around them, never a tilted
 # building around the camera: screen-space vertical must remain vertical.
 yaw={7:5,10:23,11:0,14:6,18:6,19:-7,26:23}.get(number, -14 if number%2 else 14)
 render(f'Towns/city{number:02d}a',384 if number==11 else 320,55,yaw,1.08,12 if number==11 else 7)
