import numpy as np,json,struct,base64
from PIL import Image,ImageDraw
pi=np.pi
skin='eda780';light='ffbd95';dark='914c39';crease='663632';hair='222031';shine='484358';black='101019';gold='dfa15b';edge='ac6735';white='ffeedb';red='e7330b'
parts={};group='body'
def grid(c,p,flip=True):
 p=np.array(p,float);m,n,_=p.shape
 i=np.arange((m-1)*n).reshape(-1,n);j=np.roll(i,-1,1)
 f=np.stack([i,i+n,j,j,i+n,j+n],-1).reshape(-1,3)
 if flip:f=f[:,::-1]
 parts.setdefault((group,c),[]).append((p.reshape(-1,3),f))
def smooth(p,k=3):
 a=np.array([p[0],*p,p[-1]],float);t=np.arange(k)[:,None,None]/k
 b,c,d,e=a[:-3],a[1:-2],a[2:-1],a[3:]
 return np.vstack([(.5*(2*c+(d-b)*t+(2*b-5*c+4*d-e)*t*t+(3*c-b-3*d+e)*t**3)).transpose(1,0,2).reshape(-1,a.shape[1]),a[-1]])
def loft(col,rows,n=40):
 y,w,h,z=smooth(rows).T[:,:,None];t=np.arange(n)*2*pi/n
 grid(col,np.stack([w*np.sin(t),y+0*t,z+h*np.cos(t)],-1))
