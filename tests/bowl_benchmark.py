"""Run with the URL of a locally served standalone build.
Synchronize each frame with a pixel readback. MiB estimates include live
buffers, texStorage and uncompressed RGBA + mips, excluding driver overhead,
backbuffers, MSAA, CPU copies and browser compositor allocations.
"""
from playwright.sync_api import sync_playwright
import sys
url=sys.argv[1]
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path='/usr/bin/chromium', args=['--enable-unsafe-swiftshader'])
 p=b.new_page(viewport={'width':480,'height':270})
 p.on('pageerror',lambda e: print(e,flush=True))
 p.on('console',lambda e: print(e.text[:400],flush=True) if e.type=='error' else None)
 p.add_init_script('''window.requestAnimationFrame=fn=>window.frame=fn;
 let seed=217; Math.random=()=>(seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296;
 const gl=WebGL2RenderingContext.prototype,mem=new Map()
 for(const method of ['texImage2D','texStorage2D','texStorage3D','generateMipmap','bufferData','deleteTexture']){
  let fn=gl[method]
  gl[method]=function(...a){
   const tex=this.getParameter(this.TEXTURE_BINDING_2D)
   if(method=='bufferData')mem.set(this.getParameter(a[0]==this.ARRAY_BUFFER?this.ARRAY_BUFFER_BINDING:this.ELEMENT_ARRAY_BUFFER_BINDING),a[1].byteLength||a[1])
   if(method=='texStorage2D')mem.set(tex,a[3]*a[4]*4)
   if(method=='texImage2D')mem.set(tex,4*(a.length==6?a[5].width*a[5].height:a[3]*a[4]))
   if(method=='texStorage3D')mem.set(this.getParameter(this.TEXTURE_BINDING_2D_ARRAY),a[3]*a[4]*a[5]*4*4/3)
   if(method=='generateMipmap'&&a[0]==this.TEXTURE_2D)mem.set(tex,mem.get(tex)*4/3)
   if(method=='deleteTexture')mem.delete(a[0])
   return fn.apply(this,a)
  }
 }
 window.bytes=()=>[...mem.values()].reduce((a,b)=>a+b,0)/1048576''')
 p.goto(url,timeout=120000)
 js=p.evaluate
 js('reset(3);ticket=2;X=0;Y=cameraY=.05;Z=144;yaw=.35;pitch=-.19;crowdEnabled=false')
 p.wait_for_timeout(1200)
 js('typeof surfaceReady==="undefined"?null:surfaceReady')
 print(js('''()=>{for(let i=0;i<60;i++)tick(.01);draw();g.readPixels(0,0,1,1,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array(4));return [g.getParameter(g.getExtension("WEBGL_debug_renderer_info").UNMASKED_RENDERER_WEBGL),[canvas.width,canvas.height],bytes(),g.getError()]}'''),flush=True)
 print(js('''()=>{let samples=[];for(let i=0;i<4;i++){
 let t=performance.now();tick(.016);draw();g.readPixels(0,0,1,1,g.RGBA,g.UNSIGNED_BYTE,new Uint8Array(4));samples.push(performance.now()-t)}
 return [bytes(),samples,g.getError()]}'''),flush=True)
 b.close()
