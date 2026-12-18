# EQrento – landing page

Static website: HTML + CSS + JavaScript, no build step, no dependencies, no server-side code.
The draft runs on GitHub Pages; the final site will be served from SOLTIX's own dedicated server (OVH).

## Deploy

Upload **the contents of this folder** (`index.html` and the `assets` folder) to the web root of any static host
(own server – Apache / nginx, classic hosting via FTP / file manager, Netlify, Vercel, Cloudflare Pages, GitHub Pages, S3…).
`index.html` must be at the root of the site, with `favicon.ico`, `apple-touch-icon.png` and `site.webmanifest` next to it.
All paths are relative, so the site also works from a sub-folder.

Recommended server settings (most hosts do this by default):

- HTTPS on, redirect http → https
- gzip or brotli compression for `.html`, `.css`, `.js`, `.svg`
- long cache for `/assets/*` (e.g. 30 days); short or no cache for `index.html`
- correct MIME types: `.woff2` → `font/woff2`, `.webm` → `video/webm`, `.mp4` → `video/mp4`,
  `.svg` → `image/svg+xml`
- byte-range requests allowed (standard) so the testimonial video can start before it is fully downloaded
- unknown addresses answered with `404.html` and status 404 (GitHub Pages does it by itself; Apache:
  `ErrorDocument 404 /404.html`, nginx: `error_page 404 /404.html;`)
- if the server sends a `Content-Security-Policy` header, it must allow the demo form to reach Google:
  `connect-src 'self' https://script.google.com https://script.googleusercontent.com`

Open the site through a web server, not by double-clicking `index.html`: some browsers block the self-hosted fonts
and the video on `file://`.

**Live site = https://eqrento.com/ on SOLTIX's OVH server (since 5 Nov 2026).**
- A push to `main` still updates only the GitHub Pages **preview** (`static.yml`).
- The live site is updated only by the workflow **“Publish to eqrento.com (OVH)”** (`.github/workflows/deploy-ovh.yml`). It is manual, with a dry run by default.
  - Run it with `gh workflow run deploy-ovh.yml -f dry_run=false`, or from Actions → Run workflow, and **only after Łukasz's OK**.
  - It copies the repo (without `README.md`, `.github`, `.gitignore`) with `rsync` over SSH, sending only changed files. It deletes files that are gone from the repo, except server-only ones (`.well-known/`, `google*.html`, `BingSiteAuth.xml`, `yandex_*.html`).
  - It clears the Cloudflare cache when `CF_ZONE_ID` and `CF_API_TOKEN` exist, and checks that eqrento.com serves the new `style.css?v=`.
- Required secrets: `OVH_HOST`, `OVH_PORT` (optional), `OVH_USER`, `OVH_PATH`, `OVH_SSH_KEY`, `OVH_KNOWN_HOSTS`. The server side is described in `../eqrento-ovh/INSTRUKCJA-2-DOKONCZENIE-I-PUBLIKACJA.md`.
- While eqrento.com goes through the Cloudflare proxy with Email Obfuscation, the live HTML differs from the repo (mailto links rewritten). Verify with CSS/JS checksums or the `?v=` string instead.

**OVH move (4 Nov 2026):** the package for the programmer lives outside this repo, in `../eqrento-ovh/`. It holds:
- `eqrento-strona/` and `.zip` – this repo without `README.md`, `.github` and `.gitignore`;
- `nginx-eqrento.conf`, tested;
- `INSTRUKCJA-DLA-PROGRAMISTY.md`, in Polish.

The nginx config sends a **Content-Security-Policy with the SHA-256 hashes of the two inline scripts**:
- `document.documentElement.classList.add('js')` in `index.html` and both policy pages;
- the `<base href>` script in `404.html`.

If either script changes, recompute its hash, e.g. with
`perl -0ne 'print $1 if /<script>(.*?)<\/script>/s' index.html | openssl dgst -sha256 -binary | openssl base64`.
Then give the new header to the server admin, otherwise browsers block the script.

Never add a new inline script or inline event handler (`onclick="…"`); put the code in `main.js` instead.

The config also sends every old-site language path to `/`: `/en`, `/de`, `/es`, `/fr`, `/it`, `/sv`, `/pt` and everything under
them. Since 4 Dec 2026 **not `/pl` and `/nl`**: they are this site’s Polish and Dutch versions (an unknown page under them
goes to `/pl/` or `/nl/`); the rules for the server admin are in `../eqrento-ovh/INSTRUKCJA-3-STARE-ADRESY-NGINX.md`. The
old rule (with pl and nl) is NOT on the server (checked 4 Dec 2026: `/pl/kontakt` gives 404) – it must never be added.

## Structure

```
index.html
pricing.html           – the pricing page, https://eqrento.com/pricing (see “Pricing page” below)
case-study.html        – the BAC Polska case study (see “Case study page” below; preview only for now)
offers-contracts.html, equipment.html, transport.html, gps-telematics.html, service.html, warehouse.html,
equipment-sales.html, invoicing.html, ai-assistant.html
                       – the nine feature pages (see “Feature pages” below; preview only for now)
gps-telematics.html    – the NEW GPS & Telematics page (on main since 23 Nov 2026, LIVE since 24 Nov 2026; it replaced the
                         old one; also a separate offer for companies that want only the GPS module) – Wojtek's GPS page rebuilt in the site's look: GPS as a module of its own, a sample
                         overuse report with the home page's scissor lift, how it works, a live map of Europe, the device,
                         a savings calculator, a comparison, pricing (€4 per machine a month, minimum €100; device €69),
                         FAQ and a 30-day pilot on 10 machines. Own styles in assets/css/gps.css, script in
                         assets/js/gps.js (the calculator; the pilot form opens the visitor's e-mail program with a
                         message to Wojtek – the address is put together in the script, so it is not written out in
                         this public repository). Indexable, canonical https://eqrento.com/gps-telematics.
                         Its structure differs from the other feature pages on purpose. pricing.html points to it in the
                         „Only need GPS?” box. Its GPS prices (€4, €100, €69) are checked by check-prices.sh (see Pricing below)
privacy-policy.html    – Privacy Policy (see “Privacy Policy and Cookie Policy” below)
cookie-policy.html     – Cookie Policy
robots.txt, sitemap.xml – search engines (point to https://eqrento.com/; /offer/ is disallowed)
offer/<slug>/index.html – encrypted client offers (see “Client offers” below; not indexed, not in the sitemap)
pl/, nl/             – the Polish and Dutch versions of all the pages above, GENERATED by i18n/build.pl (see “Language
                         versions” below) – never edit them by hand
i18n/                  – the generator (build.pl), the translation tables (strings/*.txt) and the rules (README.md)
assets/js/lang.js      – English pages only: a Polish or Dutch browser goes to the same page in its language
404.html               – page for unknown addresses (GitHub Pages serves it automatically; works from the site root);
                         in Polish or Dutch for a browser set to it (assets/js/old-address.js)
favicon.ico            – browser tab / bookmarks (16, 32, 48 px), made from the EQ mark
apple-touch-icon.png   – iOS home screen (180 px)
site.webmanifest       – Android home-screen icons (round 192 / 512 px + maskable)
assets/css/style.css   – all styles; design tokens at the top (:root)
assets/js/main.js      – interactions and animations (all pages)
assets/js/pricing.js   – pricing page only: yearly / monthly, “Show only differences”, the plan shown on phones
assets/css/gps.css, assets/js/gps.js – the new GPS & Telematics page only (gps-telematics.html)
assets/img/screens/gps-europe-*.jpg – that page's live map: the app menu and map buttons of gps-*.jpg + OpenStreetMap
                         tiles (zoom 5, grey as in the app) with made-up machines. The credit “© OpenStreetMap contributors”
                         on the picture must stay (the map's licence). gps-europe-phone-*.jpg = the same picture without
                         the app menu (272 px cut on the left of the 1720 px source), for phones. Its source page and the
                         steps to remake both are in ../gps-landing/mapa-europy/ (outside this repository)
.github/scripts/check-prices.sh – stops the preview and the publish when the plan or GPS prices differ between pages
assets/fonts/          – Sora (variable, self-hosted, latin + latin-ext)
assets/img/            – images, client logos, og-image.png (1200×630 link-preview picture)
assets/icons/          – SVG icons, logo-light.png (footer logo, all white), icon-192/512 and icon-maskable-512 PNGs
assets/logos/          – partner logos for the Integrations section (the companies' own files, unchanged)
assets/video/          – testimonial video (mp4 + webm fallback)
```

