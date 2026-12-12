function district(){
const {sin,cos,PI,abs,sqrt,hypot}=Math,T=2*PI
let seed=232,rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296),pick=a=>a[Math.floor(rand()*a.length)]
let v=[],idx=[],bounds=[],mode=0,groups=[];function group(name){groups.push([name,v.length/10,idx.length])};group("Ground")
let add=(a,b)=>a.map((x,i)=>x+b[i]),sub=(a,b)=>a.map((x,i)=>x-b[i]),mul=(a,b)=>a.map(x=>x*b),cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a],unit=a=>mul(a,1/(hypot(...a)||1))
function face(c,...p){
 let n=unit(cross(sub(p[1],p[0]),sub(p[2],p[0]))),k=v.length/10
 for(let a of p)v.push(...a,...n,(c>>16)/255,(c>>8&255)/255,(c&255)/255,mode)
 idx.push(k,k+1,k+2);if(p.length===4)idx.push(k,k+2,k+3)
}
function cube(c,o,X,Y,Z){
 let p=[];for(let i=0;i<8;i++)p.push(add(add(o,mul(X,i&1?.5:-.5)),add(mul(Y,i&2?.5:-.5),mul(Z,i&4?.5:-.5))))
 for(let q of [[0,2,3,1],[4,5,7,6],[1,3,7,5],[0,4,6,2],[2,6,7,3],[0,1,5,4]])face(c,...q.map(i=>p[i]))
}
function box(c,x,y,z,w,h,d,solid=0){cube(c,[x,y+h/2,z],[w,0,0],[0,h,0],[0,0,d]);if(solid)bounds.push([x,y,z,w,h,d,solid])}
function beam(c,a,b,r,h=r){let d=sub(b,a),u=unit(cross(abs(d[1])>.98*hypot(...d)?[0,0,1]:[0,1,0],d));cube(c,mul(add(a,b),.5),mul(u,r),mul(unit(cross(d,u)),h),d)}
function ball(c,x,y,z,w,h,d,n=7,m=4){
 function pt(i,j){let t=i*T/n+j*.29,r=PI*(j/m-.5);return [x+w*cos(t)*cos(r),y+h*sin(r),z+d*sin(t)*cos(r)]}
 for(let j=0;j<m;j++)for(let i=0;i<n;i++){let a=pt(i,j),b=pt(i+1,j),e=pt(i,j+1),f=pt(i+1,j+1);if(j)face(c,a,e,b);if(j<m-1)face(c,b,e,f)}
}
const white=0xf5f2e7,steel=0x657481,dark=0x273949,silver=0xc6d1d8,glass=0x326284,orange=0xff972f,wood=0xb06a38
mode=2;box(0x8caa4c,0,-.2,85,294,.19,280);mode=1
box(0xc9bfaf,0,-.08,13,13,.08,118)
box(0xd4cdc1,0,-.09,80,208,.087,82)
box(0xc3b9a7,0,-.12,145,204,.109,152)
box(0xcec4b5,-33,-.1,14,7,.1,80)
box(0xcac0b2,0,-.08,12,100,.084,5)
mode=0
bounds.push([0,-1,85,290,1,274,1])
group("Entrance")
// Entrance plaza, stairs, concourse
for(let i=0;i<20;i++)box(i%2?0xbdb9b3:0xd6cfc3,0,0,70+i*.5,35,(i+1)*.18,.505,1)
box(0xf1eddf,0,0,89.875,36,3.6,20.25,1)
for(let s of [-1,1]){
 for(let x of [6,17]){beam(steel,[x*s,.96,69.8],[x*s,4.55,79.8],.084);for(let i=0;i<=10;i++)box(steel,x*s,i*.36,69.96+i,.07,1,.07)}
 box(glass,20.25*s,0,84,4.5,8.52,.38,1)
 box(glass,18*s,0,87, .3,8.52,6.1,1)
 box(steel,18*s,0,84,.42,8.6,.42)
 box(0xece9df,10*s,3.6,85,.28,4.92,2.1,1)
 box(glass,9.95*s,3.6,84,16.1,5,.3,1)
 box(0xece9df,10*s,3.6,94,1,5,18,1)
 for(let i=2;i<=18;i+=2)box(silver,s*i,3.6,83.8,.11,5,.18)
 box(orange,s*2.08,3.6,83.63,.18,3.25,.25)
}

box(0xfffaf0,0,8.52,90,36,.4,22,1)
box(glass,0,6.78,84,4,1.8,.28)
box(orange,0,6.7,83.82,4.36,.15,.46)
for(let i=0;i<6;i++)box(white,0,8.42,85+i*2,15,.1,.25)

let P=(a,r,y)=>[sin(a)*r*1.22,y,144-cos(a)*r],roof=a=>32.5+2.35*cos(3*a)+.8*cos(5*a)
group("Arena");let facade=v.length;for(let i=0;i<144;i++){
 let a=T*(i-.5)/144,b=a+T/144,h=roof(a),H=roof(b)
 function strip(c,r,y,R,Y,yy=y,YY=Y){face(c,P(a,r,y),P(b,r,yy),P(b,R,YY),P(a,R,Y))}
 mode=3
 let start=abs(sin((a+b)*.5)*58*1.22)<16&&cos(a)>0?8.52:0
 for(let j=0;j<4;j++){let y=start+(29-start)*j/4,Y=start+(29-start)*(j+1)/4
 strip(pick([0x245478,0x235276,0x295a7b,0x2a608a]),58,y,58,Y)
 strip(dark,58.1,y,58.1,y+.14)}
 mode=0;beam(dark,P(a,58.16,start),P(a,58.16,29),.135)
 if(!start){
 let A=P(a,58,0),B=P(b,58,0),dx=B[0]-A[0],dz=B[2]-A[2]
 bounds.push([(A[0]+B[0])/2,0,(A[2]+B[2])/2,hypot(dx,dz)+.12,28,.32,1000-Math.atan2(dz,dx)])
 }
 let foot=t=>Math.max(0,16*(1-Math.pow(Math.sin(t*3)*1.14,2)))
 let f=foot(a),g=foot(b)
 beam(0xb1b1a8,P(a,63,f),P(b,63,g),.51)
 beam(0x273b4b,P(a,63,f+.75),P(b,63,g+.75),.19)
 beam(silver,P(a,63,f),P(b,63,g+.75),.14)
 for(let k=0;k<4;k++){
 let r=59+4*k
 beam(0x697683,P(a,r,28+(h-31.7)*(r-58)/18-.61),P(b,r,28+(H-31.7)*(r-58)/18-.61),.155)
 beam(0x96a8b1,P(a,r,28+(h-31.7)*(r-58)/18-.62),P(b,r+3.9,28+(H-31.7)*(r-54)/18-.55),.112)
 }
 if(i%2===0){
 for(let s of [-1,1]){
 let t=a+s*T*2.9/144
 beam(i%4?0x536273:0x9caab1,P(a,63,f),P(t,69,roof(t)-3.4),.45)
 beam(dark,P(a,60,f),P(t,65,roof(t)-4),.31)}
 beam(steel,P(a,62,f),P(a,69,h-3.1),.31)
 beam(steel,P(a,57,28),P(a,75,h-3.3),.32)
 }
 strip(0x313947,58,28,76,h-3.65,28,H-3.65)
 mode=-2;for(let j=0;j<5;j++)strip(j===0?0x647180:0xdce1df,76,h-3.65+j*.73,76,h-2.95+j*.73,H-3.65+j*.73,H-2.95+j*.73)
 mode=0;strip(silver,76,h,34,35,H,35)
 strip(white,34,35,34,33)
 face(silver,P(a,34,33),P(b,34,33),[0,37,144])
 beam(0xb2c0c6,P(a,76,h),P(a,76,h-3.65),.058)
 beam(white,P(a,76,h+.18),P(b,76,H+.18),.12)
 for(let j=0;j<2;j++)beam(steel,P(a,65,19+j*6),P(b,65,19+j*6),.21)
}
// Dimensional Cyrillic fascia lettering
const letters=['6909190080','000904890449','0095980598 2464','0095980598 2464','000606867686 869389090','6696090906696609','000969606366','060303630690']
let glyphs=[[[8,8,6,9,2,9,0,7,0,2,2,0,6,0,8,1]],[[0,0,0,9],[0,4,3,4,8,9],[3,4,8,0]],[[0,0,4,9,8,0],[2,4,6,4]],[],[[0,0,4,9,8,0],[2,4,6,4]],[[0,-2,0,6,5,6,7,4,7,2,5,0,0,0]],[[7,1,6,0,2,0,0,2,0,4,2,6,5,6,7,4,7,3,0,3]],[[0,0,0,6],[7,0,7,6],[0,3,7,3]],[[0,5,2,6,5,6,7,5,7,0],[7,3,1,3,0,1,1,0,5,0,7,2]]]
glyphs.forEach((g,i)=>g.forEach(row=>{let pt=j=>{let a=.158+i*.041+row[j]*.00365;return P(a,76.26,roof(a)-3.05+row[j+1]*.285)};for(let j=2;j<row.length;j+=2)beam(0x364957,pt(j-2),pt(j),.25,.22)}))
for(let j=facade+1;j<v.length;j+=10)if(v[j]>8.7)v[j]=8.7+(v[j]-8.7)*.78
group("Field")
// Track
box(0xc36950,52,0,1,69,.025,67)
mode=2;box(0x39944f,52,.024,1,63,.013,58);mode=0
for(let i=0;i<5;i++)box(white,52,.031,30.5+i*.83,68,.014,.06)
for(let s of [-1,1]){
 box(white,52,.035,1+s*26,56,.016,.11);box(white,52+s*28,.035,1,.1,.016,52)
 for(let z of [-3,5])box(white,52+s*28,0,z,.14,2.55,.14)
 box(white,52+s*28,2.5,1,.16,.13,8)
 for(let i=0;i<18;i++)box(dark,17.5,0,-32+i*4,.09,3.25,.09)
}
for(let j=0;j<9;j++)box(steel,17.5,.3+j*.36,1,.021,.022,66)
for(let j=0;j<170;j++)box(steel,17.5,0,-32+j*.39,.018,3.15,.016)
bounds.push([17.5,0,1,.15,3.2,66,1])
for(let i=0;i<48;i++){let p=j=>[52+7*sin(j*T/48),.06,1+7*cos(j*T/48)];beam(white,p(i),p(i+1),.09,.025)}
box(white,52,.04,1,.09,.015,52)

