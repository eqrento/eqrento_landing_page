# Language versions (EN, PL, NL)

Łukasz, 4 Dec 2026: the site gets a Polish and a Dutch version of every page; the language switcher sits next to
“Book a demo” (as in the Podesty Rentals offer); visitors whose browser is set to Polish get the Polish site, Dutch →
the Dutch site, everyone else → English.

- **English is the source.** The English pages stay in the repository root. `pl/` and `nl/` are *generated* by
  `perl i18n/build.pl` from the English pages and the translation tables in `i18n/strings/`. Never edit `pl/*.html` or
  `nl/*.html` by hand: the next build overwrites them, and the publish check refuses files that are out of date.
- **Addresses:** `eqrento.com/pricing` → `eqrento.com/pl/pricing`, `eqrento.com/nl/pricing` (same file names).
  Each page has `hreflang` links to its three versions (+ `x-default` = English), its own canonical address, and
  `og:locale`. The sitemap lists all three versions.
- **Browser language** (`assets/js/lang.js`, English pages only): if the browser's *first* language is Polish (pl, pl-PL)
  or Dutch (nl, nl-NL, nl-BE), the English page is replaced at once by the same page in that language. Not when the
  visitor came from another page of the site (a click on “EN” in the switcher keeps them in English), and never from a
  Polish or Dutch page (so search engines and shared links always get the page they asked for). Nothing is stored in
  the browser.
- **Old addresses:** the previous site's `/pl/…` and `/nl/…` pages that no longer exist go to the new Polish or Dutch home
  page; the other old languages (`/en/`, `/de/` …) go to the home page in the browser's language (Polish or Dutch for a
  browser set to it, else English) – `assets/js/old-address.js` on the 404 page, which also shows its own text in Polish
  or Dutch. The same rule for nginx is in `../eqrento-ovh/` (the older rule that sent every `/pl/…` to the English home
  page must never be added now).

## Workflow

1. Change the English page as usual.
2. `perl i18n/build.pl` – updates the tables (a new or changed English text becomes a new entry with empty `pl:`/`nl:`),
   writes `pl/` and `nl/`, the sitemap, and the hreflang/switcher links of the English pages.
3. Fill the empty `pl:` / `nl:` lines in `i18n/strings/*.txt`, run the build again. Until then the new text stays in
   English in `pl/`/`nl/` (the build lists what is missing; `perl i18n/build.pl status`).
4. Commit the English page, the tables and the generated files together.

`perl i18n/build.pl check` writes nothing and fails if a generated file is out of date or a translation is missing: the
GitHub preview runs it as a warning, the publish to eqrento.com as a stop.

The tables: one file per page (`index.txt` …) plus `_shared.txt` for texts on two or more pages (header, menus, footer,
cookie banner, demo form, plan cards). `en:` is the key – do not edit it (change the English page instead). Inline
pictures are written `{svg1}`, `{img1}`; keep them and any `<tags>` in the translation. `pl: =` = same as English.
`note:` lines are kept. Texts no page uses any more go to `_unused.txt` (kept for reference).

Texts that JavaScript writes (menu button label, demo form messages, “On this page”, the GPS calculator) are translated in
the scripts themselves, keyed by the English text: `eqT` at the top of `assets/js/main.js` and `WORDS` in
`assets/js/gps.js` (with the plural forms: 1 maszyna, 2 maszyny, 5 maszyn). A new English text in a script needs its
Polish and Dutch line there too – the build does not see scripts. The 404 page translates itself
(`assets/js/old-address.js`).

The build adds, in Polish and Dutch texts: a non-breaking space before a spaced dash (“ – ”) and between a number and the
next word (“30 dni”, “199 €”); in Polish also after one-letter words (a, i, o, u, w, z). Polish prices are written
“199 €” (the build turns “€199” into that); Dutch keep “€199”.

## Decisions (Łukasz, 4 Dec 2026)

- Polish: the visitor is addressed as **„Ty”** (Twoja wypożyczalnia, Umów demo); forms of „Ty/Twój” are capitalised.
- Dutch: **„je/jij/jouw”** (Plan een demo).
- Prices in **euro** in all three languages (the same amounts).
- „Book a demo” = **„Umów demo”**; „Book a 30-minute demo” = „Umów 30-minutowe demo”.

His answers to the translation questions (4 Dec 2026), in the tables and the glossary below:

- Home page heading: **„Twoja wypożyczalnia w pełni zautomatyzowana”** (not „na autopilocie”); Dutch follows it
  („Jouw verhuurbedrijf volledig geautomatiseerd”).
- The driver and mechanic app is **one app** with roles (whoever uses it every day picks theirs): „Aplikacja kierowcy i
  mechanika”, never „aplikacje”. The English says “Driver & mechanic app”, “One app for drivers and mechanics”.
- The offer: the system only **suggests** machines (English “suggested and priced for you”, Polish „podpowiada”).
- „Order a pilot” (GPS) = **„Poproś o pilotaż”** (the English became “Request a pilot” in the second round).
- “On site” (where the rented machine works) = **„u klienta”** / „bij de klant”, not „na budowie” (customers are not
  only on building sites).