## Sections (in page order) and menu

Hero (on phones: headline, lead, collage, checklist, button – CSS grid + `display: contents`, see “phones: the collage comes right after the lead” in style.css; the violet label above the headline has the button's height, type and padding there, both centred – Łukasz, 9 Nov 2026) → client logos → Why EQrento (“Between a basic spreadsheet and a complex ERP system”) → Platform
(“One platform…”) → How it works (“Six interconnected stages…”, pinned horizontal scroll) → Key features and
competitive differentiators → Telematics (“Telematics that safeguards your billing”) → Integrations (“Open API first.
Connectors included.”, added 5 Nov 2026 from Wojtek's design) → Testimonial → Pricing teaser (`id="pricing"`, four mini
tiles and the way to pricing.html) → FAQ → footer. (The closing “See it on your kind of fleet” section was removed on 4 Nov 2026 – Łukasz.)
Menu: Home, Why EQrento, How it works, Key features, Case study, Pricing, FAQ (header, mobile menu and footer follow the page order; the Platform section has no menu link).
“Case study” and “Pricing” in the menu and the footer lead to their pages (`case-study`, `pricing` – relative links); the
other items are sections of the home page (`./#why` etc. on the other pages). “Key features” in the header is a button
that opens the list of the feature pages (see “Feature pages”); in the footer's System list it still leads to the
section. With 7 items, one of them with an arrow, the gaps between them are 36px, 21px up to 1440px and 17px up to
1320px, so the header logo keeps its 246px from ~1320px up (239px at 1280, 197px at 1201).

## Pricing page (pricing.html, since 5 Nov 2026)

- **Address:** https://eqrento.com/pricing. The OVH server answers `/pricing` with pricing.html (`try_files $uri $uri.html`),
  and so does GitHub Pages. All paths and links are relative, like on the other pages, because the GitHub preview lives
  under `/eqrento_landing_page/`.
- **Old addresses** of the previous site, `/en/pricing`, `/pl/pricing` and `/de/pricing` (5 Nov 2026):
  - Since 4 Dec 2026 `/pl/pricing` is the Polish pricing page (generated by i18n/build.pl, see “Language versions”);
    only `/en/pricing` and `/de/pricing` still redirect.
  - `en/`, `pl/` and `de/pricing.html` are one identical page with an instant `<meta http-equiv="refresh">` to
    `../pricing` and a canonical to https://eqrento.com/pricing.
  - The relative link also works on the preview. No script is used, because of the CSP.
  - A real 301 needs the server: the nginx rule is ready in `../eqrento-ovh/nginx-eqrento.conf`, above the language rule.
- **Old language versions** `/en/`, `/pl/`, `/de/`, `/es/`, `/fr/`, `/it/`, `/nl/`, `/sv/`, `/pt/` (9 Nov 2026, live):
  - Since 4 Dec 2026 `/pl/` and `/nl/` are the site’s own Polish and Dutch versions; an unknown old page under them
    (`/pl/kontakt`) goes to `/pl/` or `/nl/` (old-address.js). The rest below is about the other seven folders.
  - Each folder has the same `index.html`: an instant meta refresh to `../` (the home page) and a canonical to
    https://eqrento.com/.
  - Before it, `/pl/`, `/en/` and `/de/` answered “403 Forbidden”: the folders exist for the old pricing addresses but
    had no index page. The live server does not have the language rule from `nginx-eqrento.conf` (`/es/` was a 404).
  - Deeper old pages (`/pl/kontakt`, `/en/contact` …) get the 404 page, and `assets/js/old-address.js` on it sends any
    address under those nine folders to the home page (9 Nov 2026, live). Other unknown addresses keep the 404 page.
  - A real 301 for all of them needs the language rule on the server. The publishing account cannot add it (no sudo;
    the site's nginx config is not reachable from it – see the read-only step in `check-ovh-ssh.yml`). The
    instructions for the server administrator are in `../eqrento-ovh/INSTRUKCJA-3-STARE-ADRESY-NGINX.md`.
- **Order:**
  1. H1 + switch: one state for the cards and the table header (pricing.js).
  2. The four plan cards.
  3. “Compare all EQrento features” (`id="compare"`), always open.
  4. The telemetry and AI Assistant notes, then the EUR / VAT / unit note. Each note's title and text are separate
     paragraphs (a grid): on phones the title sits beside the icon and the text runs under both (Łukasz, 9 Nov 2026).
  5. Pricing FAQ: only questions with an answer in the existing copy; the four without an answer were left out.
  6. The closing “Book a 30-minute demo”.
- **Table:**
  - `thead` holds the plan and its price (no buttons – Łukasz, 5 Nov 2026) and sticks under the page header
    (84 / 72 / 64px).
  - “Show only differences” (`aria-pressed`) hides the rows where all four plans have the same value and the categories
    left empty – worked out from the cells (`y`, `n` or the text). No row is marked by hand, so new rows need nothing extra.
  - Below 768px all four plans stay in one view, as the home page's table was before the pricing page (Łukasz, 9 Nov
    2026; it replaced a one-plan switch): each feature name on its own line above its four plan cells, the plan names
    stuck under the page header (their prices hidden below 641px – they are on the cards right above). CSS only. The
    explicit ARIA roles in the markup (`role="table"`, `rowgroup`, `row`, `columnheader`, `rowheader`, `cell`) keep it a
    table for screen readers – give new rows the same roles.
- **Cards:** the price with “/month” and, right under it, “billed yearly” / “billed monthly” beside the figure; Enterprise
  has “tailored to your fleet” under “Ask for a quote”. Each card is a subgrid of 7 rows.
- **Copied parts:** the header, mobile menu, footer, cookie banner and the demo dialog are copies of the ones in index.html
  (relative links back to the home page). Change them in every page.
- **Prices:**
  - They are in two pages: index.html (teaser, yearly, `<b data-price="…">`) and pricing.html (cards and table header,
    `data-price` + `data-yearly` + `data-monthly`).
  - The Essential price is also in pricing.html's title and descriptions (“from €199/month”) and in the home FAQ (“Plans
    start at €199 a month”).
  - The new GPS & Telematics page (gps-telematics.html) quotes the Essential price as
    `<span data-price-quote="essential">€199</span>`; the check compares that too.
  - The GPS module: €4 per machine a month, minimum €100, device €69. The source is the line
    `const PER_MACHINE = 4, MINIMUM = 100, DEVICE = 69;` in assets/js/gps.js (the calculator). Every other place is
    marked `<span data-price-quote="gps-month">€4</span>` (`gps-minimum`, `gps-device`): gps-telematics.html and
    pricing.html, including the €69 device in the Connected and Enterprise plans (the same device). The check compares
    the marks with gps.js, finds a current GPS price written without its mark on those two pages, checks the GPS
    page's title and descriptions (“from €4 per machine per month”), and recomputes the four examples under its
    price cards and the calculator's result written in the page for the default values. To change a GPS price: gps.js,
    every mark, the descriptions, the examples and the calculator's default result – the check lists what is left.
  - Change a price in every place. `bash .github/scripts/check-prices.sh` checks them and runs before every preview and
    publish – a difference stops both.
- **Demo requests:** from pricing.html the `page` field is `/pricing`. The card buttons send `source` “pricing – <plan>”,
  the bottom button “pricing page – bottom”.