group("Park")
// Landscape
function bush(x,y,z,w,h,d,count,base){
 let old=mode;mode=4
 const tones=base?[0x48681f,0x597821,0x638d2a,0x779638,0x97ad38]:[0x32541e,0x486525,0x728627,0x90a22a,0xa9b63b]
 ball(tones[0],x,y,z,w*.76,h*.73,d*.76,7,4)
 let first=v.length
 for(let j=0;j<count;j++){
 let a=rand()*T,el=rand()*1.97-.97,R=sqrt(1-el*el),u=R*cos(a),b=R*sin(a),f=.75+rand()*.32
 let X=x+w*u*f,Y=y+h*el*f,Z=z+d*b*f
 let r=(.13+rand()*.22)*w,tilt=rand()*T
 let c=tones[Math.max(0,Math.min(4,Math.floor(1.7+el*1.65+rand()*1.9-u*.81)))]
 let plane=[sin(tilt)*r*.58,(rand()-.5)*r*.67,cos(tilt)*r*.58],stem=[-cos(tilt)*r*.9,r*(rand()*1.45-.7),sin(tilt)*r*.87]
 let p=[X,Y,Z];let start=v.length
 face(c,sub(p,plane),sub(p,stem),add(p,plane),add(p,stem))
 let norm=unit([u*.68+rand()-.5,el+.28+rand()*.45,b*.65+rand()-.5])
 for(let l=start;l<v.length;l+=10){v[l+3]=norm[0];v[l+4]=norm[1];v[l+5]=norm[2]}
 }
 mode=old
}
function tree(x,z,t){
 let y=4*t,detail=abs(x)<25&&z<36
 box(0x715038,x,0,z,.158*t,y,.17*t,1)
 for(let i=0;i<6;i++){
 let a=i*2.4,X=x+cos(a)*t,Z=z+sin(a)*t
 beam(0x513a2b,[x,y*.51,z],[X,y+.22,Z],.092*t)
 let Y=y+rand()*.81
 if(detail){
 for(let j=0;j<3;j++){
 let A=a+(j-1)*1.69,xx=X+.74*cos(A)*t,zz=Z+.74*sin(A)*t,yy=Y+rand()*.8*t
 beam(0x674737,[X,y,Z],[xx,yy,zz],.045)
 bush(xx,yy,zz,t*.77,t*.76,t*.76,64,true)}
 }else bush(X,Y,Z,t*1.22,t*1.34,t*1.27,18,true)}
 bush(x,5.51*t,z,t*1.37,t*1.38,t*1.33,detail?240:30,true)
}
for(let s of [-1,1]){
 for(let i=-2;i<8;i++){
 let z=i*10.8-6
 box(0x394550,6*s,0,z,.128,3.98,.128)
 box(steel,6*s,0,z,.24,.63,.24)
 ball(0x303d46,s*6,4,z,.54,.11,.54,12,3)
 ball(0xffedb5,s*6,3.95,z,.46,.075,.46,12,3)
 }
 for(let i=-3;i<12;i++){
 let z=i*5-15
 if(abs(z-12)>3&&(s>0||z<8||z>32)&&(s<0?i%2===0:i===-3||i===9))tree(s*(9+rand()*3),z,.8+rand()*.3)
 }
 if(s<0)tree(-7.3,-15.4,1.1)
 for(let i=0;i<20;i++)tree(s*(38+rand()*50),45+rand()*15,.72+rand()*.91)
 for(let i=0;i<71;i++){
 let x=s*(6.8+rand()*2.9),z=rand()*70-30
 if(abs(z-12)<3||s<0&&z>10&&z<32||s>0&&z>-11&&z<0)continue
 bush(x,.31,z,.82,.59,.88,94,false)
 for(let j=0;j<7;j++){
 let a=x+rand()-.5,b=z+rand()-.5
 ball(pick([0xffcf5a,white,0xd193fa,white]),a,.78+rand()*.112,b,.061,.079,.062,5,3)}
 }
 for(let i=0;i<32;i++){
 let z=-32+i*8,h=12+rand()*25,x=s*(113+rand()*12)
 box(pick([0xb78d75,0xcac0a9,0xa5adbc,0xc3997f]),x,0,z,12,h,8.5)
 for(let j=1;j<h/3;j++)box(0x50687c,x-s*6,j*3,z,.12,1.35,6.6)
 }
 for(let i=0;i<10;i++)tree(s*(15+i*8),-39-rand()*3,1.2)
}
for(let i=0;i<23;i++){
 let x=i*10-110,h=12+rand()*12
 box(0xcbb6a0,x,0,-38,9.7,h,10)
 for(let j=1;j<h/3;j++)box(0x536576,x,j*3,-33,8,1.3,.14)
}
group("Seats");
for(let s of [-1,1]){
 for(let j=0;j<50;j++)box(j%2?0xc1b8ae:0xcac0b9,s*6.51,0,-30+j*1.4,.22,.11,1.392)
 for(let j=0;j<138;j++){
 let x=s*(6.73+rand()*1.5),z=rand()*36-26
 for(let i=0;i<32;i++){
 let a=rand()*T,r=rand()*.38,h=.23+rand()*.8,k=x+cos(a)*r,l=z+sin(a)*r
 let c=pick([0x91a13b,0x928137,0xabb048,0xe2bc6f])
 face(c,[k,0,l],[k+.06,.03,l+.025],[k+cos(a)*.25,h,l+sin(a)*.25])
 if(h>.77)face(0xf5d697,[k+.16*cos(a),h*.76,l+.18*sin(a)],[k+.16*cos(a)+.045,h*.76,l+.18*sin(a)],[k+cos(a)*.38,h+.1,l+sin(a)*.38])
 }
 }
}
for(let j of [-23,-15,-7,1,25,34]){
 let x=j===25?-7.2:-6.15
 for(let i=0;i<40;i++){
 let p=(a,y)=>[x+.62*sin(PI*a/40),y,j+a*.136]
 beam(0xbfb8ab,p(i,.29),p(i+1,.29),.91,.56)
 beam(i%2?wood:0xc88650,p(i,.62),p(i+.95,.62),.93,.105)
 }
 bounds.push([x+.32,0,j+2.72,1.12,.67,5.44,2])
}
group("Climbing");
// Birch ply modules, replaceable grip pads and powder-coated steel
const frame=0x455361,grip=0x22232c,ply=0xe6bc86
box(0x495666,-13,.008,20.5,15,.035,16)
for(let x of [-20.25,-5.75])box(orange,x,.044,20.5,.07,.008,15.5)
function module(x,z,w,h,d,rake=0){
 bounds.push([x,0,z,w,h,d,2])
 let f=z-d/2,b=z+d/2
 box(ply,x,h-.09,z,w,.09,d)
 for(let side of [-1,1]){
 let a=x+side*(w/2-.04)
 for(let u of [f+.05,b-.05])box(frame,a,0,u,.065,h-.09,.065)
 beam(frame,[a,.09,b],[a,h-.1,f],.052)
 beam(frame,[a,.09,f],[a,h-.1,b],.052)
 let t=side===1?b:f,k=side===1?0:rake
 let pt=(u,v,o)=>[x+u*w,v*h,t+side*(k*(1-v)+o)]
 let panel=(c,l,r,y,Y,o)=>face(c,pt(l,y,o),pt(r,y,o),pt(r,Y,o),pt(l,Y,o))
 panel(0xd7ac79,-.5,.5,0,1,.002)
 panel(grip,-.345,.345,.09,.86,.009)
 panel(orange,-.5,.5,.947,.985,.012)
 for(let u of [-.43,.43])for(let v of [.11,.8])ball(frame,...pt(u,v,.013),.019,.019,.019,5,3)
 }
 for(let i=1;i<Math.ceil(w/.65);i++)box(0xb28b60,x-w/2+w*i/Math.ceil(w/.65),h+.001,z,.009,.002,d)
}
module(-9,15.5,1.9,.86,.68,.21)
module(-9,18.75,2.7,1.25,2.3,.28)
module(-9,21.5,2.7,2.9,2.6)
module(-9,24.5,2.7,4.35,3)
module(-15,15.7,2.6,1.65,2.4,.22)
module(-15,20,3.2,2.35,2.9)
module(-15,24.5,3.2,3.65,3)
module(-18.5,20,2,1.02,2,.34)
for(let [x,X,z,h] of [[-13.4,-10.35,24.5,3.1],[-13.4,-10.35,20.9,2.25],[-19.4,-16.6,23,2.1]]){
 for(let u of [x,X])box(frame,u,0,z,.075,h,.075,1)
 for(let y of [h,h-.52])beam(frame,[x,y,z],[X,y,z],.068)
 bounds.push([(x+X)/2,0,z,X-x,h,.08,2])
}
group("Pavilions");for(let s of [-1,1])for(let i=0;i<6;i++){
 let x=s*(26+i*7)
 box(0xe4dfcd,x,0,81,7,6,14,2)
 box(silver,x,6,81,7,.28,14)
 box(0x405469,x,0,73.94,4.4,4.8,.14)
 for(let j=-1;j<2;j++)box(steel,x+j*1.3,0,73.8,.13,4.8,.1)
}
for(let i=0;i<6;i++){
 let x=-50+i*5,z=7+i*4
 ball(0xc8d4d8,x,5,z,6,.45,6,16,4)
 for(let s of [-1,1])beam(steel,[x,0,z],[x+s*3,5,z],.24)
}
group("Details")
for(let s of [-1,1]){
 for(let j=0;j<1250;j++){
 let x=s*(6.55+rand()*2.9),z=rand()*65-29,h=.1+rand()*.32
 if(abs(z-12)<3||s<0&&z>10&&z<32)continue
 let t=rand()-.5;face(pick([0x8dab33,0x557630,0x99b046,0xb7be53]),[x,0,z],[x+.09,.003,z+.08],[x+t*.4,h,z+t*.15])
 }
 for(let z of [-17,3,33,46,57]){
 let x=5.86*s
 box(0x293d48,x,0,z,.3,.85,.3,1)
 box(0xffdf8d,x,.73,z,.31,.063,.31)
 }
 for(let i=0;i<7;i++){
 let x=s*(23+i*6)
 box(0x506273,x,0,66,.067,9,.067)
 box(i%2?0x2d687e:0xf69932,x+.58,5.4,66,1.08,3.54,.085)
 box(white,x+.58,6.17,65.94,1.08,.12,.02)
 }
 for(let i=0;i<9;i++){
 let x=s*(3.3+i*1.65)
 box(0x6a8fa1,x,3.6,83.66,1.47,2.95,.072)
 box(steel,x,3.6,83.61,.045,2.95,.08)
 box(white,x,5.2,83.6,1.47,.04,.05)
 }

}
for(let j=0;j<8;j++){
 let z=84.2+j*1.93
 box(0xd3cfc6,0,3.612,z,4.2,.015,1.925)
 for(let s of [-1,1])box(orange,s*2.12,3.63,z,.06,.02,1.94)
}

