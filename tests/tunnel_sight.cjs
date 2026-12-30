const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync('Dragons-101.html','utf8').split('<script>').pop().split('const el=id=>document')[0]
const {foyerLayout,importBowl}=Function(code+';return {foyerLayout,importBowl}')()
const v=[],idx=[]
importBowl(v,idx,[])
const sub=(a,b)=>a.map((n,i)=>n-b[i])
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const rays=[]
for(const s of [...foyerLayout(),...foyerLayout(true)]){
 const stops=[s.mouth-.3,s.mouth,s.recess,s.landing,49.5]
 for(const u of [-.65,0,.65])for(const h of [.65,1.55,2.38]){
  for(let i=1;i<stops.length;i++){
   const a=s.point(u,stops[i-1],3.63+h),b=s.point(u,stops[i],3.63+h)
   rays.push({s,a,d:sub(b,a),lo:a.map((x,j)=>Math.min(x,b[j])),hi:a.map((x,j)=>Math.max(x,b[j]))})
  }
 }
}
const hits=new Set()
function vertex(i){return v.slice(idx[i]*10,idx[i]*10+3)}
for(let i=0;i<idx.length;i+=3){
 const a=vertex(i),b=vertex(i+1),c=vertex(i+2)
 const lo=a.map((x,j)=>Math.min(x,b[j],c[j])),hi=a.map((x,j)=>Math.max(x,b[j],c[j]))
 if(hi[1]<4||lo[1]>24)continue
 for(const ray of rays){
  if(hi[1]<ray.lo[1]||lo[1]>ray.hi[1]||hi[0]<ray.lo[0]||lo[0]>ray.hi[0]||hi[2]<ray.lo[2]||lo[2]>ray.hi[2])continue
  const e=sub(b,a),f=sub(c,a),p=cross(ray.d,f),det=dot(e,p)
  if(Math.abs(det)<1e-8)continue
  const t=sub(ray.a,a),q=cross(t,e),u=dot(t,p)/det,w=dot(ray.d,q)/det,r=dot(f,q)/det
  if(u>=0&&w>=0&&u+w<=1&&r>=0&&r<=1)hits.add(ray.s.number)
 }
}
console.log(rays.length,'segments, obstructed sectors:',[...hits])
assert.equal(hits.size,0)
