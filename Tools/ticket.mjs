// Run with the same meshoptimizer dependency as ShanghaiDragons/game.mjs.
// Bake the uploaded rigid meshes once. Runtime supplies the display and paper.
import fs from 'node:fs'
import {MeshoptSimplifier as opt} from './ShanghaiDragons/node_modules/meshoptimizer/index.js'
await opt.ready
const file=fs.readFileSync(new URL('shanghai_dragons_ticket_terminal.glb',import.meta.url))
const end=20+file.readUInt32LE(12),doc=JSON.parse(file.toString('utf8',20,end))
function read(id){
 const a=doc.accessors[id],view=doc.bufferViews[a.bufferView]
 if(view.byteStride)throw Error('Interleaved ticket model')
 const Type={5123:Uint16Array,5125:Uint32Array,5126:Float32Array,5121:Uint8Array}[a.componentType]
 return new Type(file.buffer,file.byteOffset+end+8+(view.byteOffset||0)+(a.byteOffset||0),a.count*(a.type==='VEC3'?3:1))
}
function rotate([x,y,z],[a,b,c,w]=[0,0,0,1]){
 const u=2*(b*z-c*y),v=2*(c*x-a*z),t=2*(a*y-b*x)
 return [x+w*u+b*t-c*v,y+w*v+c*u-a*t,z+w*t+a*v-b*u]
}
const vertices=[],indices=[]
for(const node of doc.nodes){
 if(node.mesh==null||/Touchscreen_Surface|Printed_Ticket/.test(node.name))continue
 for(const part of doc.meshes[node.mesh].primitives){
  const pos=read(part.attributes.POSITION),normal=read(part.attributes.NORMAL)
  const mat=doc.materials[part.material]
  const rgb=(mat.pbrMetallicRoughness.baseColorFactor||[1,1,1]).slice(0,3).map(c=>c**(1/2.2))
  const kind=mat.name.includes('LED')?560:/Glass|Black|Throat/.test(mat.name)?551:550
  let ids=Uint32Array.from(read(part.indices))
  if(ids.length>600)ids=opt.simplify(ids,pos,3,Math.floor(ids.length*.12/3)*3,.00018,['ErrorAbsolute','Permissive'])[0]
  const map=new Map()
  for(const i of ids){
   if(!map.has(i)){
    map.set(i,vertices.length/10)
    const p=rotate(pos.subarray(i*3,i*3+3),node.rotation).map((x,k)=>x*(node.scale?.[k]??1)+(node.translation?.[k]??0))
    vertices.push(...p,...rotate(normal.subarray(i*3,i*3+3),node.rotation),...rgb,kind)
   }
   indices.push(map.get(i))
  }
 }
}
console.log(vertices.length/10,indices.length)
fs.writeFileSync(new URL('../EmberDemo/Content/EmberData/Ticket.mesh',import.meta.url),Buffer.concat([
 Buffer.from(new Uint32Array([vertices.length/10]).buffer),Buffer.from(new Float32Array(vertices).buffer),Buffer.from(new Uint32Array(indices).buffer)
]))
