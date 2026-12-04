# Loca design notes

This file records the visual direction of the owner app so later screens stay consistent.

## Direction (pass two, 2026-11-10)

- **Product.** Loca is the counter and the car park of a small rental business on one screen: which car is out, who brings
  what back and when, what each car needs, what came in.
- **Character.** Exact, unhurried, showroom-lit.
- **World.** The rental counter at opening time: number plates, key tags, fuel gauges, and the car photographed on a lit
  turntable. Ink neutrals like asphalt at night, cobalt from the band of a European plate.
- **Moments.** The car on its lit turntable, with its condition marks placed on it (car page, live board spotlight).
  The schedule: one bar per rental and a line for now. Everything around them stays quiet.
- **Signature.** The number plate with its cobalt band, the same badge wherever a car is named.

Type: Jost 400 and 500 only, sentence case everywhere, no italic. Titles 500 with tight tracking; figures 500 with tabular
numerals. Exo 2 is kept for the wordmark alone. Colour: one accent (cobalt) for the primary action, the selection and the
one figure that leads; one ink tile among the counts; status colours only where they carry meaning. Icons take their text
colour, never a colour of their own.

UX added in this pass: a breadcrumb top bar, a command palette (Cmd or Ctrl K, or /) that finds cars, clients and bookings
and runs the common actions, an alerts drawer (late returns, emergencies, checks due, unread messages, today's hand-overs),
a Today agenda on the live board, a filter panel on the inventory, condition marks on each car (set on its page or at a
return), feature figures on the car page, a price breakdown and a horizontal progress on the booking page, and a tab bar
on phones.

## References from the owner (2026-11-10) and what was taken

| Reference | Taken | Left |
|---|---|---|
| micar unit page | Anatomy of a car page: large image with thumbnails, status and day rate, specification grid with icon tiles, dated reminder tiles, activity chart | Lavender palette, generic copy |
| AMMO and Dacia model pages | The car as hero on a lit stage, brand bold with the model lighter, pill controls | Configurator hotspots, marketing navigation |
| INSURE.AI | One filled count among quiet ones, the plate as a badge, a dense right rail | Dark-only theme, 3D car |
| bluwalk | The active rental card (car, client, key facts), revenue bars with the current month highlighted | Dark sidebar |
| DRIVO | Count tiles with a context chip, featured car with a thumbnail strip, week schedule with booking bars, message list, inventory cards and filters | Purple, the map, invented ratings and growth percentages |

Pass two took more from the same screens: the micar breadcrumb with a back arrow and the icon bar (search, alerts, owner);
the Dacia and AMMO hotspots on the car, used here for condition marks, and their row of large feature figures; the
INSURE.AI turntable under the car, its photo or condition switch, its parts list with counts and its step indicator; the
DRIVO filter column, its availability line on each car and its rent-details price breakdown; the bluwalk active-booking card
with its quiet spec rows. Still left: the purple and lavender, the map, avatars of people, ratings and growth percentages.

## Vocabulary (all in `pro/index.html`, section "Loca")

- `.car-stage`: every car sits on a lit studio floor (`--stage-a`, `--stage-b`), light in both themes so the dark
  cut-outs read. A car shows its own photos; until it has some, the cut-out of its category stands in
  (`assets/cut-<category>-<side|front>.webp`).
- `.car-name`: brand in bold, model lighter. `.plate`: the number plate badge. `.gauge`: fuel level, amber at 25% and under.
- Live board: `.kpi` counts (one ink, one tinted), `.spot` the car that is out with `.spot-thumbs`, `.rems` dated reminder
  tiles, `.sch` the schedule (one row per car, `.sch-bar` per rental, `.sch-now` line), `.figs` money figures, `.li.msg` messages.
- Inventory: `.toolbar` (search, category tabs, status), `.fleet-grid` of `.car-card`.
- Unit page: `.pics` thumbnails, `.unit-id` status and rate, `.specs` grid, live state, reminders, activity.
- Bookings: `.bk` one row per rental (small `.car-stage`, `.bk-car` name and plate, `.bk-who` client and days, `.bk-when` dates
  and places, `.bk-end` price and status). The same row is reused, without the client, under each client. Rental status pills:
  upcoming `.pill.acc` (the cobalt of a booked schedule bar), out `info`, returned `muted`, cancelled `bad`, plus `Late` in `bad`
  when a car is past its return time.
- Booking page: the client's name is the title; `.bk-id` car name and price under the stage, `.facts` for delivery and pickup,
  `.trail` the three steps (booked, handed over, returned) with the current one ringed.
- Hand over and return: `.ho` an inline form on the booking page, not a modal (`.fuel-in` range and readout, mileage, condition,
  `.pic` photo tiles with `.pic-x` to remove one). Once saved it becomes `.ho-rec`, a record card with gauge, mileage and photos.
- Clients: `.cl` a native `details` per client, `.cl-sum` rentals and total, `.cl-body` their rentals.
- Deliveries: one card per day, `.li.dv` rows led by the hour, then a small stage, the place, and a `Delivery` or `Pickup` tag.
- The car picker in the new-booking form shows each car's cut-out (`optIcon`).
- Shell: `.crumbs` in the top bar (section, then the car or client, with a back arrow on deep pages), `.search-trig` opens
  `.pal` (the command palette), `.bell` opens `.drawer` (alerts), `.chip-preview` marks preview mode, `.tabbar` on phones.
- Live board: `.agenda` the Today card (`.ag` rows: time, what, car and plate, client and place; late rows in `bad`).
- Condition: `.cond` on the car page and in the return form. `.cond-fig` holds the car picture with `.mk` numbered marks at
  stored positions; `.dmg` rows list each mark (part, kind, note, date). Marks live in `vehicles.damage` (jsonb).
- Car page: `.hl` feature figures (fuel, mileage, day rate, next check) under the stage; `.stage-wm` the plate set large
  and faint behind a cut-out; the stage switch (`Photos`, `Condition`) is a `.seg` in the card head.
- Inventory: `.filters` column (search, category, status, gearbox, price per day), `.cc-avail` availability on each card,
  a sort select above the grid.
- Booking page: `.stepper` horizontal progress under the title, `.rent` price breakdown (rate times days, adjustments,
  deposit, received, balance).

- Board, pass three (2026-11-19): the schedule on the board is `.sched.compact` (next 7 days, only cars with a booking,
  four rows until "Show all", "Open schedule" goes to the Schedule page, `#calendar`). Revenue is a line (`lineChart`,
  `.chart.line`: one cobalt line, faint area, the current month as a filled dot) with the change against last month,
  pending and invoices due below. `.occ` Fleet use: the average share of days out this month, then one thin bar per car.
  The three sit in `.cols3`. Red counts (`.nbadge`, the sidebar badge on Messages and Emergency, `.msg-btn` and `.bell`
  in the top bar, the tab bar) are for what needs the owner; neutral counts (Bookings) stay grey.

- Board, pass four (2026-11-19, from DRIVO): `.reqs` Requests above the Today agenda (a rental in status `draft`: who,
  which car, dates, total, Accept and Decline, a red clash line instead of Accept when the dates are taken); the request
  page shows step one, Requested, with the same buttons. `.k-trend` on the count tiles: the same count a week ago, from
  the rentals and checks in hand. The Out now card gets `.spot-specs` and `.free-chip` (how many of the same model are
  free). The Schedule page has Day (3-hour slots), Week, 2 weeks and Month (a column per week). Cars filter by colour
  family with `.fchip .sw` swatches (`COLS`, `colFam`). Inherited `.req` exists in the old CSS, hence `.reqs`.

## Renter app (`/app/`, 2026-12-02)

Rebuilt from the owner's phone reference (a map home and a single car page). Its own look, separate from the owner app:
the system font (SF Pro on Apple devices), white cards on #f2f2f4, one red (#f2433a) for the action, frosted glass for
what floats over a picture or the map (`.glass`, the search card, the dock, the price bar), light theme only.
- Home: a real street map (Leaflet with OpenStreetMap tiles, greyed with a CSS filter; the attribution is the one third-party
  name on screen and is required by the map licence), the pickup place as a red pin with the number of cars nearby, the
  cars as round markers with their cut-out, then the search card (pickup place, pickup date and time, red arrow),
  categories with cut-outs, the special offer on a photo, "Available cars" with sort and fuel chips and a carousel of cards.
- Car page: the car's photo full bleed (a real photo of the model in preview, the car's own photos when live, cut-outs
  after them), brand in spaced capitals over the model, rating, Turn around, thumbnails, Full cover, six specifications,
  and a glass price bar with Book now that opens the booking sheet (dates, rent details with the weekend offer, deposit).
