
const mascotQuestData={
 id:'mascot207',title:'Разоблачение маскота',objective:'Узнай, зачем он здесь, и выполни его поручение.',
 opening:'Ну всё… раскрыл. Ладно, ты прошёл первую проверку. Держи задание.',
 answers:['Что за задание?','Так вот кто скрывался под маской!','Поговорим позже.']
}
const mascotSave='upyr.mascot207.v1'
let mascot={state:'Idle',revealed:false,accepted:false,completed:false,elapsed:0,facing:0,camera:null,maskOff:false,remaskTime:null}
let kickLeft=0,kickContact=false,mascotJournal=false,mascotSound=null
const mascotPose=new Float32Array(20)
function mascotLocation(){return lowerSectors[6].point(-4.5,53.79,3.63)}

function mascotReadProgress(){
 const states=[]
 for(const key of ['localStorage','sessionStorage']){
  try{states.push(JSON.parse(window[key].getItem(mascotSave)||'null'))}catch{}
 }
 try{states.push(history.state?.upyrMascot207)}catch{}
 const completed=states.some(s=>s?.revealed===true&&s.accepted===true&&s.completed===true)
 const accepted=completed||states.some(s=>s?.revealed===true&&s.accepted===true)
 const revealed=accepted||states.some(s=>s?.revealed===true)
 return {revealed,accepted,completed}
}
function mascotLoad(){
 const saved=mascotReadProgress()
 mascot.revealed||=saved.revealed
 mascot.accepted||=saved.accepted
 mascot.completed||=saved.completed
 if(mascot.revealed&&!isMascotScene()&&mascot.state!=='Dialogue')
  mascot.state=mascot.completed?'QuestCompleted':mascot.accepted?'QuestAccepted':'QuestAvailable'
}
function mascotSaveProgress(){
 const value={revealed:mascot.revealed,accepted:mascot.accepted,completed:mascot.completed}
 for(const key of ['localStorage','sessionStorage']){
  try{window[key].setItem(mascotSave,JSON.stringify(value))}catch{}
 }
 // The history entry covers a refresh in browsers that block file-site storage.
 try{history.replaceState({...history.state,upyrMascot207:value},'')}catch{}
}
function isMascotScene(){return mascot.state==='HitReaction'||mascot.state==='Unmasking'}
function mascotUsesCamera(){return (isMascotScene()&&!mascot.revealed)||mascot.state==='Dialogue'}
function mascotLocks(){return isMascotScene()||mascot.state==='Dialogue'||mascotJournal}
function mascotNearby(distance){
 const [x,y,z]=mascotLocation()
 return abs(Y-y)<.78&&hypot(X-x,Z-z)<distance
}
function mascotSfx(name){
 try{
  const Sound=window.AudioContext||window.webkitAudioContext
  if(!Sound)return
  mascotSound??=new Sound()
  mascotSound.resume().catch(()=>{})
  const context=mascotSound,now=context.currentTime,volume=context.createGain()
  const sounds={impact:[98,45,.13,.105],grunt:[135,70,.29,.07],fabric:[335,107,.36,.038],dialogue:[480,630,.19,.05],quest:[540,1050,.43,.06]}
  const [a,b,t,gain]=sounds[name]
  const tone=context.createOscillator()
  tone.type=name==='impact'||name==='grunt'?'triangle':'sine'
  tone.frequency.setValueAtTime(a,now)
  tone.frequency.exponentialRampToValueAtTime(b,now+t)
  volume.gain.setValueAtTime(gain,now)
  volume.gain.exponentialRampToValueAtTime(.0001,now+t)
  tone.connect(volume).connect(context.destination);tone.start();tone.stop(now+t)
 }catch{}
}
function beginMascotKick(e){
 if(e.code!=='KeyF'||itemCan||wheelOpen||orderMenu)return false
 e.preventDefault()
 if(e.repeat||mascotLocks()||kickLeft>0||!ground||vault||climbing||inspect)return true
 kickLeft=.66;kickContact=false
 heading=yaw
 return true
}
function openMascotDialogue(){
 mascot.state='Dialogue';keys={};drag=false;mascotSfx('dialogue')
 el('mascotSpeech').textContent=mascot.accepted?'Я буду здесь. Ещё поговорим.':mascotQuestData.opening
 el('mascotDialogue').hidden=false
 for(const [i,t] of mascotQuestData.answers.entries()){
  const button=el('mascotAnswer'+i)
  button.hidden=mascot.accepted&&i!==2
  button.textContent=t
 }
}
function chooseMascotAnswer(i){
 if(mascot.state!=='Dialogue')return
 el('mascotDialogue').hidden=true
 if(i<2&&!mascot.accepted){
  mascot.accepted=true;mascotSaveProgress();mascotSfx('quest')
  tell(mascotQuestData.title,'quest',mascotQuestData.objective+'  J · Журнал')
 }
 mascot.state=mascot.completed?'QuestCompleted':mascot.accepted?'QuestAccepted':'QuestAvailable'
 mascotSaveProgress()
 keys={}
}
function mascotInteract(){
 if(mascotLocks()||!mascot.maskOff||mascot.remaskTime!==null||!mascotNearby(1.95))return false
 openMascotDialogue();return true
}
function mascotInput(e){
 if(mascotJournal){
  e.preventDefault()
  if(e.code==='Escape'||e.code==='KeyJ'){mascotJournal=false;el('mascotJournal').hidden=true}
  return true
 }
 if(mascot.state==='Dialogue'){
  e.preventDefault()
  if(e.code==='Escape')chooseMascotAnswer(2)
  if(/^Digit[1-3]$/.test(e.code))chooseMascotAnswer(Number(e.code.slice(-1))-1)
  return true
 }
 if(isMascotScene()){e.preventDefault();return true}
 if(e.code==='KeyJ'&&!wheelOpen&&!orderMenu&&!e.repeat){
  e.preventDefault();mascotJournal=true;keys={};drag=false
  el('mascotJournalText').textContent=mascot.accepted?mascotQuestData.title+' — '+mascotQuestData.objective:'Активных заданий пока нет'
  el('mascotJournal').hidden=false
  return true
 }
 return false
}
function updateMascot(dt){
 const [x,y,z]=mascotLocation()
 if(mascotNearby(4.3)){
  const direction=Math.atan2(X-x,Z-z)
  const angle=direction-mascot.facing
  mascot.facing+=Math.atan2(sin(angle),cos(angle))*min(1,dt*5.4)
 }
 if(kickLeft>0){
  kickLeft=max(0,kickLeft-dt)
  if(!kickContact&&kickLeft<=.38){
   kickContact=true
   if(!mascot.maskOff&&!mascotLocks()&&mascotNearby(1.45)){
    const dl=hypot(X-x,Z-z)||1
    if(((x-X)*sin(heading)+(z-Z)*cos(heading))/dl>.70){
     mascot.state='HitReaction';mascot.elapsed=0
     keys={};drag=false;mascotSfx('impact')
    }
   }
  }
 }
 if(!isMascotScene()){
  if(mascot.remaskTime!==null){
   mascot.remaskTime+=dt
   if(mascot.remaskTime>=2.2){mascot.remaskTime=null;mascot.maskOff=false}
  }else if(mascot.maskOff&&!mascotLocks()){
   const dx=X-x,dz=Z-z
   if(hypot(dx,dz)>=3&&dx*sin(heading)+dz*cos(heading)>0){
    mascot.remaskTime=0;mascotSfx('fabric')
   }
  }
  return
 }
 const previous=mascot.elapsed
 mascot.elapsed+=dt
 if(previous<.26&&mascot.elapsed>=.26)mascotSfx('grunt')
 if(previous<1.43&&mascot.elapsed>=1.43)mascotSfx('fabric')
 if(mascot.elapsed>=1.20)mascot.state='Unmasking'
 if(mascot.elapsed>=(mascot.revealed?5.34:7)){
  mascot.maskOff=true
  if(mascot.revealed){
   mascot.state=mascot.completed?'QuestCompleted':mascot.accepted?'QuestAccepted':'QuestAvailable'
  }else{
   mascot.revealed=true;mascotSaveProgress();openMascotDialogue()
   tell('Под маской','award','Вы раскрыли личность маскота')
  }
 }
}
function mascotEase(t){t=clamp(t,0,1);return t*t*(3-2*t)}

