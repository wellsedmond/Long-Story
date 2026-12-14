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
    assert js("sectorInteraction()?.hint")=='[E] — Воспользоваться терминалом'
    assert js("terminalDate(new Date('2026-12-14T09:24:00Z'))")==['17:24','Пн, 14 дек 2026']
    assert js("terminalDate(new Date('2026-12-14T16:00:00Z'))")==['00:00','Вт, 15 дек 2026']
    assert js('''()=>terminals.every(m=>{
      [X,Y,Z]=m.point(1.24,0)
      const ok=sectorInteraction()?.machine===m&&lobbyBlocked(m.x,Y,m.z)
      ;[X,Y,Z]=m.point(-1,0)
      if(nearbyMachine())return false
      ;[X,Y,Z]=m.point(1.70,0)
      return ok&&!nearbyMachine()
    })''')
    js('X=0;Z=95.1;action()')
    assert js("[notice,lobbyBlocked(0,Y,95.86),sectors[0].denied>0]")==['Необходим билет для прохода',True,True]
    js('X=3.51;Z=92.54;hold=0')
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
    assert js('Math.abs(Z-92.79)<.001')
    page.mouse.move(425,350)
    assert js('interaction.hover===2')
    with ctx.expect_page() as popup:
        page.mouse.click(425,350)
    popup.value.wait_for_load_state()
    assert urls==['https://tickets.hc-dragons.com/']
    popup.value.close()
    assert js('cash===1000&&!issuedTicket&&interaction.t===1')
    page.keyboard.press('e')
    js('advance(105)')
    assert js('interaction===null')
    page.keyboard.press('e')
    js('advance(105)')
    page.mouse.move(425,245)
    assert js('interaction.hover===1')
    js('draw()')
    assert js('g.getError()')==0
    page.screenshot(path='/tmp/long-terminal.png',timeout=120000)
    page.mouse.dblclick(425,245)
    js('advance(117);draw()')
    assert js('printing.time>1&&!issuedTicket')
    page.screenshot(path='/tmp/long-printer.png',timeout=120000)
    page.keyboard.press('Escape')
    js('advance(110)')
    assert js('!interaction&&issuedTicket&&cash===500&&!printing')
    js('action();advance(101)')
    page.mouse.click(425,245)
    assert js('!printing&&issuedTicket&&cash===500')
    page.keyboard.press('e')
    js('advance(110);reset(3);entered=true;Y=3.63;X=0;Z=95.1;action();advance(50)')
    assert js('!issuedTicket&&sectors[0].scanned&&sectors[0].open===1&&!lobbyBlocked(0,Y,95.86)')
    js('scanPass(sectors[1])')
    assert js('!sectors[1].scanned&&cash===500')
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
    js("localStorage.removeItem(passKey);reset(3);entered=true;Y=cameraY=3.63;X=4.65;Z=92.54;action();advance(101)")
    assert js("interaction?.m.id===1")
    page.mouse.click(425,245)
    js("advance(190);draw()")
    assert js("issuedTicket&&cash===500&&interaction.success&&!printing")
    page.screenshot(path='/tmp/long-success.png',timeout=120000)
    page.keyboard.press('Escape')
    js("advance(105)")
    assert js("!interaction&&!document.body.classList.contains('kiosk')&&g.getError()===0")
    assert not errors,errors
    browser.close()
server.shutdown()
print('PASS: 16 kiosks, clock, input, external URL, print, save, scan and single use')
