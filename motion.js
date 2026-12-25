// Bind-space axes in body.bin are forward, right, up (centimetres).
const rig=new Map([[1,[0,0,71.957]],[2,[0,0,79.531]],[5,[0,0,121.948]]])
for(const sign of [-1,1]){
 const arm=sign===1?26:7,leg=sign===1?48:44
 rig.set(arm,[0,sign*18.179,112.101])
 rig.set(arm+1,[0,sign*34.524,95.244])
 rig.set(arm+2,[0,sign*48.761,80.562])
 rig.set(leg,[0,sign*8.332,72.714])
 rig.set(leg+1,[1.515,sign*9.847,40.144])
 rig.set(leg+2,[0,sign*11.362,7.574])
}
const smooth=t=>(t=clamp(t,0,1),t*t*(3-2*t))
const motion={vx:0,vz:0,turn:0,lean:0,land:0,pace:0,feet:[null,null],stride:0,rollSpeed:0,clip:'idle'}
const blendPose=mix.slice()
function resetMotion(){
 Object.assign(motion,{vx:0,vz:0,turn:0,lean:0,land:0,pace:0,feet:[null,null],stride:0,clip:'idle'})
 blendPose.set(frames.subarray(0,624));mix.set(blendPose)
}
function joint(id){
 const p=rig.get(id),i=id*12
 return [0,4,8].map(j=>mix[i+j]*p[0]+mix[i+j+1]*p[1]+mix[i+j+2]*p[2]+mix[i+j+3])
}
const unit3=a=>sprayScale(a,1/max(1e-6,hypot(...a)))
function rotateChain(start,end,pivot,axis,angle){
 const [x,y,z]=axis,c=cos(angle),s=sin(angle),u=1-c
 for(let b=start*12;b<end*12;b+=12)for(let k=b;k<b+4;k++){
  const w=Number(k===b+3),a=mix[k]-w*pivot[0],d=mix[k+4]-w*pivot[1],e=mix[k+8]-w*pivot[2]
  const f=(a*x+d*y+e*z)*u
  mix[k]=a*c+s*(y*e-z*d)+x*f+w*pivot[0]
  mix[k+4]=d*c+s*(z*a-x*e)+y*f+w*pivot[1]
  mix[k+8]=e*c+s*(x*d-y*a)+z*f+w*pivot[2]
 }
}
function alignBone(i,end,origin,current,goal){
 const a=unit3(spraySub(current,origin)),b=unit3(spraySub(goal,origin))
 const axis=sprayCross(a,b),length=hypot(...axis)
 if(length>1e-6)rotateChain(i,end,origin,unit3(axis),Math.atan2(length,sprayDot(a,b)))
}
// Solve the shoulder/elbow or hip/knee triangle. Clamp reach instead of
// stretching the bind pose. End rotations can be isolated for flat soles.
function solveLimb(i,end,target,pole,amount){
 const a=joint(i),b=joint(i+1),c=joint(i+2)
 const l=hypot(...spraySub(b,a)),r=hypot(...spraySub(c,b))
 const goal=sprayAdd(c,sprayScale(spraySub(target,c),amount))
 const delta=spraySub(goal,a),axis=unit3(delta)
 const reach=clamp(hypot(...delta),abs(l-r)+.01,l+r-.01)
 const along=(l*l-r*r+reach*reach)/(2*reach)
 const bend=unit3(spraySub(pole,sprayScale(axis,sprayDot(axis,pole))))
 const middle=sprayAdd(a,sprayAdd(sprayScale(axis,along),sprayScale(bend,Math.sqrt(max(0,l*l-along*along)))))
 alignBone(i,end,a,b,middle)
 alignBone(i+1,end,joint(i+1),joint(i+2),sprayAdd(a,sprayScale(axis,reach)))
}
function translatePose(side,up){
 for(let i=12;i<624;i+=12){mix[i+7]+=side;mix[i+11]+=up}
}
function clipSample(id,t){
 const f=[0,73,104,125,150,183,206,234,259][id]+[72,30,20,24,32,22,27,24,24][id]*clamp(t,0,.99999)
 const index=Math.floor(f),p=index*624,d=f-index
 return j=>frames[p+j]*(1-d)+frames[p+624+j]*d
}
function animateLong(dt,dx,dz,beforeStair,st,oldHeading,locked){
 const m=motion,travel=hypot(dx,dz),speed=travel/dt,turn=Math.atan2(sin(heading-oldHeading),cos(heading-oldHeading))/dt
 const moving=speed>.035,stairs=ground&&moving&&st&&beforeStair&&abs(st[0]-beforeStair[0])>.0001
 const run=smooth((speed-1.95)/1.7),sprint=smooth((speed-4.45)/2.1)
 const cycle=1.02+.18*min(speed,2)+run*.82+sprint*.72
 const angle=heading,cs=cos(angle),sn=sin(angle)
 const forward=(sn*dx+cs*dz)/(travel||1),side=(cs*dx-sn*dz)/(travel||1)
 const braking=clamp((m.pace-speed)*.23,0,1)
 m.turn+=(clamp(turn,-6,6)-m.turn)*(1-Math.exp(-dt*12))
 m.pace+=(speed-m.pace)*(1-Math.exp(-dt*9))
 m.land*=Math.exp(-dt*9)
 m.stride=(m.stride+travel/cycle+(!moving?abs(turn)*dt*.21:0))%1
 const turning=!moving&&abs(m.turn)>.33
 const state=roll?6:vault?5:climbing?4:!ground?3:stairs?(st[0]>beforeStair[0]?7:8):moving||turning?1:0
 dxVisual+=(Number(!!stairs)-dxVisual)*min(1,dt*19)
 if(prev!==state)phase=0
 prev=state
 phase=(phase+dt*(state===4?(moving?1.26:0):state===3?1.15:.32))
 phase=state===3?min(.999,phase):phase%1
 if(state===1)phase=m.stride
 if(stairs)phase=(((state===7?st[0]:-st[0])*.5+.25)%1+1)%1
 if(vault)phase=vault.down?1-vault.t:vault.t
 if(roll)phase=1-roll/.9
 m.clip=['idle',turning?'turn':sprint>.48?'sprint':run>.5?'run':'walk','run','jump','climb','vault','roll','up','down'][state]
 const sample=clipSample(state,phase),jog=clipSample(2,phase),rest=clipSample(0,clock*.32%1)
 const motionWeight=turning?.21:clamp(speed/1.46,0,1)
 const alpha=roll||vault?1:1-Math.exp(-dt*(state===1?34:22))
 for(let i=0;i<624;i++){
  let value=sample(i)
  if(state===1)value=rest(i)+(value*(1-run)+jog(i)*run-rest(i))*motionWeight
  blendPose[i]+=(value-blendPose[i])*alpha
 }
 mix.set(blendPose)
 if(state>1&&state<7)m.feet.fill(null)
 if(roll){
  const tuck=smooth(phase/.21)*(1-smooth((phase-.67)/.33))
  rotateChain(2,44,joint(2),[0,0,1],-.28*tuck)
  if(phase<.32)solveLimb(26,44,[43,12,8],[-1,1,.25],smooth(phase/.15)*(1-smooth((phase-.17)/.15)))
  return
 }
 if(climbing||vault){
  const top=climbing?ledge[1]+ledge[4]:vault.top
  const gap=climbing?.32:vault.gap-(X-vault.a)*sn-(Z-vault.b)*cs
  const h=top-renderHeight()
  for(let i=0;i<2;i++){
   const sign=i?1:-1,arm=i?26:7,leg=i?48:44
   const reach=climbing?1:smooth(phase/.17)*(1-smooth((phase-.39)/.22))
   const step=climbing?sign*sin(phase*PI*2):0
   const height=min(h*100+6,133+step*13)
   solveLimb(arm,arm+18,[gap*100-1,sign*(climbing?19:25),height],[-1,sign*1.1,-.28],reach)
   if(climbing)solveLimb(leg,leg+4,[gap*100-13,sign*13,29-step*15],[1,sign*.47,0],1)
   else if(h>0&&gap<.48&&gap>0)solveLimb(leg,leg+4,[min(gap*100-11,14),sign*16,22+8*sign],[1,sign*.6,0],smooth(phase/.18)*(1-smooth((phase-.26)/.19)))
  }
  return
 }
 if(!ground)return
 const sway=sin(phase*PI*2)
 translatePose(state?1.7*cos(phase*PI*2):.7*sway,-m.land*11-braking*5-(state?2:0)+sprint*1.6)
 const spine=joint(2)
 rotateChain(2,44,spine,[0,1,0],.17*sprint-.13*braking+.095*m.land)
 rotateChain(2,44,spine,[1,0,0],-.032*m.turn*min(1,speed*.3))
 rotateChain(5,6,joint(5),[0,0,1],.045*m.turn+.024*sin(clock*1.62))
 if(sprint)for(const arm of [7,26])rotateChain(arm,arm+18,joint(arm),[0,1,0],(arm===7?1:-1)*sway*.27*sprint)
 for(let i=0;i<2;i++){
  const sign=i?1:-1,leg=i?48:44
  const half=stairs?.23:.26-.135*run-.027*sprint
  const t=(phase+(i?.5:0)+1)%1-.5,stance=abs(t)<=half
  const swing=clamp((abs(t)-half)/(.5-half),0,1)
  const lift=sin(PI*swing*.5)**2

  const stride=stairs?min(.61,st[2]*2.65):cycle*half*2
  const offset=-Math.sign(t)*stride*.5*(stance?abs(t)/half:cos(swing*PI*.5))
  let a=state?offset*forward:0,b=sign*.113+(state?offset*side:0)
  if(!state||locked){m.feet[i]=null;a=0}
  else if(stance){
   const foot=m.feet[i]??={x:X+a*sn+b*cs,z:Z+a*cs-b*sn}
   a=(foot.x-X)*sn+(foot.z-Z)*cs;b=(foot.x-X)*cs-(foot.z-Z)*sn
   if(hypot(a,b)>.49)m.feet[i]=null
  }else m.feet[i]=null
  const x=X+a*sn+b*cs,z=Z+a*cs-b*sn
  const floorY=floor(x,z,Y+.32)
  const step=clamp(floorY-renderHeight(),-.25,.31)
  const up=state?lift*(stairs?19:turning?4:7+run*10+sprint*6):0
  const target=[100*a,100*b,8.2+100*step+up]
  if(!state&&!m.land&&!braking)continue
  if(stance&&state){
   const hip=joint(leg),flat=(target[0]-hip[0])**2+(target[1]-hip[1])**2
   const excess=hip[2]-target[2]-Math.sqrt(max(0,64.7**2-flat))
   if(excess>0)translatePose(0,-min(excess,10))
  }
  solveLimb(leg,leg+4,target,[1,.09*sign,0],1)
  const pitch=state?clamp(t/half,-1,1)*(.12+run*.13)*(1-lift):0
  const foot=joint(leg+2),row=(leg+2)*12
  const sole=[mix[row],mix[row+4],mix[row+8]]
  alignBone(leg+2,leg+4,foot,sprayAdd(foot,sole),sprayAdd(foot,[cos(pitch),0,-sin(pitch)]))
 }
}