const mascotLimbs=new Float32Array(96)
const armUpper=.435,armFore=.412
const unitMascot=v=>sprayScale(v,1/(hypot(...v)||1))
const blendMascot=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t)
function solveMascotArm(shoulder,goal,side){
 const offset=spraySub(goal,shoulder),axis=unitMascot(offset)
 const reach=clamp(hypot(...offset),.075,armUpper+armFore-.008)
 const toElbow=(reach*reach+armUpper*armUpper-armFore*armFore)/(2*reach)
 const pole=[side,0,.39],bend=unitMascot(spraySub(pole,sprayScale(axis,sprayDot(pole,axis))))
 const elbow=sprayAdd(sprayAdd(shoulder,sprayScale(axis,toElbow)),sprayScale(bend,Math.sqrt(max(0,armUpper*armUpper-toElbow*toElbow))))
 return {elbow,wrist:sprayAdd(shoulder,sprayScale(axis,reach))}
}
function setMascotLimb(index,start,direction,origin,yaw){
 const axis=unitMascot(direction),right=unitMascot(sprayCross(axis,[0,0,1]))
 const perp=sprayCross(right,axis)
 const rotate=([x,y,z])=>[x*cos(yaw)+z*sin(yaw),y,-x*sin(yaw)+z*cos(yaw)]
 mascotLimbs.set([...rotate(right),0,...rotate(axis),0,...rotate(perp),0,...sprayAdd(origin,rotate(start)),1],index*16)
}
function positionMascotArms(origin,yaw,head,tuck,t,recoil,breathe,active,reaction){
 for(const [i,side] of [-1,1].entries()){
  const shoulder=[side*.355,1.475+breathe,-.017-recoil]
  const idle=[side*(.42+.009*sin(clock*2.7+i)),1.035+breathe+.012*cos(clock*2+i),.29-recoil]
  const relativeYaw=-.53*tuck
  const mx=(side<0?-.383:.37)+((side>0?-.61:0)*tuck)
  const grip=sprayAdd(head,[cos(relativeYaw)*mx+sin(relativeYaw)*.22,1.677,-sin(relativeYaw)*mx+cos(relativeYaw)*.22])
  const rise=active?mascotEase((t-.74)/.68):1
  const hold=side<0?rise*(1-(active?mascotEase((t-3.85)/1.07):1)):rise
  idle[0]+=side*reaction;idle[1]+=reaction*.5
  const amount=active?hold:mascot.maskOff&&side>0?1:0
  const target=blendMascot(idle,grip,amount)
  const {elbow,wrist}=solveMascotArm(shoulder,target,side)
  const fingers=blendMascot(unitMascot(spraySub(wrist,elbow)),unitMascot([side<0?1:tuck-.84,.46,-.20]),amount)
  setMascotLimb(i,shoulder,spraySub(elbow,shoulder),origin,yaw)
  setMascotLimb(i+2,elbow,spraySub(wrist,elbow),origin,yaw)
  setMascotLimb(i+4,wrist,fingers,origin,yaw)
 }
}
function mascotTransform(){
 const [x,y,z]=mascotLocation(),a=mascot.facing
 const scene=isMascotScene(),remasking=mascot.remaskTime!==null,active=scene||remasking
 // Reverse the grip and lift sequence, from the tucked mask back to idle hands.
 const t=remasking?5.34-(5.34-.74)*clamp(mascot.remaskTime/2.2,0,1):mascot.elapsed
 const remove=active?mascotEase((t-1.42)/2.0):mascot.maskOff?1:0
 const tuck=active?mascotEase((t-3.52)/1.82):mascot.maskOff?1:0
 const lift=remove*(1-tuck)
 const reaction=scene?.12*sin(PI*clamp((t-.10)/.60,0,1)):0
 const recoil=scene?.23*sin(PI*clamp(t/.83,0,1)):0
 const breathe=.012*sin(clock*2.35)
 const head=[.48*tuck,.60*lift-.79*tuck,.38*tuck-recoil]
 const local=[[0,breathe,-recoil,a],[...head,a-.53*tuck],[0,0,0,a],[0,0,0,a],[0,0,-recoil,a]]
 positionMascotArms([x,y,z],a,head,tuck,t,recoil,breathe,active,reaction)
 const visible=remove>.17
 for(let i=0;i<5;i++){
  const [u,h,d,yaw]=local[i]
  let ty=y+h+(i===4&&!visible?-100:0)
  mascotPose.set([x+u*cos(a)+d*sin(a),ty,z-u*sin(a)+d*cos(a),yaw],i*4)
 }
}
function mascotCamera(eye,front,right,up){
 if(!mascotUsesCamera()){
  mascot.camera=null
  return {eye,front,right,up}
 }
 const [x,y,z]=mascotLocation()
 if(!mascot.camera)mascot.camera={eye:[...eye],target:sprayAdd(eye,sprayScale(front,3.4))}
 const f=mascotEase(mascot.elapsed/4.7),az=mascot.facing+.37-.24*f
 const size=2.40-.87*f
 const targetEye=[x+sin(az)*size,y+1.79+.18*(1-f),z+cos(az)*size]
 const raisedMask=isMascotScene()?mascotEase((mascot.elapsed-1.42)/2)*(1-mascotEase((mascot.elapsed-3.52)/1.82)):0
 const focus=[x+.09*f,y+1.37+.36*f+.28*raisedMask,z]
 const blend=mascotEase(mascot.elapsed/.8)
 eye=mascot.camera.eye.map((v,i)=>v+(targetEye[i]-v)*blend)
 const look=mascot.camera.target.map((v,i)=>v+(focus[i]-v)*blend)
 front=spraySub(look,eye);front=sprayScale(front,1/(hypot(...front)||1))
 right=sprayCross([0,1,0],front);right=sprayScale(right,1/(hypot(...right)||1))
 up=sprayCross(front,right)
 return {eye,front,right,up}
}

