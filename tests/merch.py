"""Run against the built HTML with Python Playwright and local Chromium."""
from pathlib import Path
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import threading
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
server = ThreadingHTTPServer(('127.0.0.1',0),partial(SimpleHTTPRequestHandler,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path='/usr/bin/chromium', args=['--enable-unsafe-swiftshader'])
    page = browser.new_page(viewport={'width':1100,'height':670})
    errors = []
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.add_init_script('window.requestAnimationFrame = fn=>{window.frame=fn}')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html#merch',timeout=160000)
    js=page.evaluate
    assert js("""async()=>{
        await merchImage.decode()
        tick(.01);draw()
        return merchReady && !!merchBuffers && g.getError()===0 && inFoyer() && !lobbyBlocked(X,Y,Z)
    }""")
    page.screenshot(path='/tmp/long-merch.png',timeout=160000)
    assert js("""()=>{
        if(merchSites.length!==4)return false
        for(const [x,z,nx,nz] of merchSites){
            for(const u of [-1.518,1.518]){
                const radius=foyerRadius(x+u*nz+1.65*nx,z-u*nx+1.65*nz)
                if(radius<56.575||radius>56.601)return false
            }
            const blocked=(u,d,camera=false)=>lobbyBlocked(x+u*nz+d*nx,4.35,z-u*nx+d*nz,camera)
            if(!blocked(.8,.3)||!blocked(-1.57,-.095)||!blocked(0,.1,true))return false
            if(blocked(0,-.8)||!blocked(2.1,.3)||blocked(2.1,-.8)||blocked(-2.5,0))return false
        }
        for(const npc of visitors.filter(n=>n.zone==='foyer'))
            for(const [x,y,z] of npc.route.points)if(merchBlocks(x,y,z,.29))return false
        return true
    }"""
    )
    assert not errors,errors
    browser.close()
server.shutdown()