function locomotion(dt,dx,dz,speed,direct,blocked){
 const m=motion,rate=blocked||direct?1:1-Math.exp(-dt*(ground?(speed?16:21):4.2))
 m.vx+=(dx*speed-m.vx)*rate;m.vz+=(dz*speed-m.vz)*rate
 if(blocked||climbing||vault){m.vx=m.vz=0}
 if(hypot(m.vx,m.vz)<.022)m.vx=m.vz=0
 return [m.vx,m.vz]
}
function startRoll(speed){
 motion.rollSpeed=clamp(speed,2.4,6.704)
 roll=.9
}
function obstacleFace(b){
 const faceZ=abs(Z-b[2])-b[5]/2>abs(X-b[0])-b[3]/2
 const s=Math.sign(faceZ?b[2]-Z:b[0]-X)
 const depth=faceZ?b[5]:b[3],top=b[1]+b[4]
 const gap=(faceZ?abs(b[2]-Z):abs(b[0]-X))-depth/2
 return {ux:faceZ?0:s,uz:faceZ?s:0,depth,top,gap}
}
function startVault(b,running){
 const {ux,uz,depth,top,gap}=obstacleFace(b)
 const over=depth<=1.26,step=over?depth+.51:min(.68,depth*.5)
 const x=X+ux*(gap+step),z=Z+uz*(gap+step)
 const y=over?floor(x,z,top):top
 if(gap<=0||sin(heading)*ux+cos(heading)*uz<.53||y<Y-1.68)return false
 for(let i=1;i<=12;i++){
  const t=i/12,px=X+t*(x-X),pz=Z+t*(z-Z),base=i===12?y:top
  if(colliders.some(q=>q!==b&&inside(q,px,pz,.24)&&q[1]+q[4]>base+.04&&q[1]<top+1.67))return false
 }
 vault={a:X,b:Z,h:Y,x,z,y,top,gap,t:0,d:(running?.55:.71)+.18*(top-Y)+.13*over,angle:Math.atan2(ux,uz),over}
 climbing=ground=false;vy=0
 return true
}
function mantle(dt){
 const o=vault,t=o.t=min(1,o.t+dt/o.d)
 if(o.down){
  X=o.a+(o.x-o.a)*smooth(t/.48);Z=o.b+(o.z-o.b)*smooth(t/.48)
  Y=o.h+(o.y-o.h)*smooth((t-.44)/.56)
  if(t===1){ledge=o.down;vault=null;climbing=true}
  return
 }
 // Close the distance, pull up on the near lip, then cross the top.
 const reach=(o.gap-.32)*smooth(t/.21),travel=smooth((t-.34)/.56)
 const lift=o.top-.72,high=o.top+.065
 X=o.a+reach*sin(o.angle)*(1-travel)+(o.x-o.a)*travel
 Z=o.b+reach*cos(o.angle)*(1-travel)+(o.z-o.b)*travel
 Y=o.h+(lift-o.h)*smooth(t/.21)+(high-lift)*smooth((t-.21)/.34)+(o.y-high)*smooth((t-.81)/.19)
 heading+=Math.atan2(sin(o.angle-heading),cos(o.angle-heading))*min(1,dt*22)
 ground=false
 if(t>=1){
  vault=null;ground=true;motion.land=.52
  motion.vx=sin(heading)*(o.over?2.4:.75);motion.vz=cos(heading)*(o.over?2.4:.75)
 }
}
function climbWall(dt,forward,side){
 const b=ledge,{ux,uz,gap,top}=obstacleFace(b)
 if(!keys.Space){climbing=false;vy=0;return}
 const angle=Math.atan2(ux,uz)
 heading+=Math.atan2(sin(angle-heading),cos(angle-heading))*min(1,dt*18)
 const pull=clamp(gap-.32,-dt*2.7,dt*2.7)
 let x=X+ux*pull,z=Z+uz*pull
 if(uz)x=clamp(x+dt*side*1.14*uz,b[0]-b[3]/2+.23,b[0]+b[3]/2-.23)
 else z=clamp(z-dt*side*1.14*ux,b[2]-b[5]/2+.23,b[2]+b[5]/2-.23)
 x=X+clamp(x-X,-2.7*dt,2.7*dt);z=Z+clamp(z-Z,-2.7*dt,2.7*dt)
 if(!colliders.some(q=>q!==b&&inside(q,x,z,.23)&&q[1]+q[4]>Y+.05&&q[1]<Y+1.4)){X=x;Z=z}
 ground=false
 const base=floor(X,Z,Y+.02)
 Y=clamp(Y+dt*forward*1.37,base,max(base,top-1.31))
 if(Y>=top-1.311&&forward>0&&gap<.41)startVault(b,true)
 else if(Y<=base&&forward<0){climbing=false;ground=true}
}

// Back onto a free edge while facing the platform. Keep the hanging pose
// until the player lowers with S, climbs with W, or releases the grip.
function lowerToLedge(){
 const b=colliders.find(b=>b[6]===2&&inside(b,X,Z,.24)&&abs(Y-b[1]-b[4])<.03)
 if(!b||Y<1.38)return false
 const z=abs(cos(heading))>abs(sin(heading))
 const ux=z?0:Math.sign(sin(heading)),uz=z?Math.sign(cos(heading)):0
 const gap=(b[0]-X)*ux+(b[2]-Z)*uz-(z?b[5]:b[3])*.5
 if(gap<-.46||gap>.28)return false
 const x=X+ux*(gap-.32),q=Z+uz*(gap-.32)
 if(floor(x,q,Y+.03)>Y-1.3||colliders.some(o=>o!==b&&inside(o,x,q)&&o[1]<Y+1.6&&o[1]+o[4]>Y-1.31))return false
 vault={down:b,a:X,b:Z,x,z:q,h:Y,y:Y-1.31,top:Y,gap,t:0,d:.89,angle:Math.atan2(ux,uz)}
 ground=false;vy=0
 return true
}
