// One owner per control. A finger keeps its role even outside the original target.
const mobile=(()=>{
 const axis={x:0,y:0,enabled:false}
 const stick=el('stick'),knob=el('stickKnob'),button=el('touchAction')
 const fingers=new Map()
 let stickYaw=0,looking=false,followDelay=0,panelTap=null
 // Hold the movement basis fixed during a gesture. Rotating the camera
 // must not rotate the desired heading again on every simulation step.
 function follow(dt){
  const strength=hypot(axis.x,axis.y)
  followDelay=max(0,followDelay-dt)
  if(!strength)return yaw
  if(!looking&&!followDelay&&!axis.inspect&&!climbing&&!vault&&!roll){
   const delta=stickYaw+Math.atan2(axis.x,axis.y)-yaw
   yaw+=Math.atan2(sin(delta),cos(delta))*(1-Math.exp(-6*dt))
  }
  return stickYaw
 }
 function fitViewport(){
  const view=window.visualViewport
  const css=document.body.style
  css.setProperty('--view-width',(view?.width||innerWidth)+'px')
  css.setProperty('--view-height',(view?.height||innerHeight)+'px')
  axis.inset=parseFloat(getComputedStyle(el('touchHUD')).paddingBottom)||0
 }
 const paths={
  hand:'M9 12V4a1.5 1.5 0 0 1 3 0v6-2a1.5 1.5 0 0 1 3 0v3-2a1.5 1.5 0 0 1 3 0v3-1a1.5 1.5 0 0 1 3 0v5q0 6-6 6h-2q-3 0-5-3l-5-6q1-3 4-1l2 2Z',
  can:'M4 19 9 6l8 3-5 13Zm4-10 8 3m-6-6 1-3 6 2-1 3m3-4 3-1m-3 3 2 1',
  take:'M12 2v12m-5-5 5 5 5-5M4 14v6h16v-6',
  door:'M4 21V3h13v18H4Zm7-9h11m-3-3 3 3-3 3',
  look:'M2 12Q12-2 22 12 12 26 2 12ZM15 12a3 3 0 1 1-6 0 3 3 0 1 1 6 0'
 }
 function nearbyStand(){
  return inFoyer()&&abs(Y-3.63)<.2&&merchSites.find(([x,z,nx,nz])=>{
   const depth=(x-X)*nx+(z-Z)*nz
   return depth>0&&depth<1.6&&abs((x-X)*nz-(z-Z)*nx)<1.52
  })
 }
 function context(){
  if(canPickup())return ['Взять','take','pickup']
  if(mascotNearby(1.95))return mascot.maskOff?['Говорить','hand','KeyE']:['Действие','hand','KeyF']
  const bay=nearBay(),sector=sectorInteraction()
  if(bay||bench()||nearIce()||near()){
   const open=bay?bay.open:bench()?sideDoor().open:nearIce()?iceOpen:opened
   return [open?'Закрыть':'Открыть','door','KeyE']
  }
  if(sector)return [sector.machine?'Открыть':'Билет','hand','KeyE']
  if(foodCounter())return ['Заказать','hand','KeyE']
  if(nearbyStand())return [axis.inspect?'Назад':'Осмотреть','look','stand']
  if(itemCan)return ['Рисовать','can','KeyF']
  if(locker())return ['Осмотреть','look','KeyV']
  return ['Действие','hand','KeyE']
 }
 const blocked=()=>settingsOpen||interaction||wheelOpen||orderMenu||mascotLocks()
 function release(id){
  const f=fingers.get(id)
  if(!f)return
  fingers.delete(id)
  if(f.role==='world'){looking=false;followDelay=.7}
  f.node.classList.remove('pressed')
  if(f.role==='stick'){
   axis.x=axis.y=0
   stick.classList.remove('held')
   knob.style.transform=''
  }
  if(f.code)keys[f.code]=0
 }
 function clear(){
  for(const id of fingers.keys())release(id)
  panelTap=null
  jump=false
 }
 function resize(){
  clear()
  axis.inspect=false
  axis.enabled=('ontouchstart' in window||navigator.maxTouchPoints>0)&&
    (innerWidth<=1024||matchMedia('(pointer:coarse)').matches&&innerWidth<=1600)
  document.body.classList.toggle('touch',axis.enabled)
  fitViewport()
  update()
 }
 function update(){
  if(!axis.enabled)return
  if(!interaction||interaction.leaving)panelTap=null
  if(axis.inspect&&(!nearbyStand()||interaction))axis.inspect=false
  const modal=!!blocked()
  if(modal&&fingers.size)clear()
  el('touchStack').hidden=stick.hidden=modal
  el('touchClose').hidden=!(interaction||wheelOpen||orderMenu||mascotJournal)
  el('touchDrop').hidden=!(wheelOpen&&itemCan&&ground&&!vault&&!roll&&!climbing)
  el('touchFood').hidden=!orderMenu
  if(modal)return
  const [label,icon]=context()
  if(button.dataset.icon!==icon){
   button.dataset.icon=icon
   button.querySelector('path').setAttribute('d',paths[icon])
  }
  if(button.lastElementChild.textContent!==label)button.lastElementChild.textContent=label
 }
 function move(f,t){
  if(f.role==='stick'){
   const x=t.clientX-f.x,y=f.y-t.clientY,r=hypot(x,y)
   // Double the thumb travel for the same input without changing maximum speed.
   const sensitivity=.5
   const strength=clamp((r*sensitivity/f.radius-.12)/.88,0,1)**1.35
   if(strength&&!axis.x&&!axis.y){stickYaw=yaw;followDelay=0}
   axis.x=x*strength/(r||1);axis.y=y*strength/(r||1)
   knob.style.transform='translate('+axis.x*f.radius+'px,'+(-axis.y*f.radius)+'px)'
  }else if(f.role==='world'){
   yaw+=(t.clientX-f.x)*.006
   pitch=clamp(pitch+(t.clientY-f.y)*.005,locker()?-1.48:-.29,1.08)
   f.x=t.clientX;f.y=t.clientY
  }
 }
 function start(t){
  const node=t.target.closest('#stick,#touchStack button,#world')
  if(!node||blocked()||[...fingers.values()].some(f=>f.node===node))return
  const f={node,role:node.id,x:t.clientX,y:t.clientY}
  fingers.set(t.identifier,f)
  if(node===canvas){looking=true;return}
  if(node===stick){
   const b=stick.getBoundingClientRect()
   f.x=b.left+b.width/2;f.y=b.top+b.height/2;f.radius=b.width*.31
   stick.classList.add('held');move(f,t);return
  }
  node.classList.add('pressed')
  if(node===el('touchItems'))toggleItemWheel(true)
  else if(node===button){
   const code=context()[2]
   if(code==='stand'){
    const [x,z,nx,nz]=nearbyStand()
    axis.inspect=!axis.inspect
    if(axis.inspect){yaw=Math.atan2(x+nx*.65-X,z+nz*.65-Z);pitch=.12}
   }else if(code==='pickup')pickupCan()
   else {f.code=code;onkeydown({code,preventDefault(){}})}
  }else if(ground&&!jump&&!roll&&!vault&&!climbing&&!paintTask&&!kickLeft){
   f.code='Space';keys.Space=1;jump=true
  }
  update()
 }
 function touch(e){
  if(!axis.enabled)return
  for(const t of e.changedTouches){
   // Handle terminal taps directly on release, while the browser still
   // accepts opening a new tab. Do not rely on an emulated mouse click.
   if(t.target===canvas&&interaction){
    if(e.cancelable)e.preventDefault()
    if(e.type==='touchstart'&&!panelTap){
     const key=screenButton(t)
     if(key){panelTap={id:t.identifier,key,owner:interaction};interaction.hover=key}
    }else if(panelTap?.id===t.identifier){
     const valid=panelTap.owner===interaction&&screenButton(t)===panelTap.key
     if(e.type==='touchend'&&valid)pressMachine(t)
     if(!valid||e.type!=='touchmove'){panelTap=null;interaction.hover=0}
    }
    continue
   }
   if(e.type==='touchstart'){
    if(blocked()||!t.target.closest('#world,#stick,#touchStack button'))continue
    if(e.cancelable)e.preventDefault()
    start(t)
   }else if(e.type==='touchmove'){
    const f=fingers.get(t.identifier)
    if(f&&!blocked())move(f,t)
   }else release(t.identifier)
  }
 }
 for(const type of ['touchstart','touchmove','touchend','touchcancel'])
  document.addEventListener(type,touch,{passive:false})
 for(const type of ['contextmenu','gesturestart','gesturechange'])
  document.addEventListener(type,e=>{if(axis.enabled)e.preventDefault()},{passive:false})
 window.addEventListener('blur',clear)
 document.addEventListener('visibilitychange',clear)
 window.addEventListener('resize',resize)
 window.visualViewport?.addEventListener('resize',fitViewport)
 el('touchClose').onclick=()=>{onkeydown({code:'Escape',preventDefault(){}});update()}
 el('touchDrop').onclick=()=>{dropCan();update()}
 menu.forEach(([name,price],i)=>{
  const choice=document.createElement('button')
  choice.textContent=name+' · '+price+' ₽'
  choice.onclick=()=>{handleFoodKey('Digit'+(i+1));update()}
  el('touchFood').append(choice)
 })
 resize()
 return Object.assign(axis,{update,follow})
})()