// Gate hall. Surface types 7 ice, 8 LED, 9 interior, 10 seats.
group("TicketHall")
let red=0xd82331,ink=0x101827,ivory=0xfff1cc,gold=0xffb636,blue=0x1944b3,teal=0x22ffd7
mode=9
box(0xb7bdc2,0,3.54,107,6,.06,14)
bounds.push([0,0,107,6,3.6,14,1])
for(let s of [-1,1]){
 box(0xebe8df,s*6.38,3.6,98,6.8,5,.34,1)
 box(0xedece4,s*2.9,3.6,106, .28,3.12,16,1)
 box(0xe9e6df,s*5.45,3.6,95.5,8,4.95,.32,1)
 box(0xf9f4e9,s*9.39,3.6,90,.16,4.8,11.8)
 for(let j=0;j<3;j++){
 let z=86.4+3.45*j
 box(0xcac9c4,s*9.265,3.6,z,.11,3.07,2.77)
 for(let row=0;row<25;row++)box(0xeceae6,s*9.19,3.68+row*.116,z,.076,.105,2.65)
 box(steel,s*9.14,3.61,z,.1,.12,2.71)
 }
 for(let j=0;j<20;j++){
 let a=j*.078,b=a+.078
 let pt=t=>[s*(5+4.12*cos(t)),7.69,90+7*sin(t)]
 beam(0xfaf7ef,pt(a),pt(b),.58,1.52)
 box(white,s*8,7.53,84.6+j*.61,.12,.08,.12)
 }
 for(let i=0;i<4;i++){
 let x=s*(2.08+i*1.23)
 box(0xf87915,x,3.6,90.7,.98,2.52,.68,1)
 box(0x154aba,x,3.62,90.32,.81,2.48,.15)
 box(ink,x,4.65,90.21,.704,1.35,.105)
 mode=8;box(i%2?0x69bbef:0x4995ec,x,4.99,90.147,.592,.922,.025)
 box(white,x,5.75,90.124,.45,.054,.012)
 for(let row=0;row<4;row++)box(0xd0ffff,x,5.17+row*.118,90.12,.42,.045,.02)
 box(0xffac20,x+.087,5.052,90.116,.245,.082,.021)
 mode=9;box(ink,x,4.474,90.145,.25,.071,.15)
 box(0xff810d,x,4.384,90.122,.832,.067,.41)
 box(0x212c39,x+.12,4.712,90.086,.16,.19,.12)
 box(0x87ff9b,x+.12,4.79,90.016,.12,.08,.026)
 box(orange,x,6.065,90.29,.89,.075,.22)
 box(ink,x-.179,4.647,90.092,.27,.25,.115)
 for(let col=0;col<3;col++)for(let row=0;row<4;row++)box(silver,x-.25+.073*col,4.68+.047*row,90.029,.05,.03,.016)
 box(ink,x,4.14,90.205,.56,.117,.102)
 box(white,x,4.18,90.13,.37,.018,.16)
 for(let row=0;row<6;row++)box(0x102e67,x,3.82+row*.037,90.234,.59,.017,.05)
 for(let u of [-.38,.38])box(orange,x+u,4.92,90.14,.026,1.07,.06)
 box(silver,x,3.61,90.212,.93,.125,.11)
 }
 for(let i=0;i<5;i++){
 let x=s*(1.36+i*1.65)
 box(steel,x,3.6,95.5,.51,1.09,1.65,1)
 box(ink,x,4.69,95.5,.54,.11,1.69)
 mode=8;box(i===0?teal:red,x,4.59,94.66,.25,.054,.04)
 box(0x83deff,x,4.81,94.96,.28,.022,.31);mode=9
 }
 box(0x151d27,s*1.4,3.6,95.5,.19,4.6,.18)
 box(0x171f28,s*2.7,3.6,109.9,.24,3.07,.18)
}
box(0xeeeae1,0,6.63,105.6,6,.16,16.8)
box(0x151e2f,0,6.5,95.4,5.2,.98,.3)
for(let z=99;z<110;z+=2.1){mode=8;box(white,0,6.585,z,4.73,.062,.1);for(let s of [-1,1])box(s===1?red:gold,s*2.725,3.84,z,.042,.08,2)}
for(let i=0;i<10;i++){mode=9;box(0xf6f1e7,0,8.29,84.6+i*1.41,19,.14,.27);mode=8;box(white,0,8.25,84.6+i*1.41,16,.049,.12)}
mode=9
for(let x of [-7,7]){box(ink,x,3.6,87,.67,4.86,.68,1);box(0x778490,x,3.6,87,.75,.32,.75)}
// Stroke lettering and dragon on the video cube and ice
const font={S:'60600104061356563403000060',H:'0008 6008 0464',A:'003860 1454',N:'00086068',G:'6868080000606434',I:'0868 3830 0060',D:'00084866624000',R:'00085867655404 2460',O:'101007185867615010',T:'0868 3830',E:'68080060 0454',X:'0860 0068',B:'00085867655404045463516000',K:'0008 680460',C:'68180801005060',L:'080060',P:'00085867655404',U:'080010506168',V:'083068',M:'0008356860','1':'163830 1050','0':'0008686000','2':'086864040060',F:'000868 0454'}
Object.assign(font,{S:'680804646000',H:'0008 6068 0464',G:'680800606434',O:'101007185867615010',B:'000848676554044463514000',C:'681807011060'})
function word(str,x,y,z,h,c){
 let off=-(str.length-1)*.52*h
 for(let char of str){
 for(let path of (font[char]||'').split(' ')){
 let pt=j=>[x+off+(+path[j]-3)*h/8,y+(+path[j+1]-4)*h/8,z]
 for(let j=2;j<path.length;j+=2)beam(c,pt(j-2),pt(j),h*.122,h*.124)}
 off+=1.04*h}
}
function crest(cx,y,z,r,flat){
 const rows=DRAGON_ROWS
 const prevMode=mode;mode=12
 for(let j=0;j<320;j++)for(let [x0,x1,k] of rows[j]){
 let point=(x,j)=>flat?[cx+(x-157)*r/132,y,z+(142-j)*r/132]:[cx+(x-157)*r/132,y+(142-j)*r/132,z]
 face(k===2?0xffba24:0xff4b00,point(x0,j),point(x1,j),point(x1,j+1),point(x0,j+1))
 }
 mode=prevMode
}
mode=8;word("SHANGHAI DRAGONS",0,6.99,95.212,.288,white)
for(let s of [-1,1]){box(ink,4*s,6.51,90.5,5.31,.81,.19);word("TICKETS",s*4,6.93,90.37,.48,white)}
// Passage walls and ticket barrier. No bypass beside the cabinets
bounds.push([-5.4,3.6,95.5,8.4,4.8,.4,1],[5.4,3.6,95.5,8.4,4.8,.4,1])
group("Ice")
mode=7
for(let i=0;i<160;i++)face(0xe4f0ff,[0,.045,144],oval(i,0,.045),oval(i+1,0,.045))
const ring=(x,z,r,c,y=.066,w=.087)=>{for(let i=0;i<56;i++){
 let pt=j=>[x+r*sin(T*j/56),y,z+r*cos(T*j/56)];beam(c,pt(i),pt(i+1),w,.015)}}