- “Idle” (AI Assistant) = days without a contract: „bez wynajmu” / „niet verhuurd”; the example quarter is
  „Q1 2026” in every language. “Idle” in the telematics sense (the engine not working) stays „bezczynnie” / „stilstaan”.
- Case study: Rafał Lenartowicz is „Specjalista ds. handlu i logistyki” (English “Sales and Logistics Specialist”);
  BAC Polska describes itself as one of the leaders in the rental and sale of mobile work platforms, boom lifts and
  telehandlers in Poland („wynajem i sprzedaż podestów ruchomych, podnośników koszowych i ładowarek teleskopowych”).
- Service status “ready to rent” (was “efficient”) = „sprawna” / „verhuurklaar”.
- Legal pages: „Regulamin EQrento” and „Polityka prywatności aplikacji” are the official Polish names; “Website” =
  „Serwis”. He reviewed the Polish and Dutch Privacy Policy and Cookie Policy and approved them for publishing.

Second round (4 Dec 2026, after the language versions went live):

- **No „WMS” anywhere** (every page, every language): “Warehouse” = „Magazyn” / „Magazijn”, never „Warehouse (WMS)”,
  „Magazyn/WMS” and the like.
- The GPS button is “Request a pilot” in English too (was “Order a pilot”).
- The footer line “Crafted with grit in Poland, delivered with grace to the world.” stays **in English** in every
  language (`pl: =`, `nl: =`; `lang="en"` on it, so screen readers read it as English).
- The language switch is a drop-down list: the button shows the flag and the two-letter code of the current language
  (EN with the British flag), the list all three with their flags (`assets/icons/flags/`). The build writes the button
  of every page (see `switcher_links` in `build.pl`).

## Style

- Not word for word: natural copy for a rental company owner, benefit first, as short as the English. Buttons, menu
  items, chips, table headers and card titles have fixed space – shorten rather than overflow. Sentence case in headings.
- Keep `<br>` in headings where the line breaks naturally (or drop it); keep `<span class="nowrap">` around phrases that
  must not break.
- Quotes: PL „…” (inner ‚…’), NL “…”. Apostrophe ’. Spaced en dash “ – ” for asides.
- Numbers: PL 1000 (four digits without a space), 12 345, 4,50; NL 1.000, 4,50. The build converts the figures of the
  English page (€1,920 → 1920 € / €1.920); a translation that changes a figure on purpose (“5 pm” → „17:00”) gets
  `note: numbers checked`, otherwise the build warns. Dates: PL 23 listopada 2026, NL 23 november 2026.
- Plan names stay English: Essential, Complete, Connected, Enterprise. Product and company names stay: EQrento,
  SOLTIX&nbsp;Sp.&nbsp;z&nbsp;o.o., Teltonika, Trackunit, Zoomlion, Exact, SnelStart, Comarch, Asseco Wapro, KSeF, Google…