- **Home teaser:** four tiles (plan, price with “/month” over “billed yearly” beside it, fleet limit, “Unlimited users and
  branches”) and one button, “Compare plans and features” (Łukasz removed the “Book a demo” next to it on 5 Nov 2026).
  Four in a row above 1100px, 2 × 2 below, and on phones (≤ 640px) one under another at full width, as the plan cards
  were before (Łukasz, 9 Nov 2026) – with larger type and the “/month · billed yearly” pair beside the figure.

## Feature pages (nine pages, since 10 Nov 2026)

- **NOT on eqrento.com until Łukasz approves them** – preview only, like the case study.
- **What:** one page per module of Key features, from Wojtek's list `EQrento_moduly_funkcje_dla_strony.md` (10 Nov 2026):
  `offers-contracts`, `equipment`, `transport`, `gps-telematics`, `service`, `warehouse`, `equipment-sales`,
  `invoicing`, `ai-assistant`. **offers-contracts.html is the pattern** (Łukasz accepted its look on 10 Nov 2026); the
  other eight have the same head, shell and section order, with their own texts. All texts are English drafts written
  from Wojtek's Polish list, for his check.
- **Page order** (classes `mod-*`, “FEATURE PAGES” in style.css):
  1. the benefit (H1, class `h2`, as on the pricing page), the lead, two buttons, the plan line and the module's
     screenshot in the Key features window frame (`.features__screen`);
  2. “What it does for you” – four points;
  3. “All features” – one card per group; `.mod-tag` where a feature starts above Essential, `.mod-tag--plain` for a
     note such as “Poland”;
  4. “Works with the rest of EQrento” – link cards to the neighbouring modules;
  5. the plan box with the demo button and “Compare plans”.
  No prices on these pages (prices live in index.html and pricing.html only). No reveal animations, no page script.
  Every heading on these pages is balanced (`.mod-page .h2 { text-wrap: balance }`), so no heading ends in a lone word.
- **Fixed counts:** every page has four points, three groups in “All features” (the grid has three columns) and three
  “Works with” cards. Keep the counts, or change the grids in style.css.
