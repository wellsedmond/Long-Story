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
    ctx=browser.new_context(viewport={'width':390,'height':844},has_touch=True,is_mobile=True)
    ctx.route('https://shop.hc-dragons.com/**',lambda r:r.fulfill(body='test'))
    page=ctx.new_page()
    errors=[]
    page.on('pageerror',lambda e:(errors.append(str(e)),print(e,flush=True)))
    page.add_init_script('window.requestAnimationFrame = fn=>{window.frame=fn}')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html', timeout=150000)
    js=page.evaluate
    js('''()=>{window.advance=n=>{for(let i=0;i<n;i++)tick(.01);mobile.update()};advance(1)}''')
    assert js("mobile.enabled && !document.querySelector('header')")
    cdp=ctx.new_cdp_session(page)
    def send(kind,*points):
        cdp.send('Input.dispatchTouchEvent',{'type':'touch'+kind,'touchPoints':[
            {'x':x,'y':y,'id':i} for i,x,y in points]})
    def center(name,i):
        b=page.locator('#'+name).bounding_box()
        return (i,b['x']+b['width']/2,b['y']+b['height']/2)
    def tap(name):
        _,x,y=center(name,0)
        page.touchscreen.tap(x,y)
        js('mobile.update()')
    js('draw()')
    page.screenshot(path='/tmp/portrait.png',timeout=150000)
    _,x,y=center('stick',0)
    send('Start',(0,x,y))
    send('Move',(0,x,y-3.5))
    assert js('mobile.y===0')
    send('Move',(0,x,y-28))
    js('advance(5)')
    assert js('mobile.y>.16 && mobile.y<.27 && prev===1')
    send('Start',(0,x,y-28),(1,180,310))
    send('Move',(0,x,y-100),(1,230,340))
    send('Start',(0,x,y-100),(1,230,340),center('touchJump',2))
    js('advance(10)')
    assert js('mobile.y>.98 && yaw>.2 && pitch>.1 && !ground && Z>-21.35')
    send('End')
    assert js('!mobile.y && !keys.Space')
    tap('touchJump')
    assert js('!jump')
    js('advance(110)')
    tap('touchItems')
    assert js('wheelOpen')
    tap('pickSpray')
    assert js("itemCan && !wheelOpen && el('touchAction').textContent==='Рисовать'")
    tap('touchItems')
    tap('touchDrop')
    assert js("canPickup() && el('touchAction').textContent==='Взять'")
    tap('touchAction')
    assert js('itemCan && !looseCan')
    page.set_viewport_size({'width':844,'height':390})
    page.wait_for_timeout(250)
    js('advance(1);draw()')
    page.screenshot(path='/tmp/landscape.png',timeout=150000)
    send('Start',center('stick',0))
    send('Move',(0,790,290))
    send('Cancel')
    assert js('!mobile.x && !mobile.y')
    # A held right stick turns the view once, without steering in circles.
    js('yaw=0;pitch=0')
    _,x,y=center('stick',0)
    send('Start',(0,x,y))
    send('Move',(0,x+71,y))
    initial_x=js('X')
    js('advance(12)')
    assert js('prev===1') and abs(js('X')-initial_x-6.704*.12)<.001
    assert js('yaw>.5 && yaw<1.3')
    js('advance(85)')
    assert js('Math.abs(yaw-PI/2)<.01')
    send('Start',(0,x+71,y),(1,300,150))
    send('Move',(0,x+71,y),(1,390,180))
    js('advance(30)')
    assert js('yaw>2 && pitch>.1')
    send('End')
    page.set_viewport_size({'width':780,'height':290})
    page.wait_for_timeout(200)
    js('reset(3);entered=true;opened=true;gate=1;[X,Y,Z]=shopMachines[3].point(1.25,0);advance(2)')
    tap('touchAction')
    js('advance(105)')
    assert js('interaction?.m.shop && interaction.t===1')
    js('draw()')
    page.screenshot(path='/tmp/mobile-shop.png',timeout=150000)
    with ctx.expect_page(timeout=5000) as popup:
        page.touchscreen.tap(390,252)
    assert popup.value.url.startswith('https://shop.hc-dragons.com/')
    tap('touchClose')
    js('advance(110)')
    assert js('!interaction')
    js('[X,Y,Z]=terminals[0].point(1.3,0);advance(2)')
    tap('touchAction')
    js('advance(105);draw()')
    page.screenshot(path='/tmp/mobile-ticket.png',timeout=150000)
    ctx.route('https://tickets.hc-dragons.com/**',lambda r:r.fulfill(body='test'))
    with ctx.expect_page(timeout=5000) as popup:
        page.touchscreen.tap(390,154)
    popup.value.wait_for_load_state()
    assert popup.value.url.startswith('https://tickets.hc-dragons.com/')
    js('advance(20)')  # Let the previous button's press animation finish.
    page.touchscreen.tap(390,109)
    js('advance(190)')
    assert js('issuedTicket && cash===29500')
    tap('touchClose')
    js('advance(105)')
    js('const site=merchSites[3];X=site[0]-site[2];Z=site[1]-site[3];advance(2)')
    tap('touchAction')
    assert js('mobile.inspect')
    tap('touchAction')
    assert js('!mobile.inspect')
    js('const angle=PI/8;X=sin(angle)*50.31*1.22;Z=144-cos(angle)*50.31;heading=yaw=-angle;pitch=.12;advance(2)')
    send('Start',center('touchAction',0))
    js('advance(501)')
    send('End')
    assert js('paintMarks.length===1 && !keys.KeyF')
    # Enter each escalator with a real touch gesture, then release the stick.
    for i in range(4):
        for side in (-1,1):
            js("""([i,side])=>{
              reset(3);entered=true;crowdEnabled=false
              sectors=side<0?lowerSectors:upperSectors
              const s=sectors[2*i]
              ;[X,Y,Z]=s.point(5+.8*side,side<0?52.8:52.2)
              yaw=heading=(side<0?PI:0)-s.angle
              mobile.update()
            }""",[i,side])
            _,x,y=center('stick',0)
            send('Start',(0,x,y))
            send('Move',(0,x,y-85))
            js('advance(12)')
            send('End')
            assert js('!!liftAt(X,Z) && !mobile.y'),(i,side)
            js('advance(1080)')
            assert js('ground&&!liftAt(X,Z)') and abs(js('Y')-(21.33 if side<0 else 3.63))<.01
    print('PASS: all eight escalators using touch input')
    assert not errors,errors
    browser.close()
server.shutdown()