def ball(c,x,y,z,w,h,d,r=0,n=22):
 a=np.linspace(-pi/2,pi/2,n//2)[:,None];t=np.arange(n)*2*pi/n
 X=w*np.cos(a)*np.sin(t);Y=h*np.sin(a)+0*t
 grid(c,np.stack([x+X*np.cos(r)-Y*np.sin(r),y+X*np.sin(r)+Y*np.cos(r),z+d*np.cos(a)*np.cos(t)],-1))
def unit(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-10)
def tube(c,p,r,s=1,n=7):
 q=smooth([[s*x,y,z,R] for (x,y,z),R in zip(p,np.broadcast_to(r,len(p)))])
 v=unit(np.gradient(q[:,:3],axis=0));u=unit(np.cross(v,[0,0,1]))
 if abs(v[0,2])>.95:u[0]=[1,0,0]
 for i in range(1,len(v)):u[i]=unit(np.cross(np.cross(v[i],u[i-1]),v[i]))
 t=np.arange(n)[:,None]*2*pi/n
 grid(c,q[:,None,:3]+q[:,3:,None]*(u[:,None]*np.cos(t)-np.cross(v,u)[:,None]*np.sin(t)),False)
def line(c,p,r,z,s=1):tube(c,[(x,y,z) for x,y in p],r,s)
pants='19191e';rib='15141a';snow='fcfcfc';ice='dedfe3'
def form(col,rows,s=1,power=1,angle=0):
 y,x,z,w,d=smooth(rows,3).T[:,:,None];t=np.arange(32)*pi/16
 def curve(q):return np.sign(q)*abs(q)**power
 X=w*curve(np.sin(t));Z=d*curve(np.cos(t))
 grid(col,np.stack([s*(x+X*np.cos(angle)+Z*np.sin(angle)),y+0*t,z+Z*np.cos(angle)-X*np.sin(angle)],-1),s>0)
loft(pants,[(-3.21,0,0,0),(-3.06,1.08,.7,0),(-2.66,1.55,.91,0),(-2,1.49,.89,0),(-1.88,0,0,0)])
loft(rib,[(-2.43,0,0,0),(-2.4,1.58,.99,0),(-2.08,1.67,1.04,0),(-2,0,0,0)])
loft(gold,[(-2.15,0,0,0),(-2.12,1.62,1.04,0),(-1.87,1.86,1.14,0),(-1.53,1.9,1.19,0),(-.76,1.86,1.21,0),(.06,1.84,1.18,0),(.96,1.88,1.12,0),(1.54,1.78,.96,0),(1.89,1.04,.74,0),(1.9,0,0,0)])
for j in range(90):
 t=2*pi*j/90
 tube('25232a',[(w*np.sin(t),y,d*np.cos(t)) for w,y,d in [(1.59,-2.39,1),(1.7,-2.24,1.06),(1.68,-2.1,1.06)]],.013,n=6)
tube(black,[(0,-2.39,1),(0,-2.07,1.09),(0,-1.59,1.19),(0,-.7,1.21),(0,.1,1.18)],.072)
for j in range(36):
 y=-j*.066
 ball('655649',0,y,1.274-.04*(y+.75)**2-.48*max(0,-y-1.6)**2,.044,.011,.014,n=10)
for s in [-1,1]:
 def T(c,p,r):tube(c,p,r,s)
 group='arm'
 form(gold,[(-2.49,2.38,.2,0,0),(-2.37,2.39,.2,.44,.47),(-2.14,2.4,.15,.57,.57),(-1.95,2.42,.12,.55,.56),(-1.76,2.42,.09,.59,.6),(-1.16,2.42,.02,.59,.63),(-.85,2.44,-.06,.64,.65),(-.61,2.41,-.09,.57,.61),(-.41,2.4,-.08,.62,.64),(.58,2.15,0,.68,.71),(1.18,1.91,0,.64,.63),(1.54,1.61,0,.47,.46),(1.68,1.45,0,0,0)],s)
 form(rib,[(-2.79,2.38,.23,0,0),(-2.74,2.38,.23,.39,.42),(-2.39,2.39,.2,.438,.46),(-2.31,2.39,.2,0,0)],s)
 for j in range(24):
  a=j*pi/12
  T('292731',[(2.38+.415*np.sin(a),-2.73,.23+.44*np.cos(a)),(2.39+.46*np.sin(a),-2.39,.2+.48*np.cos(a))],.012)
 for j in range(3):
  y=-.54-j*.639
  T(edge,[(1.94,y-.14,.32),(2.21,y,.542+j*.055),(2.48,y+.08,.565+j*.067),(2.87,y+.32,.31)],[0,.03,.021,0])
  T('f3b973',[(1.94,y-.17,.32),(2.21,y-.07,.546+j*.055),(2.48,y+.02,.56+j*.067),(2.87,y+.32,.31)],[0,.062,.047,0])
 group='body'
 T(edge,[(.76,-1.91,1.03),(1.12,-1.14,.99),(1.46,-.57,.745)],.111)
 T(gold,[(.76,-1.91,1.07),(1.12,-1.14,1.04),(1.46,-.57,.79)],.093)
 T(black,[(.84,-1.86,1.07),(1.19,-1.12,.99),(1.49,-.61,.75)],[0,.034,0])
 ball(rib,s*1.35,-.8,.913,.065,.067,.04)
 T('f0b976',[(.1,-2.11,1.05),(.111,-1.64,1.18),(.105,-.8,1.21),(.11,.06,1.18)],.037)
 for j in range(4):
  x=.34+j*.34
  T('efa963',[(x-.13,-2.09,1.04-.18*x*x),(x,-1.88,1.153-.18*x*x),(x-.13,-1.52,1.2-.17*x*x)],[0,.057,0])
 # hands
 group='arm'
 ball(skin,2.38*s,-3.02,.246,.34,.524,.387)
 for j in range(4):
  z=.526-j*.182;y=-3.68+[.09,0,.044,.165][j]
  T(skin,[(2.5,-3.125,z),(2.54,-3.38,z),(2.45,y+.063,z+.014),(2.315,y,z+.016),(2.23,y+.09,z)],[.117,.12,.109,.089,.015])
 T(skin,[(2.34,-2.94,.39),(2.23,-3.07,.59),(2.21,-3.3,.64),(2.29,-3.4,.66)],[.16,.157,.129,.033])
 # relaxed trousers
 group='leg'
 form(pants,[(-7.59,1.04,.01,0,0),(-7.52,1.04,.01,.51,.51),(-7.25,1.05,.01,.61,.62),(-7.04,1.05,.01,.565,.55),(-6.76,1.04,0,.63,.61),(-5.65,1,0,.619,.636),(-5.23,.966,.05,.64,.66),(-5.05,.95,.08,.679,.7),(-4.84,.93,.06,.65,.673),(-3.23,.817,0,.79,.789),(-2.72,.76,0,.81,.82),(-2.24,.74,0,.67,.67),(-2.1,.74,0,0,0)],s,.89)
 for y in [-7.15,-6.86,-5.24,-4.95]:
  T('212126',[(.49,y+.19,.29),(.845,y,.606),(1.21,y-.076,.615),(1.58,y-.15,.27)],[0,.069,.043,0])
 # footwear
 group='shoe'
 form(ice,[(-8.39,1.09,.33,.609,1.084),(-8.37,1.09,.33,.698,1.155),(-8.19,1.09,.33,.717,1.174),(-8.12,1.09,.33,.668,1.11),(-8.119,1.09,.33,0,0)],s,.696,.148)
 form(snow,[(-8.19,1.09,.33,.68,1.14),(-8.03,1.09,.33,.687,1.142),(-7.888,1.09,.316,.644,1.075),(-7.74,1.075,.111,.617,.858),(-7.46,1.05,-.065,.572,.643),(-7.333,1.05,-.106,.544,.58),(-7.3,1.05,-.106,0,0)],s,.78,.148)
 for j in range(5):
  y=-7.824+.086*j;z=1.145-.121*j;x=1.1+.13*z
  T(ice,[(x-.35,y-.07,z-.09),(x,y,z),(x+.35,y-.07,z-.16)],.045)
  T(snow,[(x-.345,y-.046,z-.074),(x,y+.026,z+.01),(x+.345,y-.046,z-.149)],.034)
 T(ice,[(1.72,-8.13,.77),(1.68,-7.91,.54),(1.61,-7.61,.22),(1.51,-7.47,-.36)],.032)
group='body'
ball(black,0,1.86,0,1.19,.4,.91)
ball(dark,0,2.12,0,.81,.82,.77)
group='head'
loft(skin,[(1.94,0,0,.58),(2.02,.58,.63,.52),(2.29,.89,.86,.32),(2.7,1.12,1,.16),(3.24,1.33,1.17,.03),(3.95,1.32,1.21,0),(4.57,1.21,1.12,0),(5,0,0,0)])
ball(hair,0,3.8,-.4,1.39,1.23,1.14)
ball(skin,0,2.19,1.13,.68,.39,.45)
ball(light,0,2.24,1.32,.56,.27,.29)
ball(skin,0,2.74,1.14,.79,.42,.4)
line(crease,[(-.65,2.49),(-.39,2.58),(0,2.61),(.39,2.58),(.65,2.49)],[0,.048,.045,.048,0],1.53)
for s in [-1,1]:
 def T(c,p,r):tube(c,p,r,s)
 def L(c,p,r,z):line(c,p,r,z,s)
 group='head'
 # sculpted ear
 outline=np.array([(1.13,2.65,.24),(1.42,2.67,.31),(1.79,3.02,.18),(2.14,3.72,-.09),(1.76,3.56,.09),(1.35,3.51,.25),(1.12,3.29,.27)])
 o=smooth([*outline,outline[0]],7)[:-1];center=np.array([1.51,3.15,.22])
 for color,levels in [(skin,[(0,-.24),(.8,-.16),(1,0),(.9,.1),(.72,.12)]),('bf7356',[(.72,.12),(.59,.045),(0,.03)])]:
  grid(color,[(center+(o-center)*k+[0,0,d])*[s,1,1] for k,d in levels],s==1)
 T(skin,[(1.33,2.86,.42),(1.56,3.03,.37),(1.61,3.25,.34),(1.82,3.46,.21)],[.01,.055,.04,0])
 ball(dark,s*1.37,3.14,.355,.11,.14,.04)
 ball(skin,s*.85,3.04,.85,.46,.39,.32,s*.45)
 ball(skin,s*.77,2.54,.9,.36,.56,.32,-s*.35)
 ball(skin,s*.57,3.73,.98,.62,.34,.29,s*.24)
 # eye
 ball(crease,s*.563,3.436,1.185,.402,.201,.137,s*.16)
 ball(white,s*.56,3.44,1.21,.38,.174,.14,s*.16)
 ball('771715',s*.49,3.46,1.338,.137,.14,.037)
 ball('180e16',s*.49,3.46,1.367,.084,.093,.019)
 ball('ffffff',s*.49-.041,3.49,1.387,.025,.025,.01,n=16)
 L(skin,[(.17,3.48),(.35,3.58),(.6,3.65),(.84,3.65),(1,3.5)],[0,.119,.135,.11,0],1.282)
 L(black,[(.15,3.4),(.38,3.464),(.63,3.523),(.87,3.54),(1.08,3.48)],[0,.036,.041,.027,0],1.387)
 for j in range(2):
  T([light,dark][j],[(.16,3.39,1.33),(.37,3.26-j*.08,1.29),(.65,3.23-j*.08,1.25),(.93,3.42-j*.05,1.12)],[0,.05-j*.041,.053-j*.042,0])
 for j in range(5):
  T(hair if j!=3 else shine,[(.11,3.84,1.34),(.24,3.68+j*.024,1.395),(.53,3.79+j*.025,1.37),(.84,3.89+j*.018,1.23),(1.12,3.74,1.02)],[0,.044,.058,.043,0])
 T(crease,[(.31,3,1.56),(.61,2.87,1.39),(.77,2.61,1.26),(.71,2.29,1.27)],[0,.018,.02,0])
 T(dark,[(.85,2.88,1.24),(.96,2.65,1.21),(.89,2.38,1.21)],[0,.012,0])
 ball(skin,s*.285,2.977,1.56,.211,.116,.176)
 ball(crease,s*.294,2.922,1.671,.118,.043,.062,s*.22)
 T(white,[(.43,2.66,1.56),(.44,2.51,1.6),(.423,2.298,1.62)],[.095,.071,.003])
 for j in range(15):
  a=j/14
  T(shine if j%5==1 else hair,[(.23*a,2.89,1.63),(.12+.32*a,2.795,1.72-.11*a),(.25+.35*a,2.68,1.72-.13*a),(.42+.4*a,2.57+.034*np.sin(j),1.62-.21*a)],[.031,.083,.073,0])
 for j in range(10):
  a=j/10
  T(hair if j%3 else shine,[(1.12,4.23,.59-a),(1.34,3.88,.55-a),(1.32,3.46,.59-a),(1.21,3.06+.4*a,.65-a),(.99,2.8+.6*a,.88-a)],[.09,.119,.096,.073,0])
 group='body'
 # jacket
 T(black,[(0,.02,1.17),(0,.88,1.145),(.095,1.52,1.01),(.65,1.73,.79),(1.12,1.99,.23)],[.066,.066,.094,.14,.12])
 T(gold,[(.1,.02,1.17),(.11,.88,1.145),(.21,1.5,1.02),(.81,1.69,.75),(1.19,1.94,.18)],.047)
group='head'
loft(skin,[(2.776,0,0,1.87),(2.834,.21,.23,1.86),(2.986,.338,.369,1.837),(3.16,.267,.344,1.65),(3.49,.161,.21,1.326),(3.62,0,0,1.17)])
for j in range(2):
 for s in [-1,1]:
  tube(dark,[(0,3.98+j*.1,1.215),(.34,4.04+j*.1,1.166),(.69,4.08+j*.1,1.003),(.92,4,.86)],[.009,.013,.01,0],s)
loft(black,[(4.14,0,0,0),(4.14,1.49,1.41,0),(4.36,1.53,1.45,0),(5,1.42,1.34,0),(5.38,.96,.93,0),(5.54,.41,.42,0),(5.57,0,0,0)])
ball(hair,0,5.575,0,.131,.055,.131)
for i in range(8):
 t=(i+.5)*pi/4
 tube('262432',[(x*np.sin(t),y,z*np.cos(t)) for x,y,z in [(1.49,4.16,1.41),(1.532,4.36,1.456),(1.426,5,1.35),(.965,5.38,.935),(.41,5.54,.42),(0,5.57,0)]],.013)
a=np.linspace(-pi/2,pi/2,36)[:,None];t=np.arange(100)*2*pi/100
x=1.59*np.cos(a)*np.sin(t);z=1.22+1.079*np.cos(a)*np.cos(t)
grid(black,np.stack([x,4.29-.148*x*x+.06*np.sin(a)+0*z,z],-1))
def logo(c,p,r):tube(c,[(x,y,1.467-.31*x*x-.38*max(y-4.62,0)**1.5) for x,y in p],r)
logo(red,[(-.39,4.89),(-.39,4.6),(-.18,4.46),(.12,4.51),(.155,4.68),(-.168,4.87),(-.15,5.04),(.09,5.04),(.34,4.91)],[0,.055,.084,.093,.092,.084,.08,.105,.012])
logo('ff860a',[(-.31,5.31),(-.19,5.16),(.05,5.135),(.23,5.04),(.37,4.93)],[0,.044,.061,.052,0])
logo(red,[(-.47,5.03),(-.25,5.12),(.04,5.09)],[0,.052,.04])
ball(black,.124,5.041,1.433,.034,.027,.015)
ball(white,.13,5.05,1.448,.01,.01,.01)
group='body'
for j in range(21):ball('615047',0,.055+j*.067,1.236-.18*(j/21)**3,.045,.009,.018,n=12)
ball(black,0,1,1.21,.062,.137,.04)
group='arm'
for col,r,z in [(black,.445,.69),('a32617',.41,.729),('141522',.38,.757),('e7e2d6',.306,.794),('284974',.283,.823)]:
 ball(col,-2.262,.327,z,r,r,.062)
line(white,[(-2.526,.298),(-2.38,.44),(-2.316,.408),(-2.216,.535),(-2.026,.298)],[.01,.057,.05,.052,0],.888)
line(black,[(-2.486,.26),(-2.34,.37),(-2.238,.387),(-2.07,.23)],[0,.033,.063,0],.919)
for j in range(26):
 a=j*pi/13
 ball(white,-2.262+.344*np.cos(a),.327+.344*np.sin(a),.798,.014,.021,.012,a,n=8)
tube(edge,[(2.44,-.38,.562),(2.28,.34,.702),(2.107,1,.649)],.115)
tube(black,[(2.44,-.38,.66),(2.28,.34,.792),(2.107,1,.736)],.042)
ball(black,2.185,.748,.815,.072,.15,.044,.18)
group='body'
# chest embroidery
letters={'S':[(.83,.77),(.91,1),(.41,.97),(.14,.67),(.71,.34),(.54,.04),(.01,.02),(.12,.22)],'h':[(0,0),(.28,1),(.02,.07),(.44,.55),(.57,.48),(.47,.02),(.75,.16)],'a':[(.59,.48),(.27,.53),(.03,.24),(.08,.02),(.32,.08),(.57,.52),(.49,.02),(.76,.14)],'n':[(0,0),(.13,.54),(.03,.08),(.48,.54),(.59,.43),(.51,.02),(.76,.14)],'g':[(.59,.48),(.27,.53),(.03,.24),(.08,.02),(.32,.08),(.57,.52),(.41,-.32),(.11,-.38),(.76,.14)],'i':[(.16,.54),(.06,.02),(.34,.14)],'D':[(.02,0),(.24,.99),(.05,.81),(.45,1),(.9,.84),(.83,.31),(.49,.04),(.02,0)],'r':[(0,.02),(.16,.54),(.05,.28),(.44,.55),(.49,.33)],'o':[(.51,.49),(.24,.53),(.01,.27),(.11,.02),(.46,.13),(.51,.49),(.68,.32)],'s':[(0,.04),(.47,.12),(.18,.48),(.45,.56)]}
x=-1.582
for l in 'Shanghai Dragons':
 if l==' ':x+=.102;continue
 p=letters[l];q=[]
 for u,v in p:
  X=x+.124*(u+.19*v);q.append((X,.786+.154*v,1.158*np.sqrt(1-(X/1.879)**2)+.012))
 tube(black,q,.014,n=7)
 if l=='i':ball(black,q[0][0],.91,q[0][2],.018,.017,.018,n=8)
 x+=.124*max(u for u,v in p)
for s in [-1,1]:
 def T(c,p,r):tube(c,p,r,s)
 group='head'
 T(dark,[(.193,3.994,1.2),(.119,3.872,1.264),(.124,3.738,1.322),(.213,3.637,1.36)],[0,.009,.014,0])
 T(light,[(.146,3.98,1.2),(.08,3.851,1.25),(.087,3.759,1.3),(.148,3.659,1.333)],[0,.033,.033,0])
 T(dark,[(.92,3.47,1.22),(1.05,3.401,1.122),(1.194,3.437,.906)],[0,.012,0])
 T(crease,[(.276,3.26,1.303),(.49,3.14,1.235),(.751,3.134,1.172),(.94,3.33,1.114)],[0,.013,.008,0])
 T(dark,[(.274,3.288,1.35),(.55,3.061,1.199),(.831,2.91,1.165)],[0,.011,0])
 for x,y,z,r in [(.83,3.028,1.172,.023),(.879,3.064,1.167,.013),(.688,2.786,1.305,.016)]:
  ball('bd7658',s*x,y,z,r,r,.013,n=12)
 for j in range(7):
  a=j/7
  T('535061',[(.052+.31*a,2.889,1.71-.06*a),(.115+.32*a,2.773,1.81-.119*a),(.265+.37*a,2.654,1.798-.13*a),(.391+.4*a,2.582,1.687-.21*a)],[0,.008,.009,0])
logo('ffab10',[(-.413,4.92),(-.38,4.686),(-.251,4.523),(-.112,4.51)],[0,.024,.021,0])
logo(red,[(-.29,4.708),(-.152,4.593),(-.022,4.633),(-.05,4.71),(-.124,4.697)],[0,.04,.034,.048,.025])
logo('ff7406',[(-.347,5.19),(-.16,5.116),(.11,5.076),(.32,4.945)],[0,.042,.054,0])
logo(red,[(.04,5.018),(.128,4.926),(.221,4.867),(.285,4.88)],[.051,.045,.02,0])
group='body'
for dx,dy in [(0,0)]:
 tube(black,[(x+dx,y+dy,1.177-.155*(x+dx)**2) for x,y in [(.469,.572),(.585,.586),(.599,1.13),(.521,1.135),(.627,1.137),(1.15,1.137),(1.248,1.02),(1.223,.75),(1.12,.602),(.586,.586)]],.045)
tube(black,[(x,y,1.195-.155*x*x) for x,y in [(.787,.73),(.788,.465),(.89,.405),(1.039,.436),(1.065,.649),(.781,1.026),(.788,1.247),(.89,1.305),(1.07,1.288),(1.092,1.052)]],.055)

import io,os
out='Models/'
os.makedirs(out,exist_ok=True)
nodes=[];names=[];parents=[];joints=[]
def xyz(x):return (np.array(x)+[0,8.39,0])*.118
def bone(n,p,x):
 i=len(nodes);names.append(n);joints.append(xyz(x));parent=names.index(p) if p else -1;parents.append(parent)
 nodes.append(dict(name=n,translation=(joints[i]-(joints[parent] if p else 0)).tolist()))
 if p:nodes[parent].setdefault('children',[]).append(i)
bone('root',None,[0,-8.39,0]);bone('pelvis','root',[0,-2.61,0])
bone('spine_01','pelvis',[0,-1.84,0]);bone('spine_02','spine_01',[0,-.8,0]);bone('spine_03','spine_02',[0,.47,0]);bone('neck_01','spine_03',[0,1.77,0]);bone('head','neck_01',[0,2.25,0])
for s,l in [(-1,'r'),(1,'l')]:
 for n,p,x,y,z in [('clavicle','spine_03',.4,1.22,0),('upperarm','clavicle',1.83,1.13,0),('lowerarm','upperarm',2.4,-.78,-.07),('hand','lowerarm',2.38,-2.66,.2),('thigh','pelvis',.78,-2.67,0),('calf','thigh',.96,-5.04,.08),('foot','calf',1.045,-7.55,0),('ball','foot',1.2,-8.03,.86)]:
  bone(n+'_'+l,p if p in ['pelvis','spine_03'] else p+'_'+l,[s*x,y,z])
B=len(nodes);joints=np.array(joints)
V=[];N=[];J=[];W=[];I=[];U=[];C=[];off=0;colors=[]
for (g,c),arr in parts.items():
 if c not in colors:colors.append(c)
 k=colors.index(c)
 for v,f in arr:
  a,b,d=v[f].transpose(1,0,2);norm=np.cross(b-a,d-a);keep=np.linalg.norm(norm,axis=1)>1e-10
  f=f[keep];norm=norm[keep];u=np.zeros_like(v)
  for i in f.T:np.add.at(u,i,norm)
  u=unit(u);u[np.linalg.norm(u,axis=1)<.5]=[0,1,0]
  side='l' if v[:,0].mean()>0 else 'r'
  y=v[:,1]
  if g=='body':chain=['pelvis','spine_01','spine_02','spine_03'];levels=[-2.1,-1.56,-.52,.68]
  if g=='head':chain=['head'];levels=[0]
  if g=='arm':chain=[n+'_'+side for n in ['hand','lowerarm','lowerarm','upperarm','upperarm','clavicle']];levels=[-2.88,-2.49,-1.25,-.28,1.09,1.72]
  if g=='leg':chain=[n+'_'+side for n in ['foot','calf','calf','thigh','thigh']]+['pelvis'];levels=[-7.66,-7.13,-5.58,-4.51,-2.96,-2.23]
  if g=='shoe':chain=['foot_'+side];levels=[0]
  idx=np.interp(y,levels,range(len(chain)));lo=idx.astype(int);hi=np.minimum(lo+1,len(chain)-1);t=idx-lo;t=t*t*(3-2*t)
  ids=np.array([names.index(q) for q in chain]);z=np.zeros(len(v));t[ids[lo]==ids[hi]]=0
  J.append(np.stack([ids[lo],np.where(t>0,ids[hi],0),z,z],1));W.append(np.stack([1-t,t,z,z],1))
  V.append(xyz(v));N.append(u);I.append(f+off);off+=len(v)
  U.append(np.tile([((k%8)+.5)/8,(k//8+.5)/8],(len(v),1)))
  C.append(np.tile(np.array(list(bytes.fromhex(c)))/255,(len(v),1)))
V,N,J,W,I,U,C=map(np.vstack,[V,N,J,W,I,U,C]);J=J.astype(int)
print(V.shape,I.shape,B,len(colors),V.min(0),V.max(0))
palette=Image.new('RGB',(8,8))
for i,c in enumerate(colors):palette.putpixel((i%8,i//8),tuple(bytes.fromhex(c)))
palette=palette.resize((512,512),Image.Resampling.NEAREST);img=io.BytesIO();palette.save(img,format='PNG');palette.save(out+'T_Ember.png')
buf=bytearray();views=[];access=[]
def view(b):
 views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(b)));buf.extend(b);buf.extend(b'\0'*(-len(buf)%4));return len(views)-1
def acc(a,typ,dtype='f'):
 a=np.asarray(a,dtype=dtype)
 obj=dict(bufferView=view(a.tobytes()),componentType={'f':5126,'I':5125,'H':5123}[dtype],count=len(a),type=typ)
 if typ in ['VEC3','SCALAR']:obj.update(min=np.min(a,axis=0).reshape(-1).tolist(),max=np.max(a,axis=0).reshape(-1).tolist())
 access.append(obj);return len(access)-1
ib=np.tile(np.eye(4),(B,1,1));ib[:,3,:3]=-joints
skin=dict(name='EmberSkeleton',joints=list(range(B)),skeleton=0,inverseBindMatrices=acc(ib,'MAT4'))
nodes.append(dict(name='SK_Ember',mesh=0,skin=0))
attr=dict(POSITION=acc(V,'VEC3'),NORMAL=acc(N,'VEC3'),TEXCOORD_0=acc(U,'VEC2'),JOINTS_0=acc(J,'VEC4','H'),WEIGHTS_0=acc(W,'VEC4'))
mesh=dict(name='SK_Ember',primitives=[dict(attributes=attr,indices=acc(I.ravel(),'SCALAR','I'),material=0)])
doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0,B])],nodes=nodes,meshes=[mesh],skins=[skin],bufferViews=views,accessors=access,images=[dict(name='T_Ember',bufferView=view(img.getvalue()),mimeType='image/png')],samplers=[dict(magFilter=9728,minFilter=9728)],textures=[dict(source=0,sampler=0)],materials=[dict(name='M_Ember',doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.73))])
def save(name):
 doc['buffers']=[dict(byteLength=len(buf))]
 j=json.dumps(doc).encode();j+=b' '*(-len(j)%4)
 open(out+name+'.glb','wb').write(struct.pack('<4s4I',b'glTF',2,28+len(j)+len(buf),len(j),0x4e4f534a)+j+struct.pack('<2I',len(buf),0x004e4942)+buf)
