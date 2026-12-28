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
  cyl(x,y,h+capH*.5,w*1.41,capH,cap,.02,10 if round else 4)
  ball(x,y,h+capH,.12,.12,.17,brass)
 else:
  for j in range(3):box((x+(j-1)*w*.37,y-.4,h+.15),(w*.22,.25,.36),c)
 if round:
  for j in [-1,0,1]:
   box((x+j*w*.29,y-w*(.49-abs(j)*.09),h*.79),(.105,.07,.37),amber)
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
 elif n in (7,8,11,14,18,19):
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
   for x in ([-1.53,0,1.53] if n==11 else [-1.38,1.38] if n==7 else [.56]):
    turret(x,0,2.54,.87,stone,teal if n==7 else wine,1.05,n==18)
   if n==7:
    box((0,0,2.26),(2.48,.52,.35),cream)
    for side in [-1,1]:line((side*1.41,0,2.37),(side*2.5,0,.59),.115,teal)
   if n==18:box((0,0,1),(5.12,1,.19),wine)
 elif n in (10,26):
  c='CB8145' if n==10 else 'E64532'
  for k in range(4):
   x=1 if k%2 else -1;y=1 if k<2 else -1
   a=(1.25*x,1.25*y,0)
   for j,(d,h) in enumerate([(.57,1.73),(.27,3.3),(.05,5.8)]):
    pt=(d*x,d*y,h);line(a,pt,.22 if j==0 else .14,c if n==10 or j!=1 else cream);a=pt
    box((0,0,h),(d*2+.32,d*2+.32,.17),c if j!=1 else glow)
   line((1.25*x,1.25*y,0),(-.57*x,.57*y,1.73),.08,c)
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
   turret(x,0,3.08+sin(j+.5)*.52,.64 if n==21 else .97,stone,stone if n==21 else fir,2.4 if n!=15 else 1.48,n==21)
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
 city(number); group(0,(0,0,0),pitch=rad(-34))
 render(f'Towns/city{number:02d}a',320,21,(-16 if number%2 else 17),1.08,5)