for(let s of [-1,1]){
 box(blue,s*9,.051,144,.29,.012,28)
 box(red,s*26,.051,144,.063,.012,25)
 for(let k of [-1,1]){
 ring(s*19.5,144+k*6.4,4.1,red)
 ball(red,s*19.5,.07,144+k*6.4,.19,.018,.19)
 ball(red,s*10.6,.07,144+k*6.4,.19,.018,.19)}
 for(let n=0;n<=22;n++){
 let z=143+n/11
 beam(0xc3ced8,[s*26,.08,z],[s*27,.08,z],.013)
 beam(white,[s*27,.08,z],[s*26.53,1.28,z],.013)
 beam(white,[s*26.53,1.28,z],[s*26,1.31,z],.012)
 }
 for(let j=0;j<=14;j++){
 let y=.08+1.2*j/14,x=s*(27-.47*j/14)
 beam(white,[x,y,143],[x,y,145],.014)
 for(let z of [143,145])beam(white,[26*s,y,z],[x,y,z],.014)
 }
 for(let z of [143,145]){
 beam(red,[s*26,.08,z],[s*27,.08,z],.059)
 beam(red,[s*27,.08,z],[s*26.53,1.28,z],.05)
 beam(red,[s*26.53,1.28,z],[s*26,1.31,z],.049)
 }
 beam(red,[s*27,.08,143],[s*27,.08,145],.064)
 beam(red,[s*26.53,1.28,143],[s*26.53,1.28,145],.04)
 for(let k of [-1,1])beam(red,[26*s,.06,144+k],[26*s,1.31,144+k],.082)
 beam(red,[s*26,1.31,143],[s*26,1.31,145],.086)

}
for(let s of [-1,1])box(red,0,.051,144+s*9.3,.164,.012,9.4)
ring(0,144,4.61,blue,.075,.16);ring(0,144,4.35,red)
crest(0,.097,144,3.96,true)
function oval(i,d,y){
 // Straight sections share exact boundaries with aisles and stairs.
 i=(i%160+160)%160
 let sx=i>80?-1:1,t=Math.min(i,160-i),sz=t>40?1:-1
 t=Math.min(t,80-t)
 let a=Math.min(1,Math.max(0,(t-22)/15))*PI/2
 return [sx*(Math.min(t,22)+(8+d)*sin(a)),y,144+sz*(Math.min(6,2*(40-t))+(8+d)*cos(a))]
}
const serviceGates=[29,51,109,131],bay=i=>serviceGates.findIndex(n=>i>=n-2&&i<n+2)
const stairs=[33,34,45,46,70,71,90,91,113,114,125,126]
function band(d,h,D,H,c,skip=false){
 for(let i=0;i<160;i++){let p=oval(i+.5,d,h)
 if(d>=2.39&&d<10.98&&bay(i)>=0)continue
 if(d<=0&&D<=0&&(bay(i)>=0||abs(p[0])<1&&p[2]<144))continue
 if(d>=2.39&&d<9.7&&p[2]<144&&abs(p[0])<17&&abs(p[0])>14)continue
 if(d>=2.39&&d<3.6&&p[2]<144&&abs(p[0])>2&&abs(p[0])<14)continue
 if(skip&&p[2]<144&&abs(p[0])<3&&d<22.49)continue
 face(c,oval(i,d,h),oval(i+1,d,h),oval(i+1,D,H),oval(i,D,H))}
}
mode=9
band(0,0,0,1.07,0xfafaff);band(-.015,.05,-.015,.22,gold);band(0,1.07,0,1.16,red)
for(let i=0;i<160;i++){if(i===0||i===159||bay(i)>=0)continue;beam(silver,oval(i,0,1.14),oval(i,0,2.44),.045);beam(silver,oval(i,0,2.44),oval(i+1,0,2.44),.033)}
band(0,.05,2.4,.05,0x303f52)
band(.21,.055,.28,.055,gold)
band(2.12,.055,2.18,.055,0x97acbf)
bounds.push([0,0,144,66,.05,34,1])
// Rail and seating limits around the rink, including rounded ends.
for(let side of [-1,1]){
 bounds.push([side*11.5,0,130,21,3,.12,3],[side,0,130,.09,3,.24,3],
 [side*26,0,144,1.1,2.8,2.1,3],[side*30,0,144,.12,3,12,3])
 bounds.push([side*32.52,0,144,.24,5,12,3])
 for(let q of [-1,1]){
 for(let j=0;j<=60;j++){
 let a=j*PI/120
 for(let r of [7.95,10.51])if(r<8||!((j>43&&j<53)))bounds.push([side*(22+r*sin(a)),0,144+q*(6+r*cos(a)),.3,4,.3,r<8&&j>20&&j<36?20+(side<0?2:0)+(q===side?1:0):3])
 }
 }
}
bounds.push([0,0,158,44,3,.12,3],[-1,0,160.55,18,3,.3,3],[-17,0,160.55,10,3,.3,3],[16,0,160.55,12,3,.3,3])
for(let s of [-1,1]){
 bounds.push([s*8,0,122.33,12,3.5,7.86,3])
 bounds.push([s*19.5,0,122.92,5,3.5,9.04,3])

}
for(let s of [-1,1]){
 box(0x334053,s*8,-.05,126.987,12,.10,1.226)
 box(0x28354a,s*8,.05,126.38,12,.53,.04)
}



