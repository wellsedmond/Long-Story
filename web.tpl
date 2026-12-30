<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><link rel="icon" href="data:,"><title>Shanghai Dragons · Сектор 101</title>
<style>*{box-sizing:border-box}body{margin:0;background:#14202b;color:white;overflow:hidden;font:15px "Segoe UI",sans-serif}canvas{display:block}#world{width:100vw;height:100vh;cursor:grab}aside,footer,#ask,#msg{position:fixed;pointer-events:none;text-shadow:0 1px 5px #142130}aside{right:3%;top:4%;text-align:center;font-weight:600}#map{width:clamp(100px,13vw,216px);border:3px solid #fff9;border-radius:50%;box-shadow:0 1px 10px #1238;margin-bottom:9px}footer{opacity:0;transition:opacity .3s;bottom:4%;left:3%;background:#102130cc;padding:12px 19px;border-radius:9px;line-height:1.75;font-size:13px}footer.tutorial{opacity:1}b{color:#ffd27c}#ask,#msg{left:50%;transform:translateX(-50%);background:#152434db;border-radius:20px;padding:9px 20px;white-space:nowrap}#ask{bottom:12%}#msg{top:6%}#msg:empty,#ask:empty{display:none}.hide aside,.hide footer,.hide #msg,.hide #ask{display:none}body.kiosk>*:not(#world){visibility:hidden!important}</style>
<canvas id="world"></canvas><aside><canvas width="320" height="320" id="map"></canvas><span id="area">Южная аллея</span></aside>
<footer id="info"><b>WASD</b> движение　 <b>Ctrl</b> шаг　 <b>Shift</b> спринт　 <b>C</b> перекат　 <b>Пробел</b> прыжок<br><b>Мышь</b> перетащить камеру　 <b>E</b> действие　 <b>H</b> интерфейс<br><b>1</b> аллея　 <b>2</b> паркур　 <b>3</b> вход　 <b>4</b> раздевалка　 <b>V</b> осмотр　 <b>R</b> возврат　 <b>F1</b> помощь　 <br><b>Tab</b> удерживать для выбора　 <b>G</b> положить в меню　 <b>F</b> рисовать　 <b>J</b> журнал　 <b>F2</b> графика</footer><div id="ask"></div><div id="msg"></div>
WHEEL_LAYOUT
<style>
.mascot-overlay[hidden]{display:none}
.mascot-overlay{position:fixed;inset:auto 12% 9%;z-index:11;padding:22px;border:1px solid #d58739;border-left:4px solid #ffb765;background:#0d1926f5;box-shadow:0 10px 45px #060b12bd;color:#f3ebdd;font:16px "Segoe UI",sans-serif}
.mascot-overlay b{color:#f5af64}
.mascot-overlay button{display:block;width:100%;margin-top:7px;padding:8px 11px;text-align:left;color:#fff4e7;background:#26344a;border:1px solid #455364;cursor:pointer}
.mascot-overlay button:hover{border-color:#f5af64}
</style>
<div id="mascotDialogue" class="mascot-overlay" role="dialog" aria-modal="true" aria-label="Разговор с маскотом" hidden>
 <b>???</b><p id="mascotSpeech"></p>
 <button id="mascotAnswer0" type="button"></button>
 <button id="mascotAnswer1" type="button"></button>
 <button id="mascotAnswer2" type="button"></button>
</div>
<div id="mascotJournal" class="mascot-overlay" role="dialog" aria-modal="true" aria-label="Журнал заданий" hidden>
 <b>ЖУРНАЛ ЗАДАНИЙ</b><p id="mascotJournalText"></p><small>J / Esc · закрыть</small>
</div>
MOBILE_LAYOUT
INK_LAYOUT
<script>
GEO_CODE
const el=id=>document.getElementById(id),canvas=el('world'),g=canvas.getContext('webgl2',{antialias:true,alpha:false})
if(!g){el('msg').textContent='Для просмотра включите WebGL 2 в браузере';throw Error('WebGL2')}
let quality=matchMedia('(pointer:coarse)').matches?1:2
try{
 const saved=localStorage.getItem('long.visual.quality')
 if(/^[0-3]$/.test(saved))quality=Number(saved)
}catch{}
const {sin,cos,abs,min,max,hypot,PI}=Math,clamp=(x,a,b)=>max(a,min(x,b))
function program(v,f){
 let p=g.createProgram()
 for(let [type,src] of [[g.VERTEX_SHADER,v],[g.FRAGMENT_SHADER,f]]){
 let sh=g.createShader(type);g.shaderSource(sh,'#version 300 es\nprecision highp float;\n'+src);g.compileShader(sh);if(!g.getShaderParameter(sh,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(sh));g.attachShader(p,sh)}
 g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))throw Error(g.getProgramInfoLog(p));return p
}
const light=`vec3 sun=normalize(vec3(-.83,.77,.41));vec3 shadowPos(vec3 a){vec3 q=a-vec3(0,7,33);vec3 r=normalize(cross(sun,vec3(0,1,0)));return vec3(dot(r,q)/88.,dot(cross(r,sun),q)/88.,-dot(sun,q)/185.);}vec3 localPos(vec3 p){vec3 r=normalize(cross(sun,vec3(0,1,0)));return vec3(dot(r,p)/3.,dot(cross(r,sun),p)/3.,-dot(sun,p)/6.);}`
let vs=`layout(location=0) in vec3 p;layout(location=1) in vec3 n;layout(location=2) in vec3 col;layout(location=3) in float kind;layout(location=4) in vec4 ids;layout(location=5) in vec4 weights;
uniform vec3 eye,rightV,upV,front,player;uniform float head,gate,clock,liftPhase,iceSlide,home,away;uniform vec4 liftFrames[4];uniform vec4 bays;uniform vec2 printDirection;uniform vec4 cabinetPose;uniform vec3 kioskState;uniform float scanLights[8];uniform float sectorOpen[8];uniform vec4 sectorDoorHinges[32];uniform vec4 hinges[8];uniform vec2 scale;uniform int pass;uniform vec4 bones[156];uniform vec4 npcPose[32],npcGait[32],mascotParts[5];uniform mat4 mascotLimbs[6];
out vec3 P,N,baseColor,restP;flat out float K;
`+light+`
vec3 skin(vec4 v){
 vec3 result=vec3(0.);
 for(int i=0;i<4;i++){
  int a=int(ids[i])*3;
  result+=weights[i]*vec3(dot(bones[a],v),dot(bones[a+1],v),dot(bones[a+2],v));
 }
 return result;
}
vec3 turn(vec3 v){return vec3(v.x*sin(head)+v.y*cos(head),v.z,v.x*cos(head)-v.y*sin(head));}
void main(){
 P=p;N=n;baseColor=col;K=kind;restP=p;
 if(pass==0&&(kind==-10.||kind==-11.)){
  float breeze=sin(clock*1.6+p.z*.8+p.x*.47)+.4*sin(clock*3.1+p.x*2.7);
  P.x+=.028*breeze*min(p.y,1.);
 }
 if(pass==1||pass==3){restP=p*.01;
 float cloth=smoothstep(.62,.75,restP.z)*(1.-smoothstep(.85,1.08,restP.z))*(1.-smoothstep(.16,.29,abs(restP.y)));
 float fold=sin(p.z*1.04+sin(p.y*.27)*2.+p.x*.24)*.22;
 P=turn(skin(vec4(p+cloth*fold*n,1)))*.01+player;N=turn(skin(vec4(n,0)));K=-1.;}
 else if(kind==452.||kind==453.||(kind>=456.&&kind<460.)){
 int section=kind<454.?int(kind)-452:int(kind)-454;
 mat4 bone=mascotLimbs[section];
 P=(bone*vec4(p,1.)).xyz;N=mat3(bone)*n;K=88.;
 }else if(kind>=450.&&kind<456.){
 vec4 part=mascotParts[min(4,int(kind)-450)];
 float a=part.w;
 mat2 rotate=mat2(cos(a),-sin(a),sin(a),cos(a));
 P.xz=rotate*P.xz+part.xz;N.xz=rotate*N.xz;P.y+=part.y;K=kind==455.?95.:88.;
 }else if(kind>=600.&&kind<632.){
 vec4 hinge=sectorDoorHinges[int(kind)-600];
 mat2 rot=mat2(hinge.z,hinge.w,-hinge.w,hinge.z);
 P.xz=hinge.xy+rot*(P.xz-hinge.xy);N.xz=rot*N.xz;K=42.;
 }else if(kind>=500.){
  if(kind>=550.){
   mat2 axes=mat2(cabinetPose.zw,cabinetPose.w,-cabinetPose.z);
   P.xz=cabinetPose.xy+axes*p.xz;P.y+=3.63;N.xz=axes*n.xz;
   if(kind==560.){K=540.;baseColor=col*(.92+.08*sin(clock*5.));}
  }else if(kind<516.){baseColor.x=(col.x+float(int(kind)-500==int(kioskState.x)))*.5;K=500.;}
  else if(kind<536.){
   if(int(kind)-520!=int(kioskState.y))K=49.;
   else{P.xz+=printDirection*.147*kioskState.z;K=520.;}
  }else if(kind<548.){
   float signal=scanLights[int(kind)-540];
   baseColor=signal>0.?vec3(.08,1.,.34):signal<0.?vec3(1.,.025,.01):vec3(.15,.55,1.);
   K=540.;
  }
 }else if(kind>=92.&&kind<100.){
 float id=kind-92.;
 vec4 frame=liftFrames[int(id*.5)];
 float r=dot(p.xz-frame.xy,frame.zw)/dot(frame.zw,frame.zw);
 float phase=fract(liftPhase/length(frame.zw)*(mod(id,2.)<.5?1.:-1.));
 float edge=round(r*144.);
 P.xz+=frame.zw*(clamp((edge+phase)/144.,0.,1.)-r);
 float t=clamp((floor((p.y-3.63)*144./17.7)+.5+phase)/144.,0.,1.);
 float q=min(t,1.-t);
 float h=(q<.08?q*q/.16:q-.04)/.92;
 P.y=3.63+17.7*(t<.5?h:1.-h);K=42.;
 }else if(kind>=100.){
 int id=int(floor((kind-100.)*.1+.001));
 vec4 actor=npcPose[id],gait=npcGait[id];
 float stride=sin(gait.x)*gait.y;
 float side=smoothstep(-.075,.075,P.x)*2.-1.;
 float leg=(1.-smoothstep(.59,.91,P.y))*side;
 float arm=smoothstep(.15,.26,abs(P.x))*smoothstep(.64,.95,P.y)*(1.-smoothstep(1.37,1.51,P.y))*side;
 P.z+=(leg*.13-arm*.09*(1.-step(2.5,baseColor.z)))*stride;
 P.y+=.018*abs(stride)+max(0.,leg*stride)*.037;
 float yaw=actor.w;
 mat2 rotate=mat2(cos(yaw),-sin(yaw),sin(yaw),cos(yaw));
 P.xz=rotate*P.xz+actor.xz;N.xz=rotate*N.xz;P.y+=actor.y;
 K=gait.w>.5?93.:92.;
 }else if(kind>=50.&&kind<58.){float progress=sectorOpen[int(kind)-50];P.y-=progress*1.34;K=progress>=.92?49.:43.;}else if(kind>=20.&&kind<28.){
 vec4 hinge=hinges[int(kind)-20];
 mat2 rot=mat2(hinge.z,hinge.w,-hinge.w,hinge.z);
 P.xz=hinge.xy+rot*(P.xz-hinge.xy);N.xz=rot*N.xz;K=9.;
 }else if(kind==13.){P.x+=2.*home;P.z-=.18*home;}else if(kind==14.){P.x-=2.*away;P.z-=.18*away;}else if(kind==11.){P.x+=2.12*iceSlide;}
 else if(abs(kind)==19.){P.x+=sign(kind)*gate*1.95;K=-20.;}
 else if(abs(kind)==5.){P.x+=sign(kind)*gate*1.95;K=0.;}
 if(pass==3){gl_Position=vec4(localPos(P-player),1);return;}if(pass==2){gl_Position=vec4(shadowPos(P),1);return;}
 vec3 d=P-eye;float z=dot(d,front);gl_Position=vec4(scale*vec2(dot(d,rightV),dot(d,upV)),z*1.00045-.14003,z);
}`
let fs=`in vec3 P,N,baseColor,restP;uniform sampler2D stockMap,kioskMap,longAtlas;flat in float K;uniform vec3 eye,player;uniform sampler2D sm,actorDepth,kit,foyerSignTexture,vendorMenu,peopleMap,mascotPortrait;out vec4 color;
`+light+`
float hash(vec2 p){vec3 a=fract(vec3(p.xyx)*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
FINISH_SHADER
DAYLIGHT_SHADER
float occ(sampler2D t,vec3 q,float size,float bias){
 if(any(greaterThan(abs(q.xy-.5),vec2(.497))))return 0.;
 vec2 pixel=q.xy*size-.5;
 vec2 f=fract(pixel),uv=(floor(pixel)+.5)/size;
 float a=step(texture(t,uv).r,q.z-bias);
 float b=step(texture(t,uv+vec2(1.,0.)/size).r,q.z-bias);
 float c=step(texture(t,uv+vec2(0.,1.)/size).r,q.z-bias);
 float d=step(texture(t,uv+vec2(1.)/size).r,q.z-bias);
 return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
void main(){
 if(K==-10.&&leafMask(baseColor.xy)<0.)discard;
 if(pass>=2){color=vec4(0.);return;}
 vec3 C=K==-1.?texture(longAtlas,baseColor.xy).rgb:baseColor;
 if(K==-20.){
  float edge=pow(1.-abs(dot(normalize(N),normalize(eye-P))),3.);
  float sheen=smoothstep(.94,1.,sin(P.x*.83+P.y*1.6+P.z*.65));
  color=vec4(mix(vec3(.48,.77,.88),vec3(.94,.99,1.),sheen),.16+.38*edge+.09*sheen);
  return;
 }
 if(K==49.)discard;
 if(K==500.){color=texture(kioskMap,C.xy,-.55);return;}
 if(K==540.){color=vec4(C,1.);return;}
 if(K==520.&&C.z<.1){color=texture(stockMap,vec2(C.x,C.y*.499));return;}
 if(K>=520.){
  vec3 viewDir=normalize(eye-P),normal=faceforward(normalize(N),-viewDir,normalize(N));
  float metal=K==550.?.56:.03,rough=K==551.?.17:.44;
  vec3 h=normalize(viewDir+normalize(vec3(.24,.87,-.36)));
  float nh=max(dot(normal,h),0.),nv=max(dot(normal,viewDir),0.);
  float a=pow(rough,4.);
  vec3 F=mix(vec3(.04),C,metal)+(1.-mix(vec3(.04),C,metal))*pow(1.-nv,5.);
  vec3 reflection=F*(.27+.38*max(0.,reflect(-viewDir,normal).y)+min(1.6,a/(3.14159*pow(nh*nh*(a-1.)+1.,2.))));

  color=vec4(C*(.78+.22*normal.y+.035*hash(floor(P.xy*740.)))+reflection,1.);return;
 }
 if(K==95.){
  color=vec4(texture(mascotPortrait,C.xy).rgb,1.);
  return;
 }
 if(K==89.){
  color=vec4(texture(vendorMenu,C.xy).rgb,1.);
  return;
 }
 if(K==48.){
  vec4 glyph=texture(foyerSignTexture,C.xy);
  if(glyph.a<.42)discard;
  color=vec4(glyph.rgb,1.);
  return;
 }
 vec3 n=normalize(N),v=normalize(eye-P);if(dot(n,v)<0.&&K!=4.)n=-n;
 vec3 c=C;float dist=length(P-eye);
 Material m;if(K==-1.)m=heroMaterial(C,n);else m=finish(C,n,dist);
 n=m.normal;if(K!=31.&&K!=92.&&K!=93.)C=m.rgb;c=C;
 vec3 rel=P-player;
 float grain=hash(gl_FragCoord.xy)-.5;
 float rim=pow(1.-clamp(dot(n,v),0.,1.),3.);
 float contact=exp(-dot(rel.xz,rel.xz)*5.-abs(rel.y)*6.);
 bool hall=(P.z>84.2&&P.z<100.2&&abs(P.x)<9.95&&P.y<8.55);
 if(K<6.&&!hall&&!(K==-1.&&player.z>84.16&&abs(player.x)<64.&&player.z<192.)){
  float shade=occ(sm,shadowPos(P)*.5+.5,float(textureSize(sm,0).x),.00032);
  if(K!=-1.&&dot(rel,rel)<16.){
   shade=max(shade,occ(actorDepth,localPos(rel)*.5+.5,float(textureSize(actorDepth,0).x),.002));
   m.ao*=1.-.52*contact;
  }
  color=vec4(daylight(m,v,shade,dist)+grain*.004,1.);return;
 }
 {
 float rink=smoothstep(104.,117.,P.z);
 vec3 lightDir=normalize(vec3(-.2,1.,.28));
 float key=.71+.3*max(0.,dot(n,lightDir));
 c=C*key*vec3(.98,1.,1.05);
 if(K==12.)c=C;if(K==10.)c*=.78+.18*n.y+.12*(1.-smoothstep(1.,9.,P.y));
 if(K==8.)c=C*1.28+vec3(.026,.013,.008);
 float angle=atan(P.x,P.z-144.);
 if(K==10.){
 c*=.85+.22*pow(abs(sin(angle*13.)),8.)+.16*hash(floor(P.xz*1.8));
 c+=.06*pow(abs(dot(n,v)),8.);
 }
 if(K==9.&&P.z>101.){
 c+=vec3(.073,.035,.038)*exp(-abs(P.y-13.25)*1.6)+vec3(.04,.06,.12)*exp(-abs(P.y-10.)*1.8);
 if(P.y>9.&&P.y<18.&&C.r>C.b)c*=1.33;
 }
 if(K==8.&&P.y>12.&&P.z>128.&&abs(P.x)<7.2&&P.z<150.&&C.r<.36)c*=.48+.85*(P.y-11.)/4.5;
 if(K==8.&&P.z<95.&&P.y<6.2&&C.b>.6)c*=.84+.16*fract(P.y*75.);
 
 if(K==7.){
 vec2 a=P.xz-vec2(0.,144.);
 c=C*vec3(.95,.986,1.02)*(.99-.11*pow(abs(a.y/14.),3.));
 c+=.026*noise(P.xz*4.)+.06*pow(max(0.,cos(P.x*1.6)),9.);
 c*=1.-.103*exp(-dot(a,a)*.024);
 vec3 ray=reflect(-v,n);
 float rig=pow(abs(cos((a.x+ray.x*22.)*.64)),24.)*smoothstep(.2,.8,ray.y);
 c+=vec3(.10,.12,.15)*rig;
 }
 if(K==-1.)c+=vec3(.15,.128,.09)*rim;
 if(P.y<3.71&&P.z<116.&&P.z>83.&&K!=8.&&K!=-1.){
 vec2 b=abs(fract(P.xz*1.26)-.5);
 float aa=clamp(max(fwidth(P.x),fwidth(P.z)),.002,.08);
 c*=1.-.19*smoothstep(.488-aa,.488+aa,max(b.x,b.y))*min(1.,.017/aa);}
 if(P.z>84.2&&P.z<98.&&abs(P.x)<9.55&&P.y>3.58&&P.y<8.53&&K!=-1.){
 c*=1.13;
 if(P.y<3.65){
 vec3 R=reflect(normalize(P-eye),vec3(0,1,0));
 vec2 lamp=P.xz+R.xz*4.68/max(.15,R.y);
 c+=vec3(.18)*exp(-45.*pow(abs(fract((lamp.y-84.6)/1.41+.5)-.5),2.))*(1.-smoothstep(5.,8.,abs(lamp.x)));
 }}
 if(K==7.)c+=.051*cos(P.x*.3+P.z*.15);if(K!=8.&&K!=-1.&&K!=11.)c*=1.-.46*exp(-dot(rel,rel)*4.);
 if(K==9.&&P.y>17.)c*=.56;
 c=mix(c,vec3(.16,.196,.275),smoothstep(20.,95.,dist)*.22);
 }

 if(K==40.){
 vec2 uv=P.xz/1.12,edge=abs(fract(uv+.5)-.5);
 float px=max(fwidth(uv.x),fwidth(uv.y));
 float grout=smoothstep(.486-max(.002,px),.493+px,max(edge.x,edge.y))*min(1.,.04/max(px,.004));
 float terrazzo=.023*noise(P.xz*1.6)+.012*grain;
 float cells=noise(P.xz*84.);
 c=C*(.96+.065*hash(floor(uv+.5))+terrazzo)+vec3(.12)*max(0.,cells-.57)*exp(-25.*px);
 c=mix(c,vec3(.42,.405,.38),.53*grout);
 vec3 ray=reflect(-v,vec3(0.,1.,0.));
 vec2 lamp=P.xz+ray.xz*3.98/max(ray.y,.12);
 float a=atan(lamp.x/1.22,144.-lamp.y);
 float r=length(vec2(lamp.x/1.22,lamp.y-144.));
 float line=exp(-43.*pow(abs(fract(a*20.3718+.5)-.5),2.));
 float lamps=line*smoothstep(50.7,51.25,r)*(1.-smoothstep(55.2,55.8,r));
 float fresnel=.14+.26*pow(1.-abs(v.y),3.);
 c+=vec3(1.,.91,.73)*lamps*fresnel;
 c*=1.-.22*exp(-dot(rel.xz,rel.xz)*3.2);
 }
 if(K==41.){
 float r=length(vec2(P.x/1.22,144.-P.z));
 float skim=.84+.11*max(0.,-n.y)+.08*smoothstep(3.63,7.63,P.y);
 c=C*skim*(.97+.026*noise(P.xz*.78)+.008*grain);
 c+=vec3(.054,.046,.032)*exp(-4.*abs(P.y-7.5))*(.8+.2*sin(r*4.));
 }
 if(K==42.){
 float brushed=noise(vec2((P.x+P.z)*13.,P.y*470.));
 float gloss=pow(1.-abs(dot(n,v)),3.);
 float lightStripe=pow(abs(sin((P.x-P.z)*.76+P.y*2.7+n.x)),10.);
 c=C*(.83+.18*lightStripe+.04*brushed)+vec3(.17,.18,.18)*gloss;
 }
 if(K==43.)c=C*(.78+.22*noise(P.xz*9.))+vec3(.18,.22,.23)*pow(1.-abs(dot(v,n)),4.);
 if(K==45.){
 float edge=pow(1.-abs(dot(n,v)),4.);
 if(edge<.78)discard;
 c=vec3(.69,.78,.85)*(.8+.18*edge);
 }

 if(K==46.){
 vec2 a=vec2(dot(P.xz,normalize(vec2(-n.z,n.x)+vec2(.0001))),P.y)*vec2(2.4,3.8);
 vec2 seam=abs(fract(a+.5)-.5);
 float aa=max(fwidth(a.x),fwidth(a.y));
 float gr=smoothstep(.469-aa,.497+aa,max(seam.x,seam.y))*min(1.,.04/max(aa,.004));
 c=C*(.88+.12*hash(floor(a+.5))+.07*noise(a*7.));
 c*=1.-gr*.52;
 c+=vec3(.11,.077,.055)*pow(1.-abs(dot(n,v)),4.)*(1.-gr);
 }
 if(K==47.){
 vec2 a=P.xz;
 float mottle=noise(a*11.)*.42+noise(a*41.)*.33+noise(a*111.)*.25;
 float reflection=pow(1.-max(0.,dot(n,v)),3.);
 float led=pow(.5+.5*cos((P.x+P.z)*4.3+reflect(-v,n).x*3.1),8.);
 c=C*(.79+.15*mottle)+vec3(.16,.15,.13)*led*reflection;
 c-=.10*max(0.,noise(a*122.)-.4);
 }
 if(K>=80.&&K<=87.){
 vec3 light=normalize(vec3(-.4,.87,.39)),halfLight=normalize(light+v);
 float diffuse=.57+.46*max(0.,dot(n,light));
 float lobes=pow(max(0.,dot(n,halfLight)),K==82.?19.:K==86.?65.:32.);
 float gloss=K==82.?.12:K==80.?.14:K==86.?.36:.26;
 vec2 micro=P.xz+P.y*vec2(.73,.41);
 float rough=noise(micro*(K==82.?890.:1740.));
 float grainFade=1.-smoothstep(.2,1.8,dist);
 c=C*(diffuse+grainFade*(rough-.5)*(K==82.?.31:K==80.?.15:.04))+vec3(1.,.94,.83)*lobes*gloss;
 }
 if(K==92.||K==93.){
 vec3 color=texture(peopleMap,baseColor.xy).rgb*m.ao;
 float ndl=max(0.,dot(n,normalize(vec3(-.25,1.,.48))));
 c=color*(.79+.24*ndl);
 }
 if(K==88.){
 const vec3 ambience=vec3(.76,.80,.85);
 vec3 light=normalize(vec3(-.25,1.,.48));
 float lambert=max(0.,dot(n,light));
 float weave=(noise(P.xz*94.+P.y*vec2(71.,57.))-.5)*.045;
 c=C*(ambience+lambert*.23+weave)+vec3(.045)*pow(max(0.,dot(n,normalize(light+v))),24.);
 }
 if(K==90.){
 vec2 a=vec2(P.x+P.z*.71,P.y);
 float streak=noise(a*vec2(54.,1.9))*.62+noise(a*vec2(197.,7.))*.38;
 c=C*(.82+.29*streak+.08*noise(a*vec2(9.,3.)));
 c+=vec3(.09,.058,.022)*pow(1.-abs(dot(n,v)),4.);
 }
 if(K==91.){
 float edge=pow(1.-abs(dot(n,v)),3.);
 float line=abs(fract((P.x+P.z*.49+P.y*.53)*1.94)-.5);
 if(edge<.72&&line>.017)discard;
 c=vec3(.69,.80,.85)*(.8+.18*edge);
 }
 if(K==44.)c=C*(.84+.13*n.y+.055*noise(P.xz*43.+P.y*vec2(67.,25.)))+vec3(.028)*grain;
 if(K==9. && P.z>=99.){
 float micro=noise((P.xz+P.y*vec2(.71,.27))*72.);
 c*=.93+.069*noise(P.xz*2.9)+.066*micro;
 c+=vec3(.07,.08,.102)*pow(1.-abs(dot(v,n)),4.)*max(0.,n.y);
 }
 if(K==10.)c*=.96+.054*noise(P.xz*19.+P.y*42.)+.020*noise(P.xz*73.+P.y*93.);
 if(K==10.)c+=vec3(.055,.058,.068)*pow(1.-abs(dot(n,v)),4.)*max(0.,n.y);
 if(K==7.){
 vec2 p2=P.xz;
 float strokes=noise(vec2(p2.x*26.+p2.y*2.2,p2.y*1.8+p2.x*.32));
 c+=.053*smoothstep(.63,.91,strokes)*exp(-4.*max(fwidth(p2.x),fwidth(p2.y)));
 }
 if(K>=31.&&K<40.){
 vec2 a=P.xz-vec2(15.5,111.);
 float wall=max(abs(a.x)-2.4,abs(a.y)-4.);
 float glow=.9+.095*cos(3.14*a.x)*cos(3.14*a.y);
 float spec=pow(abs(dot(reflect(-v,n),normalize(vec3(.1,1.,.5)))),10.);
 if(K==31.){
 c=texture(kit,C.xy).rgb*C.z*(.97+.08*glow);
 vec2 uv=C.xy*4096.;
 if(uv.x>1110.&&uv.x<1340.&&uv.y>2705.&&uv.y<2773.){
 vec3 ink=texture(kit,C.xy).rgb;
 if(ink.r-ink.b>.32)discard;
 float coverage=1.-smoothstep(.055,.32,ink.r-ink.b);
 c=mix(vec3(.9333,.5451,.098)*(.94+.08*cos(4.*P.y)),ink,coverage);
 }
 }
 else if(K==33.||K==34.){
 vec3 rv=reflect(-v,n);
 float shine=.55+.23*sin(rv.x*9.+rv.z*13.)+.22*cos(rv.y*17.);
 c=C*(shine+.12)+.28*spec;
 if(K==34.)c*=.25+.75*smoothstep(.22,.25,length(fract(P.xz*47.)-.5));
 }else if(K==35.)c=C*(.94+.08*cos(4.*P.y)+.018*noise(P.xz*32.+P.y*84.));
 else if(K==36.)c=C*(.64+.39*abs(n.y))+.6*spec;
 else if(K==37.)c=C*(.95+.072*noise(a*3.)+.11*noise(a*26.))+.024*grain;
 else if(K==38.){
 vec2 gr=abs(fract(a*10.)-.5);
 c=C+vec3(.11)*smoothstep(.425,.49,max(gr.x,gr.y));
 vec2 lamp=mod(a-vec2(0.,1.),2.)-1.;
 c+=vec3(.7,.74,.85)*exp(-length(lamp)*7.);
 }else if(K==39.)c=C*1.22;
 else c=C*(.68+.32*abs(n.y)+.08*glow+.031*noise(P.xz*72.+P.y*93.))+vec3(.085*spec);
 if(P.y<.09)c*=1.-.56*exp(-dot(rel.xz,rel.xz)*3.);
 }
 if(P.z>105.&&P.z<117.&&abs(P.x-15.5)<5.9&&P.y<2.931&&K!=-1.){
 vec2 a=P.xz-vec2(15.5,111.);
 float wall=min(2.95-abs(a.x),P.z-106.32);
 if(P.y<.054)c=vec3(.69,.67,.626)*(.74+.26*smoothstep(-.1,.7,wall))+.02*grain;
 if(P.y<.59)c*=.85+.15*smoothstep(.04,.44,wall);
 if(K==31.&&P.y>2.3&&abs(a.x)>.84) c*=1.08;
 if(K==32.&&P.y<.6)c*=.88+.12*sin(30.*P.y);
 if(K==33.)c+=.23*pow(abs(sin(4.*a.x+5.*a.y+v.x)),6.);
 if(K==39.)c+=.18;
 if(P.y>2.846&&K==38.){
 vec2 lamps=mod(a-vec2(0.,1.),2.)-1.;
 c+=vec3(.29,.32,.4)*exp(-length(lamps)*4.);
 }
 if(K==32.&&P.y>.7&&P.y<1.6)c*=.91+.1*sin(37.*a.x+27.*a.y+4.*sin(P.y*6.));
 if(K==31.&&P.y>.7&&P.y<1.65)c*=1.04+.04*sin(20.*a.x+21.*a.y+P.y*2.);
 if(P.y<.09)c*=1.-.25*exp(-dot(rel.xz,rel.xz)*3.);
 if(abs(wall)<1.&&P.y>.48&&P.y<.58)c*=.87+.13*smoothstep(-.5,.04,wall);
 
 if(P.y>2.12&&P.y<2.85&&K==35.)c*=1.07-.15*smoothstep(2.6,2.85,P.y);
 }
 if(K!=8.&&K!=12.&&K!=39.){
  m.rgb=c;
  float pool=.5+.5*cos(P.x*1.36)*cos(P.z*1.36);
  vec3 lamps=vec3(.95,.90,.83)*(.75+.48*pool);
  vec3 interior=illuminate(m,v,normalize(vec3(.26,1.,-.39)),lamps,vec3(.51,.56,.64),vec3(.71,.74,.79));
  c=grade(mix(c*c*m.ao,interior,.51)*(1.-.34*contact));
 }
 color=vec4(c+grain*.004,1.);
}`
const main=program(vs,fs),sky=program(`out vec2 uv;void main(){uv=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);gl_Position=vec4(uv,1,1);}`,`in vec2 uv;out vec4 color;uniform vec3 front,rightV,upV;uniform vec2 scale;
uniform sampler2D horizon;
void main(){
 vec3 d=normalize(front+rightV*uv.x/scale.x+upV*uv.y/scale.y);
 vec2 p=vec2(atan(d.x,d.z)*.15915494+.796,.5-asin(d.y)*.31830989);
 vec3 c=texture(horizon,p).rgb;
 color=vec4(mix(vec3(.84,.86,.89),c,.86*smoothstep(-.06,.19,d.y)),1.);
}`)
const skyImage=new Image()
g.activeTexture(g.TEXTURE14);g.bindTexture(g.TEXTURE_2D,g.createTexture())
g.texImage2D(g.TEXTURE_2D,0,g.RGBA,1,1,0,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array([184,202,223,255]))
for(const p of [sky,main]){g.useProgram(p);g.uniform1i(g.getUniformLocation(p,'horizon'),14)}
g.activeTexture(g.TEXTURE0)
skyImage.onload=()=>{
 g.activeTexture(g.TEXTURE14)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,skyImage)
 g.generateMipmap(g.TEXTURE_2D);g.activeTexture(g.TEXTURE1)
}
skyImage.src='data:image/jpeg;base64,SKY_DATA'
// Render depth without evaluating lighting and material lookups.
const depth=program(vs,`flat in float K;in vec3 baseColor;
void main(){
 if(K==-10.){
  vec2 p=baseColor.xy*2.-1.;
  float rib=abs(p.x);
  if(rib>.034&&abs(fract(p.y*3.-rib*.73)-.5)>.39-.26*rib-.19*abs(p.y))discard;
 }
}`)
function vao(v,i,attrs){
 let a=g.createVertexArray();g.bindVertexArray(a)
 for(let [target,data] of [[g.ARRAY_BUFFER,v],[g.ELEMENT_ARRAY_BUFFER,i]]){g.bindBuffer(target,g.createBuffer());g.bufferData(target,data,g.STATIC_DRAW)}
 attrs.forEach(([n,t,norm,stride,offset],j)=>{g.enableVertexAttribArray(j);g.vertexAttribPointer(j,n,t,norm,stride,offset)})
 return a
}
const scene=district(true),F=g.FLOAT,U=g.UNSIGNED_BYTE
const insideStart=scene.groups.find(q=>q[0]==='TicketHall')[2],insideEnd=scene.groups.find(q=>q[0]==='Crowd')[2]
let land=vao(scene.v,scene.idx,[[3,F,false,40,0],[3,F,false,40,12],[3,F,false,40,24],[1,F,false,40,36]])
let raw=Uint8Array.from(atob('BODY_DATA'),x=>x.charCodeAt(0)),[nv,ni]=new Int32Array(raw.buffer,0,2),off=8+nv*48
let man=vao(raw.subarray(8,off),new Uint32Array(raw.buffer,off,ni),[[3,F,false,48,0],[3,F,false,48,12],[3,U,true,48,24],[1,F,false,48,32],[4,U,false,48,28],[4,F,false,48,32]])
const longUV=Uint8Array.from(atob('LONG_UV_DATA'),x=>x.charCodeAt(0))
if(longUV.length!==nv*8)throw Error('Long UV count mismatch')
g.bindBuffer(g.ARRAY_BUFFER,g.createBuffer())
g.bufferData(g.ARRAY_BUFFER,longUV,g.STATIC_DRAW)
g.vertexAttribPointer(2,2,F,false,8,0)
let frames=new Float32Array(raw.buffer,off+ni*4),mix=new Float32Array(frames.slice(0,624))
let loc=(s,p=main)=>g.getUniformLocation(p,s)
GRAPHICS
VISIBILITY
function heroPass(){
 g.useProgram(depth);g.activeTexture(g.TEXTURE1);g.bindTexture(g.TEXTURE_2D,null);g.bindFramebuffer(g.FRAMEBUFFER,heroFb)
 g.viewport(0,0,actorSize(),actorSize());g.clear(g.DEPTH_BUFFER_BIT);g.uniform1i(loc('pass',depth),3)
 g.uniform3f(loc('player',depth),X,renderHeight(),Z);g.uniform1f(loc('head',depth),heading);g.uniform4fv(loc('bones[0]',depth),doorPushPose())
 g.bindVertexArray(man);g.drawElements(g.TRIANGLES,ni,g.UNSIGNED_INT,0)
 g.bindFramebuffer(g.FRAMEBUFFER,null);g.bindTexture(g.TEXTURE_2D,actorTex)
}

MATERIAL_LOADER
function atlasSource(image){
 if(quality>=2)return image
 const target=document.createElement('canvas')
 target.width=target.height=2048
 target.getContext('2d').drawImage(image,0,0,2048,2048)
 return target
}
const longImage=new Image(),longTex=g.createTexture()
g.useProgram(main);g.uniform1i(loc('longAtlas'),8)
g.activeTexture(g.TEXTURE8);g.bindTexture(g.TEXTURE_2D,longTex)
g.texImage2D(g.TEXTURE_2D,0,g.RGBA,1,1,0,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array([19,25,48,255]))
g.activeTexture(g.TEXTURE1)
longImage.onload=()=>{
 g.activeTexture(g.TEXTURE8);g.bindTexture(g.TEXTURE_2D,longTex)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,atlasSource(longImage))
 g.generateMipmap(g.TEXTURE_2D)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
 let an=g.getExtension('EXT_texture_filter_anisotropic')
 if(an)g.texParameterf(g.TEXTURE_2D,an.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(8,g.getParameter(an.MAX_TEXTURE_MAX_ANISOTROPY_EXT)))
 g.activeTexture(g.TEXTURE1)
}
longImage.src='data:image/png;base64,LONG_TEXTURE_DATA'
const kitImage=new Image(),kitTex=g.createTexture()
g.useProgram(main);g.uniform1i(loc('kit'),2)
g.activeTexture(g.TEXTURE2);g.bindTexture(g.TEXTURE_2D,kitTex)
g.texImage2D(g.TEXTURE_2D,0,g.RGBA,1,1,0,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array([19,25,48,255]))
g.activeTexture(g.TEXTURE1)
kitImage.onload=()=>{
 g.activeTexture(g.TEXTURE2);g.bindTexture(g.TEXTURE_2D,kitTex)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,atlasSource(kitImage))
 g.generateMipmap(g.TEXTURE_2D)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
 let an=g.getExtension('EXT_texture_filter_anisotropic')
 if(an)g.texParameterf(g.TEXTURE_2D,an.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(8,g.getParameter(an.MAX_TEXTURE_MAX_ANISOTROPY_EXT)))
 g.activeTexture(g.TEXTURE1)
}
function requestKit(){
 if(!kitImage.src)kitImage.src='data:image/jpeg;base64,KIT_DATA'
}

function foyerSigns(){
 const canvas=document.createElement('canvas')
 const cellW=512,cellH=84
 canvas.width=2048;canvas.height=1344
 const ctx=canvas.getContext('2d')
 ctx.textAlign='center';ctx.textBaseline='middle'
 function label(id,value,size,color,weight=700){
  const x=(id%4+.5)*cellW,y=(Math.floor(id/4)+.5)*cellH
  ctx.font=weight+' '+Math.round(size*.8)+'px "Segoe UI", Arial, sans-serif'
  ctx.fillStyle=color
  ctx.fillText(value,x,y,496)
 }
 for(let id=0;id<8;id++){
  label(48+id,'← '+(400+portalNumbers[(id+7)%8]),75,'#566778',650)
  label(56+id,(400+portalNumbers[(id+1)%8])+' →',75,'#566778',650)
  label(40+id,'СЕКТОР '+(400+portalNumbers[id]),76,'#30465b')
  label(id,'СЕКТОР '+portalNumbers[id],76,'#30465b')
  label(8+id,'← '+portalNumbers[(id+7)%8],75,'#566778',650)
  label(16+id,portalNumbers[(id+1)%8]+' →',75,'#566778',650)
  label(24+id,'СЕКТОР '+portalNumbers[id],76,'#fff4d8')
 }
 for(const [j,labelText] of ['ХОТ-ДОГ','БУРГЕР','НАПИТКИ'].entries()){
  label(32+j,labelText,78,'#f1f3f5')
  label(36+j,[170,220,90][j]+' ₽',76,'#243952')
 }
 const tex=g.createTexture()
 g.useProgram(main)
 g.uniform1i(loc('foyerSignTexture'),3)
 g.activeTexture(g.TEXTURE3)
 g.bindTexture(g.TEXTURE_2D,tex)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,canvas)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
 g.generateMipmap(g.TEXTURE_2D)
 g.activeTexture(g.TEXTURE1)
}
foyerSigns()

