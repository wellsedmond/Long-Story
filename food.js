/* Shared browser props and standalone models. Geometry is in metres, Y up. */
function makeFood(kind){
 const TAU=Math.PI*2,{sin,cos,hypot,sqrt}=Math
 const vertices=[],faces=[]
 let seed=kind.length*1021
 function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
 const add=(a,b)=>a.map((v,i)=>v+b[i]),sub=(a,b)=>a.map((v,i)=>v-b[i])
 const scale=(a,k)=>a.map(v=>v*k)
 const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
 const unit=a=>scale(a,1/(hypot(...a)||1))
 function patch(fn,uCount,vCount,material,color,reverse=false){
  const first=vertices.length
  for(let j=0;j<=vCount;j++)for(let i=0;i<=uCount;i++){
   const u=i/uCount,v=j/vCount,p=fn(u,v),d=.0003
   const du=sub(fn(u+d,v),fn(u-d,v)),dv=sub(fn(u,Math.min(1,v+d)),fn(u,Math.max(0,v-d)))
   const n=unit(reverse?cross(dv,du):cross(du,dv))
   const rgb=typeof color==='function'?color(u,v,p):color
   vertices.push({p,n,rgb,material})
  }
  for(let j=0;j<vCount;j++)for(let i=0;i<uCount;i++){
   const a=first+j*(uCount+1)+i,b=a+1,c=a+uCount+1,d=c+1
   faces.push(reverse?[a,c,b]:[a,b,c],reverse?[b,c,d]:[b,d,c])
  }
 }
 const rgb=(c,k=1)=>[c>>16,c>>8&255,c&255].map(n=>Math.max(0,Math.min(1,n/255*k)))
 function lathe(profile,sz,material,color,center=[0,0,0],variation=0){
  const fn=(u,v)=>{
   const a=TAU*u,t=v*(profile.length-1),i=Math.min(profile.length-2,Math.floor(t)),f=t-i
   const [r,y]=profile[i],[R,Y]=profile[i+1]
   const taper=1+variation*(sin(a*7+v*5)*.64+sin(a*13-v*7)*.36),radius=(r+(R-r)*f)*taper
   return add(center,[radius*cos(a),y+(Y-y)*f,radius*sin(a)*sz])
  }
  patch(fn,48,profile.length-1,material,color,true)
 }
 function oval(center,radii,material,color,segments=16,rows=10,turn=0){
  patch((u,v)=>{
   const a=u*TAU,b=(Math.PI*.49996)*(2*v-1),x=radii[0]*cos(a)*cos(b),z=radii[2]*sin(a)*cos(b)
   return add(center,[x*cos(turn)-z*sin(turn),radii[1]*sin(b),x*sin(turn)+z*cos(turn)])
  },segments,rows,material,color,true)
 }
 function tube(path,radius,material,color,count=64,sides=12){
  patch((u,v)=>{
   const point=path(v),axis=unit(sub(path(Math.min(1,v+.0007)),path(Math.max(0,v-.0007))))
   const up=Math.abs(axis[1])>.98?[0,0,1]:[0,1,0],a=unit(cross(axis,up)),b=cross(axis,a)
   const r=radius(v),phi=TAU*u
   return add(point,add(scale(a,r*cos(phi)),scale(b,r*sin(phi))))
  },sides,count,material,color)
 }
 function bunColor(u,v){return rgb(0xde8d45,.92+.106*sin(Math.PI*v)+.065*sin(TAU*(u*5+v*.63))*sin(Math.PI*v)+.041*(random()-.5))}
 function seedAt(x,y,z,turn){
  oval([x,y,z],[.0035,.00088,.00147],87,rgb(0xffe6af,.86+random()*.13),8,4,turn)
 }
 if(kind==='burger'){
  lathe([[.0002,0],[.045,0],[.057,.0015],[.064,.006],[.067,.014],[.066,.022],[.061,.026],[.0002,.026]],1,80,bunColor,[0,0,0],.024)
  for(const [y,phase] of [[.027,0],[.057,.63]]){
   patch((u,r)=>{
    const a=TAU*u,radius=(.001+r*.073)*(1+.026*r*sin(a*8+phase)+.055*r*sin(a*5-phase))
    return [radius*cos(a),y+r*r*(.004*sin(a*5+phase)+.0023*cos(a*13))-.004*r*r*r,radius*sin(a)]
   },48,6,81,(u,v)=>rgb(v>.91?0x659443:0x467c29,.84+.24*sin(u*TAU*14+v*2)**2+.08*random()))
  }
  lathe([[.0002,.027],[.058,.028],[.066,.031],[.069,.037],[.068,.046],[.064,.05],[.058,.053],[.0002,.054]],1,82,()=>rgb(0x75402d,.74+.25*random()),[0,0,0],.037)
  patch((u,v)=>{
   let x=(u-.5)*.121,z=(v-.5)*.121
   return [x*.919-z*.394,.055-.013*(Math.abs(2*u-1)*Math.abs(2*v-1))**4,z*.919+x*.394]
  },16,16,83,()=>rgb(0xffbc41,.9+.08*random()),true)
  for(const [x,z] of [[-.028,.02],[.030,-.014],[.019,.034]]){
   lathe([[.0002,.057],[.035,.057],[.039,.059],[.039,.066],[.036,.068],[.0002,.068]],.75,84,()=>rgb(0xd34331,.86+.13*random()),[x,0,z],.015)
  }
  for(const [x,z] of [[-.037,-.024],[.042,.016]]){
   lathe([[.0002,.063],[.017,.063],[.019,.065],[.019,.069],[.017,.070]],.86,81,rgb(0x477b42),[x,0,z],.02)
   lathe([[.017,.070],[.013,.071],[.008,.071],[.0002,.0704]],.86,81,(u,v)=>rgb(0xb7bd79,.8+.17*sin(u*17*TAU+v)**2),[x,0,z])
  }
  const cap=Array.from({length:17},(_,i)=>{
   const a=i/16*Math.PI*.496
   return [.068*cos(a),.068+.047*sin(a)]
  })
  lathe([[.0002,.066],[.059,.066],[.066,.068],...cap],1,80,bunColor,[0,0,0],.015)
  for(let j=0;j<46;j++){
   const a=j*2.399963,rad=.057*sqrt((j+.4)/46)
   seedAt(rad*cos(a),.068+.047*sqrt(1-(rad/.068)**2)+.0007,rad*sin(a),random()*TAU)
  }
 }else if(kind==='hotdog'){
  for(const sign of [-1,1]){
   oval([0,.021,sign*.015],[.091,.021,.022],80,(u,v)=>rgb(0xdd8a48,.85+.21*v+.09*random()),36,14)
   for(let j=0;j<24;j++){
    const x=(random()-.5)*.158,b=(random()-.5)*1.8
    const radius=sqrt(Math.max(0,1-(x/.091)**2))
    seedAt(x,.021+.021*radius*cos(b),sign*(.015+.022*radius*Math.abs(sin(b))),random()*TAU)
   }
  }
  const body=v=>[(v-.5)*.202,.034+.010*(2*v-1)**2,.0027*sin(Math.PI*(v-.5))]
  tube(body,v=>.014*sqrt(Math.max(.00002,1-Math.max(0,(Math.abs(v-.5)-.39)/.11)**2)),84,(u,v)=>rgb(0xd36738,.89+.1*sin(TAU*(u+.3))+.05*random()),52,18)
  tube(v=>{
   const t=.1+.8*v,p=body(t),z=.0088*sin(v*TAU*5.2)
   return [p[0],p[1]+sqrt(.014**2-z*z)+.001,p[2]+z]
  },v=>.0028*(.17+.83*Math.min(1,v*40,(1-v)*40)),83,rgb(0xfabf39),92,10)
 }else if(kind==='drink'){
  lathe([[.0002,0],[.029,0],[.031,.003],[.034,.037],[.041,.124],[.043,.133],[.0002,.133]],1,85,(u,v)=>{
   const x=(u+.17)-Math.floor(u+.17)
   const stripe=.64+.037*sin(v*9)+.075*v
   return rgb(Math.abs(x-stripe)<.016||Math.abs(x-stripe-.039)<.006?0xffefe3:0xce332c,.94+.06*sin(u*TAU)*sin(v*Math.PI))
  })
  lathe([[.0002,.129],[.039,.129],[.044,.13],[.046,.134],[.046,.138],[.043,.142],[.036,.144],[.028,.141],[.024,.142],[.022,.146],[.018,.148],[.005,.148],[.00345,.147]],1,86,(u,v)=>rgb(0xe4e9e9,.9+.095*v))
  lathe([[.033,.001],[.032,.0033],[.031,.005]],1,86,rgb(0xe6e5dc))
  const route=t=>{
   if(t<.45)return [0,.148+t*.089,0]
   if(t<.60){const a=(t-.45)/.15*Math.PI/2;return [.009*(1-cos(a)),.188+.009*sin(a),0]}
   return [.009+(t-.60)*.108,.197-.012*(t-.60),0]
  }
  tube(route,()=>.0034,86,u=>rgb((Math.floor(u*12+.5)%4)<2?0xa82d2a:0xf9eee7),42,16)
  const tip=route(1)
  oval([tip[0]-.00052,tip[1],tip[2]],[.00074,.00232,.00232],85,rgb(0x6b3937),12,7)
 }else throw new Error('Unknown food prop '+kind)
 return {vertices,faces}
}