- **Plan of each module** – it appears in the plan line under the buttons, in the lead of “All features” and in the
  plan box, and must match pricing.html:
  - Offers & contracts, Equipment, Invoicing – “Included in every plan”; tags mark what starts above Essential
    (Equipment: QR code = Complete, the GPS map and telemetry devices = Connected; Invoicing: multiple currencies and
    rental time from the protocols = Complete, fuel, cleaning and approved overtime = Connected; Offers: sales
    offers = Enterprise).
  - Transport, Service – “From the Complete plan”; tags mark what starts higher (fuel and cleaning to the invoice, the
    salesperson in the driver's job, supervisor approval = Connected). The Service plan box also says what is already
    in Essential (service reminders, fault reporting, repair history – the three rows of the comparison table).
  - GPS & Telematics – since 24 Nov 2026 its own page with its own GPS prices (see the Structure list), not the
    plan box.
  - Warehouse (WMS), Equipment sales – “In the Enterprise plan”, no tags.
  - AI Assistant – “A paid add-on in every plan”, no price; the third group lists Wojtek's example questions.
- **Screenshots:** each page shows its module's screenshot from `assets/img/screens/` (the four sizes of the home tab),
  cropped by CSS to one ratio. Equipment sales has no screenshot of its own and shows the Equipment one, like its tab
  on the home page.
- **Icons of the point cards:** `report.svg`, `users.svg` and `telematics.svg` in `assets/icons/` are orange copies
  (fill `#EDA532`) of the white icons in `assets/icons/platform/` – the same shapes, made for these pages.
- **The plan line** (`.mod-hero__plan`) is a flex row with the tick: keep its text plain (a `<span>` inside becomes a
  separate flex item with a gap).
- **Menu:** “Key features” in the header is a button (`.nav__toggle`) that opens the list of the nine pages
  (`.nav__menu`; main.js: click, Enter or Space; Esc, a click elsewhere or tabbing out close it; without JavaScript it
  opens on hover and focus). In the mobile menu the list folds out (`.mobile-menu__toggle`). The footer has a
  “Key features” column (`.footer__col--features`; a row of columns on tablets and phones). On the home page
  `data-spy="#features"` keeps the button marked while the Key features section is on screen.
- **The list of the nine pages is written in every page** – in the header list, the mobile menu and the footer column
  of index, pricing, case-study, the two policy pages and the nine feature pages (14 files). To add, rename or remove
  a page:
  - change the three lists in all 14 files, and the “Works with” cards that point to it;
  - on the page itself mark the button `is-active` and its three links `aria-current="page"`;
  - add the “More about …” link (`.feat__more`) to its tab in Key features on the home page. The link stays in one
    piece; on phones narrower than 360px it may wrap, because the longest ones are wider than the tab's text;
  - add it to sitemap.xml.
- **The shared shell** (head, header, mobile menu, footer, demo dialog, cookie banner) of the eight newer pages is a
  copy of the one in offers-contracts.html; only the title, description, address and the current-page marks differ.
  Change the shell in every page, as for the other copies of index.html's parts.
- **Copy rules for these pages** (and the same facts everywhere on the site):
  - overuse goes on the invoice after the office approves it – never “automatically” (Łukasz, 9 Nov 2026), although
    Wojtek's list says automatic;
  - an offer takes “under a minute”, as on the home page (the list says 30 seconds);
  - telematics detects work over the daily limit, at night, on weekends and on holidays – NOT work outside an agreed
    area and NOT work after a return was reported (Łukasz, 17 Nov 2026: “nie”; removed from the GPS page, the home page
    and pricing);
  - the mobile app is written as “Android and iOS” (Łukasz, 17 Nov 2026: Android today, iOS any moment – describe all
    platforms), plus “protocols via a link on any phone”; no re-rental, customer portal or cash register;
  - EQrento's own telemetry device is Teltonika hardware (they use Teltonika devices only);
  - Comarch and Asseco Wapro are named without product names (Łukasz, 17 Nov 2026);
  - AI Assistant is “a paid add-on”, with no price;
  - plan tags must match pricing.html (the comparison table decides when Wojtek's list says something else – confirmed
    by Łukasz on 17 Nov 2026 for the Equipment map, sales offers, the Service plan box and the salesperson).

## Case study page (case-study.html, since 9 Nov 2026)

- **NOT on eqrento.com until Łukasz approves it** („Stronę umieść tylko w Github dopóki nie uznam, że może zostać
  opublikowana”). An OVH publish sends the whole main branch, so before any „publikuj” ask whether the case study (and
  the “Case study” links in the menus and footers) may go live too.
- **What:** Wojtek's BAC Polska case study (`bac-case-study.zip`, 5 Nov 2026), rebuilt in the site's own styles: white
  cards on the page grey, navy (the logo mark) for the highlighted cards, violet labels, orange only for the buttons and
  the flagged overuse. His texts, with the site's typography (curly quotes, `&nbsp;`) and “telemetry data” for the data.
- **Address:** `/case-study` (case-study.html, served like /pricing); in sitemap.xml. Header, menu, footer, cookie banner and
  demo dialog are copies, as on the pricing page.
- **Drafts:** the quotes of Gerben Slooijer and Rafał Lenartowicz must be approved by them word for word before the page
  goes live (Wojtek's note) – marked “DRAFT” in the HTML.
- **Order:** hero (label, H1, lead, two buttons, the client card with the BAC logo from the client logos) → yard photo with
  an example of a flagged rental → four results → the story (chapter list sticky on the left above 1200px; challenge, how
  it works with four steps and a drawn EQrento screen, control, one system, what changed) → the owner's quote (navy
  card) → the rental desk (a quote and what the team values) → free hours audit.
- **Photos:** Wojtek's JPGs as WebP in `assets/img/case-bac/`. The yard photo has two crops in a `<picture>`: 2:1 from
  641px up (1024 / 1536px) and 4:5 on phones (720px; there the example card sits half over its bottom edge). Site photo
  4:3 at 700 / 900 / 1350px, Gerben 4:5, Rafał a 168px square. The JPG masters stay in Wojtek's zip, not in the repo.
- **Free hours audit:** “Request a free audit” opens the demo form as an audit request – `data-demo-kind="audit"`
  (main.js, `KINDS`) swaps the heading, lead, button, thank-you line and e-mail wording; any other button brings back the
  demo texts. `source` “case study – free hours audit”. “Get a free hours audit” in the hero only scrolls to that box.
- **No reveal animations and no page script** (main.js plays the reveals on the home page only).

## Language versions (pl/, nl/, since 4 Dec 2026)

- **What (Łukasz, 4 Dec 2026):** the whole site in Polish and Dutch too, every page. The language list (EN · PL · NL)
  sits next to “Book a demo” in the header and above the button in the phone menu: a drop-down whose button shows the
  flag and two-letter code of the current language (`assets/icons/flags/`; until the second round three buttons side
  by side, as in the Podesty Rentals offer). A browser set to Polish opens the Polish site, Dutch → the Dutch site, any
  other language → English.
- **Second round (4 Dec 2026; main 64fc1ca, live the same day after his „Tak, publikuj”: publish 847a2da = the live
  0de5ca1 + 64fc1ca without the case study, main merge 14e5550; all 39 live pages checked byte for byte):** no „WMS” on any page in any language
  (“Warehouse” / „Magazyn” / „Magazijn”), “Request a pilot” (was “Order a pilot”), the footer line “Crafted with grit
  in Poland …” stays English in every language, the FAQ tiles have an 8px gap as in the offers, the language drop-down,
  “Compare plans and features” fits 360px phones, and the pictures of the home page's feature tabs show in Polish and
  Dutch (the build now also points `data-photo` / `data-screen` one folder up).
- **Live since 4 Dec 2026** (publish 0de5ca1 = the live f061f40 + d62a618 and 0eb98c8 without the case study; main
  merge a37a1bf). Łukasz answered the translation questions first („Po moich odpowiedziach”); his answers are in
  `i18n/README.md`. Checked live: all 39 pages identical to the repo once Cloudflare's e-mail obfuscation is undone,
  a Polish browser lands on `/pl/`, “EN” keeps English, `/pl/kontakt` → `/pl/`, `/case-study` and `/pl/case-study` 404.
- **How:** English stays the source in the root. `pl/` and `nl/` are generated by `perl i18n/build.pl` from the English
  pages and the translation tables `i18n/strings/*.txt` – never edit `pl/*.html` or `nl/*.html` by hand. The same file
  names: `eqrento.com/pricing` → `/pl/pricing`, `/nl/pricing`. Every page has `hreflang` links to its three versions
  (+ `x-default` = English), its own canonical and `og:locale`; the sitemap lists all three. The rules, the decisions
  (Polish „Ty”, Dutch „je”, prices in euro in every language, „Umów demo”), the style guide and the glossary are in
  **`i18n/README.md`**.
- **Changing a page:** edit the English page, run `perl i18n/build.pl` (a new or changed English text becomes an
  entry with empty `pl:` / `nl:` in the tables; until it is filled it shows in English on the Polish and Dutch page),
  fill the translations, run the build again, commit everything together. Texts that scripts write are translated in
  the scripts themselves: `main.js` (`eqT`: menu button, demo form messages, “On this page”), `gps.js` (the calculator,
  with Polish/Dutch number formats) and `old-address.js` (the 404 page).
- **Browser language:** `assets/js/lang.js`, in the `<head>` of the English pages only: the browser’s first language
  pl/nl → the same page in that language at once (`location.replace`, query and #hash kept). Not when the visitor
  came from another page of the site (a click on “EN” keeps English), never from a Polish or Dutch page (search
  engines and shared links get what they asked for), nothing stored. An external file: the CSP allows no new inline
  script.
- **Checks:** `perl i18n/build.pl check` (also run by the preview as a warning and by the publish as a stop): every
  generated page up to date, every text translated. `check-prices.sh` compares every marked price on the Polish and
  Dutch pages with the English page (Polish “199 €”, Dutch “€199”) and looks for dollars there too.
- **Publishing:** the publish branch is made from the live commit (without the case study), so run
  `perl i18n/build.pl` **on that branch** before the publish and commit the result: `pl/` and `nl/` must be generated
  from the English pages that go live (the build removes the generated `pl/case-study.html` and `nl/case-study.html`
  when `case-study.html` is not in the root). The publish workflow stops if they are not up to date.
- **Cache busting:** the generated pages copy the `?v=` of the English pages – bump it there, then run the build.
- **Layout:** Polish and Dutch texts are often longer. Checked on 4 Dec 2026 on all 42 pages at 1920, 1440, 1366,
  1280, 1201, 1024, 768, 390, 360 and 320px (nothing sticks out, no sideways scroll). Translations were shortened where
  a box has fixed room (buttons, chips, table cells, card titles). `style.css` has three rules for the rest: on phones a
  Polish or Dutch button label that does not fit wraps to a second line inside the button (“phones, Polish and Dutch
  pages”, not on the English pages); the CTA of the EQrento card on the home page is a little wider in Polish and
  Dutch from 1201px, and its label wraps at 1201–1279px in every language (the English arrow used to be cut off there);
  `gps.css`: less padding in the three problem cards at 768–849px. Added after his answers (4 Dec): the Polish and
  Dutch home headline („Twoja wypożyczalnia w pełni zautomatyzowana”) has its own size (at most 52px; on phones sized
  to its longest line), the Polish case-study buttons („Dolicz”, „Odpuść”) have less padding, and the Dutch
  `Materieel&shy;verkoop` has a soft hyphen in the table (it may break on narrow screens). After a longer
  translation, check the page at these widths (phones: in the browser's phone emulation, where the scrollbar takes no
  room).
- **Legal pages:** the Polish and Dutch Privacy Policy and Cookie Policy are translations that Łukasz
  reviewed and approved on 4 Dec 2026 („Przejrzałem, publikuj w każdym języku”). A later change of the English text
  needs the translations updated and shown to him.

## Client offers (offer/, since 23 Nov 2026)

- **What:** one page per client offer, `offer/<slug>/index.html` → `https://eqrento.com/offer/<slug>/` (first one:
  `offer/bilift-7k2m9/`; Toolmex Truck `offer/toolmex-eheq6/` since 2 Dec 2026; Podesty Rentals `offer/podesty-oinfj/`,
  in Polish, English and Latvian, since 4 Dec 2026; Kuko Rent `offer/kuko-tg94f/` since 8 Dec 2026, live
  the same day, publish d795fea; Windex `offer/windex-wddku/` since 11 Dec 2026, live the same day, publish 1f36752; a new rental company without a name `offer/start-2nfnf/` since 15 Dec 2026, live the same day, publish 89363ce; Hydrotechnika `offer/hydrotechnika-hq06s/` since 18 Dec 2026, live the same day, publish af9cb32). One HTML file with its own script and the screenshots inside it, **in the site's look**
  (Łukasz, 23 Nov 2026): it loads the site's `assets/css/style.css` (`../../assets/…`, so an offer must sit exactly two
  folders deep) and uses its classes – `.btn`, `.kicker`, `.section-head`, `.h2`, `.lead`, `.icon-box`, `.billing`,
  `.faq__grid` with `.qa__icon`, `.footer` with `.glow--footer`, `.footer__brand`, `.footer__col`, `.footer__bottom`,
  `.footer__copyright`, `.footer__legal`, `section[id]` scroll-margin (the offer sets it to its top bar) – plus
  `assets/img/logo-eqrento.webp`, `assets/icons/logo-light.webp`,
  `assets/icons/arrow-btn.svg` and the Sora fonts. Renaming or removing any of these changes the offers too: check them.
  It does not use main.js.
- **Published offers do not change by themselves:** a new look of an offer that is already on eqrento.com goes live
  only with Łukasz's OK, like any page (the BiLift offer in the site's look has been live since 23 Nov 2026). A new
  offer is the same: on main it is only in the github.io preview until he says „publikuj” (Toolmex Truck: preview
  2 Dec, live since 3 Dec 2026; Podesty Rentals: preview and live since 4 Dec 2026). On 4 Dec 2026 every offer got
  his new price card („zł netto / miesiąc”, „przy płatności za rok z góry (zniżka: 10%)”, the monthly price below),
  „Państwa opiekun wdrożenia systemu EQrento” and the new confidentiality line in the footer, live the same day
  (publish b334575). A second round the same day (main 2ef0ff8, live since 4 Dec 2026, publish f061f40): the unit
  and the annual-payment condition stacked next to the amount, „Oferta dla” + client name before the logo (centred
  column on phones), Wojtek's photo in „Następny krok”, needs tiles with icon and title in one row on phones. The
  wording and layout rules for offers are in `../oferty/README.md`.
