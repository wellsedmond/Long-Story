let X=0,Y=0,Z=-22,yaw=0,pitch=.045,heading=0,dist=3.35,phase=0,prev=-1,vy=0,ground=true,energy=1,climbing=false,opened=false,gate=0,drag=false,keys={},jump=false,tired=false,help=true
let ticket=0,scan=0,cash=1000,notice='',hold=0,roll=0,clock=0,fallPeak=0,drop=0
const atMachine=()=>Z>87.25&&Z<91.36&&abs(X)<6.65
const atReader=()=>abs(X)<1.9&&Z>92.4&&Z<96.5
const indoors=()=>ticket===2&&Z>99&&Z<131&&abs(X)<13
function tell(s){notice=s;hold=2.3}
function action(){
 if(atMachine()){
 if(ticket===0){cash-=500;ticket=1;tell('Билет куплен   ·   Сектор 101   ·   −500 ₽')}
 else tell('Билет уже есть')
 }else if(atReader()){
 if(!ticket)tell('Сначала купи билет в синем автомате')
 else if(ticket===1){ticket=2;tell('Билет принят   ·   Проход открыт')}
 else tell('Проход открыт')
 }else if(near()&&(abs(Z-84)>.65||!opened))opened=!opened
}
function reset(k){ticket=scan=hold=roll=fallPeak=0;cash=1000;vault=null;jump=false;X=k===2?-9:0;Z=k===2?13:k===3?80.6:-22;Y=k===3?3.6:0;vy=yaw=heading=0;pitch=k===3?.18:.045;energy=1;ground=true;climbing=false;opened=false;gate=0;dist=3.35;keys={}}
function near(){return abs(Z-84)<3.6&&abs(X)<2.9}
onkeydown=e=>{if(e.repeat)return;if(e.code==='F1'){e.preventDefault();el('info').classList.toggle('tutorial');return}if(e.code.startsWith('Key')&&e.code!=='KeyH')el('info').classList.remove('tutorial');keys[e.code]=1
if(e.code==='KeyE')action()
if(e.code==='KeyH')document.body.classList.toggle('hide')
if(e.code==='Space'){e.preventDefault();jump=true}
if(['Digit1','Digit2','Digit3','KeyR'].includes(e.code))reset(+e.code.slice(-1))}
onkeyup=e=>keys[e.code]=0;onblur=()=>{keys={};drag=false}
canvas.onpointerdown=e=>{drag=true;canvas.setPointerCapture(e.pointerId)}
canvas.onpointerup=()=>drag=false;canvas.onpointermove=e=>{if(drag){yaw+=e.movementX*.005;pitch=clamp(pitch+e.movementY*.004,-.29,1.08)}}
canvas.onwheel=e=>dist=clamp(dist+e.deltaY*.002,1.5,6)
const turn=[0,3.6,95.5,2.52,4.75,.22,1],door=[0,3.6,84,4,3.1,.3,1],colliders=scene.bounds.concat([door,turn])
function inside(b,x,z,r=.29){return abs(x-b[0])<b[3]/2+r&&abs(z-b[2])<b[5]/2+r}
function floor(x,z,limit){
 let y=0
 for(let b of colliders){if((b===door&&gate>.65)||(b===turn&&scan>.92))continue
 let t=b[1]+b[4];if(t<=limit&&t>y&&inside(b,x,z))y=t}
 return y
}
let ledge=null,vault=null
function tick(dt){
 clock+=dt;hold-=dt;scan=clamp(scan+(ticket===2?1.52:-1.52)*dt,0,1)
 if(ground||vault||climbing)fallPeak=Y;else fallPeak=max(fallPeak,Y)
 roll=max(0,roll-dt)
 
 yaw+=((keys.ArrowRight||0)-(keys.ArrowLeft||0))*dt*2
 pitch=clamp(pitch+((keys.ArrowDown||0)-(keys.ArrowUp||0))*dt,-.29,1.08)
 if(abs(Z-84)<.53&&abs(X)<2.23&&gate>.65)opened=true;gate=clamp(gate+dt*(opened?1.6:-1.6),0,1)
 let forward=(keys.KeyW||0)-(keys.KeyS||0),side=(keys.KeyD||0)-(keys.KeyA||0)
 let run=(keys.ShiftLeft||keys.ShiftRight)&&!tired,mag=hypot(forward,side),speed=mag?(run?5.7:2.68):0
 let dx=(sin(yaw)*forward+cos(yaw)*side)/max(1,mag),dz=(cos(yaw)*forward-sin(yaw)*side)/max(1,mag)
 if(roll){speed=2.66*sin(PI*roll/.9);dx=sin(heading);dz=cos(heading)}
 if(mag&&!climbing&&!roll){let a=Math.atan2(dx,dz)-heading;heading+=Math.atan2(sin(a),cos(a))*min(1,dt*15)}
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
 if(abs(x)<13&&z>95.34&&z<131&&ticket!==2)return
 if(ticket===2&&Z>=96&&Z<114&&abs(X)<3&&z>=99&&z<114&&abs(x)>2.47)return
 if(ticket===2&&Z>99&&Z<131&&abs(X)<12&&(abs(x)>11.28||z>129.65))return
 
 for(let b of colliders){
 if((b===door&&gate>.65)||(b===turn&&scan>.92))continue
 if(inside(b,x,z)&&b[1]+b[4]>Y+(ground?.32:.03)&&b[1]<Y+1.6)return}
 X=x;Z=z
 }
 move(clamp(X+dx*dt*speed,-96,96),Z);move(X,clamp(Z+dz*dt*speed,-28,218))
 let y=floor(X,Z,Y+(ground?.32:.03));vy-=11*dt;Y+=vy*dt
 let landed=!ground&&Y<=y&&vy<=0;ground=Y<=y&&vy<=0
 if(landed&&fallPeak-y>1.3&&vy< -4.98){roll=.9;drop=fallPeak-y}
 if(ground){Y=y;vy=0}
 }
 jump=false
 energy=clamp(energy+dt*(climbing?-.19:run&&mag?-.083:.16),0,1);if(energy<=0)tired=true;if(energy>.24)tired=false
 let state=roll?6:vault?5:climbing?4:!ground?3:!mag?0:run?2:1
 if(state!==prev){phase=0;prev=state}
 phase+=dt*[.416,1.26,1.9,1.23,mag?1.46:0,1,1][state];phase=state===3?min(.999,phase):phase%1
 if(vault)phase=min(.999,vault.t)
 if(roll)phase=min(.999,1-roll/.9)
 let f=[0,73,104,125,150,183,206][state]+[72,30,20,24,32,22,27][state]*phase,k=Math.floor(f),a=f-k
 for(let j=0;j<276;j++)mix[j]+=((1-a)*frames[k*276+j]+a*frames[(k+1)*276+j]-mix[j])*(vault||roll?1:min(1,dt*22))
 el('ask').textContent=roll?'':atMachine()&&!ticket?'E   Купить билет   ·   500 ₽':atReader()&&ticket!==2?'E   Приложить билет':near()?(opened?'E   Закрыть двери':'E   Открыть двери'):climbing?'WASD   Перемещение   ·   Отпусти пробел для спуска':vault?'':low?'W + Пробел   Перемахнуть':wall?'W + Пробел   Взобраться':X<-5&&Z>11&&Z<35?'Оранжевая кромка   ·   Удерживай W + Пробел':''
 el('msg').style.top=indoors()?'auto':'6%';el('msg').style.bottom=indoors()?'2%':'auto'
 el('msg').textContent=hold>0?notice:Z>84&&Z<95.4&&abs(X)<10?(ticket===0?'Билетные автоматы   ·   Баланс '+cash+' ₽':ticket===1?'Сектор 101   ·   Приложи билет у турникета':''):indoors()&&Z<113&&Y<5?'Сектор 101   ·   Shanghai Dragons':indoors()&&Z>113&&Z<118&&Y<4?'↓   К борту по центру    ·    ↑   На ярус по краям':Y>8.3&&X< -16?'Верхняя площадка   ·   Маршрут пройден':'';el('st').style.width=100*energy+'%'
 el('area').textContent=indoors()?(Y>5?'Верхняя трибуна':Z>127?'У льда':Z>118?'Нижняя трибуна':'Сектор 101'):Z>84&&Z<100&&abs(X)<10?'Вестибюль':X<-5&&Z>11&&Z<36?'Парк движения':Z>55?'СКА Арена':X>15?'Стадион':'Южная аллея'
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
 rect('#933746',0,144,106,81);rect('#283346',0,144,85,58);rect('#2458ac',0,144,79,51);rect('#e3f2ff',0,144,60,28);rect('#d14046',0,144,.4,28)
 rect('#b9a593',0,100,6,36);rect('#b9a593',0,115.9,22,4);rect('#98acbf',0,123,3.6,10)
 for(let s of [-1,1]){rect('#e8cd90',s*6.5,108,3.3,12);rect('#22caad',s*3.7,90,4,1)}
 rect(ticket===2?'#4ef5ab':'#ff7935',0,95.5,6,.86)
 }
 m.restore();m.save();m.translate(160,160);m.rotate(heading-yaw);m.beginPath();m.moveTo(0,-18);m.lineTo(13,13);m.lineTo(0,8);m.lineTo(-13,13);m.closePath();m.strokeStyle='#25394c';m.lineWidth=5;m.stroke();m.fillStyle='#fff';m.fill();m.restore()
}
const boundsForMap=scene.bounds.filter(b=>b[6]===2)
function draw(){heroPass();
 let r=min(devicePixelRatio,1.5,1750/innerWidth),w=Math.floor(innerWidth*r),h=Math.floor(innerHeight*r)
 if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
 g.viewport(0,0,w,h);g.clear(g.DEPTH_BUFFER_BIT)
 let front=[sin(yaw)*cos(pitch),-sin(pitch),cos(yaw)*cos(pitch)],right=[cos(yaw),0,-sin(yaw)],up=[sin(yaw)*sin(pitch),cos(pitch),cos(yaw)*sin(pitch)]
 let stadium=indoors()&&(Z>113||Y>4.1);let reach=stadium?dist+1.06:dist;let focus=stadium?1.83:1.48;let eye=[X,Y+focus,Z]
 for(let t=.18;t<=reach;t+=.065){
 let e=[X-front[0]*t,Y+focus-front[1]*t,Z-front[2]*t]
 if(!stadium&&colliders.some(b=>!(b===door&&gate>.65)&&b!==turn&&e[1]>b[1]&&e[1]<b[1]+b[4]&&inside(b,e[0],e[2],.1)))break;eye=e
 }
 for(let p of [sky,main]){
 g.useProgram(p);g.uniform3fv(loc('front',p),front);g.uniform3fv(loc('rightV',p),right);g.uniform3fv(loc('upV',p),up);g.uniform2f(loc('scale',p),1.98*h/w,1.98)
 if(p===sky){g.disable(g.DEPTH_TEST);g.bindVertexArray(null);g.drawArrays(g.TRIANGLES,0,3);g.enable(g.DEPTH_TEST)}
 }
 g.uniform3fv(loc('eye'),eye);g.uniform3f(loc('player'),X,Y,Z);g.uniform1f(loc('head'),heading);g.uniform1f(loc('gate'),gate);g.uniform1f(loc('clock'),clock);g.uniform1f(loc('scan'),scan)
 g.uniform1i(loc('pass'),0);g.bindVertexArray(land);if(indoors()&&Z>106){g.drawElements(g.TRIANGLES,insideEnd-insideStart,g.UNSIGNED_INT,insideStart*4)}
 else if(Z<72){g.drawElements(g.TRIANGLES,insideStart,g.UNSIGNED_INT,0);g.drawElements(g.TRIANGLES,scene.idx.length-insideEnd,g.UNSIGNED_INT,insideEnd*4)}
 else g.drawElements(g.TRIANGLES,scene.idx.length,g.UNSIGNED_INT,0)
 g.uniform4fv(loc('bones[0]'),mix);g.uniform1i(loc('pass'),1);g.bindVertexArray(man);g.drawElements(g.TRIANGLES,ni,g.UNSIGNED_INT,0);hud()
}
let stamp=performance.now()
function loop(now){let dt=min(.12,(now-stamp)*.001);stamp=now;while(dt>0){tick(min(.016,dt));dt-=.016}draw();requestAnimationFrame(loop)}
requestAnimationFrame(loop)
</script></html>
