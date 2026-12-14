// Run from any directory after regenerating the Blender GLB.
import fs from 'node:fs'
import {fileURLToPath} from 'node:url'
import sharp from 'sharp'
import {MeshoptSimplifier as opt} from 'meshoptimizer'
await opt.ready
const output = fileURLToPath(new URL('../../EmberDemo/Content/EmberData/',import.meta.url))
const glb=fs.readFileSync(new URL('shanghai_dragons_arena_concourse.glb',import.meta.url))
const end=20+glb.readUInt32LE(12)
const doc=JSON.parse(glb.toString('utf8',20,end))
function view(i){
 const b=doc.bufferViews[i],p=end+8+(b.byteOffset||0)
 if(b.byteStride)throw Error('Expected tightly packed attributes')
 return glb.subarray(p,p+b.byteLength)
}
function attr(id){
 const a=doc.accessors[id],b=view(a.bufferView)
 const type={5126:Float32Array,5123:Uint16Array,5125:Uint32Array,5121:Uint8Array}[a.componentType]
 return new type(b.buffer,b.byteOffset+(a.byteOffset||0),a.count*({VEC3:3,VEC2:2,SCALAR:1}[a.type]))
}
const images=await Promise.all(doc.images.map(async (im,i)=>{
 const input=await sharp(view(im.bufferView)).resize(1024,1024,{fit:'fill'}).png().toBuffer()
 return {input,left:i%4*1024,top:Math.floor(i/4)*1024}
}))
if(images.length>7)throw Error('Reserve last cell for palette')
const srgb=x=>Math.round(255*(x<=.0031308?12.92*x:1.055*x**(1/2.4)-.055))
const palette=doc.materials.map((m,i)=>{
 const {baseColorFactor=[1,1,1]}=m.pbrMetallicRoughness||{}
 const [r,g,b]=m.name==='Mat_Natural_Oak'?[196,151,108]:baseColorFactor.map(srgb)
 const left=3072+i%8*128,top=1024+Math.floor(i/8)*128
 images.push({input:{create:{width:128,height:128,channels:3,background:{r,g,b}}},top,left})
 return [left+64,top+64]
})
const atlas=await sharp({create:{width:4096,height:2048,channels:3,background:'#fff'}}).composite(images).png().toBuffer()
const pixels=await sharp(atlas).removeAlpha().raw().toBuffer()
await sharp(atlas).jpeg({quality:96,chromaSubsampling:'4:4:4'}).toFile(output+'Merch.jpg')
const parts=[],opaque=[],glass=[],cache=new Map()
let count=0
for(const node of doc.nodes){
 const mesh=doc.meshes[node.mesh]
 if(!mesh||/^(Food bay|Concourse)/.test(mesh.name)||node.translation[0]>9)continue
 if(node.rotation||node.scale)throw Error('Apply object transforms before export')
 const [x,y,z]=node.translation,offset=[x-6,y,z+.7]
 for(const p of mesh.primitives){
  const mat=doc.materials[p.material],tex=mat.pbrMetallicRoughness?.baseColorTexture
  const kind=mat.name.includes('Glass')?2:mat.name.includes('LED_')?1:mat.name.includes('Oak')?3:0
  if(!cache.has(p)){
   const pos=attr(p.attributes.POSITION),norm=attr(p.attributes.NORMAL)
   const uv=tex&&attr(p.attributes.TEXCOORD_0)
   const image=tex&&images[doc.textures[tex.index].extensions.EXT_texture_webp.source]
   let indices=Uint32Array.from(attr(p.indices))
   const ratio=/plush|Trucker|Vulcanized/.test(mesh.name)?.09:/Tailored/.test(mesh.name)?.12:.4
   if(indices.length>240&&kind!==2){
    const target=Math.max(90,Math.floor(indices.length*ratio/3)*3)
    const flags=['Permissive','ErrorAbsolute']
    indices=opt.simplifyWithAttributes(indices,pos,3,uv||norm,uv?2:3,
     uv?[.12,.12]:[.0005,.0005,.0005],null,target,.0016,flags)[0]
   }
   const [remap,n]=opt.compactMesh(indices)
   const data=Buffer.alloc(n*24)
   for(let j=0;j<remap.length;j++){
    if(remap[j]>=n)continue
    const a=24*remap[j]
    for(let k=0;k<3;k++){
     data.writeFloatLE(pos[3*j+k],a+4*k)
     data.writeInt8(Math.round(norm[3*j+k]*127),a+12+k)
    }
    data[a+15]=kind
    const [u,v]=tex?[image.left+1024*uv[j*2],image.top+1024*uv[j*2+1]]:palette[p.material]
    data.writeUInt16LE(Math.round(u*65535/4096),a+16)
    data.writeUInt16LE(Math.round(v*65535/2048),a+18)
    const px=3*(Math.floor(v)*4096+Math.floor(u))
    pixels.copy(data,a+20,px,px+3)
    data[a+23]=255
   }
   cache.set(p,{indices,data})
  }
  const {indices,data}=cache.get(p)
  const copy=Buffer.from(data)
  for(let j=0;j<data.length;j+=24)for(let k=0;k<3;k++)
   copy.writeFloatLE(data.readFloatLE(j+4*k)+offset[k],j+4*k)
  parts.push(copy)
  for(const id of indices)(kind===2?glass:opaque).push(count+id)
  count+=copy.length/24
 }
}
if(!count||!glass.length)throw Error('Incomplete kiosk')
const pack=values=>Buffer.from(new Uint32Array(values).buffer)
console.log(count,'vertices',opaque.length/3,'opaque triangles',glass.length/3,'glass triangles')
fs.writeFileSync(output+'Merch.mesh',Buffer.concat([pack([count,opaque.length,glass.length]),...parts,pack(opaque),pack(glass)]))
