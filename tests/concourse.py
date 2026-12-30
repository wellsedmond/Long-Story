"""Integration checks with deterministic simulation time and an isolated save."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import threading
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
server = ThreadingHTTPServer(('127.0.0.1', 0), partial(SimpleHTTPRequestHandler, directory=str(root)))
threading.Thread(target=server.serve_forever, daemon=True).start()
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path='/usr/bin/chromium', args=['--enable-unsafe-swiftshader'])
    page = browser.new_page(viewport={'width': 640, 'height': 360})
    errors = []
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.add_init_script('''window.requestAnimationFrame = fn => window.frame = fn
        localStorage.setItem("upyr.mascot207.v1",JSON.stringify({revealed:true,accepted:true,completed:false}))
        window.fakePad={connected:true,axes:[0,0,0,0],buttons:Array.from({length:6},()=>({pressed:false}))}
        navigator.getGamepads=()=>[fakePad]''')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html', timeout=150000)
    js = page.evaluate
    import base64
    js("surfaceReady")
    assert not errors,errors
    for name,i,d,r,offset in [('up',0,-.8,60,0),('down',2,.8,61,0),('landing',4,.8,69.8,0),('upper',0,-4,69.7,1.3),('lower',0,-4,51,1.3)]:
        result=js('''([i,d,r,offset])=>{
         reset(3);entered=true;crowdEnabled=false
         const s=lowerSectors[i]
         ;[X,,Z]=s.point(5+d,r)
         cameraY=Y=liftHeight(r);sectors=Y>16?upperSectors:lowerSectors
         yaw=heading=(d<0?PI:0)-s.angle+offset;pitch=.12
         for(let j=0;j<3;j++)tick(.01)
         draw()
         return [hallBoom,g.getError(),canvas.toDataURL('image/png')]
        }''',[i,d,r,offset])
        print(name,result[:2],flush=True)
        assert result[1]==0 and result[0]>.5
        Path('/tmp/'+name+'.png').write_bytes(base64.b64decode(result[2].split(',')[1]))
    assert not errors,errors
    browser.close()
server.shutdown()
