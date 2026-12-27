#!/usr/bin/env python3
"""Exercise the public route planner in an isolated Chromium profile with Playwright."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import itertools
import json
import math
import os
from pathlib import Path
import threading
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]


def invitations():
    data = (ROOT / 'media/rivages/atlas.js').read_text(encoding="utf-8").strip()
    atlas = json.loads(data[data.index('{'):-1])
    origins = {}
    for z, world in atlas["regions"].items():
        for route in world["routes"]:
            key = route["id"]
            origins[key] = z
            variants = [""]
            if route["kind"] == "rush":
                variants = itertools.permutations("ABCD")
            if route["kind"] == "delta":
                variants = itertools.product("BO", repeat=3)
            for letters in variants:
                choice = "".join(letters)
                path = list(route["path"])
                if route["kind"] == "rush":
                    path[1:-1] = [path[1+"ABCD".index(c)] for c in choice]
                elif route["kind"] == "delta":
                    for gate, colour in zip([2,5,8], choice):
                        if colour == "O":
                            path[gate] = route["forks"][str(gate)]
                length = sum(math.dist(a,b) for a,b in zip(path, path[1:]))
                yield ("race."+key+("."+choice if choice else ""), z, route["name"], length)
        for group in ("free","wild","ship","story"):
            yield (group+"."+z,z,"",0)
        for mission in world["mail"]:
            yield ("mail."+z+"."+mission["id"],z,"",0)
        for n in [*range(6), *range(12,22), *range(26,29), *range(30,34)]:
            yield (f"free.{z}.{n}", z, "", 0)
        for model in world["models"]:
            for line in (model,model[::-1]):
                yield (z[:2].upper()+"-"+line, z, "Tracer une spéciale", 0)
    for raid, (name, _, stages, _) in atlas["raids"].items():
        for i,key in enumerate(stages):
            yield (f"raid.{raid}.{i}",origins[key],name,0)


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def run(browser, url):
    problems = []
    context = browser.new_context(has_touch=True, locale="fr-FR")
    page = context.new_page()
    page.on("pageerror", lambda error: problems.append(str(error)))
    page.on("console", lambda message: problems.append(message.text) if message.type=="error" else None)
    page.goto(url.split("/docs/")[0]+"/", wait_until="networkidle")
    for route in ["or_delta.OBO","na_isles","kh_rush.BCAD","io_delta.BOO","ve_rush.ACBD","si_port"]:
        assert page.locator('#zoneFly').get_attribute('href').endswith('#atlas=race.'+route)
        assert page.locator('#zoneLine polyline').get_attribute('points')
        page.locator('#zoneNext').tap()
    page.locator('#zonePrev').tap()
    assert page.locator('#zoneTitle').inner_text() == "Les Remorqueurs"
    page.locator('.lite-launch').click()
    assert page.locator('#screen-main').is_visible()
    page.keyboard.press("Escape")
    assert page.locator('#screen-portal').is_visible()
    page.goto(url, wait_until="networkidle")
    page.evaluate("()=>navigator.serviceWorker.ready.then(r=>r.scope)")
    cases = list(invitations())
    assert len(cases) == 480
    result=[]
    for i in range(0,len(cases),24):
        defects=page.evaluate("""items=>{
            const invalid=[];
            for (const [code,z,name,dist] of items){
                history.replaceState(null,'','#atlas='+encodeURIComponent(code));
                window.dispatchEvent(new Event('hashchange'));
                const fly=document.querySelector('#fly'), msg=document.querySelector('#status').textContent;
                const dest=code.startsWith("raid.")?code.slice(0,-2):code;
                const ok=fly.hash==='#atlas='+dest;
                const act=document.querySelector('#task').textContent;
                const km=Number.parseFloat(document.querySelector('#distance').textContent.replace(',','.'));
                if(!ok||msg||document.querySelector('#zone'+z).getAttribute('aria-pressed')!=='true'||name&&name!==act||dist&&Math.abs(km*1000-dist)>5.01||location.hash!=='#atlas='+code)
                    invalid.push([code,msg,fly.hash,act,name,km,dist]);
            }
            return invalid;
        }""",cases[i:i+24])
        result.extend(defects)
    print("PASS",len(cases)-len(result),"FAIL",len(result),json.dumps(result[:4]),flush=True)
    assert not result
    for bad in ['bad','race.or_rush.ABCD.', 'raid.divide.4','OR-IIXA','XX-IMQWVU','race.kh_delta.OGO','race.io_rush.DAAZ','mail.oree.choir','free.oree.34','free.oree.29','free.oree.constructor','ship.oree.extra','wild.ione.','race.or_delta.BBB'+'A'*44]:
        page.evaluate("s=>{history.replaceState(null,'','#atlas='+s);dispatchEvent(new Event('hashchange'))}",bad)
        assert 'inconnu' in page.locator('#status').inner_text(),bad
    print('14 rejects OK',flush=True)
    def hit(key):
        page.locator('#'+key).tap(timeout=4000)
    hit('zoneoree')
    hit('modespecial')
    hit('clear')
    driver=context.new_cdp_session(page)
    def finger(points,kind="touchEnd"):
        for k,(x,y) in enumerate(points):
            driver.send('Input.dispatchTouchEvent',{'type':'touchStart' if not k else 'touchMove','touchPoints':[{'x':x,'y':y,'id':4}]})
            page.wait_for_timeout(54)
        driver.send('Input.dispatchTouchEvent',{'type':kind,'touchPoints':[]})
    for i,(width,height) in enumerate([(320,700),(390,844),(885,540),(1280,720)]):
        page.set_viewport_size({"width":width,"height":height})
        page.evaluate("document.getElementById('map').scrollIntoView({block:'center'})")
        page.wait_for_timeout(360)
        nodes=page.evaluate("""[...'IMQWVU'].map(c=>{const b=document.getElementById('pin'+c).getBoundingClientRect();return [b.x+b.width*.5,b.y+b.height*.5]})""")
        finger(nodes[:3],"touchCancel")
        assert page.locator('#routecode').input_value()=="OR-"
        finger(nodes)
        page.wait_for_timeout(180)
        print("finger",width,page.url,page.locator('#routecode').input_value(),page.locator('#trace').inner_text(),flush=True)
        assert page.locator('#routecode').input_value()=="OR-IMQWVU"
        hit("stepback")
        assert page.locator('#routecode').input_value()=="OR-IMQWV"
        hit("clear")
        page.locator('#pinI').press('Enter')
        page.locator('#pinM').press('Space')
        page.locator('#pinQ').tap()
        page.locator('#pinW').click()
        assert page.locator('#routecode').input_value()=="OR-IMQW"
        hit("pinW")
        assert page.locator('#routecode').input_value()=="OR-IMQ"
        hit("clear")
        print("buttons",width,"ok",flush=True)
        assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
    context.set_offline(True)
    for path in ["atlas-rivages.html#atlas=OR-IMQWVU", "guide-circuit-zero.html#terres", "progression.html"]:
        response = page.goto(url.rsplit("/",1)[0]+"/"+path, wait_until='domcontentloaded')
        if not response:
            response = page.reload(wait_until='domcontentloaded')
        assert response.ok and response.from_service_worker
    assert not problems, problems[:5]
    context.close()
    print("Atlas OK: 480 links, 14 invalid codes, 4 input sizes, 3 offline pages")


if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1",0),partial(Handler, directory=ROOT)) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                browser = pw.chromium.launch(channel=os.getenv("BROWSER_CHANNEL"),headless=True)
                run(browser, f"http://127.0.0.1:{server.server_port}/docs/atlas-rivages.html")
                browser.close()
        finally:
            server.shutdown()
