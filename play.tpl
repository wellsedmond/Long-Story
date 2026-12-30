let X=0,Y=0,Z=-22,yaw=0,pitch=.045,heading=0,dist=3.35,phase=0,prev=-1,vy=0,ground=true,climbing=false,opened=false,gate=0,drag=false,keys={},jump=false,help=true
let ticket=0,cash=initialCash,notice='',hold=0,roll=0,clock=0,fallPeak=0,drop=0
const lowerSectors=foyerLayout(),upperSectors=foyerLayout(true),allSectors=[...lowerSectors,...upperSectors]
let sectors=lowerSectors
const upstairs=()=>sectors===upperSectors
const hallY=()=>upstairs()?21.33:3.63
terminals=sectors.flatMap(s=>[0,1].map(i=>new BP_TicketTerminal(s,i)))
const foyerRadius=(x,z)=>hypot(x/1.22,z-144)-(upstairs()?16:0)
const foyerEntry=(x,z)=>!upstairs()&&abs(x)<9.1&&z>=84.26&&z<97
const inFoyer=(x=X,z=Z)=>!inBowl&&(foyerEntry(x,z)||entered&&(liftAt(x,z)||foyerRadius(x,z)>=49.1&&foyerRadius(x,z)<=57.1||tunnelAt(sectors,x,z)))
const radius=rinkRadius
let entered=false,inBowl=false,issuedTicket=false
for(const s of allSectors)Object.assign(s,{scanned:false,cleared:false,open:0,doorHold:0,doorDir:1,exitPass:false,swing:0,mapPoint:s.point(0,s.mouth,3.63)})


