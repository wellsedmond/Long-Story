const fs=require('node:fs')
const path=require('node:path')
const makeFood=new Function(fs.readFileSync('food.js','utf8')+';return makeFood')()
const out=path.resolve(process.argv[2]||'Models')
fs.mkdirSync(out,{recursive:true})
const names={80:'Baked bread',81:'Vegetables',82:'Grilled patty',83:'Sauce and cheese',84:'Tomato and sausage',85:'Printed paper',86:'Food-grade plastic',87:'Sesame'}
const linear=x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4
for(const kind of ['burger','hotdog','drink']){
 const model=makeFood(kind),n=model.vertices.length
 const bytes=[],views=[],accessors=[]
 let cursor=0
 function add(data,componentType,type,count,target,limits={}){
  const payload=Buffer.from(data.buffer,data.byteOffset,data.byteLength)
  views.push({buffer:0,byteOffset:cursor,byteLength:payload.length,target})
  bytes.push(payload);cursor+=payload.length
  accessors.push({bufferView:views.length-1,componentType,count,type,...limits})
  return accessors.length-1
 }
 const min=[Infinity,Infinity,Infinity],max=[-Infinity,-Infinity,-Infinity]
 for(const {p,n} of model.vertices)p.forEach((value,i)=>{min[i]=Math.min(min[i],value);max[i]=Math.max(max[i],value);if(!Number.isFinite(n[i]))throw Error('Invalid normal')})
 const attr={POSITION:add(Float32Array.from(model.vertices.flatMap(v=>v.p)),5126,'VEC3',n,34962,{min,max}),NORMAL:add(Float32Array.from(model.vertices.flatMap(v=>v.n)),5126,'VEC3',n,34962),COLOR_0:add(Float32Array.from(model.vertices.flatMap(v=>v.rgb.map(linear))),5126,'VEC3',n,34962)}
 const parts=new Map(),materials=[],primitives=[]
 for(const face of model.faces){
  const mode=model.vertices[face[0]].material
  if(!parts.has(mode))parts.set(mode,[])
  parts.get(mode).push(...face)
 }
 for(const [mode,indices] of parts){
  primitives.push({attributes:attr,indices:add(Uint32Array.from(indices),5125,'SCALAR',indices.length,34963),material:materials.length})
  materials.push({name:names[mode],doubleSided:true,pbrMetallicRoughness:{baseColorFactor:[1,1,1,1],metallicFactor:0,roughnessFactor:({80:.63,81:.51,82:.84,83:.34,84:.48,85:.58,86:.29,87:.73})[mode]}})
 }
 const json=JSON.stringify({asset:{version:'2.0',generator:'Dragons Arena food props'},scene:0,scenes:[{nodes:[0]}],nodes:[{name:kind,mesh:0}],meshes:[{name:kind,primitives}],materials,accessors,bufferViews:views,buffers:[{byteLength:cursor}]})
 const meta=Buffer.from(json.padEnd(Math.ceil(Buffer.byteLength(json)/4)*4,' '))
 const head=Buffer.alloc(20),bin=Buffer.alloc(8)
 head.write('glTF');head.writeUInt32LE(2,4);head.writeUInt32LE(28+meta.length+cursor,8);head.writeUInt32LE(meta.length,12);head.write('JSON',16)
 bin.writeUInt32LE(cursor);bin.write('BIN\0',4)
 fs.writeFileSync(path.join(out,kind+'.glb'),Buffer.concat([head,meta,bin,...bytes]))
 console.log(kind,n,model.faces.length)
}