save('SK_Ember')

def pose(mode,t):
 a=2*pi*t;run=mode=='Run';jump=mode=='Jump';idle=mode=='Idle'
 rot={};dy=.005*np.sin(a) if idle else (0 if jump else (.029 if run else .015)*np.cos(2*a))
 def q(n,x=0,y=0,z=0):
  x,y,z=np.radians([x,y,z])*.5;cx,cy,cz=np.cos([x,y,z]);sx,sy,sz=np.sin([x,y,z])
  rot[n]=[sx*cy*cz-cx*sy*sz,cx*sy*cz+sx*cy*sz,cx*cy*sz-sx*sy*cz,cx*cy*cz+sx*sy*sz]
 twist=0 if idle or jump else np.sin(a)*(9 if run else 5)
 q('spine_01',1.25*np.sin(a) if idle else (9 if run else 4),twist)
 q('head',-1 if idle else (-6 if run else -3),-twist*.88)
 for s,l in [(-1,'r'),(1,'l')]:
  u=s*np.sin(a);lift=max(0,s*np.cos(a))
  knee=(9+lift**2*37) if not run else (17+lift**2*66)
  hip=-(37 if run else 24)*u-knee*.49
  shoulder=(38 if run else 23)*u+(19 if run else 6)
  elbow=-58-12*u if run else -21-9*u
  ankle=-hip-knee+lift*16
  if run:
   # Drive the knee forward, fold the trailing leg and pump the arms.
   knee=21+87*max(0,s*np.cos(a+.48))**1.45
   hip=-46*u-.51*knee-6
   ankle=-hip-knee+24*lift+13*max(0,-u)
   shoulder=40+51*u;elbow=-86-12*u
   q('spine_01',17,12*np.sin(a));q('head',-11,-9*np.sin(a))
   dy=-.035-.044*np.cos(2*a)
  if mode in ('Ascent','Descent'):
   up=mode=='Ascent'
   stance=((t+(0 if s==1 else .5)+.5)%1-.5)*2
   swing=max(0,(abs(stance)-.5)*2)
   forward=-.375*np.clip(stance,-.5,.5)*(1-swing*swing)
   down=.575-.087-.014*np.cos(2*a)-(.41 if up else -.41)*forward-.135*swing*swing
   reach=np.clip(np.hypot(down,forward),.13,.575)
   knee=np.degrees(np.arccos((reach**2-.28**2-.296**2)/(2*.28*.296)))
   hip=-np.degrees(np.arctan2(forward,down))-knee*.515
   ankle=-hip-knee+12*swing
   shoulder=15+forward*95;elbow=-37-28*forward
   q('spine_01',13 if up else 3,5*np.sin(a));q('head',3 if up else 9,-4*np.sin(a))
   dy=-.087-.014*np.cos(2*a)
  if idle:hip=knee=ankle=0;shoulder=3+s*np.sin(a);elbow=-7
  if jump:
   w=np.sin(pi*t)**2;hip=(-44+16*s)*w;knee=(64+16*s)*w;ankle=12*w;shoulder=4+(14+27*s)*w;elbow=-9-40*w
  if mode=='Climb':
   hip=-39-24*u;knee=59+30*u;ankle=-10
   shoulder=-123+33*u;elbow=-57-26*u
  if mode=='Vault':
   b=np.sin(np.pi*t)**1.35
   f=np.sin(np.pi*min(1,t*1.35))
   q('spine_01',48*f+11*b,-17*b,-13*b)
   q('head',-29*f,15*b,9*b)
   fold=np.interp(t,[0,.15,.25,.345,.48,.65,.82,1],[0,.06,.47,1,1,.77,.24,0])
   hip=-fold*(109+8*s)-s*7*np.cos(a)
   knee=6+(105-6*s)*fold
   ankle=-13*b
   shoulder=(-97*f+26*b) if s<0 else (36*b-18*f)
   elbow=-10-(8 if s<0 else 54)*b
   dy=-.136*b+0.048*max(0,-np.sin(2*np.pi*t))
  if mode=='Roll':
   bend=np.sin(np.pi*t)**.72
   angle=360*(t*t*(3-2*t))
   q('root',0,0,0)
   q('spine_01',58*bend,8*bend,10*bend)
   q('spine_02',21*bend)
   q('neck_01',16*bend)
   q('head',26*bend,8*bend)
   hip=(-112+8*s)*bend;knee=128*bend;ankle=-17*bend
   shoulder=-59*bend-9*s*bend;elbow=-74*bend
   q('pelvis',angle,0,-13*bend)
  q('thigh_'+l,hip,0,(s*8+54)*fold if mode=='Vault' else 0);q('calf_'+l,knee);q('foot_'+l,ankle)
  q('upperarm_'+l,shoulder,0,s*(3+((39 if s>0 else 5)*b if mode=='Vault' else 0)+(18*np.sin(pi*t)**2 if jump else 0)))
  q('lowerarm_'+l,elbow)
 return rot,np.array(nodes[1]['translation'])+[0,dy,0]
