# Loca

A car rental platform in two apps: an owner dashboard to run the fleet, and a renter app to find, book and return a car.
Both work on desktop and phone and install to the home screen.

**Live demo, sample data:** [renter app](https://loca-rental.vercel.app/app/) · [owner dashboard](https://loca-rental.vercel.app/pro/)

![Owner dashboard, live board](docs/owner-dashboard.png)

![Renter app, home and car page](docs/renter-phone.png)

## Owner dashboard (`/pro/`)

- Live board: cars out, returns due, booking requests with accept and decline, a morning summary
- Schedule in day, week, two-week and month views, with a delivery planner on a map
- Cars with photos, damage marks, mileage forecast, winter tyre reminders and documents (registration, insurance,
  inspection) with expiry alerts
- Bookings with hand-over and return: photos, fuel, kilometres, condition marks and return charges taken from the deposit
- Clients with history and flags, messages with templates and scheduled sends, traffic fines matched to the driver
- Pricing by season and day, finance with CSV export, revenue and fleet use charts

## Renter app (`/app/`)

- Map of nearby cars, search by place, dates and category, availability calendar per car
- Car page with gallery, specifications, insurance, similar cars and compare
- Booking with extras, delivery, promo codes and loyalty discounts
- Trips: countdown, check-in photos, extend, report a problem, rate the car

## Stack

Plain HTML, CSS and JavaScript with no build step. Supabase for the database, sign-in and file storage, Leaflet with
OpenStreetMap for maps, anime.js for motion, hosted on Vercel.

## Run it locally

```bash
python3 scripts/serve.py 8741
```

Open http://localhost:8741/app/ and http://localhost:8741/pro/. The Moroccan version, in French and Arabic, is at
/ma/app/ and /ma/pro/. With an empty `config.js` both apps run in preview mode
on sample data, with no sign-in.

## Database

The schema lives in `supabase/migrations`. To run on your own project, link it and push the migrations:

```bash
supabase link --project-ref <your-project-ref>
supabase db push
```

Then put the project URL and publishable key in `config.js`.

## Layout

| Path | What it is |
| --- | --- |
| `app/` | Renter app |
| `pro/` | Owner dashboard |
| `assets/` | Theme, fonts, car photos, icons |
| `supabase/` | Database config and migrations |
| `api/ping.js` | Daily health call (Vercel cron) |
| `sw.js` | Offline cache for both apps |
| `DESIGN.md` | Design vocabulary |
| `FEATURE-MAP.md` | What is built and what is next |

## License

All rights reserved.
