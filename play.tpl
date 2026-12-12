let X=0,Y=0,Z=-22,yaw=0,pitch=.045,heading=0,dist=3.35,phase=0,prev=-1,vy=0,ground=true,energy=1,climbing=false,opened=false,gate=0,drag=false,keys={},jump=false,tired=false,help=true
let ticket=0,scan=0,cash=1000,notice='',hold=0,roll=0,clock=0,fallPeak=0,drop=0
const atMachine=()=>Z>87.25&&Z<91.36&&abs(X)<6.65
const atReader=()=>abs(X)<1.9&&Z>92.4&&Z<96.5
const radius=(x,z)=>hypot(max(0,abs(x)-22),max(0,abs(z-144)-6))-8
const indoors=()=>ticket===2&&(Z>99||Y>8)&&Z<192&&abs(X)<64
const service=(x,z)=>abs(x-15.5)<1.51&&z>=116.9&&z<=127.66||abs(x-15.5)<6.01&&z>=105&&z<=117.05
const locker=()=>Y<2.2&&service(X,Z)
const bench=()=>ticket===2&&Y<2&&abs(abs(X)-3.18)<1.26&&abs(Z-128.42)<1.32
const panels=[-1,1].map(s=>({open:false,t:0,box:[s*3.18,0,128.42,2,2,.12,1]}))
const sideDoor=()=>panels[X>0?1:0]
const bays=[[1,-1],[1,1],[-1,1],[-1,-1]].map(([x,z])=>({x:x*(22+8*sin(7*PI/30)),z:144+z*(6+8*cos(7*PI/30)),t:0,open:false}))
// The shader and collision segments share each pivot and rotation.
const hinges=new Float32Array(32)
function leaf(o,s,t){
 let sx=Math.sign(o.x),sz=Math.sign(o.z-144),points=[]
 for(let j=2;j>=0;j--){
 let a=(7-sx*sz*s*j)*PI/30
 points.push([sx*(22+8*sin(a)),144+sz*(6+8*cos(a))])
 }
 let [x,z]=points[0],a=-s*1.36*t*t*(3-2*t),c=cos(a),b=sin(a)
 return {x,z,c,b,points:points.map(([u,v])=>[x+c*(u-x)-b*(v-z),z+b*(u-x)+c*(v-z)])}
}
function hitsLeaf(o,x,z,t,r=.38){
 if(hypot(o.x-x,o.z-z)>4)return false
 for(let s of [-1,1]){
 let p=leaf(o,s,t).points
 for(let j=0;j<2;j++){
 let [u,v]=p[j],dx=p[j+1][0]-u,dz=p[j+1][1]-v
 let q=clamp(((x-u)*dx+(z-v)*dz)/(dx*dx+dz*dz),0,1)
 if(hypot(x-u-q*dx,z-v-q*dz)<r)return true
 }
 }
 return false
}
const nearBay=()=>ticket===2&&Y<1.6&&bays.find(o=>hypot(o.x-X,o.z-Z)<2.57)
const openPanel=b=>b[6]>=20&&b[6]<24?true:panels.some(o=>o.box===b&&o.t>.93)
function tell(s){notice=s;hold=2.3}
let iceOpen=false,iceSlide=0
const iceDoor=[0,0,129.89,2,3,.14,1]
const nearIce=()=>ticket===2&&abs(Z-129.89)<2.35&&abs(X)<1.9
function action(){
 let gateBay=nearBay()
 if(gateBay){
 if(gateBay.open&&abs(radius(X,Z))<.7){tell('Отойди от ворот');return}
 gateBay.open=!gateBay.open;return
 }
 if(bench()&&(!nearIce()||abs(X)>2)){
 let o=sideDoor()
 if(abs(Z-128.42)<.4&&o.open)return
 o.open=!o.open;return
 }
 if(nearIce()){
 if(iceOpen&&abs(Z-129.89)<.56){tell('Отойди от калитки');return}
  iceOpen=!iceOpen;return
 }
 if(atMachine()){
 if(ticket===0){cash-=500;ticket=1;tell('Билет куплен   ·   Сектор 101   ·   −500 ₽')}
 else tell('Билет уже есть')
 }else if(atReader()){
 if(!ticket)tell('Сначала купи билет в синем автомате')
 else if(ticket===1){ticket=2;tell('Билет принят   ·   Проход открыт')}
 else tell('Проход открыт')
 }else if(near()&&(abs(Z-84)>.65||!opened))opened=!opened
}
let dxVisual=0,inspect=false
let cameraY=0,boom=3.35
function reset(k){inspect=false;for(let o of [...panels,...bays]){o.open=false;o.t=0}iceOpen=false;iceSlide=0;ticket=scan=hold=roll=fallPeak=0;cash=1000;vault=null;jump=false;X=k===2?-9:0;Z=k===2?13:k===3?80.6:-22;cameraY=Y=k===3?3.6:0;vy=yaw=heading=0;pitch=k===3?.18:.045;energy=1;ground=true;climbing=false;opened=false;gate=0;boom=dist=3.35;keys={}}
function near(){return abs(Z-84)<3.6&&abs(X)<2.9}
onkeydown=e=>{if(e.repeat)return;if(e.code==='F1'){e.preventDefault();el('info').classList.toggle('tutorial');return}if(e.code.startsWith('Key')&&e.code!=='KeyH')el('info').classList.remove('tutorial');keys[e.code]=1
if(e.code==='Digit4'){reset(3);ticket=2;scan=gate=1;opened=true;X=15.5;Z=114.3;Y=cameraY=.05;heading=yaw=PI;pitch=.03;el('info').classList.remove('tutorial')}
if(e.code==='KeyV'&&locker())inspect=!inspect
if(e.code==='KeyE')action()
if(e.code==='KeyH')document.body.classList.toggle('hide')
if(e.code==='Space'){e.preventDefault();jump=true}
if(['Digit1','Digit2','Digit3','KeyR'].includes(e.code))reset(+e.code.slice(-1))}
onkeyup=e=>keys[e.code]=0;onblur=()=>{keys={};drag=false}
canvas.onpointerdown=e=>{drag=true;canvas.setPointerCapture(e.pointerId)}
canvas.onpointerup=()=>drag=false;canvas.onpointermove=e=>{if(drag){yaw+=e.movementX*.005;pitch=clamp(pitch+e.movementY*.004,locker()?-1.48:-.29,1.08)}}
canvas.onwheel=e=>dist=clamp(dist+e.deltaY*.002,1.5,6)
const turn=[0,3.6,95.5,2.52,4.75,.22,1],door=[0,3.6,84,4,3.1,.3,1],colliders=scene.bounds.filter(b=>b[6]<900).concat([door,turn,iceDoor,...panels.map(o=>o.box)])
function inside(b,x,z,r=.29){return abs(x-b[0])<b[3]/2+r&&abs(z-b[2])<b[5]/2+r}
// Six paired stair openings. The corners follow the rink's circular ends.
function radialLane(x,z){
 if(z>158&&(abs(x-9)<.77||abs(x+11)<.77))return true
 if(abs(x)<22||abs(z-144)<6)return false
 let a=Math.atan2(abs(x)-22,abs(z-144)-6),mid=12
 return abs(a-mid*PI/30)<PI/30-.23/(8+radius(x,z))
}
function stairPath(x,z){
 if(abs(x)<17.5&&z>=69.75&&z<79.75)return [(z-69.75)/.5,.18,.18]
 if(ticket!==2||service(x,z)&&Y<2.5)return null
 let r=radius(x,z),lane=radialLane(x,z)
 if(r>=2.4&&r<11.6&&(lane||z<130&&abs(x)<1.75))return [(r-2.4)*15/9.2,.12,.232]
 if(r>=16&&r<27.21&&(lane||z<115&&abs(abs(x)-6.5)<1.48))return [(r-16)/.59,3.89,.29]
 return null
}
function floor(x,z,limit){
 let st=stairPath(x,z)
 if(st&&st[1]+Math.floor(st[0])*st[2]<=limit+.001)return st[1]+Math.floor(st[0])*st[2]
 let y=0
 if(ticket===2){
 let r=radius(x,z)
 if(limit>=9.11&&r>=27.18&&r<33)return 9.11
 if(limit>=3.6&&r>=11.56&&r<16.04)return 3.6
 if(limit<3&&service(x,z))return .05
 }
 for(let b of colliders){if((b===iceDoor&&iceSlide>.94)||(b===door&&gate>.65)||(b===turn&&scan>.92))continue
 let t=b[1]+b[4];if(t<=limit&&t>y&&inside(b,x,z))y=t}
 return y
}
let ledge=null,vault=null
function tick(dt){
 for(let o of bays){
 if(o.t>.87&&abs(radius(X,Z))<.66&&hypot(o.x-X,o.z-Z)<2.3)o.open=true
 let next=clamp(o.t+(o.open?1:-1)*dt*.83,0,1)
 if(Y>2.5||!hitsLeaf(o,X,Z,next))o.t=next
 }
 for(let o of panels)o.t=clamp(o.t+(o.open?2:-2)*dt,0,1)
 if(iceSlide>.94&&abs(Z-129.89)<.52&&abs(X)<1.3)iceOpen=true
 iceSlide=clamp(iceSlide+(iceOpen?1:-1)*dt*1.65,0,1)
 boom=min(dist,boom+dt*5);clock+=dt;hold-=dt;scan=clamp(scan+(ticket===2?1.52:-1.52)*dt,0,1)
 if(ground||vault||climbing)fallPeak=Y;else fallPeak=max(fallPeak,Y)
 roll=max(0,roll-dt)
 
 yaw+=((keys.ArrowRight||0)-(keys.ArrowLeft||0))*dt*2
 pitch=clamp(pitch+((keys.ArrowDown||0)-(keys.ArrowUp||0))*dt,locker()?-1.48:-.29,1.08)
 if(abs(Z-84)<.53&&abs(X)<2.23&&gate>.65)opened=true;gate=clamp(gate+dt*(opened?1.6:-1.6),0,1)
 let forward=(keys.KeyW||0)-(keys.KeyS||0),side=(keys.KeyD||0)-(keys.KeyA||0)
 let run=(keys.ShiftLeft||keys.ShiftRight)&&!tired,mag=hypot(forward,side),speed=mag?(run?9.12:4.288):0
 let dx=(sin(yaw)*forward+cos(yaw)*side)/max(1,mag),dz=(cos(yaw)*forward-sin(yaw)*side)/max(1,mag)
 if(roll){speed=2.66*sin(PI*roll/.9);dx=sin(heading);dz=cos(heading)}
 if(mag&&!climbing&&!roll){let a=Math.atan2(dx,dz)-heading;heading+=Math.atan2(sin(a),cos(a))*min(1,dt*15)}
 let beforeStair=stairPath(X,Z)
 if(beforeStair&&ground&&!roll)speed=min(speed,run?3.58:2.06)
 let wall=colliders.find(b=>b[6]===2&&inside(b,X+.58*sin(heading),Z+.58*cos(heading))&&b[1]+b[4]>Y+.32)
 let low=wall&&wall[1]+wall[4]-Y<=1.65001
 if(!roll&&!vault&&!climbing&&wall&&(keys.Space||jump)&&forward>0){
 if(low&&ground){
 let b=wall,alongZ=abs(Z-b[2])-b[5]/2>abs(X-b[0])-b[3]/2,s=Math.sign(alongZ?b[2]-Z:b[0]-X)
 let ux=alongZ?0:s,uz=alongZ?s:0,depth=alongZ?b[5]:b[3],top=b[1]+b[4]
 let gap=(alongZ?abs(b[2]-Z):abs(b[0]-X))-depth/2
 let step=depth<=1.26?depth+.54:min(.87,depth*.5)
 let x=X+ux*(gap+step),z=Z+uz*(gap+step)
 let y=depth<=1.26?floor(x,z,top):top
 if(gap>0&&sin(heading)*ux+cos(heading)*uz>.53&&y>=Y-.34&&!colliders.some(q=>q!==b&&inside(q,x,z)&&q[1]+q[4]>y+.1&&q[1]<y+1.62)){
 vault={a:X,b:Z,h:Y,x,z,y,top,gap,t:0,d:(run?.53:.69)+.15*(top-Y)+.11*(depth<=1.26),angle:Math.atan2(ux,uz)}
 ground=false;vy=0}
 }else if(!low&&!tired&&wall[4]>1.65){ledge=wall;climbing=true;vy=0}
 }
 if(vault){
 let o=vault,t=o.t=min(1,o.t+dt/o.d),h=t*t*(3-2*t)
 let k=clamp((t-.05)/.75,0,1),lift=k*k*(3-2*k)
 
 let touch=o.top-.35,high=o.top+.07
 let cubic=q=>{q=clamp(q,0,1);return q*q*(3-2*q)}
 let prog=cubic((t-.29)/.71),reach=(o.gap-.49)*cubic(t/.26)*(1-prog)
 X=o.a+(o.x-o.a)*prog+sin(o.angle)*reach;Z=o.b+(o.z-o.b)*prog+cos(o.angle)*reach
 Y=.07*Math.exp(-(((t-.446)/.085)**2))+o.h+(touch-o.h)*cubic(t/.32)+(high-touch)*cubic((t-.37)/.35)+(o.y-high)*cubic((t-.72)/.28)
 heading=o.angle;ground=false
 if(t>=1){X=o.x;Z=o.z;Y=o.y;vault=null;ground=true}
 }
 else if(climbing){
 let b=ledge,top=b[1]+b[4]
 if(!keys.Space||energy<=0){climbing=false;vy=0}
 else{
 let faceZ=(abs(Z-b[2])-b[5]/2)>(abs(X-b[0])-b[3]/2),s=Math.sign(faceZ?b[2]-Z:b[0]-X)
 heading=faceZ?(s>0?0:PI):s*PI/2
 if(faceZ)X=clamp(X+dt*side*1.6*s,b[0]-b[3]/2+.23,b[0]+b[3]/2-.23)
 else Z=clamp(Z-dt*side*1.6*s,b[2]-b[5]/2+.23,b[2]+b[5]/2-.23)
 if(faceZ)Z=b[2]-s*(b[5]/2+.38);else X=b[0]-s*(b[3]/2+.38);Y+=dt*forward*2.15;ground=false
 if(Y>=top){Y=top;X+=sin(heading)*1.23;Z+=cos(heading)*1.23;climbing=false;ground=true}
 else if(Y<=floor(X,Z,Y+.02)&&forward<0){Y=floor(X,Z,Y+.02);climbing=false;ground=true}
 }}
 else{
 if(jump&&ground&&!roll){vy=4.88;ground=false}
 function move(x,z){
 // Outside, only the glazed entrance crosses the shell. The door collider handles opening.
 if(ticket!==2&&z>95.34&&abs(x)<10&&Z<96)return
 if(!indoors()&&hypot(x/1.22,z-144)<58.25&&!(abs(x)<17.45&&z<101))return
 if(abs(z-84)<.5&&abs(x)<18.4&&abs(x)>1.65)return
 let r=radius(x,z),lane=radialLane(x,z)
 if(indoors()){
 if(Y<2.5&&bays.some(o=>hitsLeaf(o,x,z,o.t)))return
 let oldR=radius(X,Z)
 if(radialLane(X,Z)&&!lane&&(r>2.42&&r<11.6||r>16&&r<27.21))return
 if(r>2.4&&r<11.6&&Y<3.6&&!lane&&!(z<130&&abs(x)<17.1))return
 if(r>16&&r<27.21&&Y>3.65&&!lane&&!(z<115&&abs(x)<8.1))return
 if(Y>=8.94&&radius(X,Z)>26.9){
 if(r>32.2||r<27.19&&!lane&&!(z<116&&abs(abs(x)-6.5)<1.31))return
 }
 if(Y>=3.25&&Y<5.4&&radius(X,Z)>11.25&&radius(X,Z)<16.33){
 if(r<11.63&&!lane&&!(z<130&&abs(x)<1.68))return
 if(r>15.98&&!lane&&!(z<118&&(abs(x)<2.51||abs(abs(x)-6.5)<1.31)))return
 }
 if(Y<2.4&&z<127.35&&z>104&&abs(x-15.5)<7.1&&!service(x,z))return
 }
 if(ticket===2&&Y<6&&Z>96&&Z<100&&z>=100&&abs(x)>2.47)return
 for(let b of colliders){
 if((b===iceDoor&&iceSlide>.94)||(b===door&&gate>.65)||(b===turn&&scan>.92))continue
 if(openPanel(b))continue
 if(lane&&indoors()&&b[6]===3&&r>2.0)continue
 if(indoors()&&Y>=3.32&&r>=11.6&&(b[6]===3||b[1]<3.21)&&!(z<114&&abs(x)<3.2&&Y<6))continue
 if(inside(b,x,z)&&b[1]+b[4]>Y+(ground?.32:.03)&&b[1]<Y+1.6)return}
 X=x;Z=z
 }
 move(clamp(X+dx*dt*speed,-96,96),Z);move(X,clamp(Z+dz*dt*speed,-28,218))
 let y=floor(X,Z,Y+(ground?.32:.03));vy-=11*dt;Y+=vy*dt
 if(ground&&y<=Y&&Y-y<.33){Y=y;vy=0}
 let landed=!ground&&Y<=y&&vy<=0;ground=Y<=y&&vy<=0
 if(landed&&fallPeak-y>1.3&&vy< -4.98){roll=.9;drop=fallPeak-y}
 if(ground){Y=y;vy=0}
 }
 // Filter only camera elevation. Ground contact stays on the actual tread.
 let st=stairPath(X,Z),target=Y
 if(st&&ground)target=st[1]+(st[0]-.5)*st[2]
 cameraY+=(target-cameraY)*(1-Math.exp(-dt*(ground?16:23)))
 jump=false
 energy=clamp(energy+dt*(climbing?-.19:run&&mag?-.083:.16),0,1);if(energy<=0)tired=true;if(energy>.24)tired=false
 let advance=st&&beforeStair?st[0]-beforeStair[0]:0
 let stairs=ground&&mag&&st&&abs(advance)>.0001
 let uphill=advance>0
 let state=roll?6:vault?5:climbing?4:!ground?3:!mag?0:stairs?(uphill?7:8):run?2:1
 dxVisual+=(Number(!!stairs)-dxVisual)*min(1,dt*19)
 if(state!==prev){phase=0;prev=state}
 phase+=dt*[.416,1.78,2.62,1.23,mag?1.46:0,1,1,run?3.15:2.26,run?3.15:2.26][state];phase=state===3?min(.999,phase):phase%1
 if(state>=7)phase=((uphill?st[0]:-st[0])*.5+2.25)%1
 if(phase<0)phase+=1
 if(vault)phase=min(.999,vault.t)
 if(roll)phase=min(.999,1-roll/.9)
 let f=[0,73,104,125,150,183,206,234,259][state]+[72,30,20,24,32,22,27,24,24][state]*phase,k=Math.floor(f),a=f-k
 for(let j=0;j<276;j++)mix[j]+=((1-a)*frames[k*276+j]+a*frames[(k+1)*276+j]-mix[j])*(vault||roll?1:min(1,dt*22))
 el('ask').textContent=roll?'':nearBay()?(nearBay().open?'E   Закрыть ворота':'E   Открыть ворота для заливочной машины'):bench()?('E   '+(sideDoor().open?'Закрыть':'Открыть')+' · '+(X>0?'Хозяева':'Гости')):nearIce()?(iceOpen?'E   Закрыть калитку':'E   Открыть калитку на лёд'):atMachine()&&!ticket?'E   Купить билет   ·   500 ₽':atReader()&&ticket!==2?'E   Приложить билет':near()?(opened?'E   Закрыть двери':'E   Открыть двери'):climbing?'WASD   Перемещение   ·   Отпусти пробел для спуска':vault?'':low?'W + Пробел   Перемахнуть':wall?'W + Пробел   Взобраться':X<-5&&Z>11&&Z<35?'Оранжевая кромка   ·   Удерживай W + Пробел':''
 el('msg').style.top=indoors()?'auto':'6%';el('msg').style.bottom=indoors()?'2%':'auto'
 el('msg').textContent=hold>0?notice:locker()?'V   Сменить вид     ·     H   Интерфейс':Y<1&&Z>126&&Z<129&&X>7&&X<20?'Раздевалка Dragons   ·   За скамейкой хозяев':Y<1&&abs(X+15.5)<1.9&&abs(Z-127)<2?'Гостевая раздевалка   ·   Закрыто':Z>84&&Z<95.4&&abs(X)<10?(ticket===0?'Билетные автоматы   ·   Баланс '+cash+' ₽':ticket===1?'Сектор 101   ·   Приложи билет у турникета':''):indoors()&&Z<113&&Y<5?'Сектор 101   ·   Shanghai Dragons':indoors()&&Z>113&&Z<118&&Y<4?'↓   К борту по центру    ·    ↑   На ярус по краям':Y>8.3&&Z<103?'Верхняя площадка   ·   Сектор 101':'';el('st').style.width=100*energy+'%'
 el('area').textContent=locker()?(Z<117?'Раздевалка':'Тоннель игроков'):indoors()&&Y<1&&abs(X)>2&&abs(X)<14&&Z>128.4&&Z<130?(X>0?'Хозяева':'Гости'):indoors()?(Y>5?'Верхняя трибуна':hypot(max(0,abs(X)-22),max(0,abs(Z-144)-6))<8?'На льду':Y<.1?'Галерея у льда':Z>118?'Нижняя трибуна':'Сектор 101'):Z>84&&Z<100&&abs(X)<10?'Вестибюль':X<-5&&Z>11&&Z<36?'Парк движения':Z>55?'СКА Арена':X>15?'Стадион':'Южная аллея'
}
setTimeout(()=>el('info').classList.remove('tutorial'),7500)
let map=el('map').getContext('2d')
function hud(){
 let m=map;m.fillStyle='#849454';m.fillRect(0,0,320,320);m.save();m.translate(160,160);m.rotate(-yaw);m.scale(1.26,-1.26);m.translate(-X,-Z)
 function rect(c,x,z,w,d){m.fillStyle=c;m.fillRect(x-w/2,z-d/2,w,d)}
 rect('#dcd6c7',0,0,13,115);rect('#dcd6c7',0,120,205,160);rect('#dcd6c7',0,12,100,5)
 rect('#c47556',52,1,69,67);rect('#62975f',52,1,62,58)
 rect('#c8c0ab',-33,14,7,80);rect('#ece8da',52,1,1,52);
 m.strokeStyle='#e2e4d6';m.lineWidth=.85;m.strokeRect(24,-25,56,52);m.beginPath();m.arc(52,1,7,0,PI*2);m.stroke()
 for(let b of scene.bounds)if(b[3]<.38&&b[4]>2.5&&b[5]<1){m.fillStyle='#496439';m.beginPath();m.arc(b[0],b[2],2.3,0,PI*2);m.fill()}
 for(let b of boundsForMap)rect('#b68050',b[0],b[2],b[3],b[5])
 for(let [r,c] of [[76,'#657787'],[71,'#eeeeea'],[51,'#a4b9c9'],[44,'#cbd6da']]){m.fillStyle=c;m.beginPath();m.arc(0,144,r,0,2*PI);m.fill()}
 rect('#ffa329',0,81,5,5)
 if(indoors()||Z>83&&Z<100&&abs(X)<10){
 m.restore();m.save();m.fillStyle='#192137';m.fillRect(0,0,320,320);m.translate(160,160);m.rotate(-yaw);m.scale(4,-4);m.translate(-X,-Z)
 for(let [d,c] of [[32.7,'#a8b6c8'],[27.2,'#913c51'],[16,'#a8b6c8'],[11.6,'#2458ac'],[2.4,'#526377']]){
 m.beginPath();m.roundRect(-30-d,130-d,60+2*d,28+2*d,8+d);m.fillStyle=c;m.fill()
 }
 if(Y<2){rect('#f9ad55',15.5,111,12,12);rect('#f9ad55',15.5,122,3,11);rect('#387ed4',-8,129,12,1.6);rect('#e34440',8,129,12,1.6)}
 rect('#516779',0,144,65,33);rect('#e3f2ff',0,144,60,28);rect('#d14046',0,144,.4,28)
 rect(iceOpen?'#22caad':'#ff7935',0,130,3,1);rect('#b9a593',0,100,6,36);rect('#b9a593',0,115.9,22,4);rect('#98acbf',0,123,3.6,10)
 for(let s of [-1,1]){rect('#e8cd90',s*6.5,108,3.3,12);rect('#22caad',s*3.7,90,4,1)}
 rect(ticket===2?'#4ef5ab':'#ff7935',0,95.5,6,.86)
 }
 m.restore();m.save();m.translate(160,160);m.rotate(heading-yaw);m.beginPath();m.moveTo(0,-18);m.lineTo(13,13);m.lineTo(0,8);m.lineTo(-13,13);m.closePath();m.strokeStyle='#25394c';m.lineWidth=5;m.stroke();m.fillStyle='#fff';m.fill();m.restore()
}
const boundsForMap=scene.bounds.filter(b=>b[6]===2)
function renderHeight(){
 let st=stairPath(X,Z)
 if(!st||!ground)return Y
 let offset=(st[0]%1-.5)*st[2]
 return Y+offset*clamp(hypot(dxVisual,0),0,1)
}
// Solid envelope of the four recessed shutter portals, including trim.
function portalBlocksCamera(x,y,z){
 const dx=abs(x)-22,dz=abs(z-144)-6
 if(dx<0||dz<0||y>3.56)return false
 const r=hypot(dx,dz)
 return r>=10.08&&r<=19.24&&abs(Math.atan2(dx,dz)-7*PI/30)<=PI/15+.22/r
}
function draw(){heroPass();
 let r=min(devicePixelRatio,1.5,1750/innerWidth),w=Math.floor(innerWidth*r),h=Math.floor(innerHeight*r)
 if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
 g.viewport(0,0,w,h);g.clear(g.DEPTH_BUFFER_BIT)
 let front=[sin(yaw)*cos(pitch),-sin(pitch),cos(yaw)*cos(pitch)],right=[cos(yaw),0,-sin(yaw)],up=[sin(yaw)*sin(pitch),cos(pitch),cos(yaw)*sin(pitch)]
 let closeView=inspect&&locker();let stadium=indoors(),focus=closeView?1.52:locker()?1.28:1.48+(stadium?.2*clamp((Z-106)/8,0,1):0)
 let eye=[X,cameraY+focus,Z]
 function blocked(u,h,v){
 if(stadium&&portalBlocksCamera(u,h,v))return true
 if(stadium&&h<2.58&&bays.some(o=>hitsLeaf(o,u,v,o.t,.145)))return true
 if(stadium&&!locker()&&!(Y<2&&service(u,v))){
 let r=hypot(max(0,abs(u)-22),max(0,abs(v-144)-6))-8
 let tunnel=v<114&&abs(u)<3&&h<6.63
 let level=r<2.4?.05:r<11.6?.12+Math.floor((r-2.4)*15/9.2)*.232:r<16?3.6:r<27.21?3.89+Math.floor((r-16)/.59)*.29:9.11
 let aisle=radialLane(u,v)||v<144&&(r<11.6?abs(u)<1.78:abs(abs(u)-6.5)<1.66)
 if(!tunnel&&(r>=32.2||abs(r)<.14&&h<2.55&&!bays.some(o=>hypot(o.x-u,o.z-v)<1.57)&&!(iceSlide>.94&&abs(u)<.9&&v<144)||h<level+(!aisle&&(r>=2.4&&r<11.6||r>=16&&r<27.21)?1.01:.16)))return true
 }
 return colliders.some(b=>b[6]!==3&&!openPanel(b)&&!(b===iceDoor&&iceSlide>.94)&&!(b===door&&gate>.65)&&!(b===turn&&scan>.92)&&h>b[1]-.12&&h<b[1]+b[4]+.12&&inside(b,u,v,.13))
 }
 if(!closeView){
 // Never start the camera at the target. Orbit up if an obstacle
 // leaves less than a shoulder's clearance behind the player.
 const base=renderHeight(),safe=1.03
 let reach=0
 for(let t=.06;t<=max(boom,safe)+.001;t+=.04){
 let e=[X-front[0]*t,cameraY+focus-front[1]*t,Z-front[2]*t]
 if(blocked(...e))break
 reach=t;eye=e
 }
 if(reach<safe||hypot(eye[0]-X,eye[2]-Z,eye[1]-clamp(eye[1],base,base+1.77))<.58){
 let angle=max(pitch,Math.acos(min(1,reach/safe)))
 for(;angle<PI/2;angle+=.055){
 let d=safe*cos(angle)
 let e=[X-sin(yaw)*d,base+1.46+safe*sin(angle),Z-cos(yaw)*d]
 if(blocked(...e))continue
 // Check the whole alternative sightline, including the lintel.
 let clear=true
 for(let f=.05;f<1;f+=.05){
 if(blocked(X+(e[0]-X)*f,base+1.46+safe*sin(angle)*f,Z+(e[2]-Z)*f)){clear=false;break}
 }
 if(clear)break
 }
 angle=min(PI/2,angle)
 front=[sin(yaw)*cos(angle),-sin(angle),cos(yaw)*cos(angle)]
 up=[sin(yaw)*sin(angle),cos(angle),cos(yaw)*sin(angle)]
 eye=[X-front[0]*safe,base+1.46-front[1]*safe,Z-front[2]*safe]
 }
 boom=max(safe,min(boom,reach+.05))
 }
 for(let p of [sky,main]){
 g.useProgram(p);g.uniform3fv(loc('front',p),front);g.uniform3fv(loc('rightV',p),right);g.uniform3fv(loc('upV',p),up);let lens=locker()?(closeView?1.45:1.55):1.98;g.uniform2f(loc('scale',p),lens*h/w,lens)
 if(p===sky){g.disable(g.DEPTH_TEST);g.bindVertexArray(null);g.drawArrays(g.TRIANGLES,0,3);g.enable(g.DEPTH_TEST)}
 }
 g.uniform3fv(loc('eye'),eye);g.uniform3f(loc('player'),X,renderHeight(),Z);g.uniform1f(loc('head'),heading);g.uniform1f(loc('gate'),gate);g.uniform1f(loc('clock'),clock);g.uniform1f(loc('scan'),scan);g.uniform1f(loc('iceSlide'),iceSlide);g.uniform1f(loc('home'),panels[1].t);g.uniform1f(loc('away'),panels[0].t);for(let j=0;j<8;j++){
 let o=bays[j%4],{x,z,c,b}=leaf(o,j<4?-1:1,o.t)
 hinges.set([x,z,c,b],j*4)
 }
 g.uniform4fv(loc('hinges[0]'),hinges)
 g.uniform1i(loc('pass'),0);g.bindVertexArray(land);if(indoors()&&(Z>106||Y>7)&&!(Z<125&&front[2]<0&&Y<7&&abs(X)<4)){g.drawElements(g.TRIANGLES,insideEnd-insideStart,g.UNSIGNED_INT,insideStart*4);g.drawElements(g.TRIANGLES,scene.idx.length-scene.doorStart,g.UNSIGNED_INT,scene.doorStart*4)}
 else if(Z<72){g.drawElements(g.TRIANGLES,insideStart,g.UNSIGNED_INT,0);g.drawElements(g.TRIANGLES,scene.idx.length-insideEnd,g.UNSIGNED_INT,insideEnd*4)}
 else g.drawElements(g.TRIANGLES,scene.idx.length,g.UNSIGNED_INT,0)
 g.uniform4fv(loc('bones[0]'),mix);g.uniform1i(loc('pass'),1);g.bindVertexArray(man);if(!closeView)g.drawElements(g.TRIANGLES,ni,g.UNSIGNED_INT,0);hud()
}
if(location.hash==='#gates'){
 reset(3);ticket=2;scan=1;Y=cameraY=.05
 X=22+5.8*sin(7*PI/30);Z=138-5.8*cos(7*PI/30)
 heading=yaw=PI-7*PI/30;pitch=.1
 el('info').classList.remove('tutorial')
}
if(location.hash==='#locker')onkeydown({code:'Digit4'})
let stamp=performance.now()
function loop(now){let dt=min(.12,(now-stamp)*.001);stamp=now;while(dt>0){tick(min(.016,dt));dt-=.016}draw();requestAnimationFrame(loop)}
requestAnimationFrame(loop)
</script></html>