// Separate the routes vertically where the concourse crosses the team rooms.
group("TeamRooms")
mode=9
for(let s of [-1,1]){
 bounds.push([s*9,0,128.745,9.55,1.67,.67,1])
 const team=s>0?0xc22c24:0x154e98
 box(0x1c283b,s*8,.051,129.16,11.8,.016,1.58)
 for(let z of [128.68,128.87])box(0xbd8655,s*9,.48,z,9.3,.102,.2)
 box(team,s*9,.7,128.58,9.5,.4,.11)
 box(ink,s*9,.06,128.46,9.6,1.15,.095,1)
 for(let x of [2.16,13.8])box(steel,s*x,.05,129.16,.09,1.26,1.64,1)
 for(let x of [2.16,4.2,6.6,9,11.4,13.8]){
 box(steel,s*x,.05,128.42,.056,2.4,.06)
 box(steel,s*x,.06,128.87,.08,.42,.3)
 }
 box(steel,8*s,2.42,128.42,11.65,.055,.06)
 box(team,9*s,1.19,128.41,9.55,.47,.12)
 mode=8;word(s>0?'DRAGONS':'GUESTS',9*s,1.43,128.326,.286,white);mode=9
 for(let j=0;j<10;j++){
 let x=s*(4.7+j*.94)
 box(0x222836,x,.18,128.85,.58,.13,.43)
 box(team,x,.56,128.82,.78,.062,.36)
 ball(j%2?white:ink,x,.74,128.82,.14,.133,.16)
 box(steel,x,.71,128.964,.235,.047,.048)
 box(0xf4f8e7,x+.29,.62,128.87,.09,.26,.09)
 box(orange,x+.29,.88,128.87,.06,.045,.06)
 }
}
// Opening under the first twelve rows, dry corridor and equipment room.
// Closed visitors' tunnel. Keep its threshold clear of the circulation lane.
box(0x192939,-15.5,.04,126.88,3,2.82,.17,1)
for(let s of [-1,1]){
 box(0x204470,-15.5+s*.65,.05,127.00,1.27,2.26,.08)
 box(steel,-15.5+s*1.34,.05,127.01,.09,2.32,.11)
 box(silver,-15.5+s*.12,.91,127.07,.052,.39,.062)
 box(0x3c4655,-15.5+s*1.5,.05,123.28,.09,2.67,7.4)
}
box(0x172334,-15.5,2.72,122,3.09,.14,10.15,1)
box(orange,-15.5,2.34,127,2.83,.04,.12)
let signStart=v.length
mode=8;word("GUESTS",-15.5,2.57,127.06,.22,white);mode=9
for(let n=signStart;n<v.length;n+=10)v[n]=-31-v[n]
const roomBase=v.length,roomColliders=bounds.length
box(ink,-15.5,2.66,126.77,3.07,.23,.26)
let headerStart=v.length
mode=8;word("DRAGONS",-15.5,2.775,126.92,.14,white);mode=9
for(let n=headerStart;n<v.length;n+=10)v[n]=-31-v[n]
box(0x34445d,-15.5,-.05,122.3,3,.1,10.6,1)
box(0xb4b3b0,-15.5,-.05,111,12,.1,12,1)
box(0x15233b,-15.5,2.93,111,12,.11,12,1)
// Continuous soffit from the locker-room lintel to each rink portal.
box(0x172334,-15.5,2.79,121.93,3.09,.14,9.98,1)
for(let j=0;j<8;j++){
 let z=117.59+j*1.23
 box(0x31445b,-15.5,2.777,z,2.91,.013,1.21)
 for(let s of [-1,1])box(0xfff9eb,-15.5+s*.93,2.755,z,.084,.023,1.14)
}
for(let s of [-1,1]){
 let x=-15.5+1.5*s
 box(0x334159,x,.05,121.95,.09,2.74,9.9,1)
 for(let j=0;j<12;j++)box(0x3c4655,x,.05,127.6-(j+.5)*9.2/15,.106,.07+j*.232,.61)
 box(orange,x-s*.064,1.22,121.95,.035,.16,9.9)
 box(0xd0d5da,-15.5+6*s,.05,111,.12,2.92,12,1)
 box(ink,-15.5+s*3.75,.05,117,4.5,2.91,.12,1)
}
for(let j=0;j<8;j++){
 let z=126.4-j*.37
 bounds.push([-16.6,0,z,.69,2,.12,1])
 beam(j%2?ink:white,[-16.65,.07,z],[-16.89,1.95,z],.042)
 beam(ink,[-16.65,.09,z],[-16.29,.06,z],.076)
}
for(let j=0;j<3;j++){
 let z=118.2+1.58*j,x=-14.53
 bounds.push([x,0,z,.63,1.35,1.02,1])
 for(let u of [-.42,.42])box(ink,x,.08,z+u,.58,.08,.1)
 for(let a of [-1,1])beam(silver,[x,.14,z+.42*a],[x,.79,z-.2*a],.09)
 ball(0x131929,x,.37,z+.21,.095,.298,.298,16,10)
 ball(orange,x-.09,.37,z+.21,.026,.186,.186,14,9)
 box(ink,x,.81,z-.28,.32,.11,.34)
 for(let s of [-1,1]){
 beam(steel,[x+s*.125,.36,z-.03],[x+s*.125,.36+s*.15,z-.15],.04)
 box(ink,x+s*.16,.33+s*.15,z-.15,.19,.05,.09)
 }
 box(ink,x,1.09,z+.39,.25,.19,.08)
 box(teal,x,1.14,z+.44,.18,.09,.02)
 beam(steel,[x,.22,z+.28],[x,1.08,z+.4],.064)
 box(ink,x,1.07,z+.4,.55,.09,.07)
}
for(let z=117.8;z<120;z+=1.46){mode=8;box(white,-15.5,2.76,z,1.58,.04,.12)}
mode=9;box(ink,-15.5,.04,105,12,2.91,.14,1)

