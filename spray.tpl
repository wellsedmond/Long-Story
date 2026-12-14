
const sprayDuration=5,sprayHeight=.44,sprayWidth=sprayHeight*(1400/471)
let itemCan=false,paintTask=null,paintMarks=[],wheelOpen=false
let wallMemo=null,sprayRenderer=null
const spraySub=(a,b)=>a.map((v,i)=>v-b[i])
const sprayDot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const sprayScale=(a,k)=>a.map(v=>v*k)
const sprayAdd=(a,b)=>a.map((v,i)=>v+b[i])
const sprayCross=([a,b,c],[x,y,z])=>[b*z-c*y,c*x-a*z,a*y-b*x]
function nearbyPaintWalls(x,z){
 // Static rendered triangles provide the same boundaries the player sees.
 // Glass, props, animated objects and lettering are excluded.
 const cell=[Math.floor(x/4),Math.floor(z/4)]
 if(wallMemo?.cell[0]===cell[0]&&wallMemo.cell[1]===cell[1])return wallMemo.walls
 const kinds=new Set([0,1,2,4,9,32,35,38,41,46,90])
 const walls=[],{v,idx}=scene
 const xmin=cell[0]*4-2.5,xmax=xmin+9,zmin=cell[1]*4-2.5,zmax=zmin+9
 for(let j=0;j<idx.length;j+=3){
  const ia=idx[j]*10,ib=idx[j+1]*10,ic=idx[j+2]*10
  if(!kinds.has(v[ia+9])||abs(v[ia+4])>.19)continue
  if(Math.max(v[ia],v[ib],v[ic])<xmin||Math.min(v[ia],v[ib],v[ic])>xmax||
   Math.max(v[ia+2],v[ib+2],v[ic+2])<zmin||Math.min(v[ia+2],v[ib+2],v[ic+2])>zmax)continue
  const p=[v[ia],v[ia+1],v[ia+2]],q=[v[ib],v[ib+1],v[ib+2]],r=[v[ic],v[ic+1],v[ic+2]]
  const a=spraySub(q,p),b=spraySub(r,p),n=sprayCross(a,b),length=hypot(...n)
  if(length>.025&&Math.max(p[1],q[1],r[1])-Math.min(p[1],q[1],r[1])>.13)
   walls.push({p,a,b,n:sprayScale(n,1/length)})
 }
 wallMemo={cell,walls}
 return walls
}
function tracePaintWall(walls,origin,direction,length){
 let hit=null
 for(const wall of walls){
  const h=sprayCross(direction,wall.b),det=sprayDot(wall.a,h)
  if(abs(det)<.00001)continue
  const s=spraySub(origin,wall.p),u=sprayDot(s,h)/det
  if(u<-.001||u>1.001)continue
  const q=sprayCross(s,wall.a),v=sprayDot(direction,q)/det
  if(v<-.001||u+v>1.001)continue
  const d=sprayDot(wall.b,q)/det
  if(d<.04||d>length||hit&&d>hit.distance)continue
  const normal=sprayDot(wall.n,direction)>0?sprayScale(wall.n,-1):wall.n
  hit={point:sprayAdd(origin,sprayScale(direction,d)),normal,distance:d}
 }
 return hit
}
function findPaintTarget(x,y,z,facing){
 const walls=nearbyPaintWalls(x,z),origin=[x,y+1.36,z],direction=[sin(facing),0,cos(facing)]
 const hit=tracePaintWall(walls,origin,direction,1.30)
 if(!hit||hit.distance<.26||sprayDot(hit.normal,direction)>-.72)return null
 const {point,normal}=hit
 const right=[-normal[2],0,normal[0]],length=hypot(...right)
 for(let i=0;i<3;i++)right[i]/=length
 const up=sprayCross(normal,right).map(k=>-k)
 // Check across the full width and height so the decal cannot hang over a door or edge.
 for(const xSide of [-1,-.5,0,.5,1])for(const ySide of [-1,0,1]){
  const expected=sprayAdd(sprayAdd(point,sprayScale(right,xSide*sprayWidth*.5)),sprayScale(up,ySide*sprayHeight*.5))
  const check=tracePaintWall(walls,sprayAdd(expected,sprayScale(normal,.23)),sprayScale(normal,-1),.29)
  if(!check||abs(check.distance-.23)>.039||sprayDot(normal,check.normal)<.985)return null
 }
 return {point:sprayAdd(point,sprayScale(normal,.014)),right,up,normal,time:0}
}
let looseCan=null
function canPickup(){
 return looseCan&&ground&&hypot(X-looseCan[0],Y-looseCan[1],Z-looseCan[2])<1.35
}
function dropCan(){
 if(!itemCan||!ground)return
 const x=X+.55*sin(heading),z=Z+.55*cos(heading),y=floor(x,z,Y+.12)
 if(abs(y-Y)>.15||lobbyBlocked(x,y,z)||colliders.some(b=>inside(b,x,z)&&b[1]+b[4]>y+.05&&b[1]<y+.18)){
  tell('Недостаточно места');toggleItemWheel(false);return
 }
 looseCan=[x,y+.003,z];chooseItem(false)
}
function pickupCan(){
 if(!canPickup())return
 looseCan=null;chooseItem(true)
}
function toggleItemWheel(open){
 wheelOpen=open;keys={};drag=false
 if(open){paintTask=null;el('itemWheel').hidden=false;syncItemWheel()}
 else el('itemWheel').hidden=true
}
function chooseItem(can){
 if(can&&looseCan){toggleItemWheel(false);tell("Подойди к баллончику");return}
 itemCan=can;paintTask=null
 toggleItemWheel(false)
 if(can)tell(mobile.enabled?'Удерживай «Рисовать» у стены 5 секунд':'Баллончик · удерживай F рядом со стеной')
}
function syncItemWheel(){
 el('pickHand').setAttribute('aria-pressed',String(!itemCan))
 el('pickSpray').setAttribute('aria-pressed',String(itemCan))
}
function handleSprayKey(e){
 if(e.code==='Tab'){
  e.preventDefault()
  if(!e.repeat&&!orderMenu)toggleItemWheel(!wheelOpen)
  return true
 }
 if(wheelOpen){
  e.preventDefault()
  if(e.code==='Escape')toggleItemWheel(false)
  if(e.code==='Digit1'||e.code==='ArrowLeft')chooseItem(false)
  if(e.code==='Digit2'||e.code==='ArrowRight')chooseItem(true)
  return true
 }
 if(e.code!=='KeyF'||!itemCan||orderMenu)return false
 e.preventDefault()
 if(e.repeat||keys.KeyF)return true
 keys.KeyF=1
 if(!ground||vault||climbing||inspect){tell('Встань рядом со стеной');return true}
 const target=findPaintTarget(X,Y,Z,yaw)
 if(!target){tell('Подойди к ровной сплошной стене');return true}
 if(paintMarks.some(m=>hypot(...spraySub(m.point,target.point))<.32)){tell('На этом месте уже есть граффити');return true}
 paintTask=target
 return true
}
function tickSpray(dt){
 if(!paintTask)return
 if(!keys.KeyF||!ground||!itemCan||wheelOpen){
  paintTask=null
  return
 }
 const aim=Math.atan2(-paintTask.normal[0],-paintTask.normal[2])
 const delta=aim-heading
 heading+=Math.atan2(sin(delta),cos(delta))*min(1,dt*16)
 paintTask.time+=dt
 if(paintTask.time>=sprayDuration-1e-8){
  paintTask.time=sprayDuration
  paintMarks.push(paintTask)
  if(paintMarks.length>30)paintMarks.shift()
  paintTask=null
  tell('Граффити готово')
 }
}
function sprayPrompt(){
 if(paintTask)return 'F   Рисуешь · '+Math.floor(100*paintTask.time/sprayDuration)+'%'
 if(itemCan&&!wheelOpen)return 'F   Удерживай 5 секунд у стены'
 return ''
}


