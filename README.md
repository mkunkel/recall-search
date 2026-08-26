# FDA Recall Search

A lightweight Ruby web app for searching active FDA product recalls. It downloads the FDA recall spreadsheet each morning, keeps active recalls in memory, and serves a simple search UI with autocomplete.

## Features

- Downloads the FDA recall XLSX daily at 9:00 AM Central (`America/Chicago`)
- Filters out recalls where `Terminated Recall` is `Terminated`
- Case-insensitive fuzzy search on brand names, company names, and individual product names
- Autocomplete suggestions while typing
- Tabular search results with date, company, brands, description, and reason

## Requirements

- Ruby 3.2+
- Bundler
- Docker (optional, for containerized deployment)

## Local development

```bash
bundle install
bundle exec puma -C config/puma.rb config.ru
```

Open [http://localhost:4567](http://localhost:4567).

On startup, the app loads data in this order:

1. `LOCAL_XLSX_PATH`, if set
2. `recalls-market-withdrawals-safety-alerts.xlsx` in the project root, if present
3. A live download from FDA.gov

## Docker

Build the image:

```bash
make build
```

Run the container:

```bash
make dev
```

This publishes the app at [http://localhost:3000](http://localhost:3000).

Or run directly:

```bash
docker build -t recall-search .
docker run --rm -p 4567:4567 recall-search
```

## Docker Compose

Use this service block in your compose stack (see also `docker-compose.example.yml`):

```yaml
services:
  recall-search:
    build: ./recall-search
    ports:
      - "4567:4567"
    environment:
      RACK_ENV: production
      PORT: 4567
    restart: unless-stopped
```

To use a mounted local spreadsheet instead of downloading from FDA:

```yaml
services:
  recall-search:
    build: ./recall-search
    ports:
      - "4567:4567"
    environment:
      LOCAL_XLSX_PATH: /data/recalls.xlsx
    volumes:
      - ./recalls-market-withdrawals-safety-alerts.xlsx:/data/recalls.xlsx:ro
    restart: unless-stopped
```

## Configuration

| Variable | Default | Description |
| --- | --- | --- |
| `PORT` | `4567` | HTTP port |
| `RACK_ENV` | `production` | Sinatra environment |
| `FDA_XLSX_URL` | FDA recall export URL | Override the download source |
| `LOCAL_XLSX_PATH` | unset | Load recalls from a local file instead of downloading |

## Endpoints

| Path | Description |
| --- | --- |
| `/` | Search UI |
| `/autocomplete?q=...` | JSON autocomplete suggestions |
| `/health` | JSON health/status payload for container checks |

## Testing

```bash
make test
```

## Data notes

The FDA spreadsheet columns are:

- `Date`
- `Brand-Names`
- `Product-Description`
- `Product-Types`
- `Recall-Reason-Description`
- `Company-Name`
- `Terminated Recall`

Brand and product lists use `, ` as the primary delimiter. Entries like `A, B, and C` are split correctly, with `and` stripped from the final item.

Some recalls list a short brand in `Brand-Names` and the full product list in `Product-Description`. Both fields are indexed for search and autocomplete.