let pushHand=0
const renderBones=new Float32Array(624)
function doorPushPose(){
 if(climbing||vault||roll||pushHand<=0&&!itemCan&&kickLeft<=0)return mix
 renderBones.set(mix)
 // The browser skeleton stores forward, right and up in centimetres.
 const bind=[0,18.178,112.10],shoulder=26*12
 const pivot=[0,1,2].map(row=>bind.reduce((sum,v,j)=>sum+v*mix[shoulder+row*4+j],mix[shoulder+row*4+3]))
 const amount=clamp(min((.58-pushHand)/.095,pushHand/.23),0,1)
 const lift=paintTask?1.13+.14*sin(paintTask.time*13):itemCan?.22:0
 const angle=max(1.27*amount,lift),c=cos(angle),s=sin(angle)
 const pan=paintTask?(.22-.56*paintTask.time/sprayDuration)+.13*sin(paintTask.time*8):0
 const cp=cos(pan),sp=sin(pan)
 for(let joint=26;joint<=43;joint++){
  let a=joint*12
  for(let j=0;j<4;j++){
   const center=j===3?pivot:[0,0,0]
   const x=mix[a+j]-center[0],y=mix[a+4+j]-center[1],z=mix[a+8+j]-center[2]
   const raised=c*x-s*z
   renderBones[a+j]=cp*raised-sp*y+center[0]
   renderBones[a+4+j]=sp*raised+cp*y+center[1]
   renderBones[a+8+j]=s*x+c*z+center[2]
  }
 }
 if(kickLeft>0){
  const t=1-kickLeft/.66,kick=sin(PI*t),a=-1.60*kick
  const shoulder=48*12,bindLeg=[0,8.332,72.716]
  const jointCenter=[0,1,2].map(row=>bindLeg.reduce((sum,v,j)=>sum+v*mix[shoulder+row*4+j],mix[shoulder+row*4+3]))
  for(let bone=48;bone<=51;bone++)for(let j=0;j<4;j++){
   const off=bone*12,center=j===3?jointCenter:[0,0,0]
   const x=mix[off+j]-center[0],z=mix[off+8+j]-center[2]
   const turn=-a
   renderBones[off+j]=cos(turn)*x-sin(turn)*z+center[0]
   renderBones[off+8+j]=sin(turn)*x+cos(turn)*z+center[2]
  }
 }
 return renderBones
}
const sectorDoorHinges=new Float32Array(128)
function sectorLeaf(s,side,t){
 const [x,,z]=s.point(side*(s.half-.14),44.22)
 const angle=-side*s.doorDir*1.48*t*t*(3-2*t),c=cos(angle),b=sin(angle)
 const dx=-side*(s.half-.161)*cos(s.angle),dz=-side*(s.half-.161)*sin(s.angle)
 return {x,z,c,b,dx:c*dx-b*dz,dz:b*dx+c*dz}
}
function sectorDoorHit(s,x,z,t,padding){
 for(const side of [-1,1]){
  const h=sectorLeaf(s,side,t),px=x-h.x,pz=z-h.z
  const k=clamp((px*h.dx+pz*h.dz)/(h.dx*h.dx+h.dz*h.dz),0,1)
  if(hypot(px-k*h.dx,pz-k*h.dz)<padding)return true
 }
 return false
}
const indoors=()=>inBowl||ticket===2&&!entered
const menu=[['Хот-дог',170],['Бургер',220],['Напиток',90]]
let orderMenu=false
function foodCounter(){
 if(!inFoyer()||Y<3.36)return false
 return sectors.some(s=>{
  if(s.id%2!==0)return false
  const [u,r]=sectorCoords(s,X,Z)
  return abs(u+9.65)<1.02&&r>52.40&&r<53.79
 })
}
function handleFoodKey(code){
 if(!orderMenu)return false
 if(code==='Escape'||code==='KeyE'){
  orderMenu=false
  return true
 }
 const match=/^Digit([1-3])$/.exec(code)
 if(match){
  const [name,price]=menu[Number(match[1])-1]
  if(cash>=price){cash-=price;tell(name,'item','Покупка · '+price+' ₽')}
  else tell('Недостаточно средств')
  orderMenu=false
 }
 return true
}
const nearbySector=()=>sectors.find(s=>{const [u,r]=sectorCoords(s,X,Z);return abs(u)<5.5&&r>43.6&&r<52.6})
function sectorInteraction(){
 if(!inFoyer()||Y<3.36)return null
 const machine=nearbyMachine()
 if(machine)return {machine,kind:'buy',hint:'[E] — Воспользоваться терминалом'}
 const s=nearbySector()
 if(!s)return null
 const [u,r]=sectorCoords(s,X,Z)
 if(s.exitPass)return null
 if(abs(u)<1.29&&r>=48.14&&r<49.5&&!s.scanned)return {s,lane:u<0?-1:1,kind:'scan',hint:'E   Приложить билет к турникету'}
 if(abs(u)<1.46&&r>45.1&&r<47.7&&!s.cleared)return {s,kind:'check',hint:'E   Показать билет стюарду'}

 return null
}
function tunnelWallBlocks(x,y,z,pad){
 if(y<hallY()-.15||y>hallY()+4.85)return false
 for(const s of sectors){
  const [u,r]=sectorCoords(s,x,z)
  if(r>=s.mouth-.12&&r<=50.05&&abs(abs(u)-portalWidth(s,r))<pad+.10)return true
 }
 return false
}
function lobbyBlocked(x,y,z,camera=false){
 if(tunnelWallBlocks(x,y,z,camera?.14:.27))return true
 if(!entered||inBowl)return false
 if(merchBlocks(x,y,z,camera?.10:.30))return true
 if(y<5.38&&terminals.some(m=>m.blocks(x,z,camera?.09:.29)))return true
 const r=foyerRadius(x,z)
 if(camera&&abs(X)<2.05&&abs(Z-84)<3.7&&abs(x)<1.68&&z>=76&&z<88&&r>=56.34)return false
 if(foyerEntry(x,z)&&r>=56.34)return camera&&y>8.34
 if(r>56.48||y<hallY()-.17||camera&&y>hallY()+4.5)return true
 const path=tunnelAt(sectors,x,z,camera?.02:-.18)
 if(r<49.72&&!path)return true
 if(path){
  const {s,u,r:d}=path
  if(camera&&d<49.53&&y>s.height(d)+2.95)return true
  const depth=d-48.14,pad=camera?.11:.26
  if(abs(depth)<.69+pad&&abs(abs(u)-.57)>.48-pad)return true
  if(abs(depth)<.03+pad&&(s.open<.92||!s.exitPass&&s.lane!==Math.sign(u)))return true
  if(d<46.32&&!s.cleared&&!s.exitPass)return true
  if(y<hallY()+2.63&&abs(d-44.22)<3.15&&sectorDoorHit(s,x,z,s.swing,camera?.155:.31))return true
  if(hypot(u-s.stewardU,d-46.62)<.40)return true
 }
 for(const o of sectors){
  const [u,d]=sectorCoords(o,x,z)

  if(o.id%2===0&&abs(u+9.6)<2.9&&d>53.78&&d<56.38&&y<hallY()+3.23)return true
 }
 return false
}
const service=(x,z)=>abs(x-15.5)<1.51&&z>=116.9&&z<=127.66||abs(x-15.5)<6.01&&z>=105&&z<=117.05
const locker=()=>Y<2.2&&service(X,Z)
const bench=()=>ticket===2&&Y<2&&abs(abs(X)-3.18)<1.26&&abs(Z-128.42)<1.32
const panels=[-1,1].map(s=>({open:false,t:0,box:[s*3.18,0,128.42,2,2,.12,1]}))
const sideDoor=()=>panels[X>0?1:0]
const bays=[[1,-1],[1,1],[-1,1],[-1,-1]].map(([x,z])=>({x:x*(22+8*sin(7*PI/30)),z:144+z*(6+8*cos(7*PI/30)),t:0,open:false}))
// The shader and collision segments share each pivot and rotation.
const hinges=new Float32Array(32)
function leaf(o,s,t){
 let sx=Math.sign(o.x),sz=Math.sign(o.z-144),points=[]
 for(let j=2;j>=0;j--){
 let a=(7-sx*sz*s*j)*PI/30
 points.push([sx*(22+8*sin(a)),144+sz*(6+8*cos(a))])
 }
 let [x,z]=points[0],a=-s*1.36*t*t*(3-2*t),c=cos(a),b=sin(a)
 return {x,z,c,b,points:points.map(([u,v])=>[x+c*(u-x)-b*(v-z),z+b*(u-x)+c*(v-z)])}
}
function hitsLeaf(o,x,z,t,r=.38){
 if(hypot(o.x-x,o.z-z)>4)return false
 for(let s of [-1,1]){
 let p=leaf(o,s,t).points
 for(let j=0;j<2;j++){
 let [u,v]=p[j],dx=p[j+1][0]-u,dz=p[j+1][1]-v
 let q=clamp(((x-u)*dx+(z-v)*dz)/(dx*dx+dz*dz),0,1)
 if(hypot(x-u-q*dx,z-v-q*dz)<r)return true
 }
 }
 return false
}
const nearBay=()=>ticket===2&&Y<1.6&&bays.find(o=>hypot(o.x-X,o.z-Z)<2.57)
const openPanel=b=>b[6]>=20&&b[6]<24?true:panels.some(o=>o.box===b&&o.t>.93)
let settingsOpen=false
NOTICES
let iceOpen=false,iceSlide=0
const iceDoor=[0,0,129.89,2,3,.14,1]
const nearIce=()=>ticket===2&&abs(Z-129.89)<2.35&&abs(X)<1.9
function action(){
 if(canPickup()){pickupCan();return}
 if(mascotLocks()||mascotInteract())return
 let gateBay=nearBay()
 if(gateBay){
 if(gateBay.open&&abs(radius(X,Z))<.7){tell('Отойди от ворот');return}
 gateBay.open=!gateBay.open;return
 }
 if(bench()&&(!nearIce()||abs(X)>2)){
 let o=sideDoor()
 if(abs(Z-128.42)<.4&&o.open)return
 o.open=!o.open;return
 }
 if(nearIce()){
 if(iceOpen&&abs(Z-129.89)<.56){tell('Отойди от калитки');return}
  iceOpen=!iceOpen;return
 }
 const check=sectorInteraction()
 if(check){
  const {s,kind}=check
  if(kind==='buy')startMachine(check.machine)
  else if(kind==='scan')scanPass(s,check.lane)
  else if(!s.scanned)tell('Необходим билет для прохода')
  else if(kind==='check'){s.cleared=true;tell('Стюард проверил билет. Проход открыт')}

  return
 }
 if(foodCounter()){orderMenu=true;keys={};return}
 if(near()&&(abs(Z-84)>.65||!opened))opened=!opened

}
let dxVisual=0,inspect=false
let exposure=1,cameraY=0,boom=3.35
function reset(k){hallBoom=3.35;lastCameraTime=-1;sectors=lowerSectors;resetMotion();ledge=null;printing=null;paintTask=null;inspect=false;orderMenu=false;pushHand=0;entered=inBowl=false;for(const s of allSectors){s.scanned=s.cleared=s.exitPass=false;s.open=s.swing=s.doorHold=0;s.doorDir=1}for(let o of [...panels,...bays]){o.open=false;o.t=0}iceOpen=false;iceSlide=0;ticket=hold=roll=fallPeak=0;vault=null;jump=false;X=k===2?-9:0;Z=k===2?13:k===3?80.6:-22;cameraY=Y=k===3?3.6:0;vy=yaw=heading=0;pitch=k===3?.18:.045;ground=true;climbing=false;opened=false;gate=0;boom=dist=3.35;keys={}}
function near(){return Y<7&&abs(Z-84)<3.6&&abs(X)<2.9}
onkeydown=e=>{
 if(settingsOpen){
  if(e.code==='Escape'||e.code==='F2'){e.preventDefault();openSettings(false)}
  if(/^Digit[1-4]$/.test(e.code))applyQuality(Number(e.code.at(-1))-1)
  return
 }
 if(e.code==='F2'){e.preventDefault();if(!e.repeat)openSettings(true);return}
 if(interaction){
  if(!e.repeat&&(e.code==='KeyE'||e.code==='Escape'))leaveMachine()
  e.preventDefault();return
 }
 if(mascotInput(e)||handleSprayKey(e)||beginMascotKick(e))return;if(e.repeat)return;if(handleFoodKey(e.code)){e.preventDefault();return}if(e.code==='F1'){e.preventDefault();el('info').classList.toggle('tutorial');return}if(e.code.startsWith('Key')&&e.code!=='KeyH')el('info').classList.remove('tutorial');keys[e.code]=1
if(e.code==='Digit4'){reset(3);ticket=2;gate=1;opened=true;X=15.5;Z=114.3;Y=cameraY=.05;heading=yaw=PI;pitch=.03;el('info').classList.remove('tutorial')}
if(e.code==='KeyC'&&ground&&!vault&&!roll&&!climbing&&!paintTask&&!kickLeft&&!inspect)startRoll(hypot(motion.vx,motion.vz))
if(e.code==='KeyV'&&locker())inspect=!inspect
if(e.code==='KeyE')action()
if(e.code==='KeyH')document.body.classList.toggle('hide')
if(e.code==='Space'){e.preventDefault();jump=true}
if(['Digit1','Digit2','Digit3','KeyR'].includes(e.code))reset(+e.code.slice(-1))}
onkeyup=e=>keys[e.code]=0;onblur=()=>{keys={};drag=false}
canvas.onpointerdown=e=>{if(e.pointerType==='touch'&&mobile.enabled)return;if(interaction){pressMachine(e);return}drag=true;canvas.setPointerCapture(e.pointerId)}
canvas.onpointerup=()=>drag=false;canvas.onpointermove=e=>{if(e.pointerType==='touch'&&mobile.enabled)return;
 if(interaction){interaction.hover=screenButton(e);canvas.style.cursor=interaction.hover?'pointer':'default';return}
 if(drag){yaw+=e.movementX*.005;pitch=clamp(pitch+e.movementY*.004,locker()?-1.48:-.29,1.08)}}