function makeSprayCan(){
 const data=[]
 // Radius, height, finish. Shape includes the rolled foot, shoulder and valve.
 const profile=[[.001,0,1],[.030,0,1],[.034,.003,1],[.033,.008,1],[.033,.129,0],
  [.0336,.132,1],[.0336,.136,1],[.0305,.138,1],[.0268,.145,2],[.0185,.151,2],
  [.011,.154,1],[.012,.157,1],[.011,.160,0],[.0103,.177,0],[.0096,.179,0],[.0001,.179,0]]
 const color=(kind,a,y)=>{
  if(kind===1)return [.66,.68,.73]
  if(kind===2)return [.40,.17,.63]
  const wave=sin(a*15.3+y*173)*sin(a*4-y*246)
  const ink=wave>.37||y<.059&&sin(a*6+y*47)>.53
  const label=y>.043&&y<.104&&abs(Math.atan2(sin(a-PI/2),cos(a-PI/2)))<.97
  if(label&&abs(sin(y*660-a*7))<.32)return [.8,.78,.85]
  return ink?[.38,.13,.57]:[.075,.069,.095]
 }
 for(let j=0;j<profile.length-1;j++){
  const [r,y,k]=profile[j],[R,Y]=profile[j+1]
  function point(index,top){
   const a=index*2*PI/36,den=hypot(Y-y,R-r)||1
   const radius=top?R:r,h=top?Y:y
   const n=[cos(a)*(Y-y)/den,-(R-r)/den,sin(a)*(Y-y)/den]
   return [cos(a)*radius,h,sin(a)*radius,...n,...color(k,a,h)]
  }
  for(let i=0;i<36;i++){
   const a=point(i,false),b=point(i+1,false),c=point(i+1,true),d=point(i,true)
   data.push(...a,...d,...b,...b,...d,...c)
  }
 }
 // Purple nozzle aperture on the forward face of the cap.
 for(let i=0;i<16;i++){
  const a=i*PI/8,b=(i+1)*PI/8
  data.push(0,.169,.0108,0,0,1,.29,.085,.42,
   .0042*cos(a),.169+.0042*sin(a),.0108,0,0,1,.58,.24,.77,
   .0042*cos(b),.169+.0042*sin(b),.0108,0,0,1,.58,.24,.77)
 }
 return new Float32Array(data)
}
function initSprayGraphics(){
 el('pickHand').onclick=()=>chooseItem(false)
 el('pickSpray').onclick=()=>chooseItem(true)
 const vs=`
 layout(location=0) in vec3 position;
 layout(location=1) in vec3 normal;
 layout(location=2) in vec3 tint;
 uniform vec3 eye,front,right,up,itemOrigin,itemAxesX,itemAxesY,itemAxesZ;
 uniform vec2 lens;
 uniform highp int effect;
 out vec3 value,N;
 void main(){
  vec3 p=position;
  N=normal;
  if(effect==0){
   mat3 basis=mat3(itemAxesX,itemAxesY,itemAxesZ);
   p=itemOrigin+basis*p;
   N=basis*normal;
  }
  value=tint;
  vec3 d=p-eye;
  float z=dot(d,front);
  gl_Position=vec4(lens*vec2(dot(d,right),dot(d,up)),z*1.00045-.14003,z);
 }`
 const fs=`
 uniform sampler2D decal;
 uniform highp int effect;
 uniform float progress;
 in vec3 value,N;
 out vec4 color;
 void main(){
  if(effect==1){
   float edge=value.x+.007*sin(value.y*41.);
   if(progress<.999&&edge>progress)discard;
   vec4 pigment=texture(decal,value.xy);
   if(pigment.a<.05)discard;
   color=vec4(pigment.rgb*.95,pigment.a);
  }else if(effect==2){
   float a=1.-length(value.xy*2.-1.);
   if(a<=0.)discard;
   color=vec4(1.,.51,.19,a*.18);
  }else{
   vec3 n=normalize(N),l=normalize(vec3(-.2,.7,.5));
   float direct=max(0.,dot(n,l));
   color=vec4(value*(.73+.36*direct)+pow(direct,18.)*.145,1.);
  }
 }`
 const p=program(vs,fs),uniform=Object.fromEntries(['eye','front','right','up','lens','effect','itemOrigin','itemAxesX','itemAxesY','itemAxesZ','decal','progress'].map(n=>[n,g.getUniformLocation(p,n)]))
 function geometry(data){
  const vao=g.createVertexArray(),buffer=g.createBuffer()
  g.bindVertexArray(vao);g.bindBuffer(g.ARRAY_BUFFER,buffer)
  if(data)g.bufferData(g.ARRAY_BUFFER,data,g.STATIC_DRAW)
  for(let i=0;i<3;i++){g.enableVertexAttribArray(i);g.vertexAttribPointer(i,3,g.FLOAT,false,36,i*12)}
  return {vao,buffer,count:data?data.length/9:0}
 }
 const can=geometry(makeSprayCan()),layer=geometry(null),texture=g.createTexture()
 g.useProgram(p);g.uniform1i(uniform.decal,6)
 g.activeTexture(g.TEXTURE6);g.bindTexture(g.TEXTURE_2D,texture)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,1,1,0,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array(4))
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE)
 const decal=new Image()
 decal.onload=()=>{
  g.activeTexture(g.TEXTURE6);g.bindTexture(g.TEXTURE_2D,texture)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,decal)
  g.generateMipmap(g.TEXTURE_2D)
  g.activeTexture(g.TEXTURE1)
 }
 decal.src='data:image/webp;base64,SPRAY_DECAL_DATA'
 g.activeTexture(g.TEXTURE1)
 sprayRenderer={p,uniform,can,layer,texture}
}
function sprayHandPosition(){
 const bones=doorPushPose(),offset=28*12,bind=[0,48.76,80.56]
 const hand=[0,1,2].map(row=>bind.reduce((sum,v,j)=>sum+bones[offset+row*4+j]*v,bones[offset+row*4+3]))
 return [X+(hand[0]*sin(heading)+hand[1]*cos(heading))*.01,renderHeight()+hand[2]*.01,Z+(hand[0]*cos(heading)-hand[1]*sin(heading))*.01]
}
function drawSpray(eye,front,right,up,lens){
 if(!sprayRenderer||!itemCan&&!looseCan&&!paintMarks.length&&!paintTask)return
 const {p,uniform:u,can,layer}=sprayRenderer
 g.useProgram(p)
 g.uniform3fv(u.eye,eye);g.uniform3fv(u.front,front);g.uniform3fv(u.right,right);g.uniform3fv(u.up,up);g.uniform2fv(u.lens,lens)
 let hand
 if(looseCan||itemCan&&!inspect){
  if(!looseCan)hand=sprayHandPosition()
  g.uniform1i(u.effect,0);g.uniform3fv(u.itemOrigin,looseCan||[hand[0],hand[1]-.073,hand[2]])
  g.uniform3fv(u.itemAxesX,[cos(heading),0,-sin(heading)]);g.uniform3fv(u.itemAxesY,[0,1,0]);g.uniform3fv(u.itemAxesZ,[sin(heading),0,cos(heading)])
  g.bindVertexArray(can.vao);g.drawArrays(g.TRIANGLES,0,can.count)
 }
 function quad(point,r,up,w,h){
  const data=[]
  for(const [a,b] of [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]){
   const vertex=sprayAdd(sprayAdd(point,sprayScale(r,(a-.5)*w)),sprayScale(up,(.5-b)*h))
   data.push(...vertex,0,0,0,a,b,0)
  }
  g.bufferData(g.ARRAY_BUFFER,new Float32Array(data),g.STREAM_DRAW)
  g.drawArrays(g.TRIANGLES,0,6)
 }
 g.enable(g.BLEND);g.blendFunc(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA);g.depthMask(false)
 g.bindVertexArray(layer.vao);g.bindBuffer(g.ARRAY_BUFFER,layer.buffer)
 g.uniform1i(u.effect,1)
 for(const mark of paintTask?[...paintMarks,paintTask]:paintMarks){
  g.uniform1f(u.progress,min(1,mark.time/sprayDuration))
  quad(mark.point,mark.right,mark.up,sprayWidth,sprayHeight)
 }
 if(paintTask&&hand){
  g.uniform1i(u.effect,2)
  const t=paintTask.time/sprayDuration
  const target=sprayAdd(sprayAdd(paintTask.point,sprayScale(paintTask.right,(t-.5)*sprayWidth)),sprayScale(paintTask.up,.075*sin(t*38)))
  const nozzle=sprayAdd(hand,[sin(heading)*.011,.096,cos(heading)*.011])
  for(let i=1;i<=5;i++){
   const q=i/6,r=.025+.057*q
   quad(sprayAdd(nozzle,sprayScale(spraySub(target,nozzle),q)),right,up,r,r)
  }
 }
 g.depthMask(true);g.disable(g.BLEND)
}

