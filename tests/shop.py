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
    ctx.route('https://shop.hc-dragons.com/**',capture)
    page = ctx.new_page()
    errors = []
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.add_init_script('window.requestAnimationFrame = fn=>{window.frame=fn}')
    page.goto(f'http://127.0.0.1:{server.server_port}/Dragons-101.html#shop', timeout=150000)
    js = page.evaluate
    js('''async()=>{await Promise.all([merchImage.decode(),shopArt.decode()]);window.advance=n=>{for(let i=0;i<n;i++)tick(.01)};advance(2)}''')
    assert js("""()=>shopMachines.every(m=>{
        [X,Y,Z]=m.point(1.25,0)
        return sectorInteraction()?.machine===m && lobbyBlocked(m.x,Y,m.z)
    })""")
    before=js('[cash,issuedTicket]')
    page.keyboard.press('e')
    js('advance(40)')
    assert js('interaction?.m.shop && interaction.t>0 && interaction.t<1')
    js('advance(65);draw()')
    assert js('interaction?.t===1 && g.getError()===0 && shopStamp.startsWith(terminalDate(new Date()).join(""))')
    page.screenshot(path='/tmp/shop.png',timeout=160000)
    page.mouse.click(425,330)
    assert not urls
    with ctx.expect_page() as popup:
        page.mouse.click(425,574)
    popup.value.wait_for_load_state()
    assert urls==['https://shop.hc-dragons.com/']
    assert js('[cash,issuedTicket]')==before
    page.keyboard.press('Escape')
    js('advance(105)')
    assert js('!interaction && !printing')
    page.keyboard.press('e')
    js('advance(32)')
    page.keyboard.press('e')
    js('advance(40)')
    assert js('!interaction')
    assert not errors,errors
    browser.close()
server.shutdown()