def animate(mode,t,raw=False):
 r,p=pose(mode,t);m=[]
 for i,n in enumerate(names):
  x,y,z,w=r.get(n,[0,0,0,1]);A=np.eye(4);A[:3,3]=p if i==1 else nodes[i]['translation']
  K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
  A[:3,:3]+=2*(K@K+w*K)
  m.append(m[parents[i]]@A if i else A)
 D=np.array(m)@ib.transpose(0,2,1)
 if raw:return D
 M=(D[J[:,:2]]*W[:,:2,None,None]).sum(1)
 return (M[:,:3,:3]@V[:,:,None]).squeeze()+M[:,:3,3],(M[:,:3,:3]@N[:,:,None]).squeeze()
clips=[]
for name,frames in [('Idle',72),('Walk',30),('Run',20),('Jump',24),('Climb',32),('Vault',22),('Roll',27),('Ascent',24),('Descent',24)]:
 times=np.arange(frames+1)/30
 poses=[pose(name,t/frames) for t in range(frames+1)]
 if name=='Roll':
  for i,(r,p) in enumerate(poses):
   y=animate(name,i/frames)[0][:,1].min()
   p[1]-=y
 sam=[];ch=[];clock=acc(times,'SCALAR')
 for n in [*poses[0][0],'translation']:
  trans=n=='translation';n='pelvis' if trans else n;values=[p if trans else r[n] for r,p in poses]
  ch.append(dict(sampler=len(sam),target=dict(node=names.index(n),path='translation' if trans else 'rotation')))
  sam.append(dict(input=clock,output=acc(values,'VEC3' if trans else 'VEC4'),interpolation='LINEAR'))
 clip=dict(name='A_Ember_'+name,samplers=sam,channels=ch);clips.append(clip)
 doc['animations']=[clip];save('A_Ember_'+name)
