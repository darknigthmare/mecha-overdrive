"""Measure local Godot Web grid preparation in a fresh Chrome profile.

Start node tools/server.mjs 8134, then run python tools/measure-grid.py.
Requires Chrome and Python Playwright. No changes to the game or normal save.
"""
import argparse
import json
from pathlib import Path
from playwright.sync_api import sync_playwright

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--port", type=int, default=8134)
parser.add_argument("--trace", action="store_true", help="Count WebGL calls, including tracing overhead")
parser.add_argument("--out", type=Path, default=Path(".tmp/grid"))
args = parser.parse_args()
args.out.mkdir(parents=True, exist_ok=True)
port = args.port
profile = args.trace
folder = args.out
label = "grid"

with sync_playwright() as pw:
    browser=pw.chromium.launch(channel="chrome",headless=True,args=["--enable-webgl","--enable-unsafe-swiftshader","--ignore-gpu-blocklist"])
    context=browser.new_context(viewport={"width":1280,"height":720},has_touch=True,locale="fr-FR")
    page=context.new_page()
    loads = []
    errors = []

    def log(message):
        if "GRIDLOAD" in message.text:
            print(message.text, flush=True)
            loads.append(message.text)
        if message.type == "error" or "SCRIPT ERROR" in message.text:
            errors.append(message.text)

    page.on("console", log)
    page.on("pageerror",lambda e: errors.append(str(e)))
    page.add_init_script("""window.stats={};window.perf=[];window.zero=0;window.profiling=false;
    function tick(){let now=performance.now(); if(window.profiling)window.perf.push([Math.round(now-zero),Math.round(now-(window.last||now))]);window.last=now;requestAnimationFrame(tick)}
    requestAnimationFrame(tick);""")
    if profile:
        page.add_init_script("""const gl=WebGL2RenderingContext.prototype;
        for(let k of ['linkProgram','compileShader','getProgramParameter','getShaderParameter','getBufferSubData','texImage2D','texSubImage2D','bufferData','readPixels','createBuffer','getParameter','generateMipmap','drawElements','getUniformLocation','checkFramebufferStatus','clientWaitSync','finish']){
         let orig=gl[k]; gl[k]=function(...p){if(!window.profiling)return orig.apply(this,p);let t=performance.now(); let out=orig.apply(this,p);let ms=performance.now()-t;let arr=window.stats[k]??=[0,0,0];arr[0]++;arr[1]=Math.round((arr[1]+ms)*100)/100;arr[2]=Math.max(arr[2],Math.round(ms*10)/10);return out;}
        }""")
    def tap(x,y,ms=780):
        page.touchscreen.tap(x,y)
        page.wait_for_timeout(ms)
    def snap(key):
        page.screenshot(path=str(folder/(label+'-'+key+'.jpg')),quality=86,type='jpeg',timeout=80000)
    page.goto('http://127.0.0.1:'+str(port)+'/godot3d/mecha-overdrive.html',wait_until="domcontentloaded",timeout=60000)
    page.locator("#status").wait_for(state="hidden",timeout=110000)
    page.wait_for_timeout(2400)
    page.locator("canvas").focus()
    page.keyboard.press("Escape")
    page.wait_for_timeout(1250)
    tap(240,360)
    tap(172,365)
    tap(180,265)
    tap(470,284)
    snap("cfg")
    # Same input trace for both builds. Inspect grid-cfg and the pause images
    # after menu changes to confirm the category, track and retry position.
    for run in ['cold','warm']:
        page.evaluate("()=>{window.perf=[];window.stats={};window.zero=performance.now();window.last=window.zero;window.profiling=true}")
        if run=="cold": tap(890,598,30)
        else: tap(639,393,30)
        page.wait_for_timeout(13300 if run=="cold" else 10500)
        data = page.evaluate("()=>{window.profiling=false;return {stats:window.stats,perf:window.perf}}")
        data["loads"] = loads.copy()
        (folder/(label+'-'+run+'.json')).write_text(json.dumps(data))
        print(run,sorted(data["perf"],key=lambda x:-x[1])[:7],len(data["perf"]),data["stats"],flush=True)
        snap(run)
        page.keyboard.press("Escape")
        page.wait_for_timeout(730)
        snap(run+"pause")
    browser.close()
    if errors:
        raise SystemExit(errors)
    if len(loads) != 2:
        print("Check screenshots: expected two GRIDLOAD events on 2.13+. Older builds only report frame gaps.")
