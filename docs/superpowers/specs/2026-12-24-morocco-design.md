# Loca for Morocco: design

Date: 2026-12-24. Status: waiting for the owner's okay.

## Why

The owner wants a second version of Loca for the Moroccan market, in French and Arabic. My reading: it is for showing Loca to
Moroccan rental agencies and investors, so it has to look and read as if it was built for Morocco, with no trace of
Luxembourg or English. Like the current version, it stays a live demo on sample data: no payments, nothing reaches real
people.

## Goals

- Two new addresses on the same site: `/ma/pro/` (owner app) and `/ma/app/` (renter app).
- French by default, with a switch to Arabic (right-to-left). The choice is remembered on the device.
- Prices in dirhams, 20% VAT, and the company IDs Moroccan invoices need (ICE, RC, IF) as `[à compléter]` placeholders.
- Moroccan sample content: fleet, clients, places, car papers, seasons, fines, emergency numbers.
- WhatsApp as the main way to reach a client.
- The deposit (caution) records how it was left: cash, cheque or card hold.
- The Luxembourg version (`/pro/`, `/app/`) looks and works exactly as it does today.

## Non-goals

- A database for Morocco. `/ma/` always runs on sample data, even if `config.js` is later filled for Luxembourg (otherwise
  it would show the Luxembourg fleet in dirhams).
- Card payments (CMI or another processor), SMS or WhatsApp sending. Issue #4 stays open.
- Darija, English, or Arabic-Indic digits. Morocco writes 0-9, and so will the app.
- A separate brand. It is still Loca.

## Anti-goals (it fails even if it works)

- Any English word visible anywhere in `/ma/`: buttons, toasts, empty states, exports, page titles, tooltips.
- A broken right-to-left layout: overlaps, arrows pointing the wrong way, numbers or plates scrambled by text direction.
- Arabic that reads like a machine translation. It is written as Modern Standard Arabic with Moroccan words where they
  are the usual ones (كراء for renting, Moroccan month names). A native speaker should still read it before clients see it.
- A WhatsApp or phone link that could reach a real person. In sample mode those buttons say what would happen instead.

## Approaches

1. **One set of apps with a market switch (chosen).** The same two files serve both versions. The address picks the
   market (`/ma/` = Morocco), and the market picks the money, the sample data and the languages. Every piece of text
   goes through one lookup function, with French and Arabic word lists in separate files that only Morocco loads.
   Cost: every piece of text gets wrapped once, and future features need their French and Arabic lines written as
   they are built. Gain: every future feature lands in both versions, and a third market later is a word list plus
   market data.
2. **A copy of both apps for Morocco, translated in place.** Faster to start, but every later change has to be made
   twice, and the copies drift apart. Rejected because Loca is still changing every week.
3. **Translate the screen after it is drawn (replace visible text).** Smallest code, but grammar, plurals and numbers
   come out wrong and it breaks on text with values inside. Rejected.

## How it works (my calls)