canvas.onwheel=e=>!interaction&&(dist=clamp(dist+e.deltaY*.002,1.5,6))
const door=[0,3.6,84,4,3.1,.3,1],colliders=scene.bounds.filter(b=>b[6]<900).concat([door,iceDoor,...panels.map(o=>o.box)])
function inside(b,x,z,r=.29){return abs(x-b[0])<b[3]/2+r&&abs(z-b[2])<b[5]/2+r}
// Six paired stair openings. The corners follow the rink's circular ends.
function radialLane(x,z){
 if(z>158&&(abs(x-9)<.77||abs(x+11)<.77))return true
 if(abs(x)<22||abs(z-144)<6)return false
 let a=Math.atan2(abs(x)-22,abs(z-144)-6),mid=12
 return abs(a-mid*PI/30)<PI/30-.23/(8+radius(x,z))
}
function stairPath(x,z){
 if(Y>8||entered&&liftAt(X,Z))return null
 if(abs(x)<17.5&&z>=69.75&&z<79.75)return [(z-69.75)/.5,.18,.18]
 return null
}
function floor(x,z,limit){
 if(entered&&!inBowl){
  const lift=liftAt(x,z)
  if(lift&&abs(lift.y-Y)<.5)return lift.y
  const path=tunnelAt(sectors,x,z)
  if(path)return path.s.height(path.r)
  if(inFoyer(x,z))return hallY()
 }
 let st=stairPath(x,z)
 if(st&&st[1]+Math.floor(st[0])*st[2]<=limit+.001)return st[1]+Math.floor(st[0])*st[2]
 let y=0
 if(ticket===2){
 if(limit<3&&service(x,z))return .05
 if(abs(x)<.68&&z>=127.75&&z<128.55)return z<128.15?.45:.25
 const surface=tread(x,z,limit+.015)
 if(surface>0)return surface
 if(Y>20)return 21.33
 }
 for(let b of colliders){if((b===iceDoor&&iceSlide>.94)||(b===door&&gate>.65))continue
 let t=b[1]+b[4];if(t<=limit&&t>y&&inside(b,x,z))y=t}
 return y
}
let ledge=null,vault=null

