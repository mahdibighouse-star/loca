# Loca feature map

What is built, what is left, and how each remaining feature is wired: the screen (UI), the flow (UX) and the data
(backend). Updated 2026-11-19. Read with `DESIGN.md` (vocabulary). The live site runs
in preview mode on sample data until a sign-up email sender is set up; the database (Supabase project `loca`) already
holds every table below.

Size: S about a day, M two to four days, L a week or more.

## Built

| Area | Owner app (`/pro/`) | Renter app (`/app/`) |
|---|---|---|
| Live board | counts with the change against last week, car out with specs and how many of its model are free, renter requests to accept or decline (with a clash check), Today agenda, compact schedule (next 7 days, expand, open), revenue line, messages with red count, fleet use, reminders | |
| Schedule | own page: every car, by day (3-hour slots), week, two weeks or month (a column per week), now line, legend | |
| Cars | inventory with filters (category, status, gearbox, colour swatches, price) and sort, car page with photos, condition marks, figures, live state, reminders, activity | marketplace list |
| Bookings | list with a Requests tab, new booking with clash check, a request page with accept and decline, booking page with stepper and rent details, hand over and return with fuel, km, photos and condition marks | |
| Clients, deliveries, emergencies | client files with their rentals, deliveries per day, open emergencies list | |
| Shell | sidebar with red counts, top bar with search (Cmd or Ctrl K), messages and alerts counts, phone tab bar | |
| Accounts | email and Google sign-in screens, owner approval | sign-in, sign-up, account |

## Built in pass five (2026-12-02, on the sample data)