**Market.** `MARKET` comes from the address: `/ma/...` is Morocco, anything else is Luxembourg. `vercel.json` rewrites
`/ma/pro/*` to `/pro/*` and `/ma/app/*` to `/app/*`. The local preview server (`python3 -m http.server`) cannot rewrite,
so a small standard-library script, `scripts/serve.py`, does the same on port 8741, and the README and the local preview
config use it. A `MK` object holds what differs per market: currency and number format, VAT rate, places and their map
points, the map's starting view, emergency numbers, the kinds of car papers, whether winter tyres apply (Luxembourg only),
default seasons, plate and ID formats, and the sample-data builder. Every link between the apps (Owner/Client switch, the
calendar link, the service worker's offline fallback, the install manifest) keeps the `/ma/` prefix.

**Text.** `t('English text', {values})` returns the English text in Luxembourg, so its screens stay identical, and looks
the text up in `assets/i18n/fr.js` or `assets/i18n/ar.js` in Morocco. `plural(n, one, many)` becomes a lookup that uses
the language's own plural rules (Arabic has six forms). Dates and numbers come from the browser's `fr-MA` and `ar-MA`
formats, which give Moroccan month names in Arabic. Amounts read `1 250 DH` in French and `1 250 درهم` in Arabic.
Exports (CSV, calendar file, contract, invoice) follow the language too. The sample content (car notes, messages,
incident text) is written in both languages and follows the switch, so an Arabic screen does not show French notes.

**Language switch.** "FR · العربية" in the owner app's sidebar footer and in the renter app's profile tab. It sets
`<html lang dir>`, saves the choice, and redraws in place.

**Right-to-left.** About 160 style rules use left/right. They become start/end rules, which look identical in
left-to-right, so Luxembourg does not change. Arrows and chevrons flip. Charts, the timeline, the map, plates, phone
numbers, amounts and dates stay left-to-right inside Arabic text, so they are not scrambled.

**Arabic font.** Jost has no Arabic letters. I add Readex Pro, a free geometric font that pairs with Jost, self-hosted like
the others: 3 weights (400, 500, 600), Arabic letters only, from Google Fonts, about 150 KB in total. The browser loads it
only when Arabic text is on screen.

**Car photos.** Each car type has one photo set, so the sample models have to match the photos. New photos made with the
owner's image tool (it uses their credits): Dacia Sandero (small car), Dacia Logan (saloon), Dacia Duster (SUV), Renault
Kangoo (van). Each gets a side and a front cut-out on a clear background plus one scene photo: 12 images. The premium car
keeps the current Mercedes photo. Clio and Peugeot 208 from the first list are dropped, because they would show a
Sandero photo.

**Sample data (all made up).**
- Fleet: 2 Sandero, 2 Logan, 2 Duster, 1 Kangoo, 1 Mercedes. Around 250, 280, 400, 450 and 1 500 DH a day. Deposit
  5 000 to 20 000 DH. Moroccan-style plates (`48213 | أ | 6`).
- Clients: Moroccan residents, two tourists, and one Moroccan living abroad home for the summer. ID card (CIN) or
  passport plus licence. Phones +212. Names checked so none is a known public figure.
- Places: Casablanca Mohammed V airport, Casa-Voyageurs station, Maârif, Marrakech Menara airport, Guéliz. The map opens
  on Casablanca.
- Car papers: carte grise, insurance, vignette (yearly tax), technical inspection.
- Seasons: summer (1 July to 31 August, when Moroccans living abroad come home), year end (20 December to 5 January).
  Winter tyres do not appear in Morocco.
- Fines: radar fines in dirhams.
- Emergency: Police 19, Royal Gendarmerie 177 (outside cities), Civil Protection 15, 112 from a mobile.

**WhatsApp.** On a client's file and on a booking, "WhatsApp" opens a chat with the client's number (`wa.me`). In sample
mode it shows a note instead, so no made-up number is ever dialled.

**Deposit method.** A booking gets a "Caution" field: espèces, chèque or empreinte carte. It shows on the booking, the
contract and the hand-over.

## Delivery

Four parts, each a pull request on the public repo, reviewed the way #12 was:
1. Groundwork: market switch, `t()`, language switch, right-to-left styles, Arabic font, `/ma/` addresses.
2. Owner app in French and Arabic.
3. Renter app in French and Arabic.
4. Moroccan content: photos, fleet, clients, places, papers, seasons, fines, emergency, WhatsApp, deposit method.

The owner deploys `main` when the four are in. The live site currently runs an older private build, so that deploy also
brings the cleanup (#11) and the calendar file (#12).

## Checks

- Luxembourg: before and after screenshots of every route at desktop and phone width must match.
- Morocco: every route in French and in Arabic, at 1440 and 390 wide. A script lists any text still in English (French
  screens) or any Latin words that are not names, brands or plates (Arabic screens). No overflow, no console errors.
- Any line missing from a word list shows up in the console in preview, so gaps are found while building.

## Left to the builder

The exact Arabic and French wording, the order of work inside each part, and how the word lists are split into files if
they grow large.
