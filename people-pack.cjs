const fs=require('node:fs')
const settings=[{name:'old',height:1.75,front:1},{name:'lady',height:1.68,front:-1},{name:'man11255',height:1.76,front:1},{name:'man11250',height:1.73,front:1}]
const models=settings.map(({name,height,front})=>{
 const xyz=[],uv=[],norm=[],polys=[]
 for(const line of fs.readFileSync('References/People/'+name+'.obj','utf8').split(/\r?\n/)){
  const [type,...args]=line.trim().split(/\s+/)
  if(type==='v')xyz.push(args.slice(0,3).map(Number))
  if(type==='vn')norm.push(args.slice(0,3).map(Number))
  if(type==='vt')uv.push(args.slice(0,2).map(Number))
  if(type==='f')polys.push(args)
 }
 const lo=Math.min(...xyz.map(v=>v[2])),hi=Math.max(...xyz.map(v=>v[2])),scale=height/(hi-lo)
 const core=xyz.filter(v=>v[2]>lo+.48*(hi-lo)&&v[2]<lo+.76*(hi-lo))
 const center=[0,1].map(axis=>(Math.min(...core.map(v=>v[axis]))+Math.max(...core.map(v=>v[axis])))/2)
 const parts=[],indices=[],used=new Map(),fixed=n=>Number(n.toFixed(5))
 function vertex(key){
  if(used.has(key))return used.get(key)
  const [p,t,n]=key.split('/').map(Number)
  const [x,y,z]=xyz[p-1],normal=norm[n-1],coords=uv[t-1]
  if(!normal||!coords)throw Error('Missing UV or normal in '+name+' '+key)
  const id=parts.length/8
  const forward=(y-center[1])*scale*front
  const side=(x-center[0])*scale*-front
  parts.push(...[side,(z-lo)*scale,forward,-front*normal[0],normal[2],front*normal[1],...coords].map(fixed))
  used.set(key,id)
  return id
 }
 for(const poly of polys){
  const vertices=poly.map(vertex)
  for(let i=1;i<vertices.length-1;i++)indices.push(vertices[0],vertices[i],vertices[i+1])
 }
 console.log(name,parts.length/8,indices.length/3,center)
 return {parts,indices}
})
fs.writeFileSync('people-data.js','const suppliedPeople='+JSON.stringify(models)+';\n')

