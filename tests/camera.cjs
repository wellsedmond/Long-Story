const assert = require('node:assert/strict')
const source = require('node:fs').readFileSync(__dirname+'/../play.tpl','utf8')
const max=Math.max, clamp=(v,a,b)=>Math.min(b,max(a,v))
let hallBoom=3.35,lastCameraTime=-1
const camera=eval('('+source.slice(source.indexOf('function foyerCamera('),source.indexOf('function draw(){',source.indexOf('function foyerCamera(')))+')')
for(const fps of [30,60,120]){
 hallBoom=3.35;lastCameraTime=-1
 for(let i=0;i<=fps*4;i++){
  const t=i/fps, wall=4-2.6*Math.min(1,t)
  const previous=hallBoom
  const [x]=camera([0,0,0],[-1,0,0],u=>t<2&&u>=wall,3.35,t)
  if(t<2)assert(x<wall&&x<=previous)
  else assert(x>=previous&&x<=3.35)
  assert(Math.abs(previous-x)<.4)
 }
 assert(hallBoom>3.34)
}
console.log('Camera clearance and recovery OK')
