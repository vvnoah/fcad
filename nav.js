// fcad menu: a thin bar at the top of every page: "fcad" (home = quick capture) on the left, ☰ on the right.
// ☰ opens the menu: Inbox, Design, Werkplaats, Play. Everything else lives one step deeper (games are on Play).
// Add it to a page with:  <script src="../nav.js"></script>  (end of <body>)
// Add data-collapsed="1" for full-screen games: no bar then, only a small ☰ at the top, so the game keeps the screen.
// It works out which branch it is on (live / stage / dev) from its own address,
// so the same file serves https://vvnoah.github.io/fcad/, /fcad/stage/ and /fcad/dev/.
(() => {
  const me = document.currentScript;
  const base = new URL('./', me.src).href;                 // the folder nav.js lives in = this branch's start page
  const ROOT = 'https://vvnoah.github.io/';
  const SITE = ROOT + 'fcad/';
  const branch = base.endsWith('/dev/') ? 'dev' : base.endsWith('/stage/') ? 'stage' : 'live';
  const folded = me.dataset.collapsed === '1';

  // The menu: [folder, name, folders that count as "here"]. Keep it short: four places.
  const PLAY = ['play/', 'woordzoeker/', 'woordbord/', 'roodkapje/', 'mausebunker/', 'peukenneuker/'];
  const MENU = [
    ['birdhouse/', 'Inbox', ['birdhouse/']],
    ['design/', 'Design', ['design/']],
    ['werkplaats/', 'Werkplaats', ['werkplaats/']],
    ['play/', 'Play', PLAY],
  ];

  const here = location.href.split(/[?#]/)[0];
  const rel = here.startsWith(base) ? here.slice(base.length) : '';    // this page, relative to the branch
  const isOn = folders => folders.some(f => rel.startsWith(f));
  const other = b => SITE + (b === 'live' ? '' : b + '/') + rel;      // same page on another branch

  const css = `
  html{box-sizing:border-box;padding-top:var(--fnavh)!important}
  :root{--fnavh:calc(48px + env(safe-area-inset-top))}
  html.fnav-folded{padding-top:0!important}html.fnav-folded{--fnavh:0px}
  #fnav,#fnav-menu{font:500 16px/1.2 Inter,system-ui,-apple-system,sans-serif;color:#1d211f}
  #fnav{position:fixed;inset:0 0 auto 0;z-index:2147483000;height:var(--fnavh);padding:env(safe-area-inset-top) 8px 0 16px;
    display:flex;align-items:center;gap:8px;background:#f7f6f1f2;border-bottom:1px solid #e3e1da;
    -webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px)}
  #fnav .logo{font-weight:700;font-size:20px;color:#2f6b4f;text-decoration:none;letter-spacing:-.02em;margin-right:auto}
  #fnav button,#fnav-tab,#fnav-menu .top button{display:grid;place-items:center;width:44px;height:44px;border:0;border-radius:12px;
    background:none;color:inherit;cursor:pointer;font:inherit}
  #fnav .br{font-size:10px;font-weight:600;letter-spacing:.1em;text-transform:uppercase;color:#fff;padding:4px 8px;border-radius:999px}
  .br.dev{background:#b8641c}.br.stage{background:#2b5fa8}.br.live{background:#2f6b4f}
  #fnav-tab{position:fixed;top:env(safe-area-inset-top);left:50%;transform:translateX(-50%);z-index:2147483000;
    height:32px;border-radius:0 0 12px 12px;background:#f7f6f1e6;color:#1d211f}
  html:not(.fnav-folded) #fnav-tab,html.fnav-folded #fnav{display:none}
  #fnav-menu{position:fixed;inset:0;z-index:2147483001;background:#f7f6f1;display:flex;flex-direction:column;
    padding:calc(env(safe-area-inset-top) + 8px) 20px 24px}
  #fnav-menu[hidden]{display:none}
  #fnav-menu .top{display:flex;justify-content:flex-end}
  #fnav-menu nav{margin-top:16px;border-top:1px solid #e3e1da}
  #fnav-menu nav a{display:flex;justify-content:space-between;padding:18px 0;border-bottom:1px solid #e3e1da;
    color:inherit;text-decoration:none;font-size:22px;font-weight:600;letter-spacing:-.01em}
  #fnav-menu nav a::after{content:"→";color:#2f6b4f}
  #fnav-menu nav a[aria-current]{color:#2f6b4f}
  #fnav-menu .foot{margin-top:auto;display:flex;align-items:center;gap:8px}
  #fnav-menu .foot a{color:#6b706c;text-decoration:none;font-size:13px;padding:8px 4px}
  #fnav-menu .foot .home{margin-right:auto;font-size:18px}
  #fnav-menu .foot a.br{color:#fff;padding:4px 8px;border-radius:999px;font-size:10px;font-weight:600;letter-spacing:.1em;text-transform:uppercase}
  #fnav-menu .foot a.br:not([aria-current]){background:none;color:#6b706c}
  #fnav :focus-visible,#fnav-tab:focus-visible,#fnav-menu :focus-visible{outline:2px solid #2f6b4f;outline-offset:2px}`;

  const ICON = d => `<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" aria-hidden="true">${d}</svg>`;
  const BARS = ICON('<path d="M4 7h16M4 12h16M4 17h16"/>');
  const X = ICON('<path d="M6 6l12 12M18 6L6 18"/>');

  // The bar: fcad, the branch tag (only off live, so you always know you are not on the real thing), ☰.
  const bar = document.createElement('div');
  bar.id = 'fnav';
  bar.innerHTML = `<a class="logo" href="${base}"${rel === '' || rel === 'index.html' ? ' aria-current="page"' : ''}>fcad</a>` +
    (branch !== 'live' ? `<span class="br ${branch}">${branch}</span>` : '') +
    `<button type="button" aria-label="Menu" aria-expanded="false">${BARS}</button>`;

  // Games: only a small ☰ tab at the top.
  const tab = document.createElement('button');
  tab.id = 'fnav-tab';
  tab.type = 'button';
  tab.setAttribute('aria-label', 'Menu');
  tab.innerHTML = BARS;

  // The menu itself: four big rows; below, quietly, ⌂ (vvnoah.github.io) and the branch switch.
  const menu = document.createElement('div');
  menu.id = 'fnav-menu';
  menu.hidden = true;
  menu.setAttribute('role', 'dialog');
  menu.setAttribute('aria-label', 'Menu');
  menu.innerHTML =
    `<div class="top"><button type="button" aria-label="Close">${X}</button></div>` +
    `<nav>` + MENU.map(([p, t, f]) => `<a href="${base + p}"${isOn(f) ? ' aria-current="page"' : ''}>${t}</a>`).join('') + `</nav>` +
    `<div class="foot"><a class="home" href="${ROOT}" aria-label="vvnoah">⌂</a>` +
    ['live', 'stage', 'dev'].map(b => `<a class="br ${b}" href="${other(b)}"${b === branch ? ' aria-current="page"' : ''}>${b}</a>`).join('') +
    `</div>`;

  const style = document.createElement('style');
  style.textContent = css;
  document.head.append(style);
  document.body.prepend(bar, tab);
  document.body.append(menu);
  document.documentElement.classList.toggle('fnav-folded', folded);

  const open = on => {
    menu.hidden = !on;
    bar.querySelector('button').setAttribute('aria-expanded', on);
    if (on) menu.querySelector('nav a').focus();
  };
  bar.querySelector('button').onclick = () => open(true);
  tab.onclick = () => open(true);
  menu.querySelector('.top button').onclick = () => open(false);
  addEventListener('keydown', e => { if (e.key === 'Escape') open(false); });
})();
