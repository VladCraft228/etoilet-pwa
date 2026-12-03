# e-Toilet

**e-Toilet** — a Ukrainian PWA for finding and reporting public toilets in Dnipro. It combines an interactive MapLibre map, Supabase-backed data, geolocation, walking routes, GIS analysis, and community reports.

**Live app:** https://etoilet.vercel.app

## Features

- Interactive public-toilet map for Dnipro
- Geolocation and nearest-toilet search
- Walking routes with distance and time information
- Address search and geocoding
- Toilet details, amenities, status, accessibility, and report counts
- Add and edit toilet locations
- Community reports and moderation tools
- Supabase authentication and real-time toilet updates
- GIS analytics, accessibility analysis, coverage, and optimization layers
- Installable PWA with offline shell, map tiles, and cached toilet data
- Ukrainian interface and responsive mobile-first layout

## Tech stack

- Vue 3 + TypeScript
- Vite 8
- Vue SFCs (`<script setup>`)
- MapLibre GL JS
- Turf.js
- Supabase
- Tailwind CSS 4
- vite-plugin-pwa / Workbox
- vue-toastification
- browser-image-compression

## Requirements

- Node.js 20 or newer
- npm
- A Supabase project

## Local setup

1. Clone the repository:

   ```bash
   git clone https://github.com/VladCraft228/etoilet-pwa.git
   cd etoilet-pwa
   ```

2. Install dependencies:

   ```bash
   npm install
   ```

3. Create a `.env` file in the project root:

   ```dotenv
   VITE_SUPABASE_URL=https://your-project.supabase.co
   VITE_SUPABASE_ANON_KEY=your-supabase-anon-key
   ```

   - `VITE_SUPABASE_URL` is the URL of your Supabase project.
   - `VITE_SUPABASE_ANON_KEY` is the project's public anonymous API key.

4. Start the development server:

   ```bash
   npm run dev
   ```

Vite exposes the app on the local network by default.

## Scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Start the Vite development server |
| `npm run build` | Run Vue/TypeScript checks and create a production build |
| `npm run preview` | Preview the built app locally |

## Production build

```bash
npm run build
npm run preview
```

The generated static files are placed in `dist/`. Configure the environment variables in the hosting provider before building.

## Supabase configuration

The app uses these environment variables for Supabase access:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`

Supabase is used for:

- Authentication
- Public toilet records
- Real-time record updates
- Reports
- Image storage or upload workflows
- Administration data

Use only the public anonymous key in the browser. Row Level Security (RLS) policies must protect all accessible tables and storage buckets.

## PWA and offline behavior

The app is registered for automatic service-worker updates through `vite-plugin-pwa`.

The production build:

- Uses an installable web app manifest
- Caches the application shell (`JS`, `CSS`, `HTML`, SVG, PNG, and WOFF2 files)
- Uses cache-first storage for OpenFreeMap styles and vector tiles
- Uses network-first storage for Supabase REST API responses
- Falls back to cached toilet data when the network is unavailable
- Cleans obsolete service-worker caches

PWA installation is available in supported browsers, such as Chromium-based browsers and Safari where applicable.

## Project structure

```text
src/
├── analytics/          GIS analytics and optimization UI
├── components/
│   ├── features/       Forms, search, reports, and onboarding
│   ├── map/            Map controls, popups, routes, and overlays
│   ├── ui/             Shared interface components
│   └── views/          Login and admin views
├── composables/        Map, auth, routing, geolocation, and realtime logic
├── services/           Supabase, geocoding, routing, and report services
├── assets/             Source assets
├── App.vue             Main application component
├── main.ts             Application and PWA bootstrap
├── supabase.ts         Supabase client configuration
├── types.ts            Shared TypeScript types
└── style.css           Global styles
public/                 Favicons and PWA icons
vite.config.ts          Vite build and PWA configuration
```

## Deployment

This repository can be deployed as a static Vite application on Vercel or another modern static host.

Before deploying:

1. Add the two `VITE_SUPABASE_*` variables to the hosting environment.
2. Build from Node.js 20 or newer.
3. Configure the host to serve `index.html` for client-side routes.
4. Enable HTTPS, because geolocation and PWA installation require secure contexts.

## Security notes

- Never expose a Supabase service-role key in `VITE_*` variables or browser code.
- Keep database operations protected by RLS policies.
- Validate location and report submissions in Supabase or a server-side function.
- Do not commit `.env`, credentials, or private keys.

## Contributing

1. Create a feature branch.
2. Keep Vue components and composables focused.
3. Run `npm run build` before opening a pull request.
4. Test the PWA and map behavior on mobile and desktop.
