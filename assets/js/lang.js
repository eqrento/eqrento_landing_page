/* EQrento – the site in the visitor's language (Łukasz, 4 Dec 2026): a browser set to Polish gets the Polish page, one set
   to Dutch the Dutch page, any other language stays on the English page. Only the browser's first language counts
   (navigator.languages[0]: "pl", "pl-PL", "nl", "nl-BE" …).
   - Loaded on the English pages only (i18n/build.pl leaves it out of pl/ and nl/), in <head>, so the switch happens
     before anything is shown.
   - Not when the visitor came from another page of this site (e.g. picked "EN" in the language switcher), and never on
     the Polish or Dutch pages: search engines and shared links always get the page they asked for.
   - Nothing is stored in the browser.
   The target is this page's own <link rel="alternate" hreflang="pl|nl">, taken relative to the site root (this script's
   folder), so it works on eqrento.com and on the GitHub preview (…/eqrento_landing_page/). Query and #hash go along
   (UTM tags, #book-demo). An external file, not inline: a strict CSP (script-src 'self') allows it. */
(() => {
  const doc = document;
  const me = doc.currentScript;
  if (!me || doc.documentElement.lang !== 'en') return;
  const first = String((navigator.languages && navigator.languages[0]) || navigator.language || '').toLowerCase().slice(0, 2);
  if (first !== 'pl' && first !== 'nl') return;
  try { if (doc.referrer && new URL(doc.referrer).origin === location.origin) return; } catch (e) { /* no usable referrer */ }
  const alt = doc.querySelector('link[rel="alternate"][hreflang="' + first + '"]');
  if (!alt) return;
  const root = me.src.replace(/assets\/js\/lang\.js[^/]*$/, '');
  const path = alt.getAttribute('href').replace(/^https:\/\/eqrento\.com\//, '');
  location.replace(root + path + location.search + location.hash);
})();
