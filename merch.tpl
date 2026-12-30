// Local axes are customer's right, height and distance out from the counter.
const merchSites=MERCH_SITES
// Reuse the showroom mesh and its textures upstairs, without the checkout.
const balconyDisplays=merchSites.map(([x,z,nx,nz])=>{
 const a=Math.atan2(nx*1.22,-nz)
 return [x+16*1.22*Math.sin(a),z-16*Math.cos(a),nx,nz]
})
const displaySites=()=>upstairs()?balconyDisplays:merchSites
// The display centre is 58 mm left of the cabinet centre.
const shopMachines=merchSites.map(([x,z,nx,nz],i)=>{
 const m=Object.create(BP_TicketTerminal.prototype)
 return Object.assign(m,{shop:true,id:-1-i,tx:nz,tz:-nx,angle:Math.atan2(-nx,nz),
  x:x+2.042*nz+.30*nx,z:z-2.042*nx+.30*nz})
})
const shopArt=new Image(),shopTex=g.createTexture()
shopArt.src='data:image/jpeg;base64,SHOP_IMAGE'
const shopPanel=document.createElement('canvas'),shopPen=shopPanel.getContext('2d')
shopPanel.width=1080;shopPanel.height=1920
let shopStamp=''
function paintShop(){
 const [time,date]=terminalDate(new Date()),stamp=time+date+shopArt.naturalWidth
 if(stamp===shopStamp)return
 shopStamp=stamp
 if(shopArt.naturalWidth)shopPen.drawImage(shopArt,0,0,1080,1920)
 shopPen.fillStyle='white';shopPen.font='34px Arial';shopPen.textAlign='center'
 shopPen.fillText(time+'  |  '+date,693,101,378)
 g.activeTexture(g.TEXTURE12);g.bindTexture(g.TEXTURE_2D,shopTex)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,shopPanel)
 g.generateMipmap(g.TEXTURE_2D);g.activeTexture(g.TEXTURE1)
}
function merchBlocks(x,y,z,pad){
 y-=upstairs()?upperRise:0
 if(y>6.15+pad)return false
 return displaySites().some(([cx,cz,nx,nz])=>{
  const u=(x-cx)*nz-(z-cz)*nx,d=(x-cx)*nx+(z-cz)*nz
  return abs(u)<1.518+pad&&d>-.033-pad&&d<1.65+pad||
    !upstairs()&&abs(u-2.10)<.34+pad&&abs(d-.30)<.22+pad&&y<5.64+pad||
    abs(u+1.727)<.308+pad&&abs(d+.1045)<.187+pad&&y<5.192+pad
 })
}
const merchProgram=program(`
layout(location=0) in vec3 p;
layout(location=1) in vec4 normalKind;
layout(location=2) in vec2 uv;
layout(location=3) in vec3 fallback;
uniform vec3 eye,rightV,upV,front;
uniform vec2 scale;
uniform vec4 site;
uniform float displayRise;
out vec3 localP,N,tint;
out vec2 st;
flat out float kind;
void main(){
 vec2 n=site.zw;
 vec2 world=site.xy+vec2(n.y,-n.x)*p.x-n*p.z;
 vec3 d=vec3(world.x,p.y+3.635+displayRise,world.y)-eye;
 float z=dot(d,front);
 gl_Position=vec4(scale*vec2(dot(d,rightV),dot(d,upV)),z*1.00045-.14003,z);
 localP=p;N=normalKind.xyz/127.;kind=normalKind.w;st=uv;tint=fallback;
}`,`
uniform sampler2D atlas,shopScreen;
uniform float highlight,displayRise;
uniform bool ready;
in vec3 localP,N,tint;
in vec2 st;
flat in float kind;
out vec4 color;
void main(){
 if(displayRise>0.&&localP.x>1.55)discard;
 if(kind==4.){
  vec3 art=texture(shopScreen,st).rgb;
  vec2 q=abs((st-vec2(.5,.914))*vec2(360.,640.))-vec2(142.,17.);
  float mask=1.-smoothstep(9.,11.,length(max(q,vec2(0.))));
  color=vec4(art+highlight*mask*vec3(1.,.72,.1),1.);return;
 }
 vec3 n=normalize(N);
 vec3 c=ready?texture(atlas,st).rgb:tint;
 float light=.74+.25*abs(dot(n,normalize(vec3(-.25,.78,.85))));
 light+=.10*smoothstep(.7,1.9,localP.y);
 if(kind==3.){
  vec2 weave=localP.xy*1260.;
  float fade=1.-smoothstep(.4,2.,length(fwidth(weave)));
  light+=.025*sin(localP.y*496.+2.*sin(localP.x*8.))+.07*fade*sin(weave.x)*sin(weave.y);
 }
 light*=.82+.18*smoothstep(0.,.26,localP.y);
 if(kind==1.)light=1.45;
 if(kind==2.){
  float stripe=pow(max(0.,cos(6.*localP.x-2.8*localP.y)),16.);
  color=vec4(.71,.89,1.,.024+.044*stripe);return;
 }
 color=vec4(c*light*vec3(1.,.98,.96),1.);
}`)
const merchImage=new Image(),merchTexture=g.createTexture()
let merchReady=false
merchImage.onload=()=>{
 g.activeTexture(g.TEXTURE11);g.bindTexture(g.TEXTURE_2D,merchTexture)
 g.texImage2D(g.TEXTURE_2D,0,g.RGB,g.RGB,g.UNSIGNED_BYTE,merchImage)
 g.generateMipmap(g.TEXTURE_2D);g.activeTexture(g.TEXTURE1);merchReady=true
}
merchImage.src='data:image/jpeg;base64,MERCH_ATLAS'
function prepareMerch(){
 const s=atob('MERCH_MESH'),b=new Uint8Array(s.length)
 for(let i=0;i<s.length;i++)b[i]=s.charCodeAt(i)
 const [vertices,solid,glass]=new Uint32Array(b.buffer,0,3)
 const model=vao(b.subarray(12,12+24*vertices),new Uint32Array(b.buffer,12+24*vertices),
  [[3,F,false,24,0],[4,g.BYTE,false,24,12],[2,g.UNSIGNED_SHORT,true,24,16],[3,U,true,24,20]])
 return {model,solid,glass}
}
let merchBuffers
function drawMerch(eye,front,right,up,scale){
 if(!entered||inBowl||Y<3)return
 for(const site of displaySites()){
  const dx=site[0]-eye[0],dz=site[1]-eye[2]
  if(dx*dx+dz*dz>32*32||dx*front[0]+dz*front[2]<-2.8)continue
  if(!upstairs())paintShop()
  const p=merchProgram
  g.useProgram(p)
  g.uniform1f(loc('displayRise',p),upstairs()?upperRise:0)
  g.uniform1i(loc('shopScreen',p),12)
  const a=interaction
  g.uniform1f(loc('highlight',p),a&&!upstairs()&&a.m===shopMachines[merchSites.indexOf(site)]&&a.hover?(a.press>0?.34:.16):0)
  for(const [name,v] of Object.entries({eye,front,rightV:right,upV:up}))g.uniform3fv(loc(name,p),v)
  g.uniform2fv(loc('scale',p),scale);g.uniform4fv(loc('site',p),site)
  g.uniform1i(loc('atlas',p),11);g.uniform1i(loc('ready',p),merchReady)
  const {model,solid,glass}=merchBuffers??=prepareMerch()
  g.bindVertexArray(model)
  g.drawElements(g.TRIANGLES,solid,g.UNSIGNED_INT,0)
  g.enable(g.BLEND);g.blendFunc(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA);g.depthMask(false)
  g.drawElements(g.TRIANGLES,glass,g.UNSIGNED_INT,solid*4)
  g.depthMask(true);g.disable(g.BLEND);g.useProgram(main)
 }
}
