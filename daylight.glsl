uniform sampler2D horizon;
vec3 environment(vec3 ray,float lod){
 vec2 uv=vec2(atan(ray.x,ray.z)*.15915494+.796,.5-asin(clamp(ray.y,-1.,1.))*.31830989);
 vec3 sky=textureLod(horizon,uv,lod).rgb;
 return mix(vec3(.39,.405,.41),sky,smoothstep(-.11,.03,ray.y));
}
// GGX / Smith with Schlick Fresnel, working in approximately linear light.
vec3 illuminate(Material m,vec3 v,vec3 L,vec3 direct,vec3 ambient,vec3 env){
 vec3 n=m.normal,h=normalize(v+L);
 float nl=max(0.,dot(n,L)),nv=max(.015,dot(n,v)),nh=max(0.,dot(n,h));
 float r=max(.19,m.rough);
 float a=r*r,a2=a*a,b=nh*nh*(a2-1.)+1.,k=.125*(r+1.)*(r+1.);
 float D=a2/(3.141593*b*b);
 float G=.25/((nl*(1.-k)+k)*(nv*(1.-k)+k));
 vec3 base=m.rgb*m.rgb;
 vec3 f0=mix(vec3(.038),base,m.metallic);
 vec3 F=f0+(1.-f0)*pow(1.-clamp(dot(h,v),0.,1.),5.);
 vec3 rim=f0+(max(vec3(1.-r),f0)-f0)*pow(1.-min(1.,nv),5.);
 vec3 diffuse=base*(1.-m.metallic);
 vec3 indirect=(ambient*diffuse+env*env*rim*(1.-.7*r))*m.ao;
 vec3 spec=min(vec3(1.7),D*G*F);
 return indirect+(diffuse*(1.-F)+spec)*nl*direct;
}
vec3 grade(vec3 linear){
 vec3 x=max(linear*exposure,vec3(0.));
 // Only compress highlights, retaining contrast in the lower midtones.
 vec3 shoulder=max(x-.58,vec3(0.));
 x=min(x,vec3(.58))+.42*shoulder/(shoulder+.42);
 vec3 c=sqrt(x);
 return mix(vec3(dot(c,vec3(.22,.7,.08))),c,.925);
}
vec3 daylight(Material m,vec3 v,float shade,float dist){
 vec3 n=m.normal,ray=reflect(-v,n);
 float sky=.52+.48*n.y;
 float key=1.-shade;
 bool foil=K==4.||K==-10.||K==-11.;
 bool window=K==3.||K==-9.;
 vec3 bounce=mix(vec3(.355,.289,.233),vec3(.346,.445,.606),sky);
 vec3 direct=vec3(1.5,1.195,.858)*key;
 vec3 reflection=vec3(.56,.67,.78)*(.72+.28*ray.y);
 if(window||m.metallic>.25)reflection=environment(ray,m.rough*6.);
 vec3 light=illuminate(m,v,sun,direct,bounce,reflection);
 if(foil)light+=m.rgb*m.rgb*vec3(.89,.71,.22)*max(.15,-dot(n,sun))*key;
 if(K==-1.){
  float fuzz=pow(max(0.,1.-dot(n,v)),3.)*(.08+.36*max(0.,dot(n,sun)));
  light+=m.rgb*m.rgb*vec3(.175,.142,.113)+vec3(1.,.72,.38)*fuzz*key;
 }
 if(window){
  vec2 pane=K==3.?vec2(atan(P.x,144.-P.z)*46.,P.y*.46):vec2(P.x+P.z,P.y*.38);
  vec2 grid=abs(fract(pane)-.5);
  float seal=smoothstep(.472,.5,max(grid.x,grid.y));
  float fres=pow(max(0.,1.-dot(v,n)),4.);
  light=mix(light,reflection*reflection*vec3(.65,.77,.84),.31+.51*fres);
  light*=1.-.45*seal;
  if(K==-9.){
   float axis=abs(n.x)>.7?P.z:P.x;
   float gap=abs(fract(axis*.8)-.5);
   float trim=smoothstep(.445,.485,gap);
   float blind=step(.73,hash(vec2(floor(axis*.8),floor(P.y/3.+.5))));
   light=mix(light,vec3(.39,.335,.268),.28*blind);
   light=mix(light,vec3(.09,.1,.11),trim*.69);
  }
 }
 if(K==0.&&m.rgb.r>.99&&m.rgb.g>.82&&P.y>3.7)light+=vec3(.76,.52,.24);
 // Height fog along the view ray, with a warmer lobe facing the sun.
 float density=.00108+.00091*exp(-max(0.,P.y+eye.y)*.13);
 float haze=1.-exp(-dist*density);
 float glow=pow(max(0.,dot(-v,sun)),6.);
 vec3 result=grade(mix(light,vec3(.64,.71,.8)+glow*vec3(.53,.34,.16),haze));
 if(K==-10.||K==-11.||K==4.||K==1.||K==2.||K==-3.||K==-4.||K==-6.){
  vec3 tone=clamp(result,0.,1.);
  result+=tone*(1.-tone)*(.115+.43*(tone-.45));
 }
 return result;
}