function makeCrowdPath(npc){
 const points=[]
 const count=npc.zone==='tunnel'?16:160
 const foyerLane=npc.lane===0?52.48:54.99
 for(let j=0;j<count;j++){
  const a=j/count*2*PI
  if(npc.zone==='plaza'){
   const r=73.5+npc.lane*2
   points.push([sin(a)*r*1.22,.013,144-cos(a)*r])
  }else if(npc.zone==='foyer'){
   let r=foyerLane
   if(npc.lane===1)for(const s of sectors){
    if(s.id%2!==0)continue
    const stallAngle=s.angle-.148,offset=abs(Math.atan2(sin(a-stallAngle),cos(a-stallAngle)))
    r-=1.66*(1-clamp((offset-.05)/.085,0,1))
   }
   if(npc.lane===1)for(const [x,z] of merchSites){
    const t=a-Math.atan2(x/1.22,144-z)
    r-=1.62*(1-clamp((abs(Math.atan2(sin(t),cos(t)))-.054)/.071,0,1))
   }
   points.push([sin(a)*r*1.22,3.632,144-cos(a)*r])
  }else if(npc.zone==='bowl'){
   let near=8,far=64
   for(let i=0;i<18;i++){
    const r=(near+far)/2
    if(rinkRadius(sin(a)*r,144-cos(a)*r)<13.05)near=r
    else far=r
   }
   points.push([sin(a)*far,5.14,144-cos(a)*far])
  }else{
   const s=sectors[npc.lane*2],lower=s.mouth+.95,upper=42.63
   const middle=(upper+lower)*.5
   points.push(s.point(-.68+.12*cos(a),middle+(upper-lower)*.5*sin(a)))
  }
 }
 const measure=[0]
 for(let i=0;i<count;i++){
  const a=points[i],b=points[(i+1)%count]
  measure.push(measure[i]+hypot(b[0]-a[0],b[2]-a[2]))
 }
 return {points,measure,length:measure[count]}
}
let crowdSeed=36871
function crowdRandom(){
 crowdSeed=(Math.imul(crowdSeed,1664525)+1013904223)>>>0
 return crowdSeed/4294967296
}
const visitors=crowdPlan().map(plan=>{
 const route=makeCrowdPath(plan),offset=route.length*(plan.slot+.13+.48*crowdRandom())/plan.count
 return {...plan,route,offset,pace:.77+.45*crowdRandom(),dir:plan.lane%2?-1:1,phase:crowdRandom()*2*PI,step:0,pause:0,walkFor:9+15*crowdRandom()}
})
function sampleCrowd(npc,distance){
 const {points,measure,length}=npc.route
 const d=(distance%length+length)%length
 let lo=0,hi=points.length
 while(hi-lo>1){let i=(lo+hi)>>1;if(measure[i]<=d)lo=i;else hi=i}
 const a=points[lo],b=points[(lo+1)%points.length],w=(d-measure[lo])/(measure[lo+1]-measure[lo])
 return a.map((v,i)=>v+(b[i]-v)*w)
}
for(const npc of visitors){
 ;[npc.x,npc.y,npc.z]=sampleCrowd(npc,npc.offset)
 const next=sampleCrowd(npc,npc.offset+npc.dir*.1)
 npc.heading=Math.atan2(next[0]-npc.x,next[2]-npc.z)
}
const crowdPose=new Float32Array(32*4),crowdGait=new Float32Array(32*4)
let crowdEnabled=true
function updateCrowd(dt){
 if(!crowdEnabled)return
 for(const npc of visitors){
  npc.pause=max(0,npc.pause-dt)
  const speed=npc.pause>0?0:npc.pace
  const next=sampleCrowd(npc,npc.offset+npc.dir*speed*dt)
  if(speed>0){
   const dx=next[0]-npc.x,dz=next[2]-npc.z
   const blocked=abs(next[1]-Y)<1.17&&hypot(next[0]-X,next[2]-Z)<.60&&hypot(next[0]-X,next[2]-Z)<hypot(npc.x-X,npc.z-Z)
   const occupied=visitors.some(other=>other!==npc&&abs(other.y-next[1])<1.17&&hypot(other.x-next[0],other.z-next[2])<.56&&hypot(other.x-next[0],other.z-next[2])<hypot(other.x-npc.x,other.z-npc.z))
   if(!blocked&&!occupied){
    npc.offset=(npc.offset+npc.dir*speed*dt+npc.route.length)%npc.route.length
    ;[npc.x,npc.y,npc.z]=next
    npc.heading=Math.atan2(dx,dz)
    npc.phase=(npc.phase+speed*dt*9.5)%(2*PI)
    npc.step=min(1,npc.step+dt*6.8)
    npc.walkFor-=dt
    if(npc.walkFor<0){
     npc.pause=.7+2.6*crowdRandom()
     npc.walkFor=12+26*crowdRandom()
     npc.pace=.77+.45*crowdRandom()
    }
    continue
   }
  }
  npc.step=max(0,npc.step-dt*7.5)
 }
}
function hitsVisitor(x,y,z){
 return crowdEnabled&&visitors.some(npc=>abs(npc.y-y)<1.42&&hypot(npc.x-x,npc.z-z)<.59&&hypot(npc.x-x,npc.z-z)<hypot(npc.x-X,npc.z-Z)-.0001)
}
function tick(dt){
 sectors=Y>16?upperSectors:lowerSectors
 const oldX=X,oldZ=Z,oldHeading=heading
 const locked=stepMachine(dt)
 exposure+=((indoors()||inFoyer()?1.07:.96)-exposure)*(1-Math.exp(-dt*2.7))

 updateMascot(dt)
 tickSpray(dt)
 updateCrowd(dt)
 pushHand=max(0,pushHand-dt)
 for(const s of sectors){
  s.open=clamp(s.open+(s.scanned||s.exitPass?1:-1)*dt*2.7,0,1)
  s.doorHold=max(0,s.doorHold-dt)
  const [u,r]=sectorCoords(s,X,Z)
  if(s.swing>.5&&abs(u)<s.half&&abs(r-44.22)<1.02&&Y>3.32&&Y<hallY()+1.92)s.doorHold=max(s.doorHold,.72)
  const next=clamp(s.swing+(s.doorHold>0?1:-1)*dt*(s.doorHold>0?2.45:1.55),0,1)
  if(abs(r-44.22)>3||Y>=hallY()+2.65||!sectorDoorHit(s,X,Z,next,.32))s.swing=next
 }
 for(let o of bays){
 if(o.t>.87&&abs(radius(X,Z))<.66&&hypot(o.x-X,o.z-Z)<2.3)o.open=true
 let next=clamp(o.t+(o.open?1:-1)*dt*.83,0,1)
 if(Y>2.5||!hitsLeaf(o,X,Z,next))o.t=next
 }
 for(let o of panels)o.t=clamp(o.t+(o.open?2:-2)*dt,0,1)
 if(iceSlide>.94&&abs(Z-129.89)<.52&&abs(X)<1.3)iceOpen=true
 iceSlide=clamp(iceSlide+(iceOpen?1:-1)*dt*1.65,0,1)
 boom=min(dist,boom+dt*5);clock+=dt;hold-=dt
 if(ground||vault||climbing)fallPeak=Y;else fallPeak=max(fallPeak,Y)
 roll=max(0,roll-dt)
 
 yaw+=((keys.ArrowRight||0)-(keys.ArrowLeft||0))*dt*2
 pitch=clamp(pitch+((keys.ArrowDown||0)-(keys.ArrowUp||0))*dt,locker()?-1.48:-.29,1.08)
 if(Y<7&&abs(Z-84)<.53&&abs(X)<2.23&&gate>.65)opened=true;gate=clamp(gate+dt*(opened?1.6:-1.6),0,1)
 let forward=locked||paintTask||wheelOpen||mascotLocks()||kickLeft>0?0:(keys.KeyW||0)-(keys.KeyS||0)
 let side=locked||paintTask||wheelOpen||mascotLocks()||kickLeft>0?0:(keys.KeyD||0)-(keys.KeyA||0)
 if(paintTask||mascotLocks()||kickLeft>0)jump=false
 const analog=!forward&&!side&&!locked&&!paintTask&&!wheelOpen&&!orderMenu&&!mascotLocks()&&kickLeft<=0
 if(analog&&mobile.enabled)forward=mobile.pace?1:0
 const mag=hypot(forward,side),fastWalk=analog?mobile.pace===2:keys.ShiftLeft||keys.ShiftRight
 let speed=mag?(fastWalk?6.704:keys.ControlLeft||keys.ControlRight?1.58:4.288):0
 const basis=yaw
 let dx=(sin(basis)*forward+cos(basis)*side)/max(1,mag),dz=(cos(basis)*forward-sin(basis)*side)/max(1,mag)
 if(roll){
  const t=1-roll/.9
  speed=1.65*sin(PI*t)+motion.rollSpeed*(.58*(1-t)+.65*smooth((t-.72)/.28)*Number(!!mag))
  dx=sin(heading);dz=cos(heading)
 }
 if(!climbing&&!roll&&!vault&&(mag||keys.ArrowLeft||keys.ArrowRight)){
  const face=analog&&mag||fastWalk&&forward>0?Math.atan2(dx,dz):yaw
  const delta=face-heading
  heading+=Math.atan2(sin(delta),cos(delta))*(1-Math.exp(-dt*14))
 }
 const atDoor=Y>3.32&&Y<hallY()+1.92&&mag&&tunnelAt(sectors,X,Z)
 if(atDoor){
  const {s,u,r}=atDoor,distToDoor=r-44.22
  const dr=sectorCoords(s,X+dx,Z+dz)[1]-r
  if(abs(u)<s.half-.36&&abs(distToDoor)<.78&&dr*distToDoor<-.075&&(s.cleared||s.exitPass)){
   const dir=distToDoor>0?1:-1
   if(s.swing<.12){
    s.doorDir=dir
    if(s.doorHold===0)pushHand=.58
   }
   if(s.doorDir===dir)s.doorHold=1.15
  }
 }
 let beforeStair=stairPath(X,Z)
 if(beforeStair&&ground&&!roll)speed=min(speed,fastWalk?2.82:2.06)
 let wall=colliders.find(b=>b[6]===2&&inside(b,X+.58*sin(heading),Z+.58*cos(heading))&&b[1]+b[4]>Y+.32)
 let low=wall&&wall[1]+wall[4]-Y<=1.65001
 const frozen=locked||paintTask||mascotLocks()||kickLeft>0||orderMenu
 const [vx,vz]=locomotion(dt,dx,dz,speed,analog&&mobile.enabled||roll,frozen)
 if(!roll&&!vault&&!climbing&&wall&&(keys.Space||jump)&&forward>0){
  if(low&&ground)startVault(wall,fastWalk)
  else if(!low&&wall[4]>1.65){
   const {ux,uz,gap}=obstacleFace(wall)
   if(gap>0&&sin(heading)*ux+cos(heading)*uz>.6){ledge=wall;climbing=true;vy=0}
  }
 }
 if(jump&&ground&&forward<0&&!roll&&!vault&&!frozen)lowerToLedge()
 if(vault)mantle(dt)
 else if(climbing)climbWall(dt,forward,side)
 else{
 const riding=entered&&!inBowl&&liftAt(X,Z)
 if(jump&&ground&&!roll&&!riding){vy=4.88;ground=false}
 function move(x,z){
 if(entered&&!inBowl){
  const next=liftAt(x,z,.2)
  if(next){
   if(abs(next.d)>1.32||abs(next.d)<.22||abs(next.y-Y)>.28||!ground)return
   if(!riding&&(next.dir*(next.r-60.5)>0||min(next.r-53,68-next.r)>.16))return
   X=x;Z=z;return
  }
  if(riding&&riding.r>53.25&&riding.r<67.75)return
 }
 // Outside, only the glazed entrance crosses the shell. The door collider handles opening.
 if(!entered&&!indoors()&&foyerEntry(x,z)&&gate>.65&&Y>3.18)entered=true
 const [mx,my,mz]=mascotLocation()
 if(abs(Y-my)<1.12&&hypot(x-mx,z-mz)<.85&&hypot(x-mx,z-mz)<hypot(X-mx,Z-mz))return
 if(tunnelWallBlocks(x,Y,z,.27)||hitsVisitor(x,Y,z))return
 const path=Y>=hallY()-.34&&Y<hallY()+2.7&&tunnelAt(sectors,x,z,-.19)
 const currentPath=Y>=hallY()-.34&&Y<hallY()+2.7&&tunnelAt(sectors,X,Z,.3)
 let traversing=!!path&&(inBowl?path.r<path.s.mouth+.24:lobbyBlocked(x,Y,z)===false)
 if(indoors()&&currentPath&&path&&path.s===currentPath.s&&path.r>=path.s.mouth+.24&&currentPath.r<path.s.mouth+.24){
  path.s.exitPass=true
  inBowl=false;entered=true;traversing=true
  ticket=0
 }
 const exitingTunnel=!inBowl&&currentPath&&currentPath.r<currentPath.s.mouth+.66&&!path
 if(exitingTunnel&&(currentPath.s.cleared||currentPath.s.exitPass)&&sectorCoords(currentPath.s,x,z)[1]<currentPath.s.mouth+.21){
  inBowl=true;ticket=2;entered=true
  currentPath.s.exitPass=false
  tell('Сектор '+currentPath.s.number)
 }
 if(entered&&!inBowl&&(upstairs()||z>=84.26)&&!traversing&&lobbyBlocked(x,Y,z))return
 if(entered&&!upstairs()&&!inBowl&&z<84.26&&Z>=84.26&&abs(x)>=1.65)return
 if(entered&&!upstairs()&&!inBowl&&z<83.56&&abs(x)<1.65)entered=false
 if(!entered&&!indoors()&&hypot(x/1.22,z-144)<58.25&&!(abs(x)<17.45&&z<101))return
 if(Y<9&&abs(z-84)<.5&&abs(x)<18.4&&abs(x)>1.65)return
 let r=radius(x,z),lane=radialLane(x,z)
 if(indoors()&&!traversing){
 if(Y<2.5&&bays.some(o=>hitsLeaf(o,x,z,o.t)))return
 if(!path&&!currentPath&&!service(x,z)){
  const h=tread(x,z,Y+.33)
  if(Y>20){
   if(h<Y-.48&&ground)return
  }else if(Y>1&&h<Y-.55&&ground)return
  else if(Y<1&&r>2.65&&h<0&&ground&&!(abs(x)<.68&&z>=127.75&&z<128.55))return
  if(seatHit(x,Y,z)||railHit(x,Y,z))return
 }
 if(Y<2.4&&z<127.35&&z>104&&abs(x-15.5)<7.1&&!service(x,z))return
 }
 if(ticket===2&&Y<6&&Z>96&&Z<100&&z>=100&&abs(x)>2.47)return
 for(let b of colliders){
 if(traversing||Y>16)break
 if((b===iceDoor&&iceSlide>.94)||(b===door&&gate>.65))continue
 if(openPanel(b))continue
 if(lane&&indoors()&&b[6]===3&&r>2.0)continue
 if(indoors()&&Y>=3.32&&r>=11.6&&(b[6]===3||b[1]<3.21)&&!(z<114&&abs(x)<3.2&&Y<6))continue
 if(inside(b,x,z)&&b[1]+b[4]>Y+(ground?.32:.03)&&b[1]<Y+1.6)return}
 X=x;Z=z
 for(const s of sectors)if(s.exitPass){
  const [u,r]=sectorCoords(s,x,z)
  if(r>49.72||abs(u)>s.half+.09){
   s.exitPass=false
   for(const gate of allSectors){gate.scanned=false;gate.cleared=false}
  }
 }
 }
 if(riding){
  const {s,d,r,dir}=riding
  const lateral=vx*s.tz-vz*s.tx
  const u=dir>0?clamp(d+lateral*dt,-1.3,-.25):clamp(d+lateral*dt,.25,1.3)
  const t=r+dir*liftSpeed*dt*15/s.run
  ;[X,,Z]=s.point(5+u,t)
  Y=liftHeight(t);vy=0;ground=true
 }else{
  move(clamp(X+vx*dt,-96,96),Z);move(X,clamp(Z+vz*dt,-28,222))
 }
 let y=floor(X,Z,Y+(ground?.32:.03));vy-=11*dt;Y+=vy*dt
 if(ground&&y<=Y&&Y-y<.33){Y=y;vy=0}
 let landed=!ground&&Y<=y&&vy<=0;ground=Y<=y&&vy<=0
 if(landed){
  motion.land=clamp(-vy/6,0,1)
  if(fallPeak-y>1.3&&vy< -4.98){startRoll(hypot(vx,vz));drop=fallPeak-y}
 }
 if(ground){Y=y;vy=0}
 }
 // Filter only camera elevation. Ground contact stays on the actual tread.
 let st=stairPath(X,Z),target=Y
 if(st&&ground)target=st[1]+(st[0]-.5)*st[2]
 cameraY+=(target-cameraY)*(1-Math.exp(-dt*(ground?16:23)))
 jump=false
 animateLong(dt,...(entered&&!inBowl&&liftAt(X,Z)?[0,0]:[X-oldX,Z-oldZ]),beforeStair,st,oldHeading,locked)
 el('ask').textContent=canPickup()?'E   Взять баллончик':paintTask&&!orderMenu?sprayPrompt():orderMenu?menu.map(([n,p],i)=>(i+1)+' · '+n+' '+p+' ₽').join('　　 ')+'　　 Esc · Закрыть':roll?'':nearBay()?(nearBay().open?'E   Закрыть ворота':'E   Открыть ворота для заливочной машины'):bench()?('E   '+(sideDoor().open?'Закрыть':'Открыть')+' · '+(X>0?'Хозяева':'Гости')):nearIce()?(iceOpen?'E   Закрыть калитку':'E   Открыть калитку на лёд'):sectorInteraction()?.hint|| (foodCounter()?'E   Сделать заказ у продавца':near()?(opened?'E   Закрыть двери':'E   Открыть двери'):climbing?'WASD   Перемещение   ·   Отпусти пробел для спуска':vault?'':low?'W + Пробел   Перемахнуть':wall?'W + Пробел   Взобраться':X<-5&&Z>11&&Z<35?'Оранжевая кромка   ·   Удерживай W + Пробел':sprayPrompt())
 if(mobile.enabled){
  const ask=el('ask')
  ask.textContent=paintTask?sprayPrompt().slice(4):orderMenu?'':climbing?'Отпусти прыжок для спуска':wall||low?'Вперёд + прыжок':ask.textContent.replace(/^(?:\[E\] — |E +)/,'').replace(/^(?:F |W |Оранжевая кромка).*/,'')
 }
 el('msg').style.top=indoors()?'auto':'6%';el('msg').style.bottom=indoors()?'2%':'auto'
 el('msg').textContent=locker()&&!mobile.enabled?'V   Сменить вид     ·     H   Интерфейс':Y<1&&Z>126&&Z<129&&X>7&&X<20?'Раздевалка Dragons   ·   За скамейкой хозяев':Y<1&&abs(X+15.5)<1.9&&abs(Z-127)<2?'Гостевая раздевалка   ·   Закрыто':inFoyer()?'Круговое фойе · '+(issuedTicket?'Билет куплен':'Баланс '+cash+' ₽'):indoors()&&Z>113&&Z<118&&Y<4?'↓   К борту по центру    ·    ↑   На ярус по краям':Y>20&&indoors()?'Верхняя галерея':''
 el('area').textContent=locker()?(Z<117?'Раздевалка':'Тоннель игроков'):indoors()&&Y<1&&abs(X)>2&&abs(X)<14&&Z>128.4&&Z<130?(X>0?'Хозяева':'Гости'):indoors()?(Y>5?'Верхняя трибуна':hypot(max(0,abs(X)-22),max(0,abs(Z-144)-6))<8?'На льду':Y<.1?'Галерея у льда':Z>118?'Нижняя трибуна':'Трибуны'):inFoyer()?(liftAt(X,Z)?'Эскалатор':upstairs()?'Фойе · 2 этаж':'Круговое фойе'):Z>84&&Z<100&&abs(X)<10?'Вестибюль':X<-5&&Z>11&&Z<36?'Парк движения':Z>55?'СКА Арена':X>15?'Стадион':'Южная аллея'
}
setTimeout(()=>el('guide').classList.add('faded'),7500)
let map=el('map').getContext('2d')
function hud(){
 let m=map;m.fillStyle='#849454';m.fillRect(0,0,320,320);m.save();m.translate(160,160);m.rotate(-yaw);m.scale(1.26,-1.26);m.translate(-X,-Z)
 function rect(c,x,z,w,d){m.fillStyle=c;m.fillRect(x-w/2,z-d/2,w,d)}
 rect('#dcd6c7',0,0,13,115);rect('#dcd6c7',0,120,205,160);rect('#dcd6c7',0,12,100,5)
 rect('#c47556',52,1,69,67);rect('#62975f',52,1,62,58)
 rect('#c8c0ab',-33,14,7,80);rect('#ece8da',52,1,1,52);
 m.strokeStyle='#e2e4d6';m.lineWidth=.85;m.strokeRect(24,-25,56,52);m.beginPath();m.arc(52,1,7,0,PI*2);m.stroke()
 for(let b of scene.bounds)if(b[3]<.38&&b[4]>2.5&&b[5]<1){m.fillStyle='#496439';m.beginPath();m.arc(b[0],b[2],2.3,0,PI*2);m.fill()}
 for(let b of boundsForMap)rect('#b68050',b[0],b[2],b[3],b[5])
 for(let [r,c] of [[76,'#657787'],[71,'#eeeeea'],[51,'#a4b9c9'],[44,'#cbd6da']]){m.fillStyle=c;m.beginPath();m.arc(0,144,r,0,2*PI);m.fill()}
 rect('#ffa329',0,81,5,5)
 if(indoors()||inFoyer()||Z>83&&Z<100&&abs(X)<10){
 m.restore();m.save();m.fillStyle='#192137';m.fillRect(0,0,320,320);m.translate(160,160);m.rotate(-yaw);m.scale(4,-4);m.translate(-X,-Z)
 for(let [d,c] of [[32.7,'#a8b6c8'],[27.2,'#913c51'],[16,'#a8b6c8'],[11.6,'#2458ac'],[2.4,'#526377']]){
 m.beginPath();m.roundRect(-30-d,130-d,60+2*d,28+2*d,8+d);m.fillStyle=c;m.fill()
 }
 if(inFoyer()){
 m.lineWidth=7;m.strokeStyle='#e7e1d3'
 m.beginPath();m.ellipse(0,144,(upstairs()?69.15:53.15)*1.22,upstairs()?69.15:53.15,0,0,2*PI);m.stroke()
 }
 if(Y<2){rect('#f9ad55',15.5,111,12,12);rect('#f9ad55',15.5,122,3,11);rect('#387ed4',-8,129,12,1.6);rect('#e34440',8,129,12,1.6)}
 rect('#516779',0,144,65,33);rect('#e3f2ff',0,144,60,28);rect('#d14046',0,144,.4,28)
 rect(iceOpen?'#22caad':'#ff7935',0,130,3,1);rect('#b9a593',0,100,6,36);rect('#b9a593',0,115.9,22,4);rect('#98acbf',0,123,3.6,10)
 for(let s of [-1,1])rect('#e8cd90',s*6.5,108,3.3,12)
 for(const s of lifts){
  const [x,,z]=s.point(5,upstairs()?68:53)
  rect('#47d5ff',x,z,2.4,2.4)
 }
 for(const s of sectors){const [x,,z]=inFoyer()?s.point(0,49.5):s.mapPoint;rect(s.cleared?'#4ef5ab':'#ff7935',x,z,1.3,1.3)}
 }
 m.restore();m.save();m.translate(160,160);m.rotate(heading-yaw);m.beginPath();m.moveTo(0,-18);m.lineTo(13,13);m.lineTo(0,8);m.lineTo(-13,13);m.closePath();m.strokeStyle='#25394c';m.lineWidth=5;m.stroke();m.fillStyle='#fff';m.fill();m.restore()
}
const boundsForMap=scene.bounds.filter(b=>b[6]===2)
function renderHeight(){
 let st=stairPath(X,Z)
 if(!st||!ground)return Y
 let offset=(st[0]%1-.5)*st[2]
 return Y+offset*clamp(hypot(dxVisual,0),0,1)
}
// Solid envelope of the four recessed shutter portals, including trim.
function portalBlocksCamera(x,y,z){
 const dx=abs(x)-22,dz=abs(z-144)-6
 if(dx<0||dz<0||y>3.56)return false
 const r=hypot(dx,dz)
 return r>=10.08&&r<=19.24&&abs(Math.atan2(dx,dz)-7*PI/30)<=PI/15+.22/r
}
let hallBoom=3.35,lastCameraTime=-1
function ridePitch(ride,yaw,pitch){
 if(!ride)return pitch
 const slope=clamp(min(ride.r-53,68-ride.r)/1.7,0,1)
 const along=sin(yaw)*ride.s.tx+cos(yaw)*ride.s.tz
 return clamp(pitch-smooth(slope)*Math.atan(upperRise*along/ride.s.run),-1.18,1.22)
}
function foyerCamera(origin,front,blocked,distance,time){
 const dt=lastCameraTime<0?.016:clamp(time-lastCameraTime,0,.1)
 lastCameraTime=time
 const sample=t=>origin.map((n,j)=>n-front[j]*t)
 let limit=distance+.42
 for(let t=.04;t<limit;t+=.045){
  if(blocked(...sample(t))){limit=t-.045;break}
 }
 const target=clamp(limit-.38,.05,distance)
 hallBoom+=(target-hallBoom)*(1-Math.exp(-dt*(target<hallBoom?22:5)))
 hallBoom=clamp(hallBoom,0,max(0,limit-.065))
 return sample(hallBoom)
}
function draw(){
 if(indoors()||inFoyer()||Z>75)requestKit()
 if(!indoors()&&!inFoyer())heroPass()
 const highRes=interaction&&!interaction.m.shop&&interaction.t===1
 const width=canvas.clientWidth,height=canvas.clientHeight
 const r=highRes?min(devicePixelRatio,3,3840/width,2160/height):min(devicePixelRatio,[.78,1,1.5,2][quality],[960,1366,1750,2560][quality]/width)
 const w=Math.floor(width*r),h=Math.floor(height*r)
 if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
 g.viewport(0,0,w,h);g.clear(g.DEPTH_BUFFER_BIT)
 const ride=entered&&!inBowl&&liftAt(X,Z)
 const viewPitch=ridePitch(ride,yaw,pitch)
 let front=[sin(yaw)*cos(viewPitch),-sin(viewPitch),cos(yaw)*cos(viewPitch)],right=[cos(yaw),0,-sin(yaw)],up=[sin(yaw)*sin(viewPitch),cos(viewPitch),cos(yaw)*sin(viewPitch)]
 let closeView=mobile.inspect||inspect&&locker(),stadium=indoors()
 const playerPass=Y>3.32&&Y<hallY()+1.77&&tunnelAt(sectors,X,Z,1.3)
 const passageBlend=playerPass?clamp((playerPass.s.mouth-playerPass.r)/1.3,0,1):1
 const focus=closeView?1.52:locker()?1.28:1.48-.24*sin(PI*roll/.9)+(stadium?.2*clamp((Z-106)/8,0,1)*passageBlend:0)
 let eye=[X,cameraY+focus,Z]
 function blocked(u,h,v){
 if(entered&&!inBowl){
  const shaft=liftAt(u,v,.35)
  if(shaft)return abs(shaft.d)>liftSide-.19||h<shaft.y+.32||h>shaft.y+hallClearance-.26||abs(shaft.d)<.13&&h<shaft.y+1.08
  if(ride){
   const [q,r]=ride.s.coords(u,v)
   if(r>53&&r<68)return true
   const base=liftHeight(r)
   return h<base+.25||h>base+hallClearance-.25||abs(q-5)>4.8
  }
  if(h>hallY()+hallClearance-.24&& !tunnelAt(sectors,u,v))return true
 }
 if(tunnelWallBlocks(u,h,v,.14))return true
 const cameraPath=tunnelAt(sectors,u,v)
 if(cameraPath&&Y>=hallY()-.3&&Y<hallY()+2.6){
  if(h<cameraPath.s.height(cameraPath.r)-.1||h>cameraPath.s.height(cameraPath.r)+2.95)return true
  return h<hallY()+2.62&&abs(cameraPath.r-44.22)<3.15&&sectorDoorHit(cameraPath.s,u,v,cameraPath.s.swing,.16)
 }
 // Classify each point of the camera ray independently at a tunnel mouth.
 // The camera is often still in the bowl when the player enters the passage.
 const rayInBowl=stadium||playerPass&&sectorCoords(playerPass.s,u,v)[1]<playerPass.s.mouth
 if(!rayInBowl&&inFoyer()&&lobbyBlocked(u,h,v,true))return true
 if(rayInBowl&&portalBlocksCamera(u,h,v))return true
 if(rayInBowl&&h<2.58&&bays.some(o=>hitsLeaf(o,u,v,o.t,.145)))return true
 if(rayInBowl&&!locker()&&!(Y<2&&service(u,v))){
 let r=hypot(max(0,abs(u)-22),max(0,abs(v-144)-6))-8
 if(tread(u,v,h+1.5)>h-.15||abs(r)<.14&&h<2.55&&!bays.some(o=>hypot(o.x-u,o.z-v)<1.57)&&!(iceSlide>.94&&abs(u)<.9&&v<144))return true
 }
 return colliders.some(b=>b[6]!==3&&!openPanel(b)&&!(b===iceDoor&&iceSlide>.94)&&!(b===door&&gate>.65)&&h>b[1]-.12&&h<b[1]+b[4]+.12&&inside(b,u,v,.13))
 }
 if(!closeView&&inFoyer()){
  eye=foyerCamera(eye,front,blocked,dist,clock)
 }else if(!closeView){
 // Never start the camera at the target. Orbit up if an obstacle
 // leaves less than a shoulder's clearance behind the player.
 const base=renderHeight(),safe=1.03
 let reach=0
 for(let t=.06;t<=max(boom,safe)+.001;t+=.04){
 let e=[X-front[0]*t,cameraY+focus-front[1]*t,Z-front[2]*t]
 if(blocked(...e))break
 reach=t;eye=e
 }
 if(reach<safe||hypot(eye[0]-X,eye[2]-Z,eye[1]-clamp(eye[1],base,base+1.77))<.58){
 let angle=max(pitch,Math.acos(min(1,reach/safe)))
 for(;angle<PI/2;angle+=.055){
 let d=safe*cos(angle)
 let e=[X-sin(yaw)*d,base+1.46+safe*sin(angle),Z-cos(yaw)*d]
 if(blocked(...e))continue
 // Check the whole alternative sightline, including the lintel.
 let clear=true
 for(let f=.05;f<1;f+=.05){
 if(blocked(X+(e[0]-X)*f,base+1.46+safe*sin(angle)*f,Z+(e[2]-Z)*f)){clear=false;break}
 }
 if(clear)break
 }
 angle=min(PI/2,angle)
 front=[sin(yaw)*cos(angle),-sin(angle),cos(yaw)*cos(angle)]
 up=[sin(yaw)*sin(angle),cos(angle),cos(yaw)*sin(angle)]
 eye=[X-front[0]*safe,base+1.46-front[1]*safe,Z-front[2]*safe]
 }
 boom=max(safe,min(boom,reach+.05))
 }
 if(mascotUsesCamera()){
  const shot=mascotCamera(eye,front,right,up)
  eye=shot.eye;front=shot.front;right=shot.right;up=shot.up
 }else mascot.camera=null
 if(interaction)[eye,front,right,up]=machineCamera(eye,front,right,up)
 for(let p of [sky,main]){
 g.useProgram(p);g.uniform3fv(loc('front',p),front);g.uniform3fv(loc('rightV',p),right);g.uniform3fv(loc('upV',p),up);let lens=locker()?(closeView?1.45:1.55):1.98;g.uniform2f(loc('scale',p),lens*h/w,lens)
 if(p===sky){g.disable(g.DEPTH_TEST);g.bindVertexArray(null);g.drawArrays(g.TRIANGLES,0,3);g.enable(g.DEPTH_TEST)}
 }
 g.uniform1f(loc('exposure'),exposure)
 g.uniform3fv(loc('eye'),eye);g.uniform3f(loc('player'),X,renderHeight(),Z);g.uniform1f(loc('head'),heading);g.uniform1f(loc('gate'),gate);g.uniform1f(loc('clock'),clock);g.uniform1f(loc('liftPhase'),clock*liftSpeed*liftSteps);g.uniform4fv(loc('liftFrames[0]'),liftFrames);g.uniform1f(loc('iceSlide'),iceSlide);g.uniform1f(loc('home'),panels[1].t);g.uniform1f(loc('away'),panels[0].t);for(let j=0;j<8;j++){
 let o=bays[j%4],{x,z,c,b}=leaf(o,j<4?-1:1,o.t)
 hinges.set([x,z,c,b],j*4)
 }
 paintMachines()
 g.uniform4fv(loc('hinges[0]'),hinges);g.uniform1fv(loc('sectorOpen[0]'),sectors.map(s=>s.open))
 for(const s of allSectors)for(const side of [-1,1]){
  const h=sectorLeaf(s,side,s.swing)
  sectorDoorHinges.set([h.x,h.z,h.c,h.b],4*(s.id+(s.upper?16:0)+(side<0?0:8)))
 }
 g.uniform4fv(loc('sectorDoorHinges[0]'),sectorDoorHinges)
 for(let i=0;i<visitors.length;i++){
  const npc=visitors[i]
  crowdPose.set([npc.x,npc.y,npc.z,npc.heading],i*4)
  crowdGait.set([npc.phase,npc.step,0,npc.zone==='plaza'?1:0],i*4)
 }
 g.uniform4fv(loc('npcPose[0]'),crowdPose)
 g.uniform4fv(loc('npcGait[0]'),crowdGait)
 mascotTransform();g.uniform4fv(loc('mascotParts[0]'),mascotPose);g.uniformMatrix4fv(loc('mascotLimbs[0]'),false,mascotLimbs)
 g.uniform1i(loc('pass'),0);g.bindVertexArray(land)
 const viewLens=locker()?(closeView?1.45:1.55):1.98
 visibleBatches(eye,front,right,up,viewLens*h/w,viewLens)
 drawTicketShells(eye,front)
 g.uniform4fv(loc('bones[0]'),doorPushPose());g.uniform1i(loc('pass'),1);g.bindVertexArray(man);if(!closeView&&(!inFoyer()||hallBoom>.55)&&(!interaction||interaction.t<.44))g.drawElements(g.TRIANGLES,ni,g.UNSIGNED_INT,0)
 const lens=locker()?(closeView?1.45:1.55):1.98
 drawArena(eye,front,right,up,[lens*h/w,lens])
 drawMerch(eye,front,right,up,[lens*h/w,lens])
 drawSpray(eye,front,right,up,[lens*h/w,lens])
 if(!inBowl&&Y<9&&Z<98&&abs(X)<42){
  g.useProgram(main);g.bindVertexArray(land);g.uniform1i(loc('pass'),0)
  g.enable(g.BLEND);g.blendFunc(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA);g.depthMask(false)
  const start=scene.groups[scene.groups.length-1][2]
  g.drawElements(g.TRIANGLES,scene.idx.length-start,g.UNSIGNED_INT,start*4)
  g.depthMask(true);g.disable(g.BLEND)
 }
 hud()
}
try{initSprayGraphics()}catch(error){
 console.error(error)
 tell('Графика баллончика недоступна')
}
if(location.hash==='#spray'){
 reset(3);entered=true;opened=true;gate=1
 const a=PI/8
 X=sin(a)*50.31*1.22;Z=144-cos(a)*50.31;Y=cameraY=3.63
 heading=yaw=-a;pitch=.12;itemCan=true
 el('info').classList.remove('tutorial')
}
if(location.hash==='#terminal'){
 reset(3);entered=true;opened=true;gate=1;[X,Y,Z]=terminals[0].point(1.34,0);cameraY=Y;yaw=heading=-terminals[0].angle;pitch=.12
 el('info').classList.remove('tutorial')
}
mascotLoad()
for(let i=0;i<3;i++)el('mascotAnswer'+i).onclick=()=>chooseMascotAnswer(i)
if(location.hash==='#mascot'){
 reset(3);entered=true;opened=true;gate=1
 ;[X,Y,Z]=sectors[6].point(-6.01,53.79)
 cameraY=Y;yaw=heading=PI;pitch=.12
 el('info').classList.remove('tutorial')
}
if(location.hash==='#merch'){
 reset(3);entered=true;opened=true;gate=1
 const [x,z,nx,nz]=merchSites[3]
 X=x-2.12*nx-1.45*nz;Z=z-2.12*nz+1.45*nx
 Y=cameraY=3.63;yaw=heading=Math.atan2(nx,nz)+.045;pitch=.115;dist=boom=2.62
 el('info').classList.remove('tutorial')
}
if(location.hash==='#shop'){
 reset(3);entered=true;opened=true;gate=1
 const m=shopMachines[3]
 ;[X,Y,Z]=m.point(1.25,0)
 cameraY=Y;yaw=heading=-m.angle;pitch=.12;dist=boom=2.2
 el('info').classList.remove('tutorial')
}
if(location.hash==='#food'){
 reset(3);entered=true;opened=true;gate=1
 ;[X,Y,Z]=sectors[0].point(-9.78,53.18)
 cameraY=Y;yaw=heading=PI;pitch=.21;dist=boom=1.65
 el('info').classList.remove('tutorial')
}
if(location.hash==='#foyer'){
 reset(3);entered=true;opened=true;gate=1;X=-6.1;Z=90.85;Y=cameraY=3.63;yaw=heading=.86;pitch=.065
 el('info').classList.remove('tutorial')
}
if(location.hash==='#gates'){
 reset(3);ticket=2;Y=cameraY=.05
 X=22+5.8*sin(7*PI/30);Z=138-5.8*cos(7*PI/30)
 heading=yaw=PI-7*PI/30;pitch=.1
 el('info').classList.remove('tutorial')
}
if(location.hash==='#locker')onkeydown({code:'Digit4'})
MOBILE_CONTROLLER
let stamp=performance.now()
function loop(now){let dt=clamp((now-stamp)*.001,0,.12);const elapsed=clamp((now-stamp)*.001,0,1);stamp=now;news.update(elapsed);dt*=settingsOpen?0:wheel.update(dt);while(dt>0){tick(min(.016,dt));dt-=.016}mobile.update();draw();requestAnimationFrame(loop)}
requestAnimationFrame(loop)
</script></html>
