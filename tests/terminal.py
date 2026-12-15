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
    ctx = browser.new_context(viewport={'width':850,'height':660}, timezone_id='Asia/Shanghai')
    # Catch the real popup request without loading the third-party checkout.
    urls = []
    def capture(route):
        urls.append(route.request.url)
        route.fulfill(status=200,body='URL verified')
    ctx.route('https://tickets.hc-dragons.com/**',capture)
    page = ctx.new_page()
    errors = []
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.add_init_script('window.requestAnimationFrame = fn=>{window.frame=fn}')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html#terminal', timeout=150000)
    js = page.evaluate
    js('''async()=>{await terminalArt.decode();window.advance=n=>{for(let i=0;i<n;i++)tick(.01)};advance(2)}''')
    assert js("cash===30000")
    assert js("sectorInteraction()?.hint")=='[E] — Воспользоваться терминалом'
    assert js("terminalDate(new Date('2026-12-14T09:24:00Z'))")==['17:24','Пн, 14 дек 2026']
    assert js("terminalDate(new Date('2026-12-14T16:00:00Z'))")==['00:00','Вт, 15 дек 2026']
    assert js('''()=>terminals.every(m=>{
      const other=terminals[m.id^1]
      if(Math.abs(Math.hypot(other.x-m.x,other.z-m.z)-.68)>1e-6)return false
      const [x,,z]=m.point(-.205,0)
      const normal=Math.atan2(m.tz*1.22,m.tx)
      const depth=x/1.22*Math.sin(normal)+(144-z)*Math.cos(normal)
      if(Math.abs(depth-49.5*Math.cos(Math.PI/256))>1e-6)return false
      ;[X,Y,Z]=m.point(1.24,0)
      const ok=sectorInteraction()?.machine===m&&lobbyBlocked(m.x,Y,m.z)
      ;[X,Y,Z]=m.point(-1,0)
      if(nearbyMachine())return false
      ;[X,Y,Z]=m.point(1.70,0)
      return ok&&!nearbyMachine()
    })''')
    js('X=0;Z=95.1;action()')
    assert js("[notice,lobbyBlocked(0,Y,95.86),sectors[0].denied>0]")==['Необходим билет для прохода',True,True]
    js('[X,Y,Z]=terminals[0].point(1.34,0);hold=0')
    page.keyboard.press('e')
    js('advance(36)')
    assert 0<js('interaction.t')<1
    page.keyboard.press('Escape')
    js('advance(45)')
    assert js('interaction===null')
    page.keyboard.press('e')
    js('advance(102)')
    assert js('interaction.t===1')
    page.keyboard.down('w')
    js('advance(20)')
    page.keyboard.up('w')
    assert js('Math.abs(terminals[0].local(X,Z)[1]-1.09)<.001')
    page.mouse.move(425,350)
    assert js('interaction.hover===2')
    with ctx.expect_page() as popup:
        page.mouse.click(425,350)
    popup.value.wait_for_load_state()
    assert urls==['https://tickets.hc-dragons.com/']
    popup.value.close()
    assert js('cash===30000&&!issuedTicket&&interaction.t===1')
    page.keyboard.press('e')
    js('advance(105)')
    assert js('interaction===null')
    page.keyboard.press('e')
    js('advance(105)')
    page.mouse.move(425,245)
    assert js('interaction.hover===1')
    js('draw()')
    assert js('g.getError()')==0
    assert js('sheet.width===2160 && sheet.height===1920 && ticketShell.count>0')
    page.screenshot(path='/tmp/long-terminal.png',timeout=120000)
    page.mouse.dblclick(425,245)
    js('advance(117);draw()')
    assert js('printing.time>1&&!issuedTicket')
    page.screenshot(path='/tmp/long-printer.png',timeout=120000)
    page.keyboard.press('Escape')
    js('advance(110)')
    assert js('!interaction&&issuedTicket&&cash===29500&&!printing')
    js('action();advance(101)')
    page.mouse.click(425,245)
    assert js('!printing&&issuedTicket&&cash===29500')
    page.keyboard.press('e')
    js('advance(110);reset(3);entered=true;Y=3.63;X=.57;Z=95.1;action();advance(50)')
    assert js('!issuedTicket&&sectors[0].scanned&&sectors[0].open===1&&!lobbyBlocked(.57,Y,95.86)&&lobbyBlocked(-.57,Y,95.86)&&lobbyBlocked(0,Y,95.86)')
    js('scanPass(sectors[1])')
    assert js('!sectors[1].scanned&&cash===29500')
    js("yaw=0;keys.KeyW=1;advance(50);keys={}")
    assert js("sectorInteraction()?.kind==='check'")
    # Steer around pedestrians without disabling the existing crowd collision.
    js("""()=>{
        action()
        for(let i=0;i<650&&!inBowl;i++){
          const pedestrian=visitors.find(v=>Math.abs(v.y-Y)<1&&v.z>Z&&v.z-Z<2&&Math.abs(v.x-X)<.76)
          keys=pedestrian?{[pedestrian.x>=X?'KeyA':'KeyD']:1}:{KeyW:1}
          tick(.01)
        }
        keys={}
    }""")
    assert js('inBowl&&ticket===2&&sectors[0].cleared')
    # Also complete a purchase without leaving the display.
    js("sectors[0].scanned=false;reset(3);entered=true;Y=cameraY=3.63;[X,Y,Z]=terminals[1].point(1.34,0);action();advance(101)")
    assert js("interaction?.m.id===1")
    page.mouse.click(425,245)
    js("advance(190);draw()")
    assert js("issuedTicket&&cash===29000&&interaction.success&&!printing")
    page.screenshot(path='/tmp/long-success.png',timeout=120000)
    page.keyboard.press('Escape')
    js("advance(105)")
    assert js("!interaction&&!document.body.classList.contains('kiosk')&&g.getError()===0")
    assert not errors,errors
    js("scanPass(sectors[0]);advance(60)")
    assert js("sectors[0].open===1")
    js("localStorage.setItem('long.arena.pass.v1', JSON.stringify({pass:false,sector:0,cash:0}))")
    page.reload(timeout=150000)
    js("for(let i=0;i<100;i++)tick(.01)")
    assert js("cash===30000 && !issuedTicket && sectors.every(s=>!s.scanned&&!s.open&&!s.exitPass)")
    assert js("localStorage.getItem('long.arena.pass.v1')===null")
    js("X=0;Z=95.1;action()")
    assert js("lobbyBlocked(0,Y,95.86)&&notice==='Необходим билет для прохода'")
    # Number each sector row from 1, including blocks separated by aisles.
    assert js("""()=>{
      const rows=new Map(),models=new Set()
      for(const {sector,row,pose,model,size} of scene.seatGroups){
        const key=sector*100+row
        if(pose[6] !== (rows.get(key)||0)+1 || ![2,4].includes(size))return false
        rows.set(key,pose[6]+size-1)
        models.add(model)
      }
      return models.size===4 && rows.size>=8*32 && Math.max(...rows.values())<=256
    }""")
    assert js("""()=>{
      for(const s of sectors)for(const lane of [-1,1]){
        const blocked=u=>{const [x,y,z]=s.point(u,48.14);return lobbyBlocked(x,y,z)}
        ;[X,Y,Z]=s.point(lane*.57,49.19)
        if(!blocked(.57)||!blocked(-.57)||sectorInteraction()?.lane!==lane)return false
        issuedTicket=true
        action()
        for(let i=0;i<50;i++)tick(.01)
        if(issuedTicket||!s.scanned||s.lane!==lane||blocked(lane*.57)||!blocked(-lane*.57))return false
        s.open=0;s.scanned=false
      }
      return true
    }""")
    browser.close()
server.shutdown()
print('PASS: 16 gate lanes, sector seat numbers, 16 kiosks, clock, input, external URL, print, scan, single use and reload reset')
