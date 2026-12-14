// Local axes are customer's right, height and distance out from the counter.
const merchSites=MERCH_SITES
function merchBlocks(x,y,z,pad){
 if(y>5.92+pad)return false
 return merchSites.some(([cx,cz,nx,nz])=>{
  const u=(x-cx)*nz-(z-cz)*nx,d=(x-cx)*nx+(z-cz)*nz
  return abs(u)<1.38+pad&&d>-.03-pad&&d<1.50+pad||
    abs(u+1.57)<.28+pad&&abs(d+.095)<.17+pad&&y<5.05+pad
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
out vec3 localP,N,tint;
out vec2 st;
flat out float kind;
void main(){
 vec2 n=site.zw;
 vec2 world=site.xy+vec2(n.y,-n.x)*p.x-n*p.z;
 vec3 d=vec3(world.x,p.y+3.635,world.y)-eye;
 float z=dot(d,front);
 gl_Position=vec4(scale*vec2(dot(d,rightV),dot(d,upV)),z*1.00045-.14003,z);
 localP=p;N=normalKind.xyz/127.;kind=normalKind.w;st=uv;tint=fallback;
}`,`
uniform sampler2D atlas;
uniform bool ready;
in vec3 localP,N,tint;
in vec2 st;
flat in float kind;
out vec4 color;
void main(){
 vec3 n=normalize(N);
 vec3 c=ready?texture(atlas,st).rgb:tint;
 float light=.82+.19*abs(dot(n,normalize(vec3(-.25,.78,.85))));
 light+=.10*smoothstep(.7,1.9,localP.y);
 if(kind==3.)light+=.035*sin(localP.y*496.+2.*sin(localP.x*8.));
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
 for(const site of merchSites){
  const dx=site[0]-eye[0],dz=site[1]-eye[2]
  if(dx*dx+dz*dz>32*32||dx*front[0]+dz*front[2]<-2.8)continue
  const p=merchProgram
  g.useProgram(p)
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
