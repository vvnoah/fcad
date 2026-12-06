// fcad menu: one sticky bar at the top of every page.
// Add it to a page with:  <script src="../nav.js"></script>  (end of <body>)
// Add data-collapsed="1" for full-screen games: the bar then starts folded into a small "menu" tab.
// It works out which branch it is on (live / stage / dev) from its own address,
// so the same file serves https://vvnoah.github.io/fcad/, /fcad/stage/ and /fcad/dev/.
(() => {
  const me = document.currentScript;
  const base = new URL('./', me.src).href;                 // the folder nav.js lives in = this branch's start page
  const ROOT = 'https://vvnoah.github.io/';
  const SITE = ROOT + 'fcad/';
  const branch = base.endsWith('/dev/') ? 'dev' : base.endsWith('/stage/') ? 'stage' : 'live';

  // The menu: one line per page. Add a page here when it gets a folder.
  const PAGES = [
    ['', 'fcad'],
    ['werkplaats/', 'Werkplaats'],
    ['birdhouse/', 'Birdhouse'],
    ['woordbord/', 'Woordbord'],
    ['woordzoeker/', 'Woordzoeker'],
    ['roodkapje/', 'Roodkapje'],
    ['design/', 'Design'],
    ['mausebunker/', 'Mausebunker'],
    ['peukenneuker/', 'Peukenneuker'],
  ];

  const here = location.href.split(/[?#]/)[0];
  const rel = here.startsWith(base) ? here.slice(base.length) : '';    // this page, relative to the branch
  const isOn = p => p ? here.startsWith(base + p) : here === base || here === base + 'index.html';
  const other = b => SITE + (b === 'live' ? '' : b + '/') + rel;      // same page on another branch

  // Same look as the start page: paper, ink, one green; a thin line instead of a heavy bar.
  const css = `
  html{box-sizing:border-box;height:100%;padding-top:var(--fnavh)!important}
  html.fnav-folded{padding-top:0!important}
  :root{--fnavh:calc(44px + env(safe-area-inset-top))}
  #fnav{position:fixed;inset:0 0 auto 0;z-index:2147483000;height:var(--fnavh);padding:env(safe-area-inset-top) 8px 0;
    display:flex;align-items:center;gap:2px;background:#f7f6f1f2;color:#6b706c;
    font:500 14px/1 Inter,system-ui,-apple-system,sans-serif;border-bottom:1px solid #e3e1da;
    -webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px)}
  #fnav a,#fnav button{flex:none;display:flex;align-items:center;min-height:36px;padding:0 10px;border-radius:10px;
    color:inherit;text-decoration:none;background:none;border:0;font:inherit;cursor:pointer}
  #fnav a:hover,#fnav button:hover{color:#1d211f}
  #fnav a[aria-current]{color:#2f6b4f;font-weight:600}
  #fnav .home{font-size:17px}
  #fnav .fl{display:flex;gap:0;overflow-x:auto;scrollbar-width:none;flex:1}
  #fnav .fl::-webkit-scrollbar{display:none}
  #fnav .br{font-size:10px;letter-spacing:.1em;text-transform:uppercase;opacity:.7}
  #fnav .br[aria-current]{opacity:1;color:#fff;background:#2f6b4f;min-height:22px;align-self:center;padding:0 8px;border-radius:999px}
  #fnav .dev[aria-current]{background:#b8641c}#fnav .stage[aria-current]{background:#2b5fa8}
  #fnav-tab{position:fixed;top:env(safe-area-inset-top);left:50%;transform:translateX(-50%);z-index:2147483000;
    min-width:44px;min-height:28px;padding:0 14px;border:0;border-radius:0 0 12px 12px;background:#f7f6f1e6;color:#6b706c;
    font:600 14px Inter,system-ui,sans-serif;cursor:pointer}
  html:not(.fnav-folded) #fnav-tab,html.fnav-folded #fnav{display:none}
  #fnav :focus-visible,#fnav-tab:focus-visible{outline:2px solid #2f6b4f;outline-offset:-2px}`;

  const link = (href, text, on, cls = '') =>
    `<a href="${href}"${on ? ' aria-current="page"' : ''}${cls ? ` class="${cls}"` : ''}>${text}</a>`;

  const nav = document.createElement('nav');
  nav.id = 'fnav';
  nav.setAttribute('aria-label', 'Menu');
  nav.innerHTML =
    link(ROOT, '⌂', here === ROOT, 'home').replace('<a ', '<a aria-label="vvnoah" ') +
    `<div class="fl">` + PAGES.map(([p, t]) => link(base + p, t, isOn(p))).join('') +
    ['live', 'stage', 'dev'].map(b => link(other(b), b, b === branch, 'br ' + b)).join('') +
    `</div><button type="button" aria-label="Menu inklappen">▴</button>`;

  const tab = document.createElement('button');
  tab.id = 'fnav-tab';
  tab.type = 'button';
  tab.textContent = '▾';
  tab.setAttribute('aria-label', 'Menu');

  const style = document.createElement('style');
  style.textContent = css;
  document.head.append(style);
  document.body.prepend(nav, tab);

  // Folded or not, remembered per page (games start folded so they keep the whole screen).
  const key = 'fnav-folded:' + location.pathname;
  const fold = on => {
    document.documentElement.classList.toggle('fnav-folded', on);
    try { localStorage.setItem(key, on ? '1' : '0'); } catch {}
    dispatchEvent(new Event('resize'));                       // let canvases and games re-measure
  };
  let saved = null;
  try { saved = localStorage.getItem(key); } catch {}
  fold(saved ? saved === '1' : me.dataset.collapsed === '1');
  nav.querySelector('button').onclick = () => fold(true);
  tab.onclick = () => fold(false);
})();