- Dock: Home, Search, Trips, Profile; the active tab is a red pill with its label.
- Preview data only (ratings, map positions, power and top speed, the 20% weekend offer) is labelled by the
  "Preview, sample cars" chip and never shown from the live database. No interior shots: the stock ones show other makes.

- Pass five (2026-12-02). Owner: `.rcharges` and `#ho-charges` (return charges), `.dmg-fix` (quote, charge, repaired),
  `.tl` (car history), `.wt-row` (winter tyres), `.cfile` (client file), `.msgs` with `.bub` bubbles, `.tpls` and
  `.autos` (`input.sw` toggles), `.plan` (Leaflet map with `.stop-pin`, `.leg` drive times), `.pcal` (pricing days,
  `.season` and `.own` tints, booked as a bottom bar), `.mtbl` (finance), `.fm` (fine match), `.morning`, and a print-only
  `#print-root` for the driver letter. Renter: `.cal` (availability), `.trip-hero` and `.due`, `.acts`, `.ci-frame`
  (check-in with the cut-out as a guide), `.cmp` (compare), `.seg2`, `.ins-pick`, `.extras`, `.promo`, `.stars`, `.reward`.
  Settings the owner changes (prices, seasons, automatic messages, fines, drivers, staff) live in `owner_settings`.

