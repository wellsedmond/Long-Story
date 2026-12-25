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
    page = browser.new_page(viewport={'width': 1280, 'height': 720})
    errors = []
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.add_init_script('''window.requestAnimationFrame = fn => window.frame = fn
        localStorage.setItem("upyr.mascot207.v1",JSON.stringify({revealed:true,accepted:true,completed:false}))
        window.fakePad={connected:true,axes:[0,0,0,0],buttons:Array.from({length:6},()=>({pressed:false}))}
        navigator.getGamepads=()=>[fakePad]''')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html', timeout=150000)
    js = page.evaluate
    js('surfaceReady')
    assert js('mascot.accepted && !mascot.completed && g.getError()===0')
    page.mouse.move(640, 360)
    page.keyboard.press('Tab')
    assert js('!itemCan && !wheelOpen')
    page.keyboard.down('Tab')
    page.mouse.move(930, 360)
    assert js('wheel.update(.25)<.16 && !itemCan')
    page.keyboard.up('Tab')
    assert js('itemCan && !wheelOpen && wheel.update(.4)>.99')
    page.keyboard.down('Tab')
    page.mouse.move(300, 360)
    page.mouse.click(300, 360, button='right')
    page.keyboard.up('Tab')
    assert js('itemCan && !wheelOpen')
    page.keyboard.down('Tab')
    page.mouse.wheel(0, 100)
    page.keyboard.press('Escape')
    page.keyboard.up('Tab')
    assert js('itemCan && !wheelOpen')
    js('fakePad.buttons[4].pressed=true;wheel.update(.1);fakePad.axes[2]=-1;wheel.update(.1)')
    assert js('wheelOpen')
    js('fakePad.buttons[4].pressed=false;wheel.update(.1)')
    assert js('!wheelOpen && !itemCan')
    js('issuedTicket=true;toggleItemWheel(true)')
    assert js('!!el("pickTicket")')
    js('toggleItemWheel(false);issuedTicket=false; tick(.01); news.update(.01)')
    js('tell("Повтор");tell("Повтор");tell("Внимание","warning");news.update(.05)')
    assert js('el("notices").innerText.includes("×2") && el("notices").children.length===2')
    js('news.update(6);news.update(.5)')
    assert js('!el("notices").innerText.includes("Повтор")')
    data = js('''()=>{
      function run(x,z,n,input,y=0){
        reset(2); X=x;Z=z;Y=y;keys=input
        const seen=new Set()
        let gap=0,slip=0,last=null
        for(let i=0;i<n;i++){
          const x=X,y=Y,z=Z;tick(.01);gap=max(gap,hypot(X-x,Y-y,Z-z))
          seen.add(motion.clip)
          if(!mix.every(Number.isFinite))throw Error('Pose '+i)
          const ankle=joint(50)
          if(last&&motion.feet[1])slip=max(slip,abs(last-Z-ankle[0]*.01))
          last=motion.feet[1]?Z+ankle[0]*.01:null
        }
        return {y:Y,z:Z,clips:[...seen],gap,slip}
      }
      return [run(0,-22,240,{KeyW:1,ControlLeft:1}),run(0,-22,210,{KeyW:1,ShiftLeft:1}),
        run(-9,14.6,110,{KeyW:1,Space:1}),run(-15,17.92,194,{KeyW:1,Space:1}),
        run(-15,16.75,130,{KeyW:1},1.65),run(0,69,470,{KeyW:1})]
    }''')
    print(data, flush=True)
    walk, sprint, vault, climb, fall, stairs = data
    assert walk['clips']==['walk'] and walk['slip'] < .005
    assert 'sprint' in sprint['clips'] and 'run' in sprint['clips']
    assert 'vault' in vault['clips'] and vault['z'] > 16.1
    assert 'climb' in climb['clips'] and abs(climb['y']-2.35) < .001
    assert 'roll' in fall['clips'] and 'up' in stairs['clips']
    assert all(r['gap'] < .12 for r in data[:-1])
    js('reset(2);X=-15;Z=14.6;Y=1.65;keys={KeyS:1,Space:1};jump=true;for(let i=0;i<92;i++)tick(.01)')
    assert js('climbing&&Y<.5')
    js('keys={};for(let i=0;i<60;i++)tick(.01)')
    assert js('!climbing&&ground&&Y===0')
    for w,h in [(390,844),(844,390),(1920,1080),(780,290)]:
        page.set_viewport_size(dict(width=w,height=h))
        js('toggleItemWheel(true)')
        page.wait_for_timeout(260)
        assert js("""()=>['ring','pickHand','pickSpray','itemDetail'].every(id=>{
           const r=el(id).getBoundingClientRect()
           return r.x>=0&&r.y>=0&&r.right<=innerWidth&&r.bottom<=innerHeight&&r.width>0
        })""")
        js('toggleItemWheel(false)')
    page.set_viewport_size(dict(width=400,height=240))
    for level in (0,1,3,2):
        page.keyboard.press('F2')
        assert js('settingsOpen')
        page.keyboard.press(str(level+1))
        js('surfaceReady')
        assert js('quality') == level
        assert js('!settingsOpen && mascot.accepted && g.getError()===0')
    js("reset(1);tick(.01);draw()")
    assert js('g.getError()===0')
    assert not errors, errors
    browser.close()
server.shutdown()
