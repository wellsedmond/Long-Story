import numpy as np,json,struct
from PIL import Image
pi=np.pi
from pathlib import Path
import io,os
out='Models/'
os.makedirs(out,exist_ok=True)
# Blender's Long.glb uses tightly packed accessors and one shared atlas.
b=Path('References/Long.glb').read_bytes()
l=struct.unpack_from('<I',b,12)[0]
g=json.loads(b[20:20+l])
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(b,{5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],count=a['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']],offset=l+28+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
s=g['skins'][0]
pos=np.linalg.inv(acc(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))[:,:3,3]
source=[g['nodes'][i]['name'] for i in s['joints']]
names=source
B=len(names)
assert B==52 and names[26]=='upperarm_r' and names[48]=='thigh_r'
scale=1.69/2.2312
from gloves import fit, grip
joints=fit(pos,np.arange(B),names,pos)*scale
nodes=[dict(name=n) for n in names]
parents=[-1]*B
for i,index in enumerate(s['joints']):
 for child in g['nodes'][index].get('children',[]):
  j=s['joints'].index(child)
  parents[j]=i
  nodes[i].setdefault('children',[]).append(j)
for i,node in enumerate(nodes):
 assert parents[i]<i
 node['translation']=(joints[i]-joints[parents[i]] if i else joints[i]).tolist()

V=[];N=[];J=[];W=[];I=[];U=[];off=0
for mesh in g['meshes']:
 for primitive in mesh['primitives']:
  attr={k:acc(v) for k,v in primitive['attributes'].items()}
  faces=acc(primitive['indices']).astype(int).reshape(-1,3)
  if mesh['name']=='Gloves':
   attr['POSITION']=fit(attr['POSITION'],attr['JOINTS_0'][:,0],names,pos)
  if mesh['name']=='Jersey':
   from jersey import tailor
   attr={key:value.copy() for key,value in attr.items()}
   faces,patch=tailor(attr,faces,names)
  v=attr['POSITION']*scale
  if mesh['name']=='Shorts':
   # Blend the waistband into the pelvis just below the jersey hem.
   # The leg openings retain the original thigh weights.
   t=np.clip((attr['POSITION'][:,1]-.68)/.17,0,1)
   t=t*t*(3-2*t)
   v[:,[0,2]]*=1-.05*t[:,None]
   weights=attr['WEIGHTS_0']
   assert not weights[:,3].any(), 'Expected a free pelvis influence'
   attr['JOINTS_0']=attr['JOINTS_0'].copy()
   attr['JOINTS_0'][:,3]=names.index('pelvis')
   attr['WEIGHTS_0']=weights*(1-t[:,None])
   attr['WEIGHTS_0'][:,3]=t
  V.append(v)
  N.append(attr['NORMAL'])
  J.append(attr['JOINTS_0'])
  W.append(attr['WEIGHTS_0'])
  U.append(attr['TEXCOORD_0'])
  I.append(faces+off)
  off+=len(v)
V,N,J,W,I,U=map(np.vstack,[V,N,J,W,I,U])
# Drop unused vertices of the former raised crest before skinning.
used,indices=np.unique(I,return_inverse=True)
I=indices.reshape(-1,3)
V,N,J,W,U=(data[used] for data in (V,N,J,W,U))
N/=np.linalg.norm(N,axis=1,keepdims=True)
texture=g['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']
image=g['images'][g['textures'][texture]['source']]
view_data=g['bufferViews'][image['bufferView']]
start=l+28+view_data['byteOffset']
img=io.BytesIO(b[start:start+view_data['byteLength']])
atlas=Image.open(img).convert('RGB')
atlas.paste(Image.fromarray(patch),(128,16))
img=io.BytesIO()
atlas.save(img,format='PNG')
atlas.save(out+'T_Ember.png')
# UE's procedural mesh uses vertex colors. The web renderer samples full UVs.
xy=np.clip(U,0,1)*(np.array(atlas.size)-1)
C=np.asarray(atlas)[tuple(np.rint(xy[:,::-1]).astype(int).T)]/255
Path('EmberDemo/Content/EmberData/Long.uv').write_bytes(U.astype('<f4').tobytes())
Path('EmberDemo/Content/EmberData/Long.png').write_bytes(img.getvalue())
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

