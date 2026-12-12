import numpy as np,json,struct
from pathlib import Path
src=Path('EmberDemo/Content/EmberData/park.bin').read_bytes()
nv,ni,start,nb=struct.unpack_from('<4I',src)
assert len(src)==16+nv*40+ni*4+28*nb
v=np.frombuffer(src,'<f4',nv*10,16).reshape(-1,10)
idx=np.frombuffer(src,'<u4',ni,16+nv*40)
bounds=np.frombuffer(src,'<f4',nb*7,16+nv*40+ni*4).reshape(-1,7)
assert np.isfinite(v).all() and (bounds[:,3:6]>0).all()
groups=json.loads(Path('groups.json').read_text())+[['END',nv,ni]]
buf=bytearray();views=[];access=[];meshes=[];nodes=[]
def acc(arr,typ,dtype='f'):
 a=np.asarray(arr,dtype=dtype)
 obj=dict(bufferView=len(views),componentType=5126 if dtype=='f' else 5125,count=len(a),type=typ)
 if typ=='VEC3':obj.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 views.append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes));buf.extend(a.tobytes());access.append(obj);return len(access)-1
for (name,a,i),(_,b,j) in zip(groups,groups[1:]):
 p=v[a:b,:3]*[1,1,-1];n=v[a:b,3:6]*[1,1,-1]
 c=np.power(v[a:b,6:9],2.2);f=idx[i:j].astype(int).reshape(-1,3)[:,::-1]-a
 assert f.min()>=0 and f.max()<len(p)
 norm=np.linalg.norm(n,axis=1);n[norm<.5]=[0,1,0]
 pivot=[0,0,0] if not name.startswith('Door') else p.mean(0).tolist()
 p-=pivot
 prims=[]
 for material in [0,1]:
  mask=(v[a:b,9][f[:,0]]==31)==bool(material)
  if not mask.any():continue
  use,local=np.unique(f[mask].flatten(),return_inverse=True)
  attrs=dict(POSITION=acc(p[use],'VEC3'),NORMAL=acc(n[use],'VEC3'))
  if material:attrs['TEXCOORD_0']=acc(v[a:b,6:8][use],'VEC2')
  else:attrs['COLOR_0']=acc(c[use],'VEC3')
  prims.append(dict(attributes=attrs,indices=acc(local.flatten(),'SCALAR','I'),material=material))
 nodes.append(dict(name=name,mesh=len(meshes),translation=pivot));meshes.append(dict(name=name,primitives=prims))
image=Path('EmberDemo/Content/EmberData/kit.jpg').read_bytes()
views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(image)))
buf.extend(image);buf.extend(bytes((-len(buf))%4))
doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=[dict(name='ParkVertexColor',doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.73))],bufferViews=views,accessors=access,buffers=[dict(byteLength=len(buf))])
doc['images']=[dict(bufferView=len(views)-1,mimeType='image/jpeg')]
doc['textures']=[dict(source=0)]
doc['materials'].append(dict(name='TeamKit',doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.74)))
j=json.dumps(doc).encode();j+=b' '*(-len(j)%4)
data=struct.pack('<4s4I',b'glTF',2,28+len(j)+len(buf),len(j),0x4e4f534a)+j+struct.pack('<2I',len(buf),0x004e4942)+buf
Path('Models/Dragons-101.glb').write_bytes(data)
print(nv,ni//3,nb,len(data))
