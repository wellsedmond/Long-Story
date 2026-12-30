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
    print(js('[scene.seatGroups.reduce((n,s)=>n+s.size,0),scene.seatGroups.length,scene.v.length/10,walkGrid.size,g.getError(),performance.memory.usedJSHeapSize]'),flush=True)
    js('''()=>{
      crowdEnabled=false
      window.place=(s,u,r)=>{
       reset(3);entered=true;sectors=s.upper?upperSectors:lowerSectors
       ;[X,Y,Z]=s.point(u,r);cameraY=Y
      }
      window.advance=n=>{for(let i=0;i<n;i++)tick(.016)}
      window.walkTo=(x,z)=>{
       keys={KeyW:1}
       for(let i=0;i<600;i++){
        yaw=Math.atan2(x-X,z-Z)
        if(hypot(x-X,z-Z)<.13)break
        tick(.016)
       }
       keys={};resetMotion()
       return hypot(x-X,z-Z)<.16
      }
    }''')
    rides=js('''()=>lifts.flatMap(s=>[-1,1].map(side=>{
     place(s,5+.8*side,side<0?52.94:68.06);Y=cameraY=side<0?3.63:21.33;sectors=side<0?lowerSectors:upperSectors
     let [x,,z]=s.point(5+.8*side,side<0?53.05:67.95)
     yaw=Math.atan2(x-X,z-Z)
     keys={KeyW:1};advance(10);keys={}
     let samples=0
     for(let i=0;i<2200;i++){
      const before=liftAt(X,Z),h=Y
      tick(.016)
      if(!before)continue
      samples++
      const r=s.coords(X,Z)[1]
      if(abs(r-before.r-before.dir*liftSpeed*.016*15/s.run)>1e-6||abs(Y-liftHeight(r))>.001||
         !ground||abs(h-Y)>.032)throw Error('Travel '+s.number+' at '+r)
     }
     if(samples<1500)throw Error('Incomplete ride')
     return [s.number,side,Y,s.coords(X,Z)[1]]
    }))''')
    print(rides,flush=True)
    assert all(abs(y-(21.33 if side<0 else 3.63))<.01 for _,side,y,_ in rides)
    routes=js('''()=>allSectors.map(s=>{
      const to=(r,u=.57)=>{const [x,,z]=s.point(u,r);return walkTo(x,z)}
      const fail=stage=>[s.number,stage,...s.coords(X,Z),Y,s.swing]
      place(s,.57,49.19);issuedTicket=false;action()
      const gateClosed=u=>{const [x,y,z]=s.point(u,48.14);return lobbyBlocked(x,y,z)}
      if(s.scanned||!gateClosed(.57)||!gateClosed(-.57))return fail('denial')
      issuedTicket=true;action();advance(35)
      if(!gateClosed(-.57)||gateClosed(.57))return fail('lane')
      if(!s.scanned||!to(46.9))return fail('scan')
      action()
      if(!s.cleared||!to(42))return fail('door')
      if(!to(s.recess,0)||!to(s.mouth-.6,0)||!inBowl)return fail('entry')
      if(!to(s.recess,0)||!to(42,0)||!s.exitPass)return fail('return')
      if(!to(46.8)||!to(50.4)||inBowl)return fail('exit')
      return s.number
    })''')
    print(routes,flush=True)
    assert all(isinstance(n,int) for n in routes) and len(set(routes))==16
    service_route=js("""()=>{
      place(lowerSectors[0],0,27);inBowl=true;ticket=2
      const result=[]
      for(const [x,z] of [[0,128.39],[1.3,128.39],[1.3,127.9],[15.5,127.9],[15.5,114],[15.5,127.9],[1.3,127.9],[1.3,128.39],[0,128.39],[0,117]]){
       result.push([walkTo(x,z),X,Y,Z,locker()])
      }
      return result
    }""")
    print(service_route,flush=True)
    rings=js("""()=>[lowerSectors,upperSectors].map(deck=>{
      place(deck[0],0,51.4)
      const holes=[]
      for(let i=0;i<720;i++){
        const a=i*PI/360,r=deck[0].upper?69.4:51.4
        if(lobbyBlocked(1.22*sin(a)*r,Y,144-cos(a)*r))holes.push(i)
      }
      return holes
    })""")
    assert rings==[[],[]],rings
    assert all(p[0] for p in service_route) and service_route[4][-1]
    assert js("""()=>{
      reset(3);ticket=2;entered=inBowl=true
      X=-15.5;Z=127.72;Y=.05
      return !walkTo(-15.5,124)&&Z>126.9&&!locker()
    }""")
    assert not errors and js('g.getError()')==0
    browser.close()
