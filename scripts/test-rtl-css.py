"""Checks scripts/rtl-css.py: python3 scripts/test-rtl-css.py"""
import importlib.util, pathlib

spec = importlib.util.spec_from_file_location('rtl', pathlib.Path(__file__).with_name('rtl-css.py'))
rtl = importlib.util.module_from_spec(spec); spec.loader.exec_module(rtl)

cases = {
    '.a{margin-left:4px;padding-right:2px}': '.a{margin-inline-start:4px;padding-inline-end:2px}',
    '.b{position:absolute;left:0;right:auto;top:0}': '.b{position:absolute;inset-inline-start:0;inset-inline-end:auto;top:0}',
    '.c{left:50%;transform:translateX(-50%)}': '.c{left:50%;transform:translateX(-50%)}',        # centred: stays as is
    '.c2{position:fixed;left:50%;top:0;transform:translate(-50%,0)}': '.c2{position:fixed;left:50%;top:0;transform:translate(-50%,0)}',
    '.d{text-align:left}.d2{text-align:right}': '.d{text-align:start}.d2{text-align:end}',
    '.e{border-left:1px solid;border-right-color:red}': '.e{border-inline-start:1px solid;border-inline-end-color:red}',
    '.f{border-top-left-radius:4px;border-bottom-right-radius:2px}': '.f{border-start-start-radius:4px;border-end-end-radius:2px}',
    '.g{float:left;background-position:left center;transform-origin:right}': '.g{float:inline-start;background-position:left center;transform-origin:right}',
    '@media (max-width:600px){.h{ margin-right: 0 }}': '@media (max-width:600px){.h{ margin-inline-end: 0 }}',
}
for src, want in cases.items():
    got = rtl.convert_css(src)
    assert got == want, f'\n{src}\n got {got}\nwant {want}'

html = '<style>.a{left:0}</style><script>el.style.left = "3px"; const s = `<i style="left:2px">`</script>'
assert rtl.convert_html(html) == '<style>.a{inset-inline-start:0}</style><script>el.style.left = "3px"; const s = `<i style="left:2px">`</script>'
print('all rtl-css checks passed')
