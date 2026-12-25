// The mesh order follows construction order. Bound small runs of nearby
// triangles once and coalesce adjacent visible runs into one draw call.
const batches=(()=>{
 const all=[],{groups,idx,v}=scene
 for(let j=0;j<groups.length;j++){
  const [name,,start]=groups[j],limit=groups[j+1]?.[2]??idx.length
  for(let i=start;i<limit;){
   const actor=name==='Crowd',mascot=name==='MascotMesh'
   const id=actor?(v[idx[i]*10+9]-100)/10:-1
   let end=min(i+3072,limit)
   if(actor){
    end=i+3
    while(end<limit&&v[idx[end]*10+9]===100+id*10)end+=3
   }else if(mascot)end=limit
   const lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity]
   if(!actor&&!mascot)for(let k=i;k<end;k++){
    const p=idx[k]*10
    for(let a=0;a<3;a++){lo[a]=min(lo[a],v[p+a]);hi[a]=max(hi[a],v[p+a])}
   }
   const center=lo.map((a,k)=>(a+hi[k])*.5)
   const radius=actor?1.35:mascot?2.45:hypot(...hi.map((a,k)=>a-center[k]))+(i>=insideStart?3:.11)
   all.push({start:i,end,name,id,center,radius})
   i=end
  }
 }
 return all
})()
function visibleBatches(eye,front,right,up,lensX,lensY){
 const fx=hypot(1,lensX),fy=hypot(1,lensY),runs=[]
 const outside=Z<72,deep=indoors()&&(Z>106||Y>7)&&!(Z<125&&front[2]<0&&Y<7&&abs(X)<4)
 const room=locker()&&Z<115.5&&front[2]<-.7&&abs(X-15.5)<4
 for(const batch of batches){
  const {start,end,name,id,center,radius:r}=batch
  if(deep&&start<insideStart||outside&&start>=insideStart&&start<insideEnd)continue
  if(room&&name!=='DressingRoom'&&name!=='TeamRooms')continue
  let x,y,z
  if(id>=0){
   const actor=visitors[id]
   if(outside&&actor.zone!=='plaza'||deep&&actor.zone==='plaza')continue
   x=actor.x;y=actor.y+.87;z=actor.z
  }else if(name==='MascotMesh'){
   ;[x,y,z]=mascotLocation();y+=1
  }else{[x,y,z]=center}
  x-=eye[0];y-=eye[1];z-=eye[2]
  const depth=front[0]*x+front[1]*y+front[2]*z
  if(depth< -r||abs(right[0]*x+right[1]*y+right[2]*z)*lensX>depth+fx*r||
   abs(up[0]*x+up[1]*y+up[2]*z)*lensY>depth+fy*r)continue
  if(id>=0&&depth>[27,44,65,95][quality])continue
  const last=runs[runs.length-1]
  if(last&&last.end===start)last.end=end
  else runs.push({start,end})
 }
 for(const {start,end} of runs)g.drawElements(g.TRIANGLES,end-start,g.UNSIGNED_INT,start*4)
}