- **Offers in several languages** (first: Podesty Rentals, PL/EN/LV): `<html lang="pl" data-langs="pl en lv">`, the
  first language is the default. A short script in `<head>` picks the language before the page shows: `?lang=en` in
  the link, else the browser's language, else the default. The password screen and the offer's top bar have a PL/EN/LV
  switch; a switch keeps the reader's place, calculator values, open question and price option, and writes `?lang=…`
  into the address (nothing is stored in the browser). Each language is a `<template id="of-tpl-…">` inside the
  ciphertext. Single-language offers work as before.
- **This repository is public, so an offer goes in encrypted only.** Everything but the password screen is AES-256
  ciphertext; the browser decrypts it with the password the client got by e-mail (PBKDF2-SHA256, 600,000 iterations).
  The plain source and the tool that encrypts it are kept outside the repository (`../oferty/`, with a README).
  Never commit an offer's plain source, its password or a hash of the password.
- **Not indexed:** `robots.txt` has `Disallow: /offer/`, every offer has `<meta name="robots" content="noindex,
  nofollow">`, and offers are never added to `sitemap.xml`.
- **Analytics:** the offer page loads the same Google Tag Manager container as the site (`GTM_ID`, set when the page is
  built), only on eqrento.com. **Since 7 Dec 2026 (Łukasz's decision; main 73455a5 policies + 581b81c offers, LIVE the
  same day after his „Akceptuję, publikuj”: publish aa54d95, main merge 5739208) it loads every time**, as soon as the page opens
  (also on the password screen), with no consent card and regardless of the banner choice; the offer neither reads nor
  writes `eq-cookie-consent` and sends no consent signals (no Consent Mode, no Clarity `consentv2`). The rest of the site
  still loads the container only after consent (main.js, `VERSION` 4). The Cookie Policy (section 4) and the Privacy
  Policy describe this exception (legal basis on offer pages: Art. 6(1)(f) GDPR, right to object); he accepted the
  risk (Art. 399 of the Electronic Communications Law asks for consent, and so do Google's and Microsoft's rules). The
  offer shows links to both policies under the password screen's phone line and in its footer (Polish offer → Polish
  policies; English and Latvian → English). Its events (`offer_opened`, `offer_return`, `offer_view_pricing`, …) go to
  `dataLayer` as `{event, offer, offer_id, offer_detail}` (`offer_id` = `offer`, added 2 Dec 2026); the container
  needs a GA4 event tag for them. In an offer with several languages `offer_opened` / `offer_return` carry the
  language in `offer_detail`, a switch sends `offer_lang_<language>`, and the buttons of the closing card send the same
  names in every language (`offer_cta_umówmy_spotkanie`, `offer_cta_zapytaj`, `offer_cta_zadzwoń`, from their `data-cta`).

## Things worth knowing

- **Cloudflare redirect rules** (set in the Cloudflare dashboard, not in this repository; since 23 Nov 2026):
  - `Redirect from WWW to root [Template]`: `https://www.eqrento.com/*` → `https://eqrento.com/${1}`, 301, query kept.
  - `Remove trailing slash`: only the listed page addresses, e.g. `/pricing/` → `/pricing` (301, query kept). It is
    a list on purpose: folders (`/en/` … `/pt/`, `/assets/`, `/offer/<slug>/`) get their slash back from the server,
    and stripping it there loops. **A new page → add `"/<page>/"` to that rule's list.**
- **Section spacing** – two variables at the top of `style.css`: `--sec-y` (76px desktop / 50px from 1200px down)
  where the background changes, `--sec-join` (48px / 32px) where two neighbouring sections share the same background.
- **Hero background** – the block marked `EXPERIMENT` at the end of `style.css` gives the hero and header the light
  page background. To return to the dark hero: delete that block, use a light-lettered logo in the header and set
  `theme-color` back to `#0b0805`.
- **Dark surfaces** – navy from the logo mark (`--mark-navy: #1b1562`) instead of black on the EQrento card (Why),
  One platform, the testimonial card, the Complete plan, the compare button, the active How it works card and the
  footer, with violet glows and a cool grey for secondary text. It is the last `EXPERIMENT` block in `style.css`;
  delete it to go back to black.
