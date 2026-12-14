// All sixteen terminals share a single indexed cabinet buffer.
const ticketShell=(()=>{
 const bytes=Uint8Array.from(atob('TICKET_CABINET'),c=>c.charCodeAt(0))
 const end=4+40*new Uint32Array(bytes.buffer,0,1)[0]
 const indices=new Uint32Array(bytes.buffer,end)
 const model=vao(bytes.subarray(4,end),indices,[[3,F,false,40,0],[3,F,false,40,12],[3,F,false,40,24],[1,F,false,40,36]])
 return {model,count:indices.length}
})()
function drawTicketShells(eye,front){
 g.bindVertexArray(ticketShell.model)
 for(const m of terminals){
  const x=m.x-eye[0],z=m.z-eye[2]
  if(x*front[0]+z*front[2]<-2)continue
  g.uniform4f(loc('cabinetPose'),m.x,m.z,m.tx,m.tz)
  g.drawElements(g.TRIANGLES,ticketShell.count,g.UNSIGNED_INT,0)
 }
}

// Physical axes match the cabinet in geo.js, including the elliptical foyer.
class BP_TicketTerminal {
 constructor(s,i){Object.assign(this,ticketMount(s,i))}
 local(x,z){
  const a=x-this.x,b=z-this.z
  return [a*this.tx+b*this.tz,a*this.tz-b*this.tx]
 }
 point(depth,height){
  return [this.x+depth*this.tz,3.63+height,this.z-depth*this.tx]
 }
 blocks(x,z,r){
  const [u,d]=this.local(x,z)
  return hypot(max(0,abs(u)-.34),max(0,abs(d)-.21))<r
 }
}
let terminals=[],interaction=null,printing=null,kioskSound=null
const passKey='long.arena.pass.v1'
function savePass(){
 try{localStorage.setItem(passKey,JSON.stringify({cash,pass:issuedTicket,sector:sectors.findIndex(s=>s.scanned)}))}catch{}
}
function loadPass(){
 try{
  const data=JSON.parse(localStorage.getItem(passKey))
  if(!data||!Number.isInteger(data.cash)||data.cash<0||data.cash>1000)return
  cash=data.cash;issuedTicket=data.pass===true
  if(!issuedTicket&&sectors[data.sector])sectors[data.sector].scanned=true
 }catch{}
}
function kioskBeep(hz,duration=.11,delay=0,wave='sine'){
 try{
  const a=kioskSound??=new AudioContext()
  if(a.state==='suspended')a.resume()
  const t=a.currentTime+delay,osc=a.createOscillator(),gain=a.createGain()
  osc.type=wave;osc.frequency.value=hz
  gain.gain.setValueAtTime(.001,t);gain.gain.linearRampToValueAtTime(.05,t+.008)
  gain.gain.exponentialRampToValueAtTime(.001,t+duration)
  osc.connect(gain);gain.connect(a.destination);osc.start(t);osc.stop(t+duration)
 }catch{}
}
function scanPass(s){
 if(!issuedTicket){
  s.denied=1.6;kioskBeep(145,.35,0,'triangle')
  tell('Необходим билет для прохода');return
 }
 issuedTicket=false;s.scanned=true;s.denied=0
 savePass();kioskBeep(870);kioskBeep(1320,.18,.1);tell('Билет принят · Проход открыт')
}
function nearbyMachine(){
 if(!entered||inBowl||abs(Y-3.63)>.18||!ground||roll||vault||climbing)return null
 let nearest=null,best=1.5
 for(const m of terminals.concat(shopMachines)){
  const [u,d]=m.local(X,Z),distance=hypot(u,d-.187)
  if(d>.21&&abs(u)<.57&&distance<best){nearest=m;best=distance}
 }
 return nearest
}
function startMachine(m){
 if(interaction)return
 const [x,,z]=m.point(1.09,0)
 interaction={m,t:0,leaving:false,x:X,z:Z,targetX:x,targetZ:z,heading,hover:0,press:0}
 keys={};drag=jump=false
 document.body.classList.add('kiosk')
 canvas.style.cursor='default'
 kioskBeep(524);kioskBeep(786,.14,.075)
}
function leaveMachine(){
 interaction.leaving=true;interaction.hover=0
 canvas.style.cursor='none'
}
function smoothKiosk(t){t=clamp(t,0,1);return t*t*(3-2*t)}
function stepMachine(dt){
 for(const s of sectors)if(s.denied>0)s.denied-=dt
 if(printing){
  printing.time+=dt
  if(printing.time>=1.8){
   issuedTicket=true;cash-=500;savePass()
   kioskBeep(960,.15);kioskBeep(1440,.25,.12)
   if(interaction?.m===printing.m&&!interaction.leaving)interaction.success=true
   else tell('Билет получен! Пройдите через турникет.')
   printing=null
  }
 }
 const a=interaction
 if(!a)return false
 a.t=clamp(a.t+(a.leaving?-dt:dt),0,1)
 a.press=max(0,a.press-dt)
 if(!a.leaving){
  const q=smoothKiosk(a.t/.72)
  const x=a.x+(a.targetX-a.x)*q,z=a.z+(a.targetZ-a.z)*q
  if(lobbyBlocked(x,Y,z)||hitsVisitor(x,Y,z)){leaveMachine();return true}
  X=x;Z=z
  const delta=-a.m.angle-a.heading
  heading=a.heading+Math.atan2(sin(delta),cos(delta))*q
 }
 if(a.leaving&&a.t===0){
  document.body.classList.remove('kiosk');canvas.style.cursor=''
  interaction=null;keys={}
  return false
 }
 return true
}
const panelTilt=.103454
function screenDistance(){
 const h=canvas.clientHeight,w=canvas.clientWidth
 const usable=mobile.enabled?max(h*.6,h-2*mobile.inset):h
 return .78*max(h/usable,.414/.704*h/w)
}
function screenButton(e){
 const a=interaction
 if(!a||a.t<1||a.leaving||a.success)return 0
 const rect=canvas.getBoundingClientRect()
 const k=rect.height*.99/screenDistance()
 const x=.5+(e.clientX-rect.left-rect.width/2)/(.414*k)
 const y=.5+(e.clientY-rect.top-rect.height/2)/(.704*k)
 if(a.m.shop){
  return hypot(max(0,abs(x-.5)*360-142),max(0,abs(y-.914)*640-17))<=11?3:0
 }
 if(printing)return 0
 return x<.045||x>.955?0:y>.287&&y<.435?1:y>.465&&y<.608?2:0
}
function pressMachine(e){
 const a=interaction,b=screenButton(e)
 if(!b||a.press>0||(e.button??0)!==0)return
 a.press=.16;a.hover=b;a.error=''
 kioskBeep(740,.08)
 if(b===3){window.open('https://shop.hc-dragons.com/','_blank','noopener,noreferrer');return}
 if(b===2){window.open('https://tickets.hc-dragons.com/','_blank','noopener,noreferrer');return}
 if(issuedTicket||sectors.some(s=>s.scanned)||cash<500){
  a.error=issuedTicket?'Билет уже в инвентаре':cash<500?'Недостаточно средств':'Проход уже открыт'
  kioskBeep(165,.26,.09);return
 }
 printing={m:a.m,time:0}
 kioskBeep(1050,.16,.09)
 for(let i=0;i<16;i++)kioskBeep(92+i%3*12,.09,.19+.067*i,'sawtooth')
 kioskBeep(360,.21,1.31,'triangle')
}
function machineCamera(eye,front,right,up){
 const a=interaction,m=a.m,t=a.t
 const tilt=printing?.m===m?.32*Math.sin(PI*clamp((printing.time-.55)/1.25,0,1))**2:0
 const target=m.point((m.shop?.1773:.179)+screenDistance()*cos(panelTilt),
  (m.shop?1.2742:1.2693)+screenDistance()*sin(panelTilt)-tilt)
 if(!m.shop){target[0]-=.058*m.tx;target[2]-=.058*m.tz}
 const pivot=[X,Y+1.47,Z]
 const lerp=(p,q,k)=>p.map((x,i)=>x+(q[i]-x)*k)
 const dir=-m.angle-yaw
 const yaw2=yaw+Math.atan2(sin(dir),cos(dir))*smoothKiosk((t-.18)/.77)
 const pitch2=pitch*(1-smoothKiosk(t/.85))+tilt*.62+panelTilt*smoothKiosk((t-.57)/.43)
 const from=lerp(eye,pivot,smoothKiosk(t/.57))
 return [lerp(from,target,smoothKiosk((t-.57)/.43)),
  [sin(yaw2)*cos(pitch2),-sin(pitch2),cos(yaw2)*cos(pitch2)],
  [cos(yaw2),0,-sin(yaw2)],
  [sin(yaw2)*sin(pitch2),cos(pitch2),cos(yaw2)*sin(pitch2)]]
}
function terminalDate(d){
 const days='Вс Пн Вт Ср Чт Пт Сб'.split(' '),months='янв фев мар апр май июн июл авг сен окт ноя дек'.split(' ')
 return [String(d.getHours()).padStart(2,'0')+':'+String(d.getMinutes()).padStart(2,'0'),
  days[d.getDay()]+', '+d.getDate()+' '+months[d.getMonth()]+' '+d.getFullYear()]
}
const terminalArt=new Image(),terminalTex=g.createTexture()
const sheet=document.createElement('canvas'),pen=sheet.getContext('2d')
// Keep UI layout in logical pixels and rasterize both atlas halves at 2x.
sheet.width=2160;sheet.height=1920
pen.scale(2,2);pen.imageSmoothingQuality='high'
terminalArt.src='data:image/png;base64,KIOSK_IMAGE'
let lastPanel=''
function paintMachines(){
 prepareStock();g.uniform1i(loc('stockMap'),10)
 const a=interaction,[time,date]=terminalDate(new Date())
 const busy=a&&printing?.m===a.m
 const key=[time,date,terminalArt.naturalWidth,a?.hover,a?.press>0,busy&&Math.min(11,Math.floor(printing.time*30)),!!a,cash,a?.success,a?.error].join('/')
 if(key!==lastPanel){
  lastPanel=key
  for(let i=0;i<2;i++){
   pen.save();pen.translate(540*i,0)
   pen.fillStyle='#06172c';pen.fillRect(0,0,540,960)
   if(terminalArt.naturalWidth)pen.drawImage(terminalArt,0,0,540,960)
   pen.textAlign='right';pen.fillStyle='white';pen.font='italic bold 36px Arial'
   pen.fillText(time,500,83);pen.font='italic 19px Arial';pen.fillText(date,500,115)
   if(i&&a&&!a.m.shop){
    pen.textAlign='center'
    if((busy&&printing.time>.16)||a.success){
     if(busy)pen.globalAlpha=smoothKiosk((printing.time-.16)/.18)
     pen.fillStyle='#04142a';pen.fillRect(0,158,540,455)
     pen.font='bold 92px Arial';pen.fillStyle=busy?'#ffcd15':'#33ef9f'
     pen.fillText(busy?'•••':'✓',270,340)
     pen.fillStyle='white';pen.font='bold 34px Arial'
     pen.fillText(busy?'Подготовка билета…':'Билет получен!',270,419)
     if(a.success)pen.fillText('Пройдите через турникет.',270,469,492)
    }else{
     if(a.hover){
      pen.shadowColor='#ffc800';pen.shadowBlur=42;pen.lineWidth=5;pen.strokeStyle='#ffdc00'
      pen.beginPath();pen.roundRect(24,a.hover===1?276:449,492,a.hover===1?139:129,29);pen.stroke()
      if(a.press>0){pen.fillStyle='#ffdb004d';pen.fill()}
      pen.shadowBlur=0
     }
     pen.font='bold 21px Arial';pen.fillStyle=a.error?'#ffbc84':'#ffdc55'
     pen.fillText(a.error||'Проход 500 ₽   ·   Баланс '+cash+' ₽',270,630)
    }
    pen.globalAlpha=1;pen.font='18px Arial';pen.fillStyle='white';pen.fillText('Esc  /  E     Выйти',270,933)
   }
   pen.restore()
  }
  g.activeTexture(g.TEXTURE9);g.bindTexture(g.TEXTURE_2D,terminalTex)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MAG_FILTER,g.LINEAR)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,sheet)
  g.generateMipmap(g.TEXTURE_2D);g.activeTexture(g.TEXTURE1)
 }
 g.uniform1i(loc('kioskMap'),9)
 if(printing)g.uniform2f(loc('printDirection'),printing.m.tz,-printing.m.tx)
 g.uniform3f(loc('kioskState'),a?.m.id??-1,printing?.m.id??-1,printing?smoothKiosk((printing.time-.42)/.88):0)
 g.uniform1fv(loc('scanLights[0]'),sectors.map(s=>s.scanned||s.exitPass?1:s.denied>0?-1:0))
}

// Printed stock and side decal share a small texture, independent of the live clock.
const stockTex=g.createTexture()
const stock=new Image()
stock.src='data:image/png;base64,KIOSK_STOCK'
let stockReady=false
function prepareStock(){
 if(stockReady||!stock.naturalWidth)return
 g.activeTexture(g.TEXTURE10);g.bindTexture(g.TEXTURE_2D,stockTex)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,stock)
 g.generateMipmap(g.TEXTURE_2D);g.activeTexture(g.TEXTURE1)
 stockReady=true
}