// Team suite. Coordinates on a U-shaped rail, in metres from the centre.
group("DressingRoom")
{
const Q=Math.PI/2, R=2.35,L=1.65,arc=R*Q,end=L+arc+9.22
const rail=(t,y,d)=>{
 let a=Math.min(Q,Math.max(0,(abs(t)-L)/R))
 return [-15.5-Math.sign(t)*(Math.min(L,abs(t))+(R-d)*sin(a)),y,107.65-(R-d)*cos(a)+Math.max(0,abs(t)-L-arc)]
}
function tex(id,pts,uv,light=1){
 let start=v.length
 mode=31;face(white,...pts)
 for(let j=0;j<4;j++){
 let n=start+j*10
 v[n+6]=(uv[j][0]+(id%2)*2048)/4096
 v[n+7]=(uv[j][1]+Math.floor(id/2)*1344)/4096
 v[n+8]=light
 }
 mode=32
}
function photo(id,x,y,w,h,fn,cols=1,rows=1,k=1){
 for(let m=0;m<cols;m++)for(let n=0;n<rows;n++){
 let st=[[m,n],[m+1,n],[m+1,n+1],[m,n+1]].map(([i,j])=>[i/cols,j/rows])
 tex(id,st.map(([u,t])=>fn(u,t)),st.map(([u,t])=>[x+u*w,y+t*h]),k)
 }
}
function label(i,fn,n=1){
 photo(0,22,2702+103*i,(i===0?1000:i<5?4020:1500)-4,86,fn,n)
}
function ribbon(c,y,d,h,e,kind=32){
 mode=kind
 for(let j=0;j<140;j++){
 let l=(j/70-1)*end,r=((j+1)/70-1)*end
 face(c,rail(l,y,d),rail(r,y,d),rail(r,h,e),rail(l,h,e))
 }
}
let chrome=0xb3b6bd,navy=0x141335,seatBlue=0x2a50ab,amber=0xee8b19
ribbon(0x0f1226,.05,0,2.13,0)
ribbon(amber,2.12,.004,2.845,.004,35)
ribbon(0xfffaf1,2.845,.005,2.93,.005)
ribbon(0x172447,.05,.95,.1,.95)
ribbon(chrome,.1,.94,.46,1.04,33)
ribbon(0xe4e4e6,.46,1.047,.493,1.047,33)
ribbon(white,.493,1.05,.493,.05)
ribbon(0xd6d9ea,.5,.386,1.04,.386)
for(let y of [1.804,2.102]){
 ribbon(0x31343b,y-.04,.04,y-.04,.558,34)
 ribbon(0x989daf,y,.04,y,.558,33)
 ribbon(chrome,y-.04,.558,y,.558,33)
}
// Single wall graphic with the dragon replacing O.
photo(0,1112,2706,226,66,(u,t)=>rail((u-.5)*1.65,2.85-t*.482,.018),12)
for(let side of [-1,1]){
 let sign=(i,y,h,l,r)=>label(i,(u,t)=>rail(side*(l+r)/2+(u-.5)*(r-l),y-h*t,.014),84)
 sign(side<0?1:2,2.72,.234,1.88,end-.34)
 sign(side<0?3:4,2.46,.11,2.17,end-.64)
 for(let u of [1.57,end-.16])beam(white,rail(side*u,2.36,.017),rail(side*u,2.74,.017),.015)
}
// The UV rectangles follow the individual name plates, shoulders and hems.
const roster=[13,14,7,8,9,10,11,0,1,12,2,3,4,5,6]
if(new Set(roster).size!==15||roster.length!==15)throw Error('Duplicate kit')
for(let i=-15;i<=15;i++){
 let t=i*.937
 let pos=(x,y,d)=>rail(t+x,y,d)
 let occupied=abs(i)<=7,who=occupied?roster[i+7]:0,tx=1580+who%5*494,ty=3552+Math.floor(who/5)*175
||kits[0]
 let a=Math.sign(t)*Math.min(Q,Math.max(0,(abs(t)-L)/R))
 let part=(c,x,y,d,sx,sy,sd,k=32)=>{
 mode=k;cube(c,pos(x,y,d),[-sx*cos(a),0,sx*sin(a)],[0,sy,0],[sd*sin(a),0,sd*cos(a)])
 }
 let tube=(col,p,q,r)=>beam(col,pos(...p),pos(...q),r)
 
 let depth=(u,f)=>.602+.006*sin(u*18)*f*f+.005*sin(u*31+f*3)+.038*sin(u*PI)+f*.012
 let jersey=(u,f)=>pos((u-.5)*(.51+.052*f+.038*Math.pow(1-f,8)),1.644-f*.906-.046*Math.pow(2*u-1,2)*(1-f)**6,depth(u,f))
 if(!occupied){
 part(0x1c3e89,0,.758,.372,.926,.512,.075)
 part(chrome,0,1.759,.566,.014,.078,.018,33)
 }else{
 // Shoulder pads, hanger and cuffs
 part(0x0e1028,0,1.205,.467,.437,.835,.174)
 for(let j=0;j<4;j++){
 let q=-.465+j*.233
 mode=32;face(0x244599,pos(q,.51,.405),pos(q+.233,.51,.405),pos(q+.233,1.04,.405),pos(q,1.04,.405))
 }
 part(0x111526,0,1.99,.013,.838,.224,.013)
 mode=33;tube(chrome,[0,1.655,.534],[0,1.791,.575],.009)
 tube(chrome,[0,1.785,.55],[0,1.785,.61],.012)
 for(let s of [-1,1]){
 mode=32
 tube(ink,[0,1.69,.548],[s*.245,1.577,.555],.016)
 for(let [b,e,c] of [[0,.5,navy],[.5,.531,0xffd138],[.531,.714,0xe85208],[.714,.745,0xffd138],[.745,1,navy]]){
 let cuff=(f,u)=>pos(s*(.223+f*.115+u*(.093-.038*f)),1.597-f*.801-.034*u*(1-f),.533+.064*cos(u*1.54)+.005*sin(11*f))
 for(let m=-2;m<2;m++)face(c,cuff(b,m/2),cuff(b,(m+1)/2),cuff(e,(m+1)/2),cuff(e,m/2))
 }
 }
 {
 photo(0,840,422,320,131,(u,t)=>jersey(u,t*.235),12,3)
 photo(0,1573+who*167,3223,154,294,(u,t)=>jersey(u,.235+.65*t),12,9)
 }
 for(let j=0;j<12;j++){
 let hem=jersey
 for(let [f,g,c] of [[.885,.897,0xffc12d],[.897,.988,0xe96008],[.988,1,0xffcb38]]){
 mode=32;face(c,hem(j/12,f),hem((j+1)/12,f),hem((j+1)/12,g),hem(j/12,g))
 }
 }
 // Shelves, visor and upper helmet, hanging skates
 for(let j=0;j<2;j++){
 let y=1.81+j*.30
 mode=36
 ball(j?white:0x0d1832,...pos(0,y+.092,.3),.119,.109,.133,14,8)
 let shift=(i+18)%5
 photo(0,tx+(j?355:184),ty+62,j?125:129,99,(u,f)=>pos((u-.5)*.093,y+.105-f*.069,.43+.009*sin(u*PI)),4,2)
 for(let sx of [-.045,.045])part(j?steel:ink,sx,y+.161,.393,.012,.023,.016)
  for(let s of [-1,1]){
 mode=36;ball(0x101931,...pos(s*.23,y+.062,.22),.083,.067,.112,8,4)
 for(let b=0;b<4;b++)part(b===1?0x19346c:0x13182a,s*.23,y+.05+b*.022,.338,.135,.014,.078)
 }
 }
 photo(0,tx+2,ty+2,480,51,(u,f)=>pos((u-.5)*.326,2.1-.036*f,.566),5)
 for(let j=0;j<2;j++){
 let x=.291+j*.128
 part(0x12182b,x,2.038,.534,.1,.232,.151)
 part(white,x,2.15,.59,.117,.037,.226,33)
 photo(0,j?706:592,36,90,150,(u,f)=>pos(x+(u-.5)*(.117-.029*f),2.174-f*.264,.629+.052*sin(PI*u)+.037*sin(PI*f)),4,4)
 for(let k=0;k<5;k++)tube(0xced3e3,[x-.036,2.093-k*.019,.714],[x+.036,2.083-k*.019,.714],.005)
 }
 }
 // Upholstery follows the radius of the bench.
 for(let j=0;j<5;j++){
 let l=-.466+j*.1864,r=l+.1864
 let p=(x,z,y)=>pos(x,y,z)
 face(seatBlue,p(l,.554,.544),p(r,.554,.544),p(r,1.026,.544),p(l,1.026,.544))
 face(0x1d4087,p(l,1.026,.544),p(r,1.026,.544),p(r,1.046,.505),p(l,1.046,.505))
 }
 if(!occupied)continue
 part(0xe5e6f4,-.157,.561,.825,.19,.031,.315)
 part(navy,.115,.569,.829,.227,.048,.29)
 part(0xfaf8ed,-.157,.579,.827,.189,.012,.302)
 part(0xa6c1dc,-.157,.586,.943,.19,.003,.012)
 part(0xd0e0ec,-.157,.586,.916,.19,.003,.006)
 for(let [b,e,c] of [[0,.36,navy],[.36,.41,gold],[.41,.63,orange],[.63,.675,gold],[.675,1,navy]]){
 let fold=(u,f)=>pos(.115+(u-.5)*.223,.602+.006*sin(u*9+i)+.004*cos(f*13),.684+.288*f)
 for(let m=0;m<8;m++)face(c,fold(m/8,b),fold((m+1)/8,b),fold((m+1)/8,e),fold(m/8,e))
 }
 if(abs(i)<=1||abs(i)%3!==1){
 part(0x1a2969,0,.643,.56,.303,.14,.196)
 photo(0,879,961,238,93,(u,f)=>pos((u-.5)*.334,.722-f*.164,.638+.036*sin(PI*f)+.008*sin(PI*u)),6,4)
 for(let x of [-.092,.092])part(orange,x,.72,.559,.024,.012,.159)
 }
 for(let x of [-.18,.18]){
 mode=32
 for(let j=0;j<12;j++){
 let hole=k=>pos(x+.057*sin(k*T/12),.271+.042*cos(k*T/12),.994+.012*cos(k*T/12))
 face(ink,pos(x,.271,.994),hole(j),hole(j+1))
 }
}
 if(abs(t)>L&&abs(t)<L+arc)continue
 part(0x182d69,0,.062,1.346,.624,.012,.501)
 label(5,(u,f)=>pos((u-.5)*.512,.071,1.485+.041*f),6)
 for(let x of [-.073,.073]){
 part(white,x,.094,1.286,.11,.041,.254)
 mode=32;ball(i%3?0x112453:white,...pos(x,.137,1.289),.061,.059,.127,8,4)
 for(let b=0;b<4;b++)part(silver,x,.195,1.26+b*.022,.067,.006,.009)
 }
 if(i%4===0){
 for(let j=0;j<12;j++){
 let bin=(m,y)=>pos(.39+(.09+.057*y)*sin(m*T/12),y,1.39+(.09+.057*y)*cos(m*T/12))
 face(ink,bin(j,.053),bin(j+1,.053),bin(j+1,.37),bin(j,.37))
 beam(0x434455,bin(j,.37),bin(j+1,.37),.012)
 }
 }
}
for(let s of [-1,1]){
 bounds.push([-15.5+s*3.5,0,111.7,1.18,2.6,10.6,1])
 for(let j=0;j<10;j++){
 let [x,,z]=rail(s*(L+j*arc/10),0,.76)
 bounds.push([x,0,z,.55,2.5,.56,1])
 }
}
bounds.push([-15.5,0,105.69,3.5,2.6,1.32,1])

// Inlaid carpet, recessed medallion and grid lighting
mode=37
for(let j=0;j<100;j++){
 let matPoint=m=>{if(m===100)m=0;return [-15.5+Math.sign(sin(m*T/100))*.72+sin(m*T/100)*1.21,.058,111+Math.sign(cos(m*T/100))*3.48+cos(m*T/100)*1.21]}
 face(0x2547a0,[-15.5,.058,111],matPoint(j),matPoint(j+1))
}
function emblem(y,r,c,ceiling){
 let start=v.length
 crest(-15.5,y,111,r,true)
 for(let n=start;n<v.length;n+=10){
 v[n]=-31-v[n];v[n+2]=222-v[n+2]
 v[n+6]=(c>>16)/255;v[n+7]=(c>>8&255)/255;v[n+8]=(c&255)/255;v[n+9]=ceiling?39:37
 }
}
emblem(.063,.852,0xffbf55,false)
for(let j=0;j<2;j++)label(6+j,(u,f)=>{
 let a=(u-.5)*2.8,r=1.31+(j?-1:1)*(.105-.21*f)
 return [-15.5-r*sin(a),.067,111+(j?1:-1)*r*cos(a)]
},52)
mode=38;box(0x161926,-15.5,2.898,111,11.94,.027,11.98)
for(let j=0;j<96;j++){
 let pt=(r,h,m)=>[-15.5+r*sin(m*T/96),h,111+r*cos(m*T/96)]
 mode=32;face(0x171932,[-15.5,2.832,111],pt(1.48,2.832,j),pt(1.48,2.832,j+1))
 mode=39;face(0xa6c8ff,pt(1.43,2.83,j),pt(1.43,2.83,j+1),pt(1.59,2.817,j+1),pt(1.59,2.817,j))
 mode=33;face(steel,pt(1.59,2.817,j),pt(1.59,2.817,j+1),pt(1.59,2.898,j+1),pt(1.59,2.898,j))
}
emblem(2.825,1.13,0xff7c00,true)
emblem(2.788,1.095,0xffde74,true)
for(let x of [-3,-1,1,3])for(let z of [-4,-2,0,2,4]){
 if(!z&&abs(x)<2)continue
 mode=39;ball(0xfafaff,x-15.5,2.887,111+z,.154,.032,.154,16,5)
}
mode=9
}