motion=json.loads(Path('References/LongMotion.json').read_text())
def pose(mode,t):
 if mode in motion:
  clip=motion[mode]
  rotations,pelvis=clip[round(t*(len(clip)-1))]
  rotations=rotations.copy()
  return grip(rotations,mode,t),np.array(pelvis)*scale
 a=2*pi*t;run=mode=='Run';jump=mode=='Jump';idle=mode=='Idle'
 rot=motion['Idle'][0][0].copy();dy=.005*np.sin(a) if idle else (0 if jump else (.029 if run else .015)*np.cos(2*a))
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
  q('upperarm_'+l,shoulder,0,s*(-31+((39 if s>0 else 5)*b if mode=='Vault' else 0)+(18*np.sin(pi*t)**2 if jump else 0)))
  q('lowerarm_'+l,elbow)
 return grip(rot,mode,t),np.array(nodes[1]['translation'])+[0,dy,0]
def animate(r,p):
 m=[]
 for i,n in enumerate(names):
  x,y,z,w=r.get(n,[0,0,0,1]);A=np.eye(4);A[:3,3]=p if i==1 else nodes[i]['translation']
  K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
  A[:3,:3]+=2*(K@K+w*K)
  m.append(m[parents[i]]@A if i else A)
 D=np.array(m)@ib.transpose(0,2,1)
 return D

clips=[]
palettes=[]
modes=[('Idle',72),('Walk',30),('Run',20),('Jump',24),('Climb',32),('Vault',22),('Roll',27),('Ascent',24),('Descent',24)]
for name,frames in modes:
 times=np.arange(frames+1)/30
 poses=[pose(name,t/frames) for t in range(frames+1)]
 for r,p in poses:
  D=animate(r,p)
  # Keep contact with the floor, but allow airborne phases.
  rows=(D[J,1,:]*W[:,:,None]).sum(1)
  floor=np.min((rows[:,:3]*V).sum(1)+rows[:,3])
  shift=floor if name in ('Idle','Walk','Roll') else min(0,floor)
  p[1]-=shift
  D[1:,1,3]-=shift
  palettes.append(D)
 sam=[];ch=[];clock=acc(times,'SCALAR')
 for n in [*poses[0][0],'translation']:
  trans=n=='translation';n='pelvis' if trans else n;values=[p if trans else r[n] for r,p in poses]
  ch.append(dict(sampler=len(sam),target=dict(node=names.index(n),path='translation' if trans else 'rotation')))
  sam.append(dict(input=clock,output=acc(values,'VEC3' if trans else 'VEC4'),interpolation='LINEAR'))
 clip=dict(name='A_Ember_'+name,samplers=sam,channels=ch);clips.append(clip)
 doc['animations']=[clip];save('A_Ember_'+name)
doc['animations']=clips;save('Ember_Animated')
assert np.allclose(W.sum(1),1) and J.max()<B and I.max()<len(V)
root=Path('EmberDemo')
path=root/'Content/EmberData/body.bin';path.parent.mkdir(exist_ok=True,parents=True)
R=np.array([[0,0,1],[-1,0,0],[0,1,0]])
S=np.eye(4);S[:3,:3]=R*100
with path.open('wb') as stream:
 stream.write(struct.pack('<ii',len(V),I.size))
 for p,n,c,j,w in zip(V@R.T*100,N@R.T,np.rint(C*255).astype(int),J,W):
  stream.write(struct.pack('<6f8B4f',*p,*n,*c,255,*j,*w))
 stream.write(I.astype('<i4').tobytes())
 for D in palettes:
  A=S@D@np.linalg.inv(S)
  stream.write(A[:,:3].astype('<f4').tobytes())
assert path.stat().st_size==8+len(V)*48+I.size*4+284*B*48
print(path.stat().st_size)