doc['animations']=clips;save('Ember_Animated')
assert np.allclose(W.sum(1),1) and J.max()<B and I.max()<len(V)
def animate(mode,t,raw=False):
 r,p=pose(mode,t);m=[]
 for i,n in enumerate(names):
  x,y,z,w=r.get(n,[0,0,0,1]);A=np.eye(4);A[:3,3]=p if i==1 else nodes[i]['translation']
  K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
  A[:3,:3]+=2*(K@K+w*K)
  m.append(m[parents[i]]@A if i else A)
 D=np.array(m)@ib.transpose(0,2,1)
 if raw:return D
 M=(D[J[:,:2]]*W[:,:2,None,None]).sum(1)
 return (M[:,:3,:3]@V[:,:,None]).squeeze()+M[:,:3,3],(M[:,:3,:3]@N[:,:,None]).squeeze()

from pathlib import Path
root=Path('EmberDemo')
path=root/'Content/EmberData/body.bin';path.parent.mkdir(exist_ok=True,parents=True)
R=np.array([[0,0,1],[-1,0,0],[0,1,0]])
S=np.eye(4);S[:3,:3]=R*100
with path.open('wb') as stream:
 stream.write(struct.pack('<ii',len(V),I.size))
 for p,n,c,j,w in zip(V@R.T*100,N@R.T,np.rint(C*255).astype(int),J,W):
  stream.write(struct.pack('<6f4BHHf',*p,*n,*c,255,*j[:2],w[1]))
 stream.write(I.astype('<i4').tobytes())
 for mode,k in [('Idle',72),('Walk',30),('Run',20),('Jump',24),('Climb',32),('Vault',22),('Roll',27),('Ascent',24),('Descent',24)]:
  for i in range(k+1):
   D=animate(mode,i/k,True)
   if mode=="Roll":D[:,1,3]-=animate(mode,i/k)[0][:,1].min()
   A=S@D@np.linalg.inv(S)
   stream.write(A[:,:3].astype('<f4').tobytes())
assert path.stat().st_size==8+52540*36+265269*4+284*23*48
print(path.stat().st_size)