| App | Feature | What it does | Live database |
|---|---|---|---|
| Owner | Return charges | fuel under the pickup level, kilometres over the allowance, lateness and new marks priced as the return is filled in; added to the bill, taken from the deposit | `rentals.charges` (migration `20261202120000_pass_five`), `payments` |
| Owner | Repairs | a quote per mark, charge it to the renter who brought it back, repaired with its cost as a spending | `vehicles.damage`, `expenses` |
| Owner | Car history | bookings, hand-overs, returns, marks, repairs, checks, spendings and fines, newest first | reads only |
| Owner | Maintenance forecast and winter tyres | "about 11 days at the current use" for checks due by kilometres; a winter tyre reminder per car from mid-October to March | `vehicle_checks` |
| Owner | Messages | two panes, unread counts, templates (pickup instructions, return reminder, key box code, thank you), automatic messages with what goes out next | `messages`, `threads`; settings in `owner_settings`; the sending job itself waits for an email or SMS sender |
| Owner | Client file | licence and its expiry, rentals, spend, client since, trusted or blocked, private notes | `clients.flag` (migration), `clients.notes` |
| Owner | Fines | date and plate find who had the car; a printable driver designation letter | `owner_settings` |
| Owner | Delivery planner | the day's stops on a map in order, drive time between them, a warning when they are too close, a driver per stop | `owner_settings` |
| Owner | Pricing | a month per car with each day's price, own prices for selected days, seasons in percent, how booked the month is | `owner_settings`; the renter app does not read these prices yet |
| Owner | Finance | received, pending, spent and net per month, money in and out, add a spending, CSV export for the accountant | `payments`, `expenses` |
| Owner | Morning summary | the day at a glance on the board, and a browser notification at 7:00 while Loca is open | none |
| Owner | Car documents | grey card, insurance, green card, inspection, road tax, purchase or lease, other: number, dates, a PDF or photo, view, edit, delete; missing essentials shown; expired and soon-due documents in the alerts and the board reminders | `vehicle_documents` and the `vehicle-docs` bucket (migration `20261203120000_car_documents`) |
| Both | App switch | Owner and Client portal in the owner sidebar (and the phone's More drawer); Client and Owner on the client portal's home, shown live only to owners; Install the app in the client portal's profile | none |
| Renter | Trip page | countdown to the return, what was noted at pickup, extend, report a problem (photos, emergency, 112), directions, documents | preview only: needs the renter booking flow live |
| Renter | Check-in photos | four guided photos over the car outline, the marks already on record | preview only: renter uploads to `handover-photos` need a policy |
| Renter | Availability and totals | a two-month calendar per car, the number of days, totals on cards, price pins, cars booked on the dates greyed | preview only: renters cannot read other rentals; needs a public availability view |
| Renter | Booking options | delivery to an address, extras, Standard or Full cover, promo codes, the fifth rental 10% off | preview only: prices to be checked by the server when booking goes live |
| Renter | Notifications, saved, compare, reviews, similar, recently viewed | the bell's sheet, a Saved page, up to three cars side by side, stars after a return, similar cars, recently viewed | saved and recent stay in the browser; reviews need a table |

## Left, in suggested order

Priority A makes the demo complete (works on the sample fleet, no backend change). B is what a real business needs
next. C waits for an outside provider or a later stage.

| # | Feature | Pri | UI (screen, parts) | UX (flow) | Backend | Size |
|---|---|---|---|---|---|---|
| 1 | Messages page | A | two panes: threads (`.li.msg`, red count) and the conversation (bubbles, car and booking chip, photo attachments); one pane at a time on phones | open a thread marks it read and clears the counts; reply box stays at the bottom; a thread links to its booking | `threads`, `messages` with RLS, realtime already on both; attachments in `client-docs/<profile>/` | M |
| 2 | Listings | A | grid of `.car-card` with price per day, week, month, deposit, minimum days, active switch | create from a car page or here; switch on to publish; the renter app updates | `listings` and the `public_listings` view (no plate or VIN) | S |
| 3 | Finance | A | revenue line (large), received, pending, invoices due; payments list; invoices list; expenses per car | filter by month; mark a payment received; add an expense from a car page or here | `payments`, `invoices`, `expenses` exist; invoice PDF later (see 9) | M |
| 4 | Stats | A | fleet use per car (as on the board, full list), revenue by category, average rental length, best clients | pick a period; tap a car to open it | read only, computed in the page | S |
| 5 | Renter booking | A | car page in the renter app (cut-out on the studio floor, specs, price), date picker, rent details as on the owner side, confirm | pick dates, see the total and deposit, sign in or sign up, send; the request appears in Requests on the owner board, and the renter sees it confirmed once accepted | change the `rentals` renter insert policy from status `booked` to `draft` (a request the owner accepts), add a server check of price and clashes (database function or edge function `quote`) | M |
| 6 | Renter rental page | A | the stepper (booked, with you, returned), return time, fuel and km at pickup, documents, message the owner | opened from the account; one tap to call or message | `rentals`, `handovers`, `contracts` read policies exist | M |
| 7 | Car documents with expiry (built in pass five, see above) | done | Documents tab on the car page (registration, insurance, inspection, tax), expiry date, file | upload, set expiry; expiring documents join the alerts drawer and reminders | `vehicle_documents`, bucket `vehicle-docs` | S |
| 8 | Discounts | B | list of codes and seasonal rates; a code field in the booking forms | create a code; it applies at booking and shows in rent details | `discounts` (owner only); validation must run server side (database function) because renters cannot read the table | M |
| 9 | Contracts and signatures | B | contract per booking: text from a template, versions, signature canvas for both sides, PDF | issued from the booking page, signed in the renter app; an extension creates version 2 | `contracts`, `contract_signatures`, `rental_extensions`, buckets `contracts` and `signatures`; PDF rendering in an edge function | L |
| 10 | Incident reports from renters | B | report form in the renter rental page (what happened, photos, emergency switch) | an emergency lands first on the owner board and in the alerts drawer | `incidents` and bucket `incident-photos` with renter insert policies | M |
| 11 | Expenses | B | form and list on the car page and in Finance | fuel, maintenance, insurance, tax, wash, parking, fine | `expenses` | S |
| 12 | Notifications | C | none on screen beyond the existing counts | booking confirmed, return tomorrow, document expiring, unread message, by email (later SMS or push) | needs an email sender (also unblocks sign-up), then the inherited `notify` edge function rewritten for these tables, with a cron | M |
| 13 | Online deposits and payments | C | pay or hold the deposit in the renter booking; payments screen for the owner | hold at booking, release at return, capture for damage | `payments` exists; a provider account and a webhook edge function (`pay` rewritten); payment-agnostic until chosen | L |
| 14 | Calendar feed | C | a "Subscribe" link on the Schedule page | the owner's phone calendar shows hand-overs and returns | inherited `ics` edge function rewritten | S |
| 15 | Team and roles | C | staff accounts with limited rights | invite by email, approve | `profiles.role` gains `staff`, policies widened | M |

## Design debt to clear alongside

- The renter app and the sign-in screen still use the first-pass style (italic, uppercase, two-tone titles). Bring them
  to the owner app's pass-two type and the plate signature when building 5 and 6.
- "Continue with Google" is shown but Google sign-in is not set up on the new project; hide it until it is.
- Older inherited CSS still sits before the Loca section of `pro/index.html` (see `DESIGN.md`, known debt).

## Switching the database on

Once an email sender is set up (Supabase, Authentication, Emails, SMTP): put the project URL and publishable key in
`config.js`, redeploy, sign up at `/pro/`, and approve the first owner with one SQL line:

```sql
update public.profiles set role = 'owner', approved = true where email = '<owner e-mail>';
```

Features 1 to 6 then work on real data with no schema change.
