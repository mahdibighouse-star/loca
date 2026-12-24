// Checks assets/locale.js outside a browser: node scripts/test-locale.mjs
import {readFileSync} from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';

const code = readFileSync(new URL('../assets/locale.js', import.meta.url), 'utf8');
const load = (pathname, saved = {}, search = '') => {
  const store = {...saved}, written = [], urls = [];
  const ctx = {location:{pathname, search, hash:'#fleet'}, console:{warn(){}}, Intl, URLSearchParams, localStorage:{getItem:k => store[k] ?? null, setItem:(k, v) => { store[k] = String(v); }},
    document:{documentElement:{}, write:s => written.push(s), querySelector:() => null}, addEventListener(){}, history:{state:null, replaceState(st, t, u) { urls.push(u); }}};
  ctx.window = ctx; vm.createContext(ctx); vm.runInContext(code, ctx);
  return {run:s => vm.runInContext(s, ctx), ctx, store, written, urls};
};
const AR = {one:'سيارة واحدة', two:'سيارتان', few:'{n} سيارات', many:'{n} سيارة', other:'{n} سيارة', zero:'لا سيارات'};

// a ?lang= link is read once, then dropped from the address, so a later switch + reload is not undone by it
assert.deepEqual(load('/ma/app/', {}, '?lang=fr').urls, ['/ma/app/#fleet']);
assert.deepEqual(load('/ma/app/', {}, '?x=1&lang=ar').urls, ['/ma/app/?x=1#fleet']);
assert.deepEqual(load('/ma/app/').urls, []);
assert.deepEqual(load('/pro/', {}, '?lang=ar').urls, []);

// Luxembourg: English as written, values filled, nothing loaded
const lu = load('/pro/');
assert.equal(lu.run('MARKET + LANG + BASE'), 'luen');
assert.equal(lu.run("t('Hi {0}, {1} left', 'Sam', 3)"), 'Hi Sam, 3 left');
assert.equal(lu.run("tn(1, 'car')"), '1 car');
assert.equal(lu.run("tn(3, 'car')"), '3 cars');
assert.equal(lu.run("tn(2, 'day', 'days')"), '2 days');
assert.equal(lu.written.length, 0);

// Morocco, French by default
const fr = load('/ma/pro/');
assert.equal(fr.run('MARKET + LANG + BASE + LOC_D + LOC_N'), 'mafr/mafr-MAfr-FR');
assert.equal(fr.written.join('').includes('/assets/i18n/fr.js') && fr.written.join('').includes('/assets/i18n/ar.js'), true);
assert.equal(fr.ctx.document.documentElement.dir, 'ltr');
fr.run("I18N.fr = {car:{one:'{n} voiture', other:'{n} voitures'}, 'Hi {0}':'Salut {0}', week:'semaine'}");
assert.equal(fr.run("t('Hi {0}', 'Sam')"), 'Salut Sam');
assert.equal(fr.run("tn(0, 'car')"), '0 voiture');
assert.equal(fr.run("tn(2, 'car')"), '2 voitures');
assert.equal(fr.run("tn(2, 'week')"), '2 semaine');                          // a plain entry is used as is
assert.equal(fr.run('madFmt(125000)'), '1\u202f250\u00a0DH');
assert.equal(fr.run('madFmt(125050, 2)'), '1\u202f250,50\u00a0DH');
assert.equal(fr.run('kMad(12500)'), '12,5\u00a0k DH');                     // chart axes: thousands of dirhams
assert.equal(fr.run('kMad(800)'), '800\u00a0DH');
assert.equal(fr.run("t('Not translated yet')"), 'Not translated yet');
assert.equal(fr.run("MISSING.has('Not translated yet')"), true);

// Morocco in Arabic: saved choice, right to left, the six plural forms
const ar = load('/ma/app/', {'loca-lang':'ar'});
assert.equal(ar.run('LANG + LOC_D'), 'arar-MA');
assert.equal(ar.ctx.document.documentElement.dir, 'rtl');
assert.equal(ar.ctx.document.documentElement.lang, 'ar');
ar.run('I18N.ar = {car:' + JSON.stringify(AR) + '}');
assert.equal(ar.run("tn(1, 'car')"), 'سيارة واحدة');
assert.equal(ar.run("tn(2, 'car')"), 'سيارتان');
assert.equal(ar.run("tn(5, 'car')"), '5 سيارات');
assert.equal(ar.run("tn(11, 'car')"), '11 سيارة');
assert.equal(ar.run('madFmt(125000)'), '1\u202f250\u00a0درهم');
assert.equal(ar.run('kMad(12500)'), '12,5\u00a0ألف درهم');

// switching language saves it, flips the page and tells the app
let told = 0; fr.ctx.onLang = () => told++;
fr.run("setLang('ar')");
assert.equal(fr.store['loca-lang'], 'ar');
assert.equal(fr.ctx.document.documentElement.dir, 'rtl');
assert.equal(fr.run('LANG + LOC_D'), 'arar-MA');
assert.equal(told, 1);

// a ?lang= link opens the Moroccan version in that language and remembers it; Luxembourg ignores it
const link = load('/ma/pro/', {}, '?lang=ar');
assert.equal(link.run('LANG'), 'ar');
assert.equal(link.store['loca-lang'], 'ar');
assert.equal(load('/ma/pro/', {'loca-lang':'ar'}, '?lang=fr').run('LANG'), 'fr');
assert.equal(load('/ma/pro/', {}, '?lang=de').run('LANG'), 'fr');
assert.equal(load('/pro/', {}, '?lang=ar').run('LANG'), 'en');

console.log('all locale checks passed');
