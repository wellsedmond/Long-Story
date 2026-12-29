// Verify the central 1.92 m of each path against the quantized Blender vertices.
const fs=require("fs"),buf=fs.readFileSync("Tools/Arena/v15.bin"),parts=JSON.parse(fs.readFileSync('Tools/Arena/v15.json'))[0]
const [lower,upper]=eval(fs.readFileSync('v15.js','utf8')+';[foyerLayout(),foyerLayout(true)]')
let offset=0
for(const [name,n,k] of parts){
 const v=new Int16Array(buf.buffer,buf.byteOffset+offset,n*3);offset+=(n*3+k)*2
 let overlaps={}
 for(let i=0;i<n;i++){
  const x=v[i*3]/100,z=144+v[i*3+1]/100,y=v[i*3+2]/100
  if(y<3.75||y>23.55||y>7.5&&y<21.45)continue
  for(const s of y<10?lower:upper){
    const [u,r]=s.coords(x,z)
    if(r<s.mouth||r>49.45||Math.abs(u)>.96||y<s.height(r)+.08||y>s.height(r)+2.17)continue
    overlaps[s.number]=(overlaps[s.number]||0)+1
  }
 }
 if(Object.keys(overlaps).length)throw Error(name+JSON.stringify(overlaps))
}
const assert=require("node:assert/strict")
assert.equal(offset,buf.byteLength)
for(const s of [...lower,...upper]){
 assert(parts.some(([n])=>n.endsWith('_'+s.number+'_portal_recess')))
 for(let r=s.mouth;r<=50;r+=.1)for(const u of [-.57,0,.57]){
  const [x,y,z]=s.point(u,r),[U,R]=s.coords(x,z)
  assert(Math.hypot(U-u,R-r)<1e-6&&Number.isFinite(y))
 }
}
console.log("16 portals checked")