// Move the entire suite as one assembly so names and numbers stay readable.
for(let n=roomBase;n<v.length;n+=10)v[n]+=31
for(let b of bounds.slice(roomColliders))b[0]+=31
group("Bowl")
function seat(p,dx,dz,col){
 let [x,y,z]=p
 let P=(u,h,d)=>[x+dx*u-dz*d,y+h,z+dz*u+dx*d]
 let trim=0x202838
 face(col,P(-.223,.39,.19),P(.223,.39,.19),P(.224,.43,-.17),P(-.224,.43,-.17))
 face(trim,P(-.224,.43,-.17),P(.224,.43,-.17),P(.206,.36,-.18),P(-.206,.36,-.18))
 face(col,P(-.228,.33,-.18),P(.228,.33,-.18),P(.21,.83,-.255),P(-.21,.83,-.255))
 face(col,P(-.21,.83,-.255),P(.21,.83,-.255),P(.161,.89,-.25),P(-.161,.89,-.25))
 face(0xdce6e9,P(-.052,.74,-.248),P(.052,.74,-.248),P(.052,.785,-.254),P(-.052,.785,-.254))
 face(trim,P(-.134,.025,-.14),P(.134,.025,-.14),P(.18,.37,-.17),P(-.18,.37,-.17))
 for(let a of [-1,1])face(col,P(.22*a,.37,-.19),P(.21*a,.8,-.25),P(.232*a,.76,-.17),P(.23*a,.43,.09))

}
for(let upper of [false,true]){
 for(let j=0;j<(upper?19:15);j++){
 let d=upper?16+j*.59:2.4+j*9.2/15,h=upper?3.6+(j+1)*.29:.12+j*.232,D=d+(upper?.59:9.2/15)
 mode=9;band(d,j?h-(upper?.29:.232):upper?3.6:.05,d,h,0x333949,upper);band(d,h,D,h,0x555f70,upper)
 if(upper&&j<11)for(let x of [-3,3])face(0x38435a,[x,3.6,130-d],[x,h,130-d],[x,h,130-D],[x,3.6,130-D])
 if(upper&&j===11)face(0x343d52,[-3,6.79,130-d],[3,6.79,130-d],[3,h-.29,130-d],[-3,h-.29,130-d])
 mode=10
 for(let i=0;i<160;i++){
 let p=oval(i,d+.27,h),q=oval(i+1,d+.27,h),dx=q[0]-p[0],dz=q[2]-p[2],len=hypot(dx,dz),n=Math.max(1,Math.round(len/.62))
 for(let a=0;a<n;a++){
 let x=p[0]+dx*(a+.5)/n,z=p[2]+dz*(a+.5)/n
 if(z<144&&(upper?(j<11&&abs(x)<3.05||abs(abs(x)-6.5)<1.85):abs(x)<2.06))continue
 if(!upper&&z<144&&((j<12&&abs(x)<17&&abs(x)>14)||(j<2&&abs(x)>2&&abs(x)<14)))continue
 if(!upper&&j<14&&bay(i)>=0)continue
 if(stairs.includes(i)){if(a===0)beam(0xb6cbdd,oval(i,d+.08,h+.03),oval(i+1,d+.08,h+.03),.068);continue}
 seat([x,h,z],dx/len,dz/len,upper?pick([0x871f35,0x9d2439,0x73223b]):pick([0x1b5799,0x1c4d99,0x1467b6,0x1f55a4]))
 }
 }
 }
}
mode=9
band(11.6,3.6,16,3.6,0x505664)
band(27.21,9.11,32.7,9.11,0x424e62)
band(32.7,9.11,32.7,21,0x141723)
for(let h of [9.58,12.95,16.32]){
 mode=8;band(32.45,h,32.45,h+.64,h===12.95?red:0x243daa);band(32.43,h+.63,32.43,h+.7,gold)
 mode=9;band(32.45,h+.7,32.7,h+.7,0x242631)
 for(let i=0;i<160;i++){
 let p=oval(i,32.6,h+.9),q=oval(i+1,32.6,h+.9)
 if(i%4!==0)face(i%5===1?0x96734e:0x41404a,p,q,add(q,[0,1.72,0]),add(p,[0,1.72,0]))
 beam(ink,p,add(p,[0,2.4,0]),.21)
 }
}

// Accessible middle promenade, ice aisle and upper landings
mode=9
bounds.push([0,3.32,116.2,24,.28,4.4,1],[0,6.63,106,6,.16,16,1])
bounds.push([0,8.95,100.045,24,.16,5.49,1],[0,9.11,97.3,24,5,.2,1])
for(let s of [-1,1]){
 
 bounds.push([s*3.93,0,108.395,1.86,13,11.21,3],[s*9.8,3.3,108.395,3.4,13,11.21,3])
 bounds.push([s*2.9,6.8,108.395,.2,7,11.21,3])
 if(s===1)bounds.push([0,6.8,102.91,5.8,6,.24,3])
 for(let x of [4.78,8.22]){
 beam(steel,[s*x,4.65,113.95],[s*x,10.13,102.8],.066)
 for(let j=0;j<20;j+=2)box(silver,s*x,3.65+j*.29,113.71-j*.59,.06,1.12,.06)
 }
 beam(steel,[s*1.82,4.46,118.4],[s*1.82,1.06,127.6],.067)
 for(let i=0;i<15;i+=2)box(silver,s*1.82,.12+i*.232,127.6-(i+.5)*9.2/15,.059,1.1,.059)
}
function tread(x,z,y,w,d){
 bounds.push([x,y-.35,z,w,.35,d,1])
 // The seating bands themselves form each tread. Only the nosing is added.
 mode=8;box(0xcdeaff,x,y+.002,z+d/2-.05,w-.24,.012,.045);mode=9
}
for(let j=0;j<15;j++)tread(0,127.6-(j+.5)*9.2/15,.12+j*.232,4,9.2/15)
for(let s of [-1,1])for(let j=0;j<19;j++)tread(s*6.5,114-(j+.5)*.59,3.6+(j+1)*.29,3.2,.59)
// Rigging, lighting and suspended screens
// Oriented floor and rail colliders for UE. Browser uses the analytic rounded rectangle.
for(let i=0;i<160;i++){
 function oriented(d,y,width,height){
 let a=oval(i,d,y),b=oval(i+1,d,y),dx=b[0]-a[0],dz=b[2]-a[2]
 bounds.push([(a[0]+b[0])/2,y,(a[2]+b[2])/2,hypot(dx,dz)+.35,height,width,1000-Math.atan2(dz,dx)])
 }
 oriented(13.8,3.38,4.44,.22)
 oriented(29.95,8.95,5.53,.16)
 let [x,,z]=oval(i+.5,14,0)
 if(stairs.includes(i)){
 if(stairs.indexOf(i)%2===0){
 for(let upper of [false,true]){
 let step=upper?.59:9.2/15
 for(let j=0;j<(upper?19:15);j++){
 let d=(upper?16:2.4)+(j+.5)*step,h=upper?3.89+j*.29:.12+j*.232
 let A=oval(i,d,h),B=oval(i+2,d,h),C=oval(i+1,d,h)
 let dx=B[0]-A[0],dz=B[2]-A[2]
 bounds.push([C[0],h-.26,C[2],hypot(dx,dz),.26,step+.012,1000-Math.atan2(dz,dx)])
 for(let q of [i,i+2]){
 let a=oval(q,d,h)
 bounds.push([a[0],h,a[2],.1,1.6,step+.03,1000-Math.atan2(dz,dx)])
 }
 }
 }
 }
 oriented(32.4,9.12,.16,3);continue
 }
 if(z>144||abs(x)>2)oriented(11.57,3.61,.12,2)
 if(z>144||abs(x)>3&&abs(abs(x)-6.5)>1.55)oriented(16.04,3.61,.12,2)
 if(z>144||abs(abs(x)-6.5)>1.55)oriented(27.15,9.12,.12,2)
 oriented(32.4,9.12,.16,3)
}
group("Scoreboard")
mode=9;
for(let i=0;i<160;i+=4){
 for(let h of [10.4,13.78,17.1]){
 let a=oval(i,32.5,h),b=oval(i+3,32.5,h)
 beam(0x101524,a,b,.21)
 for(let j=0;j<4;j++){
 let pos=oval(i+.28+j*.69,32.35,h+.36)
 beam(ink,pos,add(pos,[0,1.3,0]),.084)
 mode=8;box(0xffcd85,pos[0],h+1.52,pos[2],.32,.08,.28);mode=9
 }
 }
}
for(let s of [-1,1]){
 for(let i=0;i<3;i++){let x=s*(4+i*6.37)
 mode=8;box(i%2?red:blue,x,.43,157.836,5.7,.45,.078);word("DRAGONS",x,.645,157.739,.305,white);mode=9}
}
for(let i=0;i<160;i++){
 let p=oval(i+.5,0,0)
 if(abs(p[0])>22){
 if(bay(i)>=0)continue
 let panel=(c,l,h,d)=>face(c,oval(i,d,l),oval(i+1,d,l),oval(i+1,d,h),oval(i,d,h))
 panel(i%10<5?red:blue,.31,.89,-.045)
 panel(white,.51,.61,-.066)
 }
}
box(0x121621,0,20.5,144,132,.28,98)
for(let i=-6;i<=6;i++){
 let x=i*7
 for(let y of [19.25,20.31])box(0x424757,x,y,144,.18,.18,78)
 for(let j=0;j<26;j++)beam(0x495061,[x,19.3+j%2,105+j*3],[x,20.3-j%2,108+j*3],.109)
}
for(let i=0;i<160;i++){
 for(let d of [5,17]){
 beam(steel,oval(i,d,18.42),oval(i+1,d,18.42),.2)
 if(i%2===0){mode=8;beam(white,oval(i,d,18.18),oval(i+.72,d,18.18),.33,.17);mode=9}
 }
}
box(ink,0,9.85,144,14.4,6.22,10.38)
for(let s of [-1,1]){
 for(let t of [-1,1])box(steel,s*5.7,16,t*3.97+144,.1,4.58,.1)
 mode=8
 for(let h of [9.86,11.23,15.92]){
 box(h===11.23?gold:red,0,h,144,14.61,.14,10.57)
 }
 box(0x2d0b1c,0,11.43,144+s*5.21,14.21,4.45,.07)
 box(red,s*7.23,11.43,144,.09,4.46,10.43)
}
crest(0,13.69,138.6,2.1,false)
word('SHANGHAI DRAGONS',0,10.64,138.55,.724,ivory)
word('SHANGHAI',0,14.13,149.39,1.08,gold)
word('DRAGONS',0,12.41,149.39,1.32,white)
for(let x of [-4.6,4.6]){word('0',x,13.6,138.85,2.24,white);box(gold,x,12.12,138.83,2.24,.088,.09)}
for(let x of [-18,0,18]){
 word('SHANGHAI DRAGONS',x,13.25,184.54,.48,white)
}
mode=0

