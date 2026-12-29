#!/usr/bin/env python3
"""Portail de la Ligue, commandes et démarrage hors connexion.

npm run test:portal utilise Playwright et Chromium. BROWSER_CHANNEL permet
de choisir le canal du navigateur et BROWSER_EXECUTABLE_PATH son exécutable.
"""
import os
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
DESKTOP = [
    (1366, 768), (768, 432), (1024, 768), (800, 800), (1440, 1080),
    (1920, 1080), (3440, 1440), (768, 1024), (320, 568),
]
TOUCH = [
    (390, 844), (375, 667), (320, 568), (844, 390), (568, 320),
    (360, 740), (412, 915), (667, 375), (540, 720), (280, 650),
]


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def check_layout(page, sizes):
    page.evaluate("document.fonts.ready")
    for width, height in sizes:
        page.set_viewport_size({"width": width, "height": height})
        problems = page.evaluate("""() => {
            const portal = document.getElementById('screen-portal');
            const visible = [...portal.querySelectorAll('button,a,header,footer,p,h1,svg')]
                .filter(node => node.getBoundingClientRect().width);
            const issues = [];
            const name = node => node.id || node.getAttribute('class') || node.tagName;
            if (portal.scrollWidth > innerWidth || portal.scrollHeight > innerHeight)
                issues.push('défilement du portail');
            for (const node of visible) {
                const b = node.getBoundingClientRect();
                // Tolérance de quelques pixels pour le texte incliné et les filets.
                if (b.left < 0 || b.right > innerWidth + 1 || b.top < 0 || b.bottom > innerHeight + 1
                    || node.scrollWidth > node.clientWidth + 3 || node.scrollHeight > node.clientHeight + 2)
                    issues.push('débordement ' + name(node));
                if (!node.matches('button,a')) continue;
                const hit = document.elementFromPoint(b.x + b.width/2, b.y + b.height/2);
                if (!node.contains(hit)) issues.push('commande inaccessible ' + name(node));
                for (const other of visible) {
                    if (other === node || other.matches('svg')) continue;
                    const d = other.getBoundingClientRect();
                    if (Math.min(b.right,d.right) - Math.max(b.left,d.left) > 1 &&
                        Math.min(b.bottom,d.bottom) - Math.max(b.top,d.top) > 1)
                        issues.push('chevauchement ' + name(node) + ' / ' + name(other));
                }
            }
            return issues;
        }""")
        assert not problems, (width, height, problems)


def check_offline(page):
    # Le premier chargement installe le cache. Aucune session ni aucun cache
    # partagé avec le test précédent ne peut masquer un fichier manquant.
    page.wait_for_function("() => !!navigator.serviceWorker.controller")
    page.context.set_offline(True)
    response = page.reload(wait_until="load")
    assert response and response.ok and response.from_service_worker
    page.wait_for_function("() => window.MO?.app?.ui.currentScreen === 'portal'")
    assert page.locator('#rivages-title img').evaluate("image => image.naturalWidth > 0")
    assert page.evaluate("""async () => {
        const font = await document.fonts.load('700 16px BarlowStand');
        const art = await fetch('media/stand/avant-grille.webp');
        return font.length > 0 && art.ok && (await art.blob()).size > 0;
    }""")


def check_controls(page, touch):
    page.set_viewport_size({"width": 390, "height": 844} if touch else {"width": 1366, "height": 768})
    assert page.locator('.godot-launch-card').get_attribute('href') == 'godot3d/mecha-overdrive.html'
    assert page.locator('#atlasLaunch').get_attribute('href') == 'docs/atlas-rivages.html'
    assert page.locator('.season-actions a[href="docs/guide-circuit-zero.html"]').is_visible()
    assert page.locator('.season-actions a[href="docs/progression.html"]').is_visible()
    fly = page.locator('#zoneFly')
    if touch:
        page.locator('#zoneNext').tap()
        assert fly.get_attribute('href').endswith('#atlas=race.na_isles')
        page.locator('#zonePrev').tap()
        assert fly.get_attribute('href').endswith('#atlas=race.or_delta.OBO')
        page.locator('.lite-launch').tap()
        assert page.locator('#screen-main').is_visible()
        page.locator('.portal-back').tap()
        assert page.locator('#screen-portal').is_visible()
        page.keyboard.press('ArrowUp')
    else:
        page.locator('#atlasLaunch').hover()
        assert page.locator('#atlasLaunch.current').is_visible()
        page.locator('.godot-launch-card').hover()
    page.keyboard.press('ArrowDown')
    assert page.locator('.lite-launch.current').is_visible()
    page.keyboard.press('Enter')
    assert page.locator('#screen-main').is_visible()
    page.keyboard.press('Escape')
    assert page.locator('.lite-launch.current').is_visible()
    page.keyboard.press('ArrowUp')
    page.keyboard.press('ArrowUp')
    assert page.locator('#zoneFly.current').is_visible()
    page.keyboard.press('ArrowRight')
    assert fly.get_attribute('href').endswith('#atlas=race.na_isles')
    page.keyboard.press('ArrowLeft')
    assert fly.get_attribute('href').endswith('#atlas=race.or_delta.OBO')

    # Deux lectures identiques d'un stick maintenu ou d'une croix enfoncée
    # doivent déplacer le curseur une seule fois.
    page.evaluate("""() => {
        const pad = {axes:[0,0],buttons:Array.from({length:16}, () => ({pressed:false,value:0}))};
        navigator.getGamepads = () => [pad];
        window.dispatchEvent(new Event('gamepadconnected'));
        const ui = MO.app.ui;
        pad.axes[1] = 0.99;
        ui.pollPortal();
        ui.pollPortal();
        if (!document.querySelector('.godot-launch-card.current')) throw Error('stick maintenu');
        pad.axes[1] = 0;
        pad.buttons[13].pressed = true;
        ui.pollPortal();
        ui.pollPortal();
        if (!document.querySelector('.lite-launch.current')) throw Error('croix maintenue');
        if (document.querySelector('.nav-help kbd').textContent !== 'A') throw Error('légende manette');
        pad.buttons[0].pressed = true;
        ui.pollPortal();
        if (!document.querySelector('#screen-main.active')) throw Error('validation manette');
    }""")


def run(browser, url, touch, sizes):
    problems = []
    context = browser.new_context(has_touch=touch, locale="fr-FR", reduced_motion="reduce")
    try:
        page = context.new_page()
        page.on("pageerror", lambda error: problems.append(str(error)))
        page.on("console", lambda msg: problems.append(msg.text) if msg.type == "error" else None)
        page.goto(url, wait_until="load")
        page.wait_for_function("() => window.MO?.app?.ui.currentScreen === 'portal'")
        check_layout(page, sizes)
        check_offline(page)
        check_controls(page, touch)
        assert not problems, problems
        print("Tactile" if touch else "Ordinateur", len(sizes), "formats, cache et commandes OK", flush=True)
    finally:
        context.close()


if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=ROOT)) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            url = f"http://127.0.0.1:{server.server_port}/"
            with sync_playwright() as pw:
                browser = pw.chromium.launch(
                    channel=os.getenv("BROWSER_CHANNEL"),
                    executable_path=os.getenv("BROWSER_EXECUTABLE_PATH"),
                    headless=True,
                )
                run(browser, url, False, DESKTOP)
                run(browser, url, True, TOUCH)
                browser.close()
        finally:
            server.shutdown()
