"""Screenshots every screen of both apps, and compares two sets.
  python3 scripts/shots.py capture http://localhost:8742 OUTDIR [prefix] [langs]   prefix '/ma' and langs 'fr,ar' for Morocco
  python3 scripts/shots.py diff DIR_A DIR_B                                 lists screens whose pixels differ
Uses headless Chrome (desktop 1440 wide, narrow 500 wide, its smallest) with a fresh profile per shot, three at a time."""
import concurrent.futures as cf, os, pathlib, subprocess, sys, tempfile

CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
OWNER = ['dashboard', 'calendar', 'fleet', 'fleet/v1', 'listings', 'pricing', 'bookings', 'bookings/r1', 'bookings/q1', 'bookings/r7',
         'deliveries', 'contracts', 'clients', 'clients/c1', 'discounts', 'finance', 'fines', 'messages', 'messages/t1', 'emergency', 'stats', 'book']
RENTER = ['', 'search', 'trips', 'saved', 'profile', 'login']
WIDTHS = [1440, 500]

def shot(url, out, w):
    with tempfile.TemporaryDirectory() as prof:
        for _ in range(3):
            try:
                subprocess.run([CHROME, '--headless=new', f'--user-data-dir={prof}', '--hide-scrollbars', '--force-device-scale-factor=1',
                                f'--window-size={w},2400', '--virtual-time-budget=6000', f'--screenshot={out}', url],
                               capture_output=True, timeout=40)
                if os.path.exists(out): return out
            except subprocess.TimeoutExpired: pass
    return None

def capture(base, outdir, prefix='', langs=(None,)):
    os.makedirs(outdir, exist_ok=True); jobs = []
    for lang in langs:
        for app, routes in (('pro', OWNER), ('app', RENTER)):
            for r in routes:
                for w in WIDTHS:
                    name = f'{app}_{r.replace("/", "-") or "home"}_{w}' + (f'_{lang}' if lang else '') + '.png'
                    jobs.append((f'{base}{prefix}/{app}/' + (f'?lang={lang}' if lang else '') + (f'#{r}' if r else ''), os.path.join(outdir, name), w))
    with cf.ThreadPoolExecutor(3) as ex:
        res = list(ex.map(lambda j: shot(*j), jobs))
    print(f'{sum(map(bool, res))}/{len(jobs)} shots in {outdir}')

def diff(a, b):
    from PIL import Image, ImageChops
    bad = []
    for f in sorted(os.listdir(a)):
        if not f.endswith('.png'): continue
        pa, pb = pathlib.Path(a, f), pathlib.Path(b, f)
        if not pb.exists(): bad.append((f, 'missing')); continue
        A, B = Image.open(pa).convert('RGB'), Image.open(pb).convert('RGB')
        if A.size != B.size: bad.append((f, f'size {A.size} vs {B.size}')); continue
        box = ImageChops.difference(A, B).getbbox()
        if box:
            px = sum(1 for p in ImageChops.difference(A, B).convert('L').getdata() if p > 16)
            bad.append((f, f'{px} px differ in {box}'))
    for f, why in bad: print('DIFF', f, why)
    print(f'{len(bad)} of {len(os.listdir(a))} screens differ')

if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'capture': capture(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else '', tuple(sys.argv[5].split(',')) if len(sys.argv) > 5 else (None,))
    else: diff(sys.argv[2], sys.argv[3])
