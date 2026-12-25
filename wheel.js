// The inventory has no durability or consumable counts. Never synthesize stock.
const wheelSize=8
const iconFor=name=>'<svg viewBox="0 0 64 64" aria-hidden="true"><use href="#icon-'+name+'"/></svg>'
const wheel=(()=>{
 const root=el('itemWheel'),detail=el('itemDetail'),ring=el('ring'),sectors=el('sectors')
 const arc=2*PI/wheelSize,paths=[],buttons=[]
 const point=(r,a)=>[r*sin(a),-r*cos(a)]
 const slots=Array.from({length:wheelSize},()=>[])
 let selected=-1,variant=0,armed=false,last=null,origin=null,owner='',held=false,neutral=false,rate=1
 const hand={id:'pickHand',name:'Свободная рука',icon:'hand',state:'Без предмета',help:'Освободить руки для действий',use:()=>chooseItem(false)}
 const spray={id:'pickSpray',name:'Баллончик',icon:'spray',state:'1 шт.  ·  Готов',help:'Граффити на стене за 5 секунд',use:()=>chooseItem(true)}
 const pass={id:'pickTicket',name:'Билет',icon:'ticket',state:'1 шт.  ·  Действует',help:'Разовый вход на трибуну',use:()=>{
  chooseItem(false)
  const check=sectorInteraction()
  if(check?.kind==='scan')scanPass(check.s,check.lane)
  else tell('Подойдите к турникету и нажмите E')
 }}
 for(let i=0;i<wheelSize;i++){
  const a=arc*i,l=a-arc*.5+.007,r=a+arc*.5-.007
  const path=document.createElementNS('http://www.w3.org/2000/svg','path')
  path.setAttribute('d','M'+point(243,l)+' A243 243 0 0 1 '+point(243,r)+' L'+point(133,r)+' A133 133 0 0 0 '+point(133,l)+' Z')
  sectors.append(path);paths.push(path)
  path.onclick=()=>{if(slots[i].length){select(i);confirm()}}
  const btn=document.createElement('button'),[x,y]=point(37.8,a)
  btn.className='item-choice';btn.type='button'
  btn.style.left=50+x+'%';btn.style.top=50+y+'%'
  btn.onclick=()=>{select(i);confirm()}
  ring.append(btn);buttons.push(btn)
 }
 function refresh(){
  for(const slot of slots)slot.length=0
  slots[Math.round(wheelSize*.75)].push(hand)
  if(!looseCan)slots[Math.round(wheelSize*.25)].push(spray)
  if(issuedTicket)slots[0].push(pass)
  buttons.forEach((b,i)=>{
   const item=slots[i][0]
   b.id=item?.id||'';b.disabled=!item
   b.innerHTML=item?iconFor(item.icon)+'<span>'+(item===hand?'Рука':item.name)+'</span>':'<span style="opacity:.32">◇</span>'
  })
 }
 function select(i,choice=0,arm=true){
  if(arm)armed=true
  if(i===selected&&choice===variant)return
  selected=i;variant=choice
  const item=slots[i]?.[choice]
  paths.forEach((p,k)=>{
   const on=k===i&&!!item
   p.classList.toggle('active',on)
   buttons[k].classList.toggle('active',on)
   buttons[k].setAttribute('aria-pressed',String(on))
  })
  detail.innerHTML=item?iconFor(item.icon)+'<strong>'+item.name+'</strong><span>'+item.state+'</span><small>'+item.help+'</small>':'<strong>Предметы</strong><small>Выберите заполненный сектор</small>'
  detail.animate([{opacity:.55,transform:'scale(.96)'},{opacity:1,transform:'scale(1)'}],{duration:155})
  if(arm&&item)kioskBeep(610,.042)
 }
 function show(open,source){
  if(open===wheelOpen)return
  if(open&&(settingsOpen||interaction||orderMenu||mascotLocks()))return
  wheelOpen=open;drag=false;jump=false
  root.classList.toggle('open',open)
  root.setAttribute('aria-hidden',String(!open))
  document.body.classList.toggle('selecting',open)
  if(!open){owner='';return}
  owner=source;paintTask=null;keys.KeyF=0
  origin=last;armed=neutral=false;selected=-1
  refresh()
  select(slots.findIndex(slot=>slot.includes(itemCan?spray:hand)),0,false)
  kioskBeep(285,.088,0,'triangle')
 }
 function confirm(){
  if(!wheelOpen)return
  const item=slots[selected]?.[variant]
  if(armed&&item){item.use();kioskBeep(925,.105,0,'triangle')}
  else show(false)
 }
 function aim(x,y,dead){
  if(hypot(x,y)<dead){if(armed)select(-1);return}
  select((Math.round(Math.atan2(x,-y)/arc)+wheelSize)%wheelSize)
 }
 window.addEventListener('pointermove',e=>{
  if(e.pointerType==='touch')return
  last=[e.clientX,e.clientY]
  if(!wheelOpen)return
  if(origin&&hypot(last[0]-origin[0],last[1]-origin[1])<12&&!armed)return
  if(!origin&&!e.movementX&&!e.movementY){origin=last;return}
  const rect=ring.getBoundingClientRect()
  aim(last[0]-rect.left-rect.width*.5,last[1]-rect.top-rect.height*.5,rect.width*.105)
 })
 root.onwheel=e=>{
  e.preventDefault()
  const step=Math.sign(e.deltaY),n=slots[selected]?.length
  if(n>1)select(selected,(variant+step+n)%n)
  else for(let j=1;j<=wheelSize;j++){
   const k=(selected+j*step+wheelSize)%wheelSize
   if(slots[k].length){select(k);break}
  }
 }
 window.addEventListener('keyup',e=>{if(e.code==='Tab'&&owner==='tab'){e.preventDefault();confirm()}})
 window.addEventListener('blur',()=>show(false))
 root.oncontextmenu=e=>{e.preventDefault();show(false)}
 root.onpointerdown=e=>{if(e.button===2){e.preventDefault();show(false)}}
 function update(dt){
  const pad=Array.from(navigator.getGamepads?.()||[]).find(p=>p?.connected)
  const press=!!pad?.buttons[4]?.pressed
  if(press&&!held&&!wheelOpen)show(true,'pad')
  if(wheelOpen&&pad){
   const x=pad.axes[2]||0,y=pad.axes[3]||0
   if(hypot(x,y)<.22)neutral=true
   if(neutral&&hypot(x,y)>.4)aim(x,y,.4)
   if(pad.buttons[1]?.pressed)show(false)
  }
  if(held&&!press&&owner==='pad'){if(pad)confirm();else show(false)}
  held=press
  rate+=((wheelOpen?.15:1)-rate)*(1-Math.exp(-dt*(wheelOpen?32:16)))
  return rate
 }
 return {show,update}
})()
function toggleItemWheel(open){wheel.show(open,'touch')}
