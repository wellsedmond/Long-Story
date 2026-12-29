// Coordinates in metres. Blender (x,y,z) -> WebGL (x,z,144+y).
const portalNumbers=[212,210,208,206,204,202,216,214]
const upperRise=17.70
function foyerLayout(upper=false){
 return portalNumbers.map((num,id)=>{
  const offset=upper?16:0, rise=upper?upperRise:0
  const side=id===2||id===6, diagonal=id%2
  // Keep the first metres parallel to the recessed walls at x = ±19.68.
  const skew=upper?Math.asin(19.68/(1.22*58)):.45
  const angle=[0,skew,Math.PI/2,Math.PI-skew,Math.PI,Math.PI+skew,1.5*Math.PI,2*Math.PI-skew][id]
  const a=Math.sin(angle),b=Math.cos(angle),det=b*b+1.22*a*a
  const base=(x,z)=>[(x*b+1.22*a*z)/det,(a*x-b*z)/det-offset]
  const depth=upper?46.2:28.03
  const [shift,mouth]=base(side?Math.sign(a)*(depth+17):diagonal?Math.sign(a)*19.68:0,side?0:-Math.sign(b)*depth)
  const recess=mouth+5*(side?1/1.22:Math.abs(b)/det)
  const corner=diagonal?shift-1.22*a*(recess-mouth)/b:0
  const bend=r=>r<recess?shift+(corner-shift)*Math.max(0,(r-mouth)/(recess-mouth)):
    corner*Math.max(0,(42-r)/(42-recess))
  const landing=side?43.4:42
  const height=r=>3.63+rise+(upper?0:1.51*Math.min(1,Math.max(0,(landing-r)/(landing-recess))))
  const point=(u,r,y=3.63)=>{
   u+=bend(r)
   return [1.22*a*(r+offset)+b*u,y+height(r)-3.63,144-b*(r+offset)+a*u]
  }
  const coords=(x,z)=>{const [u,r]=base(x,z-144);return [u-bend(r),r]}
  const half=id===0?2.54:1.75
  return {id,upper,number:num+(upper?400:0),angle,point,coords,height,mouth,recess,landing,half,stewardU:-half+.62}
 })
}
function sectorCoords(s,x,z){return s.coords(x,z)}
const lifts=foyerLayout().filter(s=>s.id%2===0)
function liftAt(x,z,pad=0){
 for(const s of lifts){
  const [u,r]=s.coords(x,z),d=u-5
  if(r>=53&&r<=68&&Math.abs(d)<1.6+pad)
   return {s,r,d,dir:d<0?1:-1,y:3.63+(r-53)*upperRise/15}
 }
}
function liftGeometry(face,beam,cube,set){
 for(const s of lifts){
  const p=(u,t,y=0)=>s.point(5+u,53+15*t,3.63+upperRise*t+y)
  for(const u of [-1.6,0,1.6]){
   set(42)
   face(0x485569,p(u,0,-.3),p(u,1,-.3),p(u,1,.95),p(u,0,.95))
   beam(0x18263a,p(u,0,.96),p(u,1,.96),.11)
   set(8);beam(0xffcd59,p(u,0,.81),p(u,1,.81),.035)
  }
  // Enclose the shaft beyond the lower concourse glazing.
  set(41)
  for(const u of [-1.76,1.76])
   face(0xe4e1dc,p(u,.09,-.5),p(u,.95,-.5),p(u,.95,3.8),p(u,.09,3.8))
  face(0xf6f3eb,p(-1.76,.09,3.8),p(1.76,.09,3.8),p(1.76,.95,3.8),p(-1.76,.95,3.8))
  set(8)
  for(let i=1;i<10;i++)beam(0xfff5dc,p(-1.5,i/10,3.7),p(1.5,i/10,3.7),.08)
  for(const side of [-1,1])for(let i=0;i<80;i++){
   const t=i/80
   set(92+s.id+(side>0?1:0))
   cube(0x667381,p(.8*side,t,-.13),[Math.cos(s.angle)*1.48,0,Math.sin(s.angle)*1.48],[0,.26,0],[1.22*Math.sin(s.angle)*.195,0,-Math.cos(s.angle)*.195])
  }
 }
}
// Sample the long edges of railing tubes. One bin represents 10 cm.
const railCells=new Set()
function addRail(a,b){
 const n=Math.max(1,Math.ceil(Math.hypot(a[0]-b[0],a[1]-b[1],a[2]-b[2])*8))
 for(let i=0;i<=n;i++){
  const t=i/n
  const x=Math.round(10*(a[0]+t*(b[0]-a[0]))),z=Math.round(10*(a[2]+t*(b[2]-a[2])))
  const y=Math.round(4*(a[1]+t*(b[1]-a[1])))
  railCells.add((x*4096+z)*256+y)
 }
}
function railHit(x,y,z){
 const X=Math.round(10*x),Z=Math.round(10*z)
 for(let i=X-2;i<=X+2;i++)for(let j=Z-2;j<=Z+2;j++){
  const key=(i*4096+j)*256
  for(let k=Math.ceil(4*(y+.25));k<=4*(y+1.4);k++)if(railCells.has(key+k))return true
 }
 return false
}
const walkGrid=new Map()
function registerFloor(a,b,c){
 const [x,y,z]=a,dx=b[0]-x,dz=b[2]-z,ex=c[0]-x,ez=c[2]-z,D=dx*ez-ex*dz
 if(Math.abs(D)<.001||Math.max(Math.abs(y-b[1]),Math.abs(y-c[1]))>.04)return
 const tri=[x,y,z,dx,dz,ex,ez,D]
 for(let i=Math.floor(Math.min(x,b[0],c[0]));i<=Math.max(x,b[0],c[0]);i++)
 for(let j=Math.floor(Math.min(z,b[2],c[2]));j<=Math.max(z,b[2],c[2]);j++){
  const key=i*512+j
  if(!walkGrid.has(key))walkGrid.set(key,[])
  walkGrid.get(key).push(tri)
 }
}
function tread(x,z,limit){
 let h=-Infinity
 for(const [a,y,b,dx,dz,ex,ez,D] of walkGrid.get(Math.floor(x)*512+Math.floor(z))||[]){
  if(y>limit||y<=h)continue
  const u=((x-a)*ez-(z-b)*ex)/D,v=((z-b)*dx-(x-a)*dz)/D
  if(u>=-.001&&v>=-.001&&u+v<=1.001)h=y
 }
 return h
}
function gallery(i,depth){
 const quadrant=Math.floor(i/65)%4
 const a=(quadrant+(i%65)/64)*Math.PI/2
 return [(quadrant<2?21.5:-21.5)+(depth-4.5)*Math.sin(a),21.33,
         144+(quadrant===0||quadrant===3?4.5:-4.5)+(depth-4.5)*Math.cos(a)]
}
function importBowl(v,idx,seatGroups){
 const [parts,seats]=V15_META
 const data=Uint8Array.from(atob('V15_DATA'),c=>c.charCodeAt(0)).buffer
 let pos=0
 for(const [name,n,k] of parts){
  const xyz=new Int16Array(data,pos,n*3);pos+=n*6
  const indices=new Uint16Array(data,pos,k);pos+=k*2
  const start=v.length/10,rail=name.includes('rail'),led=name.includes('LED')
  const color=rail?[.19,.24,.29]:led?[.12,.35,.83]:name.includes('stair')||name.includes('aisle')?[.72,.69,.61]:[.46,.49,.53]
  const points=[]
  for(let i=0;i<n;i++){
   const p=[xyz[3*i]/100,xyz[3*i+2]/100,144+xyz[3*i+1]/100]
   // Leave a walkable lane behind the team benches. Pull the front barrier
   // back to the next row while retaining the two sides of the central aisle.
   if(rail&&name.startsWith('LS_L1_')&&Math.abs(p[0])<17.15&&p[2]>126.9&&p[2]<128)
    p[2]=Math.min(p[2],127.25+(p[2]-127.8)*.35)
   points.push(p);v.push(...p,0,0,0,...color,led?8:9)
  }
  for(let i=0;i<k;i+=3){
   const ia=indices[i],ib=indices[i+2],ic=indices[i+1],a=points[ia],b=points[ib],c=points[ic]
   if(name.startsWith('LS_L1_')&&Math.abs(Math.abs(a[0])-15.5)<1.65&&a[2]<128&&a[2]>117&&a[1]<2.98)continue
   if(name.endsWith('_railings')){
    addRail(a,b);addRail(b,c);addRail(c,a)
   }
   if(!rail&&!led&&name.startsWith('LS_L'))registerFloor(a,b,c)
   idx.push(start+ia,start+ib,start+ic)
   const x=b[0]-a[0],y=b[1]-a[1],z=b[2]-a[2],u=c[0]-a[0],w=c[1]-a[1],t=c[2]-a[2]
   for(const j of [ia,ib,ic]){
    const q=(start+j)*10
    v[q+3]+=y*t-z*w;v[q+4]+=z*u-x*t;v[q+5]+=x*w-y*u
   }
  }
  for(let q=start*10;q<v.length;q+=10){
   const len=Math.hypot(v[q+3],v[q+4],v[q+5])||1
   for(let j=3;j<=5;j++)v[q+j]/=len
  }
 }
 const numbers=new Map()
 for(let i=0;i<seats.length-1;i++){
  const [level,sector,x,y,z,dx,dz,num]=seats[i], [l,s,X,Y,Z]=seats[i+1]
  const gap=Math.hypot(x-X,z-Z)
  if(!num||!seats[i+1][7]||level!==l||sector!==s||y!==Y||gap>.76||gap<.44)continue
  i++
  if(level===1&&z>127.1&&z<128&&Math.abs(x)<17.6)continue
  if(level===1&&z<128&&y<3&&Math.abs(Math.abs(x)-15.5)<2.1)continue
  const sign=(z-144)*(X-x)-x*(Z-z)>0?-1:1
  const key=sector*100+y,number=numbers.get(key)||1
  numbers.set(key,number+2)
  const tx=sign*(X-x)/gap,tz=sign*(Z-z)/gap
  const cx=(x+X)/2,cz=(z+Z)/2,scale=Math.min(1,gap/.54)
  const prev=seatGroups.at(-1)
  if(prev&&prev.size===2&&prev.sector===sector&&prev.row===y&&
     Math.hypot(tx-prev.pose[3],tz-prev.pose[4])<.015&&
     Math.abs(Math.hypot(cx-prev.pose[0],cz-prev.pose[2])-2*gap)<.025){
    prev.pose[0]=(prev.pose[0]+cx)/2;prev.pose[2]=(prev.pose[2]+cz)/2
    prev.size=4;prev.model+=2
  }else seatGroups.push({sector,row:y,size:2,model:level===1?2:6,pose:[cx,y,cz,tx,tz,scale,number,0]})
 }
}
function portalWidth(s,r){
 return 1.26+(s.half-1.26)*Math.max(0,Math.min(1,(r-s.recess)/(s.landing-s.recess)))
}
const seatGrid=new Map()
function markSeat(x,y,z){
 for(let i=Math.floor(x-.44);i<=x+.44;i++)for(let j=Math.floor(z-.44);j<=z+.44;j++){
  const key=i*512+j
  if(!seatGrid.has(key))seatGrid.set(key,[])
  seatGrid.get(key).push([x,y,z])
 }
}
function seatHit(x,y,z){
 return seatGrid.get(Math.floor(x)*512+Math.floor(z))?.some(([a,h,b])=>h<y+1.55&&h>y-.8&&Math.hypot(x-a,z-b)<.44)
}
