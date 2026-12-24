// Loca locale core, loaded by both apps right after config.js. The address picks the market (/ma/ is Morocco, the rest is
// Luxembourg) and the device picks the language. In Luxembourg every text is the English it is written in; in Morocco it is
// looked up in the French or Arabic word list (assets/i18n), and anything not found yet is listed in MISSING.
const MARKET = location.pathname.startsWith('/ma/') ? 'ma' : 'lu';
const BASE = MARKET === 'ma' ? '/ma' : '';                                       // prefix for links between the apps
const LOC_N = MARKET === 'ma' ? 'fr-FR' : 'en-GB';                             // numbers: 1 250, grouped with a narrow space
const ASKED = new URLSearchParams(location.search).get('lang');                // a ?lang=ar link opens it in Arabic and remembers it
if (MARKET === 'ma' && ASKED !== null) {
  if (ASKED === 'fr' || ASKED === 'ar') localStorage.setItem('loca-lang', ASKED);
  const q = new URLSearchParams(location.search); q.delete('lang');                       // read once: a later switch + reload must not be undone by it
  history.replaceState(history.state, '', location.pathname + (q.size ? '?' + q : '') + location.hash);
}
let LANG = MARKET === 'ma' ? (localStorage.getItem('loca-lang') === 'ar' ? 'ar' : 'fr') : 'en';
let LOC_D = {en:'en-GB', fr:'fr-MA', ar:'ar-MA'}[LANG];                         // dates: Moroccan month names in Arabic
window.I18N = window.I18N || {};
window.MISSING = new Set();

const miss = s => { if (!MISSING.has(s)) { MISSING.add(s); console.warn('[i18n] missing:', s); } };
const fill = (s, v) => v.length ? s.replace(/\{(\d)\}/g, (m, i) => v[i] ?? m) : s;
// t('Hi {0}', name): the text in the current language, with the values in place
function t(s, ...v){
  if (LANG === 'en') return fill(s, v);
  const o = I18N[LANG]?.[s];
  if (typeof o !== 'string') { miss(s); return fill(s, v); }
  return fill(o, v);
}
// tn(3, 'car') = '3 cars'; the word lists give every plural form the language has (Arabic has six), each with {n}
function tn(n, one, many = one + 's'){
  if (LANG === 'en') return `${n} ${n === 1 ? one : many}`;
  const o = I18N[LANG]?.[one];
  if (o == null) { miss(one); return `${n} ${n === 1 ? one : many}`; }
  if (typeof o === 'string') return `${n} ${o}`;
  return (o[new Intl.PluralRules(LANG).select(n)] ?? o.other).replace('{n}', n);
}
// amounts in Morocco: 1 250 DH, 1 250 درهم
const madFmt = (cents, digits = 0) => ((cents || 0) / 100).toLocaleString(LOC_N, {minimumFractionDigits:digits, maximumFractionDigits:digits})
  + '\u00a0' + (LANG === 'ar' ? 'درهم' : 'DH');

// chart axes and summaries: 12,5 k DH, 12,5 ألف درهم
const kMad = v => v >= 1000 ? (v / 1000).toLocaleString(LOC_N, {maximumFractionDigits:1}) + '\u00a0' + (LANG === 'ar' ? 'ألف درهم' : 'k DH') : madFmt(v * 100);

function applyLang(){ const h = document.documentElement; h.lang = LANG; h.dir = LANG === 'ar' ? 'rtl' : 'ltr'; }
function setLang(l){
  LANG = l; LOC_D = {en:'en-GB', fr:'fr-MA', ar:'ar-MA'}[l];
  localStorage.setItem('loca-lang', l); applyLang(); window.onLang?.();
}
if (MARKET === 'ma') { applyLang(); document.write('<script src="/assets/i18n/fr.js"></script><script src="/assets/i18n/ar.js"></script>'); }
// under /ma/ the install manifest is the Moroccan one, and links to the other app keep the /ma prefix
if (MARKET === 'ma') {
  const m = document.querySelector('link[rel=manifest]'); if (m) m.href = m.getAttribute('href').replace('manifest.json', 'manifest.ma.json');
  const keep = e => { const a = e.target.closest?.('a[href^="/pro/"], a[href^="/app/"]'); if (a) a.setAttribute('href', BASE + a.getAttribute('href')); };
  addEventListener('pointerdown', keep, true); addEventListener('focusin', keep, true);
}