- Car documents (2026-12-03): `.docs` card under the car's main card, `.doc` tiles (thumbnail or icon, name, number and file,
  an expiry pill: ok, warn under 30 days, bad when expired), dashed `.doc.missing` tiles for the grey card, insurance and
  inspection, and an inline `.doc-form` with a `.drop` file zone. `.appsw` is the Owner and Client portal switch in both apps.

## Motion

The inherited anime.js system, extended rather than replaced: on page entrance the car rolls in from the right
(`.car-stage img`), schedule bars draw from the left, gauges fill, tiles and rows cascade. In-page changes (a filter,
a thumbnail, a tab) swap at once and keep the focus; only the spotlight image slides. Reduced motion: plain swaps.
Booking rows join the row cascade and their cars roll in; a tab change cascades the rows again. A step taken on a booking
(handed over, returned, cancelled) is the one in-page change that animates: `settle()` brings in the new record card and the
trail, and the gauge fills. Long lists cap their stagger so the last row never waits more than about half a second.

## Rules that held up

- No pills or labels over the car image; status and plate sit beside it. Condition marks are the one exception: they are
  the content of that view, numbered, and listed below the picture.
- No invented numbers: figures come from the data. Preview mode says it is a sample fleet.
- One name per screen: the page title carries the car's name, the card below does not repeat it.
- A task done at the car (hand over, return) sits inline on the page it belongs to. Modals are kept for creating things.
- A form that can be re-rendered keeps what was typed in `U` (see `hoDraft`), so a photo or a refresh never wipes it.
- A note that must survive validation is not a `.field-err`: `validate()` clears those. Use `.notice` (see `#bk-clash`).
- `.page-head [data-act="newBooking"]` is hidden by an inherited rule; the new-booking action is `addBooking`.
- Known debt: the CSS before the "Loca" section still carries rules from the old public booking page (`.stage`, `.thumb`,
  `.when`, `.info`, `.chip`, `.seg`, and a bare `.done{grid-column:1/-1}` that stretched the booking stepper on phones).
  New class names must be checked against it until it is removed.
- Pass two rewrote type and case across the whole stylesheet (no italic, no uppercase labels, weights 400 and 500), so a
  new rule should not bring them back; the `.plate` badge is the one place with tracking and capitals.