// Small groups in the pedestrian zone
group("Crowd");let citizen=0;for(let [x,z,r] of [[-2.8,-1,1],[-3.78,-.32,.93],[3.1,8,.99],[-4.8,28,1],[4.4,27,.88],[4.7,30,.97],[9,53,1.03],[-7,55,.93],[-7.9,54,.98],[3,63,1],[15,63,1.09],[-13,63,1.01]]){
 let code=100+citizen++*10;mode=code
 const shirt=pick([0x577a8f,0xe6d7bd,0x844c37,0x638d85,0xb5b9c9]),coat=pick([0x26374d,0x283241,0x3f4350]),skin=0xc5845e
 let y=h=>h*r
 ball(shirt,x,y(1.195),z,.227,y(.385),.165,9,6)
 ball(skin,x,y(1.65),z,.132,.179,.137,8,6)
 ball(0x48342a,x,y(1.71),z-.028,.146,.146,.142,8,5)
 for(let s of [-1,1]){
 mode=code+(s>0?1:2);let a=x+s*.103
 beam(coat,[a,y(.988),z],[a,y(.51),z+s*.1],.17)
 beam(coat,[a,y(.53),z+s*.1],[a,y(.097),z+s*.135],.132)
 ball(white,a,.063,z+.056+s*.135,.077,.064,.148)
 mode=code+(s>0?3:4);beam(shirt,[x+s*.175,y(1.41),z],[x+s*.267,y(1.12),z-.08*s],.105)
 beam(skin,[x+s*.267,y(1.13),z-.08*s],[x+s*.256,y(.871),z-.155*s],.076)
 }
}
let doorStart=idx.length
for(let s of [-1,1]){
 group(s>0?'HomeDoor':'AwayDoor')
 mode=s>0?13:14
 box(ink,3.18*s,.055,128.42,1.92,1.16,.11)
 box(s>0?red:blue,3.18*s,.29,128.42,1.93,.74,.15)
 box(gold,3.18*s,1.19,128.42,1.93,.06,.15)
 box(white,3.18*s,.59,128.42,.42,.074,.18)
}
for(let [n,mid] of serviceGates.entries()){
 group('ServiceGate'+n)
 mode=9
 // Recessed maintenance portal under the lower bowl
 let pt=(u,d,y)=>oval(mid+u,d,y)
 let span=(c,d,y,h,r=2)=>{for(let k=-r;k<r;k++)face(c,pt(k,d,y),pt(k+1,d,y),pt(k+1,d,h),pt(k,d,h))}
 for(let k=-2;k<2;k++){
 for(let y of [.05,3.04])face(y<1?0x293342:0x151f2c,pt(k,2.4,y),pt(k+1,2.4,y),pt(k+1,10.99,y),pt(k,10.99,y))
 }
 for(let s of [-2,2]){
 let p=(d,y)=>pt(s,d,y)
 face(0x303b49,p(2.4,.05),p(10.99,.05),p(10.99,3.15),p(2.4,3.15))
 for(let j=0;j<14;j++){
 let d=2.4+j*9.2/15,h=.12+j*.232
 face(0x455061,p(d,h),p(d+.614,h),p(d+.614,3.15),p(d,3.15))
 }
 beam(steel,p(2.4,.05),p(2.4,3.18),.19)
 beam(gold,p(2.29,.08),p(2.29,.87),.105)
 beam(steel,p(2.4,3.25),p(10.99,3.25),.075)
 }
 span(ink,2.78,.05,3.09)
 for(let j=0;j<22;j++){
 let y=.08+j*.124
 span(j%2?0x75808b:0x78838e,2.73,y,y+.117)
 span(0xa6b1bb,2.724,y+.096,y+.111)
 }
 span(ink,2.4,2.79,3.27)
 span(steel,2.39,3.18,3.26)
 span(0x39485d,2.4,3.27,3.37)
 mode=8
 for(let k=-2;k<2;k++)beam(0xfff0cc,pt(k,2.36,2.87),pt(k+1,2.36,2.87),.043)
 for(let s of [-1,1])beam(red,pt(s*1.82,2.33,3),pt(s*1.68,2.33,3),.09)
 for(let i=mid-2;i<mid+2;i++){ 
 mode=(i<mid?20:24)+n
 let panel=(c,l,h,d)=>face(c,oval(i,d,l),oval(i+1,d,l),oval(i+1,d,h),oval(i,d,h))
 panel(0xe4e9ef,.045,1.15,0)
 panel(gold,.05,.22,-.026)
 panel(red,1.06,1.16,-.024)
 panel(0x293449,1.16,2.4,0)
 panel(steel,2.38,2.45,-.02)
 panel(0x465269,1.32,2.18,-.034)
 for(let j=0;j<6;j++)panel(0x192132,1.33+j*.14,1.35+j*.14,-.045)
 }
 for(let s of [-1,1]){
 mode=(s<0?20:24)+n
 for(let k of [s*2,s*.022])beam(ink,pt(k,0,.06),pt(k,0,2.44),.065)
 for(let d of [-.087,.087])beam(orange,pt(s*.08,d,.67),pt(s*.39,d,.67),.076)
 for(let y of [.32,1.04,2.11])beam(steel,pt(s*2,0,y),pt(s*2,0,y+.19),.115)
 }
}
group("IceGate")
mode=11
box(ivory,0,.05,129.89,1.96,1.04,.12)
box(red,0,1.09,129.89,1.98,.09,.13)
box(gold,0,.05,129.89,1.98,.14,.13)
box(ink,0,.39,129.89,1.55,.47,.14)
for(let s of [-1,1]){
 box(steel,s*.955,.05,129.89,.054,2.39,.15)
 box(gold,-.75,.65,129.89+s*.113,.066,.36,.065)
 for(let j=0;j<3;j++)beam(teal,[j*.23-.33,.48,129.89+s*.078],[j*.23-.17,.75,129.89+s*.078],.052)
}
box(silver,0,2.4,129.89,1.96,.045,.04)
group("Scanner")
mode=6
box(0x137a89,0,3.77,95.5,2.27,.99,.1)
box(0xffaf39,0,4.76,95.5,2.28,.074,.12)
box(white,0,4.23,95.434,2.22,.046,.026)
for(let s of [-1,1]){
 group(s===1?"Door_R":"Door_L");mode=s*5
 box(0x346481,s,3.6,84,2,3.1,.19)
 for(let j of [-.9,.9])box(steel,s+j,3.6,83.87,.09,3.1,.09)
 box(orange,s*.34,4.58,83.79,.075,.85,.1)
 box(white,s,5.2,83.86,1.87,.045,.04)
}
return {v:new Float32Array(v),idx:new Uint32Array(idx),bounds,doorStart,groups}
}