function vendorMenuTexture(){
 const canvas=document.createElement('canvas'),ctx=canvas.getContext('2d')
 canvas.width=1536;canvas.height=300
 const cards=[
  {name:'ХОТ-ДОГ',detail:'С горчицей',price:'170 ₽',src:'data:image/jpeg;base64,CONCESSION_HOTDOG'},
  {name:'БУРГЕР',detail:'С сыром и овощами',price:'220 ₽',src:'data:image/jpeg;base64,CONCESSION_BURGER'},
  {name:'НАПИТОК',detail:'Охлаждённый',price:'90 ₽',src:'data:image/webp;base64,CONCESSION_DRINK'}
 ]
 const tex=g.createTexture()
 function upload(){
  g.activeTexture(g.TEXTURE4)
  g.bindTexture(g.TEXTURE_2D,tex)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,canvas)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
  g.generateMipmap(g.TEXTURE_2D)
  g.activeTexture(g.TEXTURE1)
 }
 function paint(i,img){
  const card=cards[i],x=i*512
  ctx.fillStyle='#192334';ctx.fillRect(x,0,512,300)
  ctx.fillStyle='#ad382b';ctx.fillRect(x,0,512,50)
  ctx.fillStyle='#fff5e0';ctx.font='700 22px Segoe UI, sans-serif';ctx.fillText('МЕНЮ АРЕНЫ',x+23,33)
  ctx.fillStyle=i===0?'#927463':'#f3f2ef';ctx.fillRect(x+16,64,270,218)
  if(img){
   const zoom=Math.min(270/img.width,218/img.height)*(i===0?1.12:i===1?1.21:1.04)
   ctx.save();ctx.beginPath();ctx.rect(x+16,64,270,218);ctx.clip()
   ctx.drawImage(img,x+151-img.width*zoom/2,173-img.height*zoom/2,img.width*zoom,img.height*zoom)
   ctx.restore()
  }
  ctx.fillStyle='#fbf6ed';ctx.font='750 31px Segoe UI, sans-serif';ctx.fillText(card.name,x+302,117,194)
  ctx.fillStyle='#c9d0d5';ctx.font='21px Segoe UI, sans-serif';ctx.fillText(card.detail,x+303,157,191)
  ctx.fillStyle='#efaa57';ctx.fillRect(x+302,183,146,2)
  ctx.font='750 48px Segoe UI, sans-serif';ctx.fillText(card.price,x+303,240,197)
 }
 g.useProgram(main)
 g.uniform1i(loc('vendorMenu'),4)
 for(let i=0;i<cards.length;i++)paint(i)
 upload()
 cards.forEach((card,i)=>{
  const photo=new Image()
  photo.onload=()=>{paint(i,photo);upload()}
  photo.src=card.src
 })
}
vendorMenuTexture()

