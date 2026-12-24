"""Turns left/right CSS into start/end so the same styles work right-to-left: python3 scripts/rtl-css.py FILE...
Left-to-right pages look identical. Only <style> blocks and .css files change, never scripts. A rule that centres with
translate(-50%) keeps its physical sides, because start/end would push it off-centre in Arabic."""
import re, sys

SIDE = {'left': 'start', 'right': 'end'}
RADIUS = {'top-left': 'start-start', 'top-right': 'start-end', 'bottom-left': 'end-start', 'bottom-right': 'end-end'}

def fix_block(body):
    if re.search(r'translate(X)?\(\s*-50%', body): return body
    body = re.sub(r'\b(margin|padding|border)-(left|right)\b(?=(-[a-z]+)?\s*:)', lambda m: f'{m[1]}-inline-{SIDE[m[2]]}', body)
    body = re.sub(r'\bborder-(top|bottom)-(left|right)-radius\b', lambda m: f'border-{RADIUS[m[1] + "-" + m[2]]}-radius', body)
    body = re.sub(r'(?<![\w-])(left|right)(\s*:)', lambda m: f'inset-inline-{SIDE[m[1]]}{m[2]}', body)
    body = re.sub(r'\b(text-align|float)(\s*:\s*)(left|right)\b', lambda m: f'{m[1]}{m[2]}{"inline-" if m[1] == "float" else ""}{SIDE[m[3]]}', body)
    return body

def convert_css(css):
    return re.sub(r'\{([^{}]*)\}', lambda m: '{' + fix_block(m[1]) + '}', css)

def convert_html(html):
    return re.sub(r'(<style[^>]*>)(.*?)(</style>)', lambda m: m[1] + convert_css(m[2]) + m[3], html, flags=re.S)

if __name__ == '__main__':
    for f in sys.argv[1:]:
        s = open(f, encoding='utf8').read()
        out = convert_css(s) if f.endswith('.css') else convert_html(s)
        open(f, 'w', encoding='utf8').write(out)
        print(f, sum(a != b for a, b in zip(s.splitlines(), out.splitlines())), 'lines changed')