- Terminology (Łukasz's rule): **telematics** = the whole system (telematyka, telematica); **telemetry** = the data from the
  machine (telemetria, telemetrie) – never a feature name.
- Legal pages (Privacy Policy, Cookie Policy): faithful and precise; GDPR = RODO (PL) / AVG (NL); EEA = EOG / EER;
  “Article 6(1)(f) GDPR” = „art. 6 ust. 1 lit. f RODO” / „artikel 6, lid 1, onder f AVG”. Łukasz reviewed and
  approved them on 4 Dec 2026; a later change of the English text needs his review of the translation too.

## Glossary

Polish terms follow `../EQrento_moduly_funkcje_dla_strony.md` (Łukasz's Polish description of the modules).

| English | Polski | Nederlands |
|---|---|---|
| Home (menu) | Start | Home |
| Why EQrento | Dlaczego EQrento | Waarom EQrento |
| How it works | Jak to działa | Zo werkt het |
| Key features | Funkcje | Functies |
| Case study | Case study | Klantcase |
| Pricing | Cennik | Prijzen |
| Book a demo | Umów demo | Plan een demo |
| Book a 30-minute demo | Umów 30-minutowe demo | Plan een demo van 30 minuten |
| Offers & contracts (module) | Oferty i umowy | Offertes & contracten |
| Equipment (module) | Sprzęt | Materieel |
| Transport (module) | Transport | Transport |
| GPS & Telematics (module) | GPS i telematyka | GPS & telematica |
| Service (module) | Serwis | Service |
| Warehouse (never with „WMS”) | Magazyn | Magazijn |
| Equipment sales | Sprzedaż maszyn | Materieelverkoop |
| Invoicing | Fakturowanie | Facturatie |
| AI Assistant | Asystent AI | AI-assistent |
| equipment rental company / rental business | wypożyczalnia sprzętu, firma wynajmu | verhuurbedrijf, materieelverhuurder |
| equipment rental software | oprogramowanie dla wypożyczalni sprzętu | software voor materieelverhuur |
| rental (the hire) | wynajem; najem (okres najmu, umowa najmu) | verhuur, huur (huurperiode) |
| fleet | flota | vloot |
| unit, machine | maszyna (Do 50 maszyn) | machine (Tot 50 machines) |
| offer | oferta | offerte |
| contract | umowa | contract |
| customer | klient | klant |
| delivery / pickup | dostawa / odbiór | levering / ophaling |
| handover protocol / return protocol | protokół przekazania / protokół zwrotu | overdrachtsrapport / retourrapport |
| driver app / mechanic app (one app with roles) | aplikacja kierowcy / aplikacja mechanika; both: Aplikacja kierowcy i mechanika | chauffeursapp / monteursapp; both: app voor chauffeurs en monteurs |
| on site (where the rented machine works) | u klienta | bij de klant |
| idle (no contract) / idle (engine not working) | bez wynajmu / bezczynnie | niet verhuurd, onverhuurd / stilstaan |
| engine hours | motogodziny | draaiuren |
| overuse, extra hours | nadgodziny (praca ponad limit) | overuren, extra draaiuren |
| telematics / telemetry | telematyka / telemetria | telematica / telemetrie |
| GPS device | urządzenie GPS | GPS-tracker |
| GPS (in any text) | GPS | GPS, also in compounds (GPS-kaart, GPS-module) – as in the menu and the product name EQrento GPS, not the dictionary spelling “gps” |
| inspection (statutory) | przegląd (np. UDT) | keuring |
| service, maintenance | serwis, konserwacja | service, onderhoud |
| repair | naprawa | reparatie |
| checklist | checklista | checklist |
| downtime / breakdown | przestój / awaria | stilstand / storing |
| availability | dostępność | beschikbaarheid |
| booking | rezerwacja | reservering |
| branch | oddział | vestiging |
| users / user permissions | użytkownicy / uprawnienia użytkowników | gebruikers / gebruikersrechten |
| activity logs | logi aktywności | activiteitenlogboek |
| accessories / bulk items | akcesoria / sprzęt masowy | accessoires / bulkartikelen |
| spare parts / stock | części zamienne / stan magazynowy | onderdelen / voorraad |
| products (goods sold from stock) / the range / product group | towary / asortyment / grupa asortymentowa | producten / assortiment / productgroep |
| movement documents (warehouse) | dokumenty transportowe | documenten voor ontvangst en uitgifte |
| invoice / pro forma / credit note | faktura / proforma / korekta | factuur / proformafactuur / creditnota |
| notes (Invoicing: corrections and notes) | noty obciążeniowe | debetnota’s |
| income invoices | faktury sprzedaży | verkoopfacturen |
| sale statuses | dostępny → zarezerwowany → proforma → faktura VAT → sprzedany | beschikbaar → reservering → proformafactuur → btw-factuur → verkocht |
| day-range rates / price lists | cennik z przedziałami, przedział cennika | gestaffelde dagtarieven, staffeltarief |
| Customers (the app’s register; in prose: customers) | Kontrahenci, baza kontrahentów (in prose: klienci) | Klanten, klantenbestand |
| your terms and conditions | ogólne warunki najmu | algemene voorwaarden |
| accessories and attachments | akcesoria i osprzęt | accessoires en aanbouwdelen |
| Reports (tab) / Dashboard | Raporty / Pulpit | Rapporten / Dashboard |
| telemetry device with GPS | urządzenie telemetryczne z GPS | telemetrieapparaat met GPS |
| mechanic’s service report | protokół serwisowy | werkbon |
| ready to rent (service status) | sprawna | verhuurklaar |
| contractors (privacy policy) | podwykonawcy | onderaannemers |
| Request a pilot (GPS) | Poproś o pilotaż | Vraag een pilot aan |
| accounting & ERP integrations | integracje z systemami księgowymi i ERP | koppelingen met boekhoud- en ERP-systemen |
| open API | otwarte API | open API |
| e-signature | podpis elektroniczny | elektronische handtekening |
| QR code | kod QR | QR-code |
| implementation, go-live | wdrożenie, start | implementatie, livegang |
| quote (price) / Ask for a quote | wycena / Zapytaj o wycenę | offerte / Vraag een offerte aan |
| /month, billed yearly, billed monthly | /mies., przy płatności rocznej, przy płatności miesięcznej | /maand, bij jaarlijkse betaling, bij maandelijkse betaling |
| Recommended (plan badge) | Polecany | Aanbevolen |
| plan (Essential, Complete …) | plan | pakket |
| Dedicated account manager | Opiekun klienta | Eigen accountmanager |
| Ask for a quote (Enterprise price) | Zapytaj o cenę | Op aanvraag |
| Privacy Policy / Cookie Policy / Cookie settings | Polityka prywatności / Polityka cookies / Ustawienia cookies | Privacybeleid / Cookiebeleid / Cookie-instellingen |
| Accept all / Reject all / Customize / Save my choices | Akceptuj wszystkie / Odrzuć wszystkie / Dostosuj / Zapisz mój wybór | Alles accepteren / Alles weigeren / Aanpassen / Mijn keuze opslaan |