function preparePeopleTextures(){
 const atlas=document.createElement('canvas'),ctx=atlas.getContext('2d')
 atlas.width=2048;atlas.height=2048
 ctx.fillStyle='#938274';ctx.fillRect(0,0,2048,2048)
 const texture=g.createTexture()
 function update(){
  g.activeTexture(g.TEXTURE5)
  g.bindTexture(g.TEXTURE_2D,texture)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,atlas)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE)
  g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR)
  g.generateMipmap(g.TEXTURE_2D)
  g.activeTexture(g.TEXTURE1)
 }
 g.useProgram(main)
 g.uniform1i(loc('peopleMap'),5)
 update()
 for(const [id,src] of ['PEOPLE_OLD_JPEG','PEOPLE_LADY_JPEG','PEOPLE_MAN_11255','PEOPLE_MAN_11250'].entries()){
  const source=new Image()
  source.onload=()=>{
   ctx.drawImage(source,id%2*1024,Math.floor(id/2)*1024,1024,1024)
   update()
  }
  source.src='data:image/jpeg;base64,'+src
 }
}
preparePeopleTextures()

function prepareMascotPortrait(){
 const photo=new Image(),texture=g.createTexture()
 g.useProgram(main)
 g.uniform1i(loc('mascotPortrait'),7)
 g.activeTexture(g.TEXTURE7)
 g.bindTexture(g.TEXTURE_2D,texture)
 g.texImage2D(g.TEXTURE_2D,0,g.RGBA,1,1,0,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array([188,143,112,255]))
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE)
 g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE)
 g.activeTexture(g.TEXTURE1)
 photo.onload=()=>{
  g.activeTexture(g.TEXTURE7)
  g.bindTexture(g.TEXTURE_2D,texture)
  g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,photo)
  g.generateMipmap(g.TEXTURE_2D)
  g.activeTexture(g.TEXTURE1)
 }
 photo.src='data:image/jpeg;base64,MASCOT_PORTRAIT_DATA'
}
prepareMascotPortrait()
