# Awesome Forecast

A weather forecast app built with Rails 8. Enter any US address and get current conditions plus a 5-day forecast.

## Requirements

- Ruby 3.4+
- SQLite 3.8+

## Quick Start

```bash
bundle install
bin/rails db:prepare
```

Run the app:

```bash
bin/rails tailwindcss:build
bin/rails server
```

Or with foreman (requires `watchman` for CSS live reload):

```bash
bin/dev
```

Visit `http://localhost:3000`

## How It Works

1. User enters an address (full address or just a zip code)
2. Geocoder converts it to coordinates using Nominatim (OpenStreetMap)
3. Weather data is fetched from Open-Meteo's free API (no key required)
4. Results are cached for 30 minutes per zip code using Solid Cache
5. A badge shows whether the result came from cache or was fetched live

## Stack

- **Rails 8.1** with Hotwire (Turbo Frames for partial updates)
- **Solid Cache** for database-backed caching
- **Tailwind CSS** for styling
- **Geocoder** for address → zip conversion
- **Faraday** for HTTP requests

## Design Decisions

**Why cache by zip code?** Weather doesn't change significantly within a zip code area, and it lets us serve cached results to different users searching for addresses in the same area.

**Why 30 minutes?** Balances freshness with API usage. Open-Meteo updates forecasts every 15-30 minutes, so this is plenty fresh.

**Why Open-Meteo?** Free, no API key required, combines data from multiple national weather services for best accuracy, and has generous rate limits.

**Why Solid Cache over Redis?** Ships with Rails 8, zero additional infrastructure, and for this use case the SQLite-backed cache works great.

**Why Nominatim for geocoding?** Free, no API key required, and good enough for US addresses.

## Future Ideas

- Weather alerts/warnings
- Hourly forecast breakdown
- Location autocomplete
- Recent search history
- Retry button on errors
