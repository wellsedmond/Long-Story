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
box(0xcfc9bc,0,0,91,36,3.6,22.5,1)
for(let s of [-1,1]){
 for(let x of [6,17]){beam(steel,[x*s,.96,69.8],[x*s,4.55,79.8],.084);for(let i=0;i<=10;i++)box(steel,x*s,i*.36,69.96+i,.07,1,.07)}
 box(glass,9.95*s,3.6,84,16.1,5,.3,1)
 box(dark,10*s,3.6,94,1,6,18,1)
 for(let i=2;i<=18;i+=2)box(silver,s*i,3.6,83.8,.11,5,.18)
 box(orange,s*2.08,3.6,83.63,.18,3.25,.25)
}

box(dark,0,8.52,90,36,.4,22,1)
box(glass,0,6.78,84,4,1.8,.28)
box(orange,0,6.7,83.82,4.36,.15,.46)
for(let i=0;i<6;i++)box(white,0,8.42,85+i*2,15,.1,.25)
for(let s of [-1,1])for(let i=0;i<4;i++)box(wood,s*6,3.6,87+i*3,1,.5,2,1)
let P=(a,r,y)=>[sin(a)*r,y,144-cos(a)*r],roof=a=>32.5+2.35*cos(3*a)+.8*cos(5*a)
group("Arena");let facade=v.length;for(let i=0;i<144;i++){
 let a=T*(i-.5)/144,b=a+T/144,h=roof(a),H=roof(b)
 function strip(c,r,y,R,Y,yy=y,YY=Y){face(c,P(a,r,y),P(b,r,yy),P(b,R,YY),P(a,R,Y))}
 mode=3
 let start=cos(a)>.94?8.7:0
 for(let j=0;j<4;j++){let y=start+(29-start)*j/4,Y=start+(29-start)*(j+1)/4
 strip(pick([0x245478,0x235276,0x295a7b,0x2a608a]),58,y,58,Y)
 strip(dark,58.1,y,58.1,y+.14)}
 mode=0;beam(dark,P(a,58.16,start),P(a,58.16,29),.135)
 if(start===0&&i%2===0){let [x,,z]=P(a,56,0);bounds.push([x,0,z,5.7,29,5.7,1])}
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
box(0x81909c,-15,0,15,3,1.65,3,2);box(orange,-15,1.54,15,3.04,.11,3.04)
box(0xbab9af,3.8,0,-4,3.15,.84,.42,2)
box(0xfb9d43,3.8,.78,-4,3.19,.085,.455)
for(let x of [2.4,5.2])box(steel,x,0,-4,.09,.79,.447)
for(let [x,z,w,h,d] of [[-9,17,3,.68,2],[-9,20.2,3,1.28,2.4],[-9,23.3,3,1.87,2.55],[-10,27,6,4.7,4],[-14,32,7,6.8,6],[-19.5,32,4,8.5,6]]){
 box(0x9ea5a5,x,0,z,w,h,d,2)
 box(orange,x,h-.18,z,w+.03,.15,d+.03)
 box(0xeee7d6,x,h,z,w+.08,.035,d+.08)
 for(let i=-1;i<=1;i++)box(orange,x+i*.32,h-.48,z-d/2-.025,.17,.12,.05)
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
 for(let i=0;i<6;i++)box(0xc3b69b,s*8,3.61,86.5+i*2.15,1,1.1,1,1)
}
for(let j=0;j<8;j++){
 let z=84.2+j*1.93
 box(0x2b4051,0,3.612,z,4.2,.015,1.925)
 for(let s of [-1,1])box(orange,s*2.12,3.63,z,.06,.02,1.94)
}

// Gate hall. Surface types 7 ice, 8 LED, 9 interior, 10 seats.
group("TicketHall")
let red=0xd82331,ink=0x101827,ivory=0xfff1cc,gold=0xffb636,blue=0x1944b3,teal=0x22ffd7
mode=9
box(0xb7bdc2,0,3.54,107,6,.06,14,1)
bounds.push([0,0,107,6,3.6,14,1])
for(let s of [-1,1]){
 box(0x4b5360,s*6.38,3.6,98,6.8,5,.34,1)
 box(0x2a3448,s*2.9,3.6,104.1, .28,3.12,12.2,1)
 box(0x38415a,s*5.45,3.6,95.5,8,4.95,.32,1)
 box(0x888d91,s*9.39,3.6,90,.16,4.8,11.8)
 for(let j=0;j<7;j++)box(0x1b2535,s*9.29,4.1+j*.63,90,.02,.031,11.7)
 for(let i=0;i<4;i++){
 let x=s*(2.08+i*1.23)
 box(0x799f16,x,3.6,90.7,.98,2.52,.68,1)
 box(0x154aba,x,3.62,90.32,.81,2.48,.15)
 box(ink,x,4.65,90.21,.704,1.35,.105)
 mode=8;box(i%2?0x69bbef:0x58e4c4,x,4.99,90.147,.592,.922,.025)
 box(white,x,5.75,90.124,.45,.054,.012)
 for(let row=0;row<4;row++)box(0xd0ffff,x,5.17+row*.118,90.12,.42,.045,.02)
 box(0xffac20,x+.087,5.052,90.116,.245,.082,.021)
 mode=9;box(ink,x,4.474,90.145,.25,.071,.15)
 box(0xacd42a,x,4.384,90.122,.832,.067,.41)
 box(0x212c39,x+.12,4.712,90.086,.16,.19,.12)
 box(0x87ff9b,x+.12,4.79,90.016,.12,.08,.026)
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
box(0x232e41,0,6.63,103.62,5.9,.18,12.8)
box(0x151e2f,0,6.5,95.4,5.2,.98,.3)
for(let z=99;z<110;z+=2.1){mode=8;box(white,0,6.585,z,4.73,.062,.1);for(let s of [-1,1])box(s===1?red:gold,s*2.725,3.84,z,.042,.08,2)}
for(let i=0;i<10;i++){mode=9;box(0x37465b,0,8.29,84.6+i*1.41,19,.14,.27);mode=8;box(white,0,8.25,84.6+i*1.41,16,.049,.12)}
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
 const prevMode=mode;mode=11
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
box(0xe4f0ff,0,0,144,60,.045,28)
const ring=(x,z,r,c,y=.066,w=.087)=>{for(let i=0;i<56;i++){
 let pt=j=>[x+r*sin(T*j/56),y,z+r*cos(T*j/56)];beam(c,pt(i),pt(i+1),w,.015)}}
for(let s of [-1,1]){
 box(blue,s*9,.051,144,.29,.012,28)
 box(red,s*26,.051,144,.063,.012,25)
 for(let k of [-1,1]){
 ring(s*19.5,144+k*6.4,4.1,red)
 ball(red,s*19.5,.07,144+k*6.4,.19,.018,.19)
 ball(red,s*10.6,.07,144+k*6.4,.19,.018,.19)}
 for(let k of [-1,1])beam(red,[26*s,.06,144+k],[26*s,1.31,144+k],.082)
 beam(red,[s*26,1.31,143],[s*26,1.31,145],.086)
 for(let j=-5;j<=5;j++)beam(silver,[s*26,1.31,144+j*.2],[s*27,.07,144+j*.2],.03)
}
for(let s of [-1,1])box(red,0,.051,144+s*9.3,.164,.012,9.4)
ring(0,144,4.61,blue,.075,.16);ring(0,144,4.35,red)
crest(0,.097,144,3.96,true)
function oval(i,d,y){
 let a=i*T/160,co=cos(a),si=sin(a)
 return [(22*Math.sign(si)*Math.min(1,abs(si)*2.34)+(8+d)*si),y,144-(6*Math.sign(co)*Math.min(1,abs(co)*2.34)+(8+d+(co>.0&&d>=26.84&&y>=9.09&&abs(y-9.11)>.001?7.2*co**4:0))*co)]
}
function band(d,h,D,H,c,skip=false){
 for(let i=0;i<160;i++){let p=oval(i+.5,d,h)
 if(skip&&p[2]<144&&abs(p[0])<3.42)continue
 face(c,oval(i,d,h),oval(i+1,d,h),oval(i+1,D,H),oval(i,D,H))}
}
mode=9
band(0,0,0,1.07,0xfafaff);band(-.015,.05,-.015,.22,gold);band(0,1.07,0,1.16,red)
for(let i=0;i<160;i+=2){beam(silver,oval(i,0,1.14),oval(i,0,2.44),.045);beam(silver,oval(i,0,2.44),oval(i+2,0,2.44),.033)}
band(0,.05,2,.05,0x24303c)
group("Bowl")
function seat(p,dx,dz,col){
 let [x,y,z]=p
 let P=(u,h,d)=>[x+dx*u-dz*d,y+h,z+dz*u+dx*d]
 face(col,P(-.26,.39,-.18),P(.26,.39,-.18),P(.26,.39,.2),P(-.26,.39,.2))
 face(col,P(-.26,.33,.2),P(.26,.33,.2),P(.241,.87,.27),P(-.241,.87,.27))
 face(0x0d1523,P(-.25,.3,.2),P(.25,.3,.2),P(.25,.02,.2),P(-.25,.02,.2))
}
for(let upper of [false,true]){
 for(let j=0;j<(upper?19:15);j++){
 let d=upper?16+j*.59:2+j*.64,h=upper?3.6+(j+1)*.29:.12+j*.232,D=d+(upper?.59:.64)
 mode=9;band(d,h-.31,d,h,0x333949,upper);band(d,h,D,h,0x555f70,upper)
 mode=10
 for(let i=0;i<160;i++){
 let p=oval(i,d+.27,h),q=oval(i+1,d+.27,h),dx=q[0]-p[0],dz=q[2]-p[2],len=hypot(dx,dz),n=Math.max(1,Math.round(len/.62))
 for(let a=0;a<n;a++){
 let x=p[0]+dx*(a+.5)/n,z=p[2]+dz*(a+.5)/n
 if(z<144&&(upper?(abs(x)<3.05||abs(abs(x)-6.5)<1.9):abs(x)<2.06))continue
 if(i%20===10||i%20===11){if(a===0)beam(0xb6cbdd,oval(i,d+.08,h+.03),oval(i+1,d+.08,h+.03),.068);continue}
 seat([x,h,z],dx/len,dz/len,upper?pick([0x871f35,0x9d2439,0x73223b]):pick([0x1b5799,0x1c4d99,0x1467b6,0x1f55a4]))
 }
 }
 }
}
mode=9
band(11.6,3.6,16,3.6,0x505664)
band(27.2,9.1,28,21,0x141723);band(27.2,8.48,28,9.1,0x151723);box(0x303443,0,8.82,98.61,46,.234,8.24)
for(let h of [9.58,12.95,16.32]){
 mode=8;band(26.9,h,26.9,h+.64,h===12.95?red:0x243daa);band(26.88,h+.63,26.88,h+.7,gold)
 mode=9;band(26.9,h+.7,29,h+.7,0x242631)
 for(let i=0;i<160;i++){
 let p=oval(i,27.23,h+.9),q=oval(i+1,27.23,h+.9)
 if(i%4!==0)face(i%5===1?0x96734e:0x41404a,p,q,add(q,[0,1.72,0]),add(p,[0,1.72,0]))
 beam(ink,p,add(p,[0,2.4,0]),.21)
 }
}

// Accessible middle promenade, ice aisle and upper landings
mode=9
box(0x505664,0,3.39,115.9,24,.21,4.2,1)
for(let s of [-1,1]){
 bounds.push([s*11.5,0,115.9,.42,12,4.4,1])
 bounds.push([s*6.6,0,123,9.3,6.35,10.45,1])
 bounds.push([s*3.93,0,108.8,1.67,12,10.3,1])
 bounds.push([s*10.36,0,108.8,4,12,10.3,1])
 bounds.push([s*8.6,0,128.95,.35,5,2.4,1])
 for(let x of [4.78,8.22]){
 beam(steel,[s*x,4.65,113.95],[s*x,10.13,102.8],.066)
 for(let j=0;j<20;j+=2)box(silver,s*x,3.65+j*.29,113.71-j*.59,.06,1.12,.06)
 }
 beam(steel,[s*1.82,4.46,118],[s*1.82,1.06,127.6],.067)
 for(let i=0;i<15;i+=2)box(silver,s*1.82,.12+i*.232,127.28-i*.64,.059,1.1,.059)
}
for(let j=0;j<15;j++){
 let z=127.28-j*.64,y=.12+j*.232
 box(0x747c8a,0,0,z,3.9,y+.071,.642,1)
 mode=8;box(0xd0eeff,0,y+.073,z+.29,3.66,.018,.046);mode=9
}
bounds.push([0,0,130,17.4,3.25,.18,1])
for(let s of [-1,1]){
 for(let j=0;j<19;j++){
 let z=113.705-j*.59,y=3.6+(j+1)*.29
 box(0x747c8a,s*6.5,y-.56,z,3.47,.56,.594,1)
 mode=8;box(0xcdeaff,s*6.5,y+.015,z+.24,3.29,.018,.046);mode=9
 }
 box(0x45495a,s*6.5,8.79,102.21,3.47,.32,1.25,1)
 bounds.push([s*6.5,8.5,101.63,3.6,5,.24,1])
}
// Rigging, lighting and suspended screens
group("Scoreboard")
mode=9;
for(let i=0;i<160;i+=4){
 for(let h of [10.4,13.78,17.1]){
 let a=oval(i,27.01,h),b=oval(i+3,27.01,h)
 beam(0x101524,a,b,.21)
 for(let j=0;j<4;j++){
 let pos=oval(i+.28+j*.69,26.84,h+.36)
 beam(ink,pos,add(pos,[0,1.3,0]),.084)
 mode=8;box(0xffcd85,pos[0],h+1.52,pos[2],.32,.08,.28);mode=9
 }
 }
}
for(let s of [-1,1]){
 for(let j=0;j<2;j++){
 let x=s*(12+j*10)
 box(ink,x,3.54,172,3.81,2.1,1.56)
 mode=8;box(red,x,5.6,171.02,4.4,.61,.16);word("101",x,5.917,170.89,.38,white);mode=9
 }
 for(let i=0;i<4;i++){let x=s*(4+i*6.37)
 mode=8;box(i%2?red:blue,x,.43,157.836,5.7,.45,.078);word("DRAGONS",x,.645,157.739,.305,white);mode=9}
}
box(0x121621,0,20.5,144,103,.28,98)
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
