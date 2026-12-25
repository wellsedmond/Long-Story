const qualityNames=['Низкие','Средние','Высокие','Ультра']
const shadowSize=()=>[1024,1536,2560,4096][quality]
const actorSize=()=>[256,384,512,768][quality]
const fb=g.createFramebuffer(),heroFb=g.createFramebuffer()
let tex,actorTex
function createDepthMap(unit,size,buffer){
 const texture=g.createTexture()
 g.activeTexture(g.TEXTURE0+unit)
 g.bindTexture(g.TEXTURE_2D,texture)
 g.texStorage2D(g.TEXTURE_2D,1,g.DEPTH_COMPONENT24,size,size)
 for(const t of [g.TEXTURE_MIN_FILTER,g.TEXTURE_MAG_FILTER])g.texParameteri(g.TEXTURE_2D,t,g.NEAREST)
 g.bindFramebuffer(g.FRAMEBUFFER,buffer)
 g.framebufferTexture2D(g.FRAMEBUFFER,g.DEPTH_ATTACHMENT,g.TEXTURE_2D,texture,0)
 g.drawBuffers([g.NONE]);g.readBuffer(g.NONE)
 if(g.checkFramebufferStatus(g.FRAMEBUFFER)!==g.FRAMEBUFFER_COMPLETE)throw Error('Shadow framebuffer')
 return texture
}
function configureShadows(){
 if(tex){g.deleteTexture(tex);g.deleteTexture(actorTex)}
 g.enable(g.DEPTH_TEST)
 tex=createDepthMap(0,shadowSize(),fb)
 g.useProgram(depth)
 g.viewport(0,0,shadowSize(),shadowSize())
 g.clear(g.DEPTH_BUFFER_BIT)
 g.uniform1i(loc('pass',depth),2)
 g.bindVertexArray(land)
 g.drawElements(g.TRIANGLES,insideStart,g.UNSIGNED_INT,0)
 actorTex=createDepthMap(1,actorSize(),heroFb)
 g.useProgram(main)
 g.bindFramebuffer(g.FRAMEBUFFER,null)
 g.uniform1i(loc('actorDepth'),1)
 g.uniform1i(loc('qualityLevel'),quality)
}
configureShadows()
function openSettings(show){
 if(show&&(interaction||wheelOpen||mascotLocks()||orderMenu))return
 settingsOpen=show
 keys={};drag=false;jump=false
 const panel=el('settings')
 panel.hidden=!show
 for(const [i,button] of [...panel.querySelectorAll('button[data-level]')].entries())button.setAttribute('aria-pressed',String(i===quality))
 if(show)panel.querySelector('[aria-pressed=true]').focus()
 else el('world').focus()
}
function applyQuality(i){
 if(i!==quality){
  const reload=(i<2)!==(quality<2)
  quality=i
  try{localStorage.setItem('long.visual.quality',String(i))}catch{}
  configureShadows()
  if(reload){
   surfaceReady=loadMaterials()
   if(longImage.naturalWidth)longImage.onload()
   if(kitImage.naturalWidth)kitImage.onload()
  }
  tell('Графика · '+qualityNames[i])
 }
 openSettings(false)
}
for(const [i,name] of qualityNames.entries()){
 const button=document.createElement('button')
 button.dataset.level=i;button.textContent=name;button.onclick=()=>applyQuality(i)
 el('presets').append(button)
}
el('settingsClose').onclick=()=>openSettings(false)
el('map').onclick=()=>openSettings(true)
