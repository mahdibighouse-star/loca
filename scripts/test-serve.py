"""Checks that /ma/ serves the same apps: python3 scripts/test-serve.py"""
import json, pathlib, subprocess, sys, time, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
PORT = 8749
srv = subprocess.Popen([sys.executable, str(ROOT / 'scripts/serve.py'), str(PORT)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
get = lambda p: urllib.request.urlopen(f'http://127.0.0.1:{PORT}{p}', timeout=5).read()
try:
    for _ in range(50):
        try: get('/pro/'); break
        except OSError: time.sleep(.1)
    assert get('/ma/pro/') == get('/pro/'), '/ma/pro/ must serve the owner app'
    assert get('/ma/app/') == get('/app/'), '/ma/app/ must serve the renter app'
    for app in ('pro', 'app'):
        page = get(f'/{app}/').decode()
        assert '<script src="/config.js"></script>\n<script src="/assets/locale.js"></script>' in page, f'{app} must load locale.js after config.js'
        man = json.loads(get(f'/ma/{app}/manifest.ma.json'))
        assert man['start_url'] == man['scope'] == man['id'] == f'/ma/{app}/' and man['lang'] == 'fr', f'{app} Moroccan manifest'
finally:
    srv.terminate()

vercel = json.loads((ROOT / 'vercel.json').read_text())
rw = {r['source']: r['destination'] for r in vercel.get('rewrites', [])}
assert rw.get('/ma/pro/:path*') == '/pro/:path*' and rw.get('/ma/app/:path*') == '/app/:path*', 'vercel rewrites'
assert any(r['source'] == '/ma/' and r['destination'] == '/ma/app/' for r in vercel['redirects']), 'vercel /ma/ redirect'
sw = (ROOT / 'sw.js').read_text()
assert "const V = 'loca-v2'" in sw and "'/ma/pro/'" in sw and "'/ma/app/'" in sw, 'service worker keeps the /ma/ prefix offline'
assert '${BASE}/pro/#bookings/' in (ROOT / 'pro/index.html').read_text(), 'calendar link keeps the /ma/ prefix'
print('all serving checks passed')