- **Client logos** – each logo has a height `--lh` (set in `index.html`) chosen by optical balancing (wide and light
  marks bigger, compact and heavy marks smaller). Optional per logo: `--tone` darkens a pale logo in its grey state,
  `--logo-gray: url(#logo-gray-red)` uses a red-channel grey (for the red-on-black Tenge logo; the SVG filter is inline
  in the logos section). Logos are grey, full colour on hover / tap. When they don't fit in one row, JS turns the
  strip into a seamless marquee (currently always, with 12 logos).
  - Adding a logo: a PNG master in `assets/img` with a transparent background, trimmed to the mark plus 4 px, about
    2–2.5× the height it is shown at, then `logo-NAME.webp` (q 0.9, see Speed) and a new `<li>` (next `--d` step:
    +70ms). An SVG stays an SVG (PCaban, Gutlift): only its `viewBox` gets a small margin around the mark.
  - Height: the mark itself is shown 49 × aspect^-0.5 × ink^-0.25 px tall, where aspect = the mark's width / height
    and ink = the mean of alpha × (1 − luminance) over the mark's box; `--lh` = that × the file's height / the mark's
    height (the file's margin is part of `--lh`). This matches all nine earlier logos, the PCaban SVG included,
    within ±2.6%.
  - Kanwod (24 Nov 2026) came as a JPG on white: white turned into transparency, the JPG noise and a stray pixel
    removed; `--lh:37.7`. Gutlift (1 Dec 2026): his SVG with `viewBox="-2.854 -2.917 264 63"`; `--lh:42.1`. Movincar
    Polska (1 Dec 2026): his 640×161 WebP, already transparent but cut right at the mark, scaled to a 95 px tall mark
    plus 4 px (383×103); `--lh:40.6`.
- **Product screenshots** (Key features tabs and the telematics map) – raw light-theme screenshots (≈ 1900×960, no
  frame or glow) resized in advance to the sizes the page shows, so the browser never has to shrink a big picture (that
  is what made the small menu text look soft): `assets/img/screens/<name>-860|1080|1290|1720.png` (`gps` is JPEG) for
  Key features, `map-520|700|1040|1400.jpg` for the telematics card; `srcset` + `sizes` let the browser take the one
  that matches the screen (≈ 1:1 on 1×, 1.25×, 1.5× and 2× screens). Key features keeps the set per tab in
  `data-srcset` (main.js swaps it and preloads the other tabs once the section is near). Made with a Lanczos resize plus
  a light sharpen (`../narzedzia/zrzuty.ps1` + `Sharp.cs`, outside the repo); a new screenshot needs the same four sizes.
  The window frame is CSS (“ONE window frame” in `style.css`), shared by `.features__screen` and `.gps__map`: a light
  window like the ones in the hero collage – light title bar with red / yellow / green dots, hairline edge, a soft
  navy shadow all round and a violet glow under it.
- **Key features tab photos** (`data-photo`, the small picture over the screenshot's corner) – 287:186.
  - Older ones: `features-photo.png` (Offers), `-equipment.png` and `-service.png`, all 287×186 PNG.
  - Newer ones: 574×372 JPEG (2×) – `-gps.jpg`, `-invoicing.jpg`, `-wms.jpg`, `-transport.jpg`.
  - Transport photo: a Gemini picture (open plant trucks – a flatbed with a mini excavator, a low-loader with its ramps
    down carrying a scissor lift and a forklift). The same picture is the How it works “Transport” step card
    (`step-3.jpg`, 586×400 – 2× of 293×200 – with the step pictures' dark fade at the bottom).
  - Its phone shows a real screenshot of the EQrento driver app (light theme), made by
    `../narzedzia/telefon-transport2.ps1` + `PhoneScreen.cs`. The script finds the phone's white screen in the photo by
    itself, warps the app screen onto it, then makes both crops.
  - The app screen (status bar + screenshot + home bar) is `../narzedzia/transport-screen.png`, built by
    `telefon-transport.ps1` for the first, trucks-only photo.
- **How it works step pictures** (`.step__media`, 293×200 at 1×): the dark fade at the bottom is baked into the
  pictures (85 of 200 px, to #010101) and the CSS adds its own.
  - `step-1|2|5|6.png` are 1× PNGs.
  - `step-3.jpg` (Transport, see above) and `step-4.jpg` (Handover) are 586×400 JPEGs (2×).
  - In `step-4.jpg` the worker's phone shows the EQrento app (calendar with a repair task, light theme). It was made by
    `../narzedzia/telefon-przekazanie.ps1` from `step-4-orig.png` (the original picture, enlarged to 2×) and
    `handover-shot.png`. The phone's screen is found by itself, leaving out the camera notch.
  - `-sales.jpg` (Gemini picture, key fob retouched by `../narzedzia/zdjecie-sprzedaz.ps1`) belongs to the
    “Equipment sales” tab.
- **Key features motion** (main.js, “key features: tabs / accordion”):
  - On a click everything moves as one 0.5s movement on the page's `--ease` curve: the accordion, the page scroll (the
    tab ends right under the header) and, side by side, the picture.
  - The movement aims at the end state, measured first on an invisible copy of the list (`.is-probe`).
  - The picture moves with `translate`, set frame by frame in the same loop as the scroll, on its own layer while it
    moves. Never animate its margin: that relays out the page and repaints the big shadow and glow on every frame,
    which stutters.
  - For the last tabs the grid gets an animated bottom padding, so the picture doesn't cover the next section.
  - Stacked (≤ 1200px): the picture fades out and moves under the new tab, the tabs it shifts glide back (FLIP,
    `.is-flip`), then the page lines up the tab and the picture.
- **Hero picture** – a collage of three app windows (equipment list, “Ask AI about your data”, offer) between the
  forklift and the scissor lift; on wide screens (> 1200px) it is 10% larger (70.02% of the stage – the machines
  keep their size and move out with the offer window's edges); on phones (≤ 640px) the whole collage fills the
  content width and the machines, 25% smaller, stand in its empty bottom corners. Source: the designer's
  `collage 2.webp` (2640×1827, transparent); `../narzedzia/hero-kolaz.ps1` makes the window shadows 1.5× stronger,
  flattens it onto the hero colour `#f8f7f5` with a violet glow baked in and adds 8% of canvas at the bottom so the
  shadow and the glow fade out instead of stopping in a line. The result is kept as `../narzedzia/hero-flat.png`
  (2640×1973); from it the script saves sharp JPEGs in the exact widths the picture is shown at on common screens
  (`assets/img/screens/hero-574.jpg` … `hero-1842.jpg`, 23 sizes; the script lists which screen needs which).
  CSS rounds the picture to whole device pixels (`--dpx`, set by `main.js`), so the browser shows that file 1:1
  instead of resizing it (resizing, and the parallax moving it by fractions of a pixel, made it look soft – the
  collage has no parallax now). `sizes` in `index.html` is the picture's width in each layout minus .5px: change it
  together with the stage sizes. `fetchpriority="high"`: it is the first big picture. If the hero background colour
  changes, the pictures have to be made again. The forklift and the lift stand the same distance from the offer
  window's edges (on phones they overlap its edges by the same amount). When moving or resizing them, update the
  centring constants of the ≤ 1200px and ≤ 640px layouts (`--sw` divisor, margin factor) and the lift's `top` values
  (wheels on one line, parallax included, plus the reduced-motion ones) to match.
- **Telematics section** – machine → map → GPS report card → invoice card, one row above 1200px, a column below.
  The cards are HTML/CSS sized in container units (`cqi`) so they scale like a picture; the two documents are inline
  SVG. Arrows between stages are CSS masks.
- **Pricing** (on pricing.html since 5 Nov 2026; the home page keeps a teaser) – four plans: Essential, Complete
  (recommended, dark card), Connected, Enterprise. Each card is a CSS subgrid of 8 rows, so names, prices, buttons and
  lists line up across the cards (4 in a row above 1200px, 2×2 down to 641px, one column on phones). Yearly / monthly
  switch: every price has `data-yearly` and `data-monthly`, and `pricing.js` swaps the texts. Comparison table cells:
  `class="y"` included, `"n"` not included, `"t"` text. Every group heading has an icon (`<span class="cmp__ico">`,
  orange on a light tint like Key features) so the groups are easy to spot in the long table; `pricing`, `mailbox`,
  `settings` and `support.svg` were drawn for it, the rest are the Key features icons. More in “Pricing page” above.
- **AI Assistant** (paid add-on, available in every plan – always say “paid add-on”, nothing about tokens or prices)
  appears in: the hero checklist (“Ask AI about your data”), the EQrento card in Why (“Optional AI Assistant…”), the
  One platform diagram (violet chip `.node--ai`, `data-node="t"` on top of the core; its connector is the `t` route in
  `drawLines()` in `main.js`), Key features (9th, last tab; screenshot `assets/img/screens/ai-860|1080|1290|1720.png` made by
  `../narzedzia/zrzut-ai.ps1` from the raw screenshot; the tab has no `data-photo`, so `main.js` adds `.is-nophoto` and
  the small photo is hidden), the comparison table (group “AI Assistant”, cells “Paid add-on”), a box under the pricing
  cards and an FAQ question. Icons: `assets/icons/ai.svg` (orange) and `assets/icons/platform/ai.svg` (white).
- **Warehouse (WMS)** – Enterprise only: a group in the comparison table, the One platform chip in the former “Map”
  slot (`data-node="br"`), the first line of the Enterprise card and Key features (6th tab, after Service; screenshot
  `assets/img/screens/wms-860|1080|1290|1720.png` made by `../narzedzia/zrzut-wms.ps1` – the raw screenshot is much
  wider than the others, so app background is added under it and the sidebar's scrollbar is removed; small photo
  `assets/img/features-photo-wms.jpg`, a Gemini picture cropped and sized by `../narzedzia/zdjecie-wms.ps1`).
  Icons: `assets/icons/wms.svg` (orange), `assets/icons/platform/wms.svg` (white).
- **Equipment and parts sales** (selling machines and parts, plus after-sales service) – Enterprise only: a group in
  the comparison table after Warehouse (WMS) and the second line of the Enterprise card. The two sale rows that used to
  be in Equipment now live there. Key features: 7th tab “Equipment sales” (after Warehouse (WMS)), with the photo
  `assets/img/features-photo-sales.jpg`. Its screenshot is the Equipment one – it stays (Łukasz, 4 Nov 2026); if an
  “Equipment for Sale” screenshot ever comes, make its four sizes and swap `data-screen` / `data-srcset`. Never call it the only system
  on the market that sells. Icon: `assets/icons/sales.svg` (orange tag).
- **Testimonial** – the video slot is 4:3 on desktop (the film's own shape); captions are burned into the video and
  are never cropped. Poster: `testimonial-hardy-poster.jpg`; play button logic at the end of `main.js`.
- **Steps (How it works)** – pinned while the cards scroll; on short screens the pin position adapts so the cards and
  the 01/06 progress bar always fit (`.steps__pin` in CSS, `--pin-h` / `--pin-head` set in `layoutSteps()`).
- **Cookie banner** – markup at the end of `index.html`, styles under “COOKIE BANNER” in `style.css`, logic at the end
  of `main.js`. A card in the middle of the screen (since 23 Nov 2026); the page is dimmed by the card's own
  `box-shadow`, not by an overlay element, so the page stays usable (no cookie wall) and a cookie-notice blocker that
  hides `#cookie-banner` (EasyList Cookie has `###cookie-banner`; left as it is on purpose) removes the dimming too.
  The dialog takes the focus when it opens. “Reject all” must stay on the first screen, as big as “Accept all”, and
  the switches in Customize must start off (pre-ticked boxes are not valid consent – CJEU Planet49). The choice (necessary / analytics / marketing) is stored in `localStorage` (`eq-cookie-consent`);
  “Cookie settings” in the footer reopens it. Change `VERSION` in `main.js` to ask everybody again after a policy change
  (3 since the Google Tag Manager policy, 4 since the policy of 7 Dec 2026 with the offer-page exception). Anything else
  that needs consent:
  `window.eqOnConsent('analytics', () => { /* load the script here */ });` (or listen to the `eq:consent` event).
- **Google Tag Manager** – Wojtek's container `GTM-PHGRDTPF` (GA4 `G-4PX88Q60ME`, Hotjar, Microsoft Clarity, the
  Google Ads conversion linker), loaded by `main.js` only on eqrento.com (not on the preview or locally) and only after
  consent to Analytics, because Hotjar and Clarity are Custom HTML tags without consent checks (the client offer pages
  are the one exception: they load it every time, see “Client offers”). Consent Mode v2
  (`ad_*` = the Marketing choice) and Clarity's `consentv2` are sent before the container starts. Withdrawing consent
  deletes the tools' first-party cookies and reloads the page. A sent demo request pushes `eqr_contact_submit` (the
  container turns it into the GA4 event `contact_form_submit`). The container is shared with other SOLTIX sites:
  **every tag that can fire on eqrento.com must be in the Cookie Policy first** (and `VERSION` raised).
- **Demo request form** – every “Book a demo” / “Book a 30-minute demo” button links to `#book-demo` and opens the
  `<dialog id="book-demo">` near the end of `index.html` (styles under “DEMO REQUEST DIALOG”, logic at the end of
  `main.js`); `https://eqrento.com/#book-demo` opens it directly (links in e-mails, ads). Fields: what they rent
  (chips, several allowed, “Other” adds a text box), fleet size (chips matching the plan limits), company, name,
  email, phone (optional), note (optional, folded). The form posts JSON as `text/plain` to the URL in the form's
  `data-endpoint`: `/api/demo-request` on every page that has the form (since 17 Nov 2026), answered by the
  form-to-e-mail service on the own OVH server (`server/form-mail/`, see below). (The earlier plan, a Google Apps
  Script web app writing to a Google Sheet – `../formularz-demo/` outside this repo – was dropped on 10 Nov 2026.) Body:
  `rents` (array), `rents_other`, `fleet_size`, `company`, `name`, `email`, `phone`, `message`, `website` (spam
  trap, must stay empty), `source` (which button: the button's `data-demo-source` if it has one, else the plan or
  the section it sits in), `page`, `referrer`, `utm`, `timezone`, `language`, `seconds`;
  expected answer `{"ok":true}`.
  No endpoint, or sending fails → the visitor gets a pre-filled e-mail to contact@eqrento.com instead. Events for
  analytics: `eq:demo-open`, `eq:demo-request` (on `document`).
  - **E-mail only, from the own server (Łukasz, 10 Nov 2026: no Google Drive, no Sheets, nothing saved to a file).**
    The service is `server/form-mail/formmail.py` (Python standard library, tests in GitHub Actions and on the OVH
    server's Python 3.12.3). The server administrator runs it and nginx passes the one address `/api/demo-request` to
    it (exact match: `/api/demo-request/health` is not passed – it answers on the service's own port only) –
    instruction: `server/form-mail/INSTRUKCJA-PL.md`. Running since 17 Nov 2026 (checked without sending: GET →
    405 JSON, an empty POST → 400 with the missing fields) and live on eqrento.com the same day: one test request
    through the form on the page (company “TEST – EQrento website”) got `{"ok": true}` and the thank-you view. The settings – the destination address `MAIL_TO` and the
    SMTP account – live only in `formmail.env` on the server, never in this repo. The service runs in a container next
    to nginx; the publishing account can read neither its settings nor its log (checked 17 Nov 2026 with
    `check-ovh-ssh.yml`, which prints such values only encrypted) – the server administrator reads them
    (`docker compose logs formmail`: one line per request – `sent demo`, `dropped …`, `mail-error …`).
  - On the GitHub preview the same relative address leads nowhere (github.io has no such service), so there the
    form always ends in the pre-filled e-mail – as before.
  - Privacy Policy (17 Nov 2026, Łukasz approved the wording): OVH also hosts the service that forwards the form to our
    e-mail (requests are not stored on it); Google is only the e-mail service (Apps Script and Sheets removed).
  - `server/` is not part of the website: left out of the OVH publish (rsync exclude) and of the Pages preview.
- **Integrations section** – Wojtek's design (5 Nov 2026) rebuilt in the site's styles (`INTEGRATIONS` block in
  `style.css`), reordered on 16 Nov 2026 (Łukasz: the owner must see ready connectors first, the API is a secondary
  element for the IT reader): heading “Connectors included. Open API when you need more.”, the lead, then the three
  white cards of partner tiles in a row, then the light violet “For your IT team” strip (`.int-group--it`: the group
  cards' chrome with a violet tint and a violet label – Łukasz chose it from three variants). In the strip: the
  “Open API” badge of the earlier navy card (`.int-it__badge`, white with the yellow dot), the label, one sentence,
  the yellow arrow button “Ask for API documentation” (`.int-it__cta`; mailto until Łukasz gives the documentation
  address – then “API documentation” → that URL) and the sample response. The navy API card and the “Ask about API
  access” link are gone (Łukasz, 16 Nov 2026); “+ Your system” is the section's way to the demo form (`source`:
  “integrations – your system”). KSeF is shown on purpose (Łukasz, 5 Nov 2026: “na razie”), although the site
  otherwise targets the EU and the US.
  - The button's label is longer than the site's other button labels: on phones it is 15px (14px at ≤380px), so it
    stays on one line from about 345px up, and below that it may take two lines instead of sticking out.
  - The lead's second sentence starts on a new line (`<br>`, Łukasz, 16 Nov 2026). On wide screens (above 1200px) the
    IT strip's sentence is on one line, never broken (`white-space: nowrap`): it needs 722px and the text column has at
    least 741px at 1201px. A longer sentence there needs the nowrap removed (or the code box narrower).
  - Tiles per row come from `--cols` on `.int-group`: 1 on wide screens (`.int-group--wide`, the five-tile Accounting
    card: 2, with KSeF across its last row), so the three cards have three rows each and stay equally tall; 3 on
    tablets (≤1200px, one column); 2 on phones. Only max-width queries – a min/max pair left a sub-pixel gap at
    1201px on screens scaled to 125%. A new tile changes a card's row count: rebalance `--cols`.
  - The sample response is real text in `<pre class="int-it__code"><code>` (on white: grey comment, amber keys #a85600, green values #2e7d32 – no violet, Łukasz), with
    `tabindex="0"`, `role="region"` and an `aria-label`, because a box that scrolls sideways (long lines on phones)
    is keyboard-focusable. Its JSON is illustrative until a real EQrento response replaces it (open task).
  - Partner logos: **official files only**, never redrawn or recoloured, in `assets/logos/` named `zoomlion`,
    `teltonika`, `trackunit`, `ksef`, `comarch`, `wapro`, `exact`, `snelstart`, `microsoft-azure`, `google` (SVG, or
    PNG at least 120px tall on a transparent background). Until a company's file is there, its tile shows the name.
  - To show a logo, put `<img src="assets/logos/NAME.svg" width="…" height="…" style="--lh:30" alt="Company"
    loading="lazy">` in front of the name inside its `.int-tile`: the CSS hides the name. `--lh` = the logo's height
    in px, chosen by eye so the logos look equally heavy (20% less on phones). No `onerror` handlers (the server's CSP
    blocks inline JavaScript) – add the `<img>` only once the file is in the folder.
  - In place (5 Nov 2026), each file byte for byte as published by the company itself:
    - `teltonika.svg`: `TELTONIKA-LOGO-BLUE-RGB.svg` from the LOGO link on teltonika-iot-group.com/brand-guidelines.
    - `trackunit.png`: `trackunit_logotype_rgb_red.png` from trackunit.com/media-library.
    - `zoomlion.svg`, `comarch.svg`, `wapro.svg`, `snelstart.svg`: the logo files in the headers of en.zoomlion.com,
      comarch.com, wapro.pl and snelstart.nl.
    - `google.svg`: Google's own `googlelogo_clr_74x24px.svg` (gstatic.com).
    - `exact.jpg`: the logo named in exact.com's structured data, a 640×480 JPG with the logo on white.
    - `ksef.jpg` (341×148, the blue “KSeF” box) and `microsoft-azure.png` (1024×576, transparent): graphics Łukasz
      supplied himself on 5 Nov 2026. The KSeF site offers no logo file, and Microsoft's own Azure files come with
      terms for diagrams only.
  - A logo that sits in a band across a larger picture (Exact, Microsoft Azure) gets `class="int-tile__logo--band"`
    and `--band` (picture width / band height) and `--band-y` (the band's centre) in its `style`: the picture is
    cropped to the band and the file stays unchanged. A picture on white (Exact) also gets `int-tile__logo--on-white`,
    which blends the white into the tile.
  - The partner tiles are plain `<div class="int-tile">` – not links (Łukasz, 16 Nov 2026: the logos only show who we
    connect with). Only “+ Your system” is a link (`a.int-tile`), and only it reacts to hover.
  - Order (Łukasz, 5 Nov 2026): Teltonika, Trackunit, Zoomlion · Exact, SnelStart, Comarch, Asseco Wapro, KSeF ·
    Google, Microsoft Azure, + Your system.
  - Permission (checked 5 Nov 2026, details in `../eqrento-landing-ustalenia.md`): only Teltonika's rules cover this
    use. Trackunit's media library is for non-commercial use, Exact licenses its logo to App Store partners, Wapro to
    portal partners, Comarch on request, Google after an approved request, Microsoft only under licence. Łukasz decided
    to show them anyway, on his own responsibility („Na moją odpowiedzialność”). Remove a logo at once if a company
    objects.
- **Reveal on scroll** – any element with `data-reveal` (`up` default, `left`, `right`, `zoom`, `fade`); delay via
  `style="--d:200ms"`. **Parallax** – `data-parallax="0.1"`. All animations are off with “reduce motion”.
  - Exception: the hero plays its entrance from the CSS at first paint (`hero-in` / `hero-settle` keyframes), without
    waiting for main.js, and its collage is never transparent – it only settles from 96%. The collage is the page's
    largest element, so its paint time is the LCP.
- **Speed (PageSpeed, 5 Nov 2026: mobile 75, LCP 5.5 s; desktop 97)** – what was done and what to keep doing:
  - The hero entrance above.
  - WebP made in the browser's own encoder (canvas `toDataURL('image/webp')`; no extra tools). The PNG/JPG masters
    stay in the repo, so a new WebP is always made from the master, not from another WebP:
    - hero machines `hero-forklift-510|340.webp`, `hero-lift-490|330.webp` (q 0.85, `srcset` + measured `sizes`);
    - client logos and the testimonial logo `logo-*.webp` (q 0.9; `logo-rops.png` stays, the PNG is smaller);
    - footer logo `assets/icons/logo-light.webp` (740 px wide, used on all pages and in 404.html);
    - video poster `testimonial-hardy-poster.webp`.
  - The testimonial video has `preload="none"`: nothing is downloaded until “Watch the video” (it was 5.9 MB on load).
  - Key features is an accordion for screen readers (`aria-expanded` on the buttons, like the FAQ). There is no tab
    list, because tab panels may not sit inside it.
  - The big pale step numbers in How it works are decoration, drawn from `data-num` (`aria-hidden`). The
    “01 / 06” counter is dark enough to read.
  - Cloudflare adds its Web Analytics beacon and the e-mail obfuscation script to the live site. Those are switches
    in Cloudflare, not in this repo.
- **Icon credit** – the icons are Uicons on the free Flaticon licence, which requires “Uicons by Flaticon” with a link
  near the icons or in the footer: the last of the links in the footer's bottom row (after “Cookie settings”), on all three pages.
  Keep it while the site uses Uicons.
- **Privacy Policy and Cookie Policy** – `privacy-policy.html` and `cookie-policy.html`, linked from the footer (on
  every page), the cookie banner and the demo form (that link opens a new tab, so the form keeps what was typed).
  - The HTML is the source of truth. Łukasz's Word files of 4 Nov 2026 are only an archive copy, outside the repo in
    `../dokumenty-prawne/`.
  - To change a policy, edit the text inside `<article class="legal__doc">`. Every section starts with
    `<h2 id="…">`; `main.js` builds the “On this page” list from those headings, so the list needs no edit of its own.
  - With every update: change the “Last updated” date (the text and its `datetime`) and `lastmod` in `sitemap.xml`.
  - **Cookie Policy changed → raise `VERSION` in the cookie-consent part of `main.js`**, so every visitor is asked
    again (the policy promises that). A new analytics or marketing tool = a new row in the Cookie Policy table, and
    the tool loads only through `eqOnConsent`.
  - The header, mobile menu, footer and cookie banner of both pages are copies of those in `index.html`, with links
    back to it (`./`, `./#why`, `./#book-demo`) and to `pricing`. When you change them in `index.html`, change them in
    both policy pages and in pricing.html too.
  - Typography as on the home page: `SOLTIX&nbsp;Sp.&nbsp;z&nbsp;o.o.`, `&nbsp;–` before a dash,
    `<span class="nowrap">e-mail</span>`. Tables: each `<td>` has a `data-label` (the column name, shown above the
    cell when the table turns into cards on tablets and phones). Styles: the `POLICY PAGES` block in `style.css`
    (it includes a print layout).

## Before going live – still to do

- FAQ answers 2–6 and some Key features descriptions are placeholder copy.
- Optional: WebP for the remaining pictures (Key features photos, How it works photos, the telematics images; the
  hero machines, logos, poster and footer logo are done – see “Speed”).

## Cache busting

`index.html` loads `style.css` and `main.js` with a version in the address (`?v=20261022b`). Browsers keep those
files for up to 10 minutes on GitHub Pages, so after changing either file bump the version (e.g. `20261023a`) in both
links, otherwise visitors may see new HTML with old styles. The two policy pages load the same files: bump the version
in `privacy-policy.html` and `cookie-policy.html` too – and in `pricing.html`, `case-study.html` and the nine feature
pages (14 files in all; `grep -l 'style.css?v=' *.html` lists them).
