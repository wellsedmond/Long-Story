uniform highp sampler2DArray pathColor,pathSurface,baseArray,detailArray;
uniform bool mapped;
uniform highp int pass,qualityLevel;
uniform float exposure;
struct Material {vec3 rgb; vec3 normal; float ao; float rough; float metallic;};

float leafMask(vec2 p){
 p=p*2.-1.;
 float rib=abs(p.x);
 float leaf=abs(fract(p.y*3.-rib*.73)-.5);
 return max(.034-rib,.39-leaf-.26*rib-.19*abs(p.y));
}
Material finish(vec3 C,vec3 n,float dist){
 Material m=Material(C,n,1.,.69,0.);
 bool fabric=K==-1.||K==31.||K==32.||K==44.||K==88.||K==92.||K==93.;
 bool metal=K==-7.||K==-2.||K==33.||K==34.||K==42.||K==550.;
 bool wood=K==-3.||K==90.;
 bool path=K==1.;
 bool ground=K==2.;
 bool bark=K==-4.;
 bool rubber=K==-8.||K==36.||K==37.;
 if(K==-10.){
  float var=C.z*.89+.15;
  m.rgb=vec3(.395,.55,.185)*var;
  m.rgb+=.038*(1.-smoothstep(.0,.06,abs(C.x-.5)));
  return m;
 }
 if(K==4.||K==-11.){m.rgb=C*vec3(.8,.93,.76)+vec3(.03,.02,.055);return m;}
 if(K==3.||K==-9.||K==7.||K==45.||K==91.){m.rough=.17;return m;}
 if(metal){m.rough=.35;m.metallic=.67;}
 if(!mapped||dist>64.)return m;
 vec3 axis=abs(n);
 bool flatY=axis.y>max(axis.x,axis.z);
 vec3 T=flatY||axis.z>axis.x?vec3(1,0,0):vec3(0,0,1);
 vec3 B=flatY?vec3(0,0,1):vec3(0,1,0);
 vec2 uv=vec2(dot(T,P),dot(B,P));
 float tile=path?2.16:ground?2.51:bark?1.06:wood?.83:metal?2.2:fabric?.27:2.;
 uv/=tile;
 if(path)uv+=vec2(.17,.13);
 if(ground)uv+=vec2(noise(P.xz*.36),noise(P.zx*.45))*.27;
 // Follow deforming UV islands instead of projecting onto moving garments.
 if(K==-1.||K==31.||K==92.||K==93.)uv=baseColor.xy*11.;
 float layer=ground?0.:bark?1.:wood?2.:fabric?4.:metal?5.:rubber?6.:3.;
 vec3 st=vec3(uv,layer);
 vec4 a=path?texture(pathColor,st):texture(baseArray,st);
 vec4 d=path?texture(pathSurface,st):texture(detailArray,st);
 float f=1.-smoothstep(27.,64.,dist);
 float l=dot(a.rgb,vec3(.25,.65,.1));
 float large=noise(P.xz*.29+P.y*.16)-.5;
 float strength=.45;
 if(path){
  m.rgb=a.rgb*vec3(1.11,1.15,1.18)*(.99+.15*large);
  m.rgb*=1.-.24*exp(-abs(abs(P.x)-6.4)*3.);
  m.rgb*=.95+.10*hash(floor(uv*6.));
  strength=.82;
 }else if(ground){
  m.rgb=mix(a.rgb*vec3(.85,1.08,.87),a.rgb*vec3(.61,1.31,.91),smoothstep(-.33,.25,large));
  if(P.y>.02)m.rgb*=vec3(.85,1.09,.98);
  strength=.68;
 }else if(bark)m.rgb=a.rgb*vec3(1.08,.91,.93);
 else if(wood)m.rgb=mix(C,a.rgb*1.16,.65)*(.87+.36*l);
 else if(metal){
  float wear=smoothstep(.2,.52,a.r-a.b)*.22;
  m.rgb=mix(C*(.87+.42*l),a.rgb,wear);
  m.metallic=mix(.72,1.25*(1.-d.a),wear);
  m.rough=.22+.26*d.b;
  strength=K==33.||K==34.?.047:.29;
 }else if(fabric){
  m.rgb*=.81+.57*l;
  strength=.32;
 }else if(rubber)m.rgb*=.72+1.01*l;
 else{
  m.rgb*=1.+(l-.43)*(K==-6.?1.08:(K==41.||K==40.?.54:.36))+.06*large;
  strength=.38;
 }
 // Increase local texture contrast before highlight compression.
 if(ground||path||wood||bark||K==-6.||K==40.||K==41.){
  m.rgb=max(vec3(.015),m.rgb*(1.055+.23*(l-.42)));
  strength*=1.14;
 }
 if(!metal)m.rough=clamp(d.b,.28,.97);
 m.rgb=mix(C,m.rgb,f);
 m.ao=mix(1.,a.a,.83*f);
 vec2 slope=(d.xy*2.-1.)*strength*f;
 vec3 bump=T*slope.x-B*slope.y;
 m.normal=normalize(n+bump-n*dot(n,bump));
 return m;
}

// Long's UV atlas contains narrow bands of solid kit colours and a crest.
// Use the undeformed model for fibre coordinates so the weave follows the
// moving vertices. Blend the three projections on rounded sleeves and gloves.
Material heroMaterial(vec3 color,vec3 n){
 Material m=Material(color,n,1.,.72,0.);
 if(!mapped)return m;
 vec3 p=restP;
 bool shoe=p.z<.112,plush=p.z>1.17&&abs(p.y)<.24;
 bool glove=abs(p.y)>.46&&p.z<.92;
 float scale=shoe||glove?.38:plush?.15:.27;
 vec3 uv=p/scale;
 float layer=shoe||glove?6.:4.;
 vec3 weights=abs(cross(dFdx(p),dFdy(p)));
 weights/=max(dot(weights,vec3(1.)),.00000001);
 vec4 d=texture(detailArray,vec3(uv.yz,layer))*weights.x
       +texture(detailArray,vec3(uv.xz,layer))*weights.y
       +texture(detailArray,vec3(uv.xy,layer))*weights.z;
 float fiber=dot(d.xy-.5,vec2(.6,.4));
 float cloth=smoothstep(.62,.75,p.z)*(1.-smoothstep(.88,1.08,p.z))*(1.-smoothstep(.16,.29,abs(p.y)));
 float folds=sin(p.z*104.+sin(p.y*27.)*2.+p.x*24.);
 m.rgb*=1.+fiber*.47+cloth*(folds*.095-.042);
 m.rough=clamp(d.b*(glove?.61:shoe?.52:plush?1.18:1.04),.29,.94);
 m.ao=1.-.26*exp(-abs(p.z-1.157)*23.)-.19*exp(-abs(p.z-.641)*34.);
 vec3 tangent=normalize(cross(n,abs(n.y)>.94?vec3(1.,0.,0.):vec3(0.,1.,0.)));
 m.normal=normalize(n+.36*((d.x-.5)*tangent+(d.y-.5)*cross(n,tangent)));
 return m;
}
