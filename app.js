// fcad Home: capture a thought offline, reopen it, ask Fern for a handover you edit.
//
// A note ("twig") is stored in this browser (localStorage), under the same keys Birdhouse used,
// so every twig you already caught is here. A twig looks like:
//   { id, text, when, nest, source?,        ← as captured; `text` is never changed (the original stays)
//     title?, handover?, by?,               ← Fern's draft, after YOU edited and kept it
//     pinned?, opened?, visits? }           ← for Home: pinned first, Continue = last thing touched,
//                                              visits = days you opened it (3+ = a root you keep coming back to)
//
// Fern is optional. Nothing leaves this phone until you have seen where it goes and exactly what is
// sent, and tapped Send.

// ---- Storage: live, stage and dev each keep their own twigs (they share one web address)
const p = location.pathname;
const KEY = p.includes('/stage/') ? 'birdhouse-stage.' : p.includes('/dev/') ? 'birdhouse-dev.' : 'birdhouse.';
const TWIGS = KEY + 'twigs', DRAFT = KEY + 'capture-draft', SETTINGS = KEY + 'fern';
const LOOK = KEY + 'look';   // '' = calm (paper + green), 'krant' = newspaper (☰ → Newspaper)
const load = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } };
const save = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} };
const twigs = () => load(TWIGS, []);
const change = (id, fields) => save(TWIGS, twigs().map(t => t.id === id ? { ...t, ...fields } : t));
const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6);

// ---- Where Fern runs. Local first; the external ones are placeholders until they are built.
const PLACES = [
  { id: 'phone', name: 'On this iPhone', later: true },   // e.g. Gemma 3 1B in the browser: still to test
  { id: 'pc', name: 'My PC · Fern' },                     // fern_web.py + Ollama on the laptop
  { id: 'codex', name: 'Codex', external: true, later: true },
  { id: 'antigravity', name: 'Antigravity', external: true, later: true },
  { id: 'claude', name: 'Claude', external: true, later: true },
];
const settings = () => load(SETTINGS, { place: 'pc', pc: '' });   // pc = the address fern_web.py prints

// Set-up link: …/#fern=<address of My PC> stores the address once, then wipes it from the address bar
// (so the key doesn't stay in your history or get shared by accident).
if (location.hash.startsWith('#fern=')) {
  save(SETTINGS, { ...settings(), place: 'pc', pc: decodeURIComponent(location.hash.slice(6)) });
  history.replaceState(null, '', location.pathname);
}

// ---- Small helpers
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const icon = d => `<svg viewBox="0 0 24 24" aria-hidden="true">${d}</svg>`;
const PIN = icon('<path d="M12 17v5M8 3h8l-1 6 3 4H6l3-4z"/>');
const ROOT = icon('<path d="M12 3v9M12 12l-5 7M12 12l5 7M12 12v9"/>');   // a stem splitting into roots
const BACK = icon('<path d="M15 6l-6 6 6 6"/>');
const label = t => t.title || t.text.split('\n')[0];
const ago = iso => {
  const m = Math.round((Date.now() - new Date(iso)) / 60000);
  return m < 1 ? 'now' : m < 60 ? m + ' min' : m < 1440 ? Math.round(m / 60) + ' h' : new Date(iso).toLocaleDateString();
};
// Newspaper "dateline": where a note is from, in CAPS like DESSEL or VOSSELAAR in the paper,
// followed by when. The place is its nest, else its source; a loose note just gets the time.
const dateline = t => {
  const nest = load(KEY + 'nests', []).find(n => n.id === t.nest);
  const where = (nest?.name || t.source || '').toUpperCase();
  return [where, ago(touched(t))].filter(Boolean).join(' · ');
};
const krant = () => load(LOOK, '') === 'krant';
// A root: something you keep coming back to (opened on 3 or more days), like Varens · 4 visits.
// Everything else is a side path: found on the way, it slides down the list as time passes.
const isRoot = t => (t.visits || 0) >= 3;
const touched = t => t.opened && t.opened > t.when ? t.opened : t.when;   // last time you did something with it

// ---- Views: #  = Home,  #n/<id> = one note,  #all = every note
function route() {
  const [view, id] = location.hash.slice(1).split('/');
  $('#capture').hidden = view === 'n';
  if (view === 'n') return note(id);
  home(view === 'all');
}
addEventListener('hashchange', route);

function home(all) {
  const list = twigs().slice().sort((a, b) => touched(b).localeCompare(touched(a)));
  if (!list.length) { $('#view').innerHTML = `<p class="empty">↓</p>`; return; }
  const [last, ...rest] = list;
  // Order: pinned (your choice) → roots (you keep returning) → the 8 most recent side paths
  const more = all ? rest : [...rest.filter(t => t.pinned), ...rest.filter(t => !t.pinned && isRoot(t)),
                            ...rest.filter(t => !t.pinned && !isRoot(t)).slice(0, 8)];
  if (krant()) return paper(last, more, !all && rest.length > more.length);
  $('#view').innerHTML =
    `<button class="continue" data-id="${last.id}" aria-label="Continue: ${esc(label(last))}">` +
      `<small><span>Continue</span><span>${ago(touched(last))}</span></small>` +
      `<b>${esc(label(last))}</b>${last.title ? `<span>${esc(last.text)}</span>` : ''}</button>` +
    `<ul>${more.map(t => `<li><button data-id="${t.id}">` +
      `${t.pinned ? `<span class="pin" aria-label="Pinned">${PIN}</span>` : ''}` +
      `${!t.pinned && isRoot(t) ? `<span class="root" aria-label="Root: ${t.visits} visits">${ROOT}</span>` : ''}` +
      `<span class="t">${esc(label(t))}</span><small>${ago(touched(t))}</small></button></li>`).join('')}</ul>` +
    (!all && rest.length > more.length ? `<p style="text-align:center"><a href="#all" aria-label="All notes">…</a></p>` : '');
  $('#view').querySelectorAll('[data-id]').forEach(b => b.onclick = () => location.hash = 'n/' + b.dataset.id);
}

// Home as a newspaper page: the lead story is Continue, then a numbered list like "Niet te missen vandaag".
// Same notes, same taps; only the layout differs.
function paper(last, more, hasMore) {
  $('#view').innerHTML =
    `<button class="lead" data-id="${last.id}" aria-label="Continue: ${esc(label(last))}">` +
      `<p class="kicker"><mark><b>Continue</b></mark> · ${esc(dateline(last))}</p>` +
      `<h1>${esc(label(last))}</h1>` +
      // the body: the handover, or the rest of the note (never the headline twice)
      `<p class="serif">${esc(last.handover || (last.title ? last.text : last.text.split('\n').slice(1).join(' ')))}</p></button>` +
    (more.length ? `<div class="section" aria-hidden="true"><span>Next</span></div>` : '') +
    `<ul>${more.map((t, i) => `<li><button data-id="${t.id}" aria-label="${esc(label(t))}${t.pinned ? ', pinned' : isRoot(t) ? ', root' : ''}">` +
      `<span class="n" aria-hidden="true">${i + 1}</span>` +
      `<span class="d">${t.pinned ? '<i class="pinned"></i>' : isRoot(t) ? '<i class="root"></i>' : ''}${esc(dateline(t))}</span>` +
      `<span class="t">${esc(label(t))}</span>` +
      `<span class="x serif">${t.title ? esc(t.text) : ''}</span></button></li>`).join('')}</ul>` +
    (hasMore ? `<p style="text-align:center"><a href="#all" aria-label="All notes">▸ …</a></p>` : '');
  $('#view').querySelectorAll('[data-id]').forEach(b => b.onclick = () => location.hash = 'n/' + b.dataset.id);
}

// ---- One note: the original (never changed), pin, and Fern's handover
function note(id) {
  const t = twigs().find(x => x.id === id);
  if (!t) { location.hash = ''; return; }
  // opened: so Continue brings you back here. visits: +1 only on a new day, so reloading doesn't count.
  const now = new Date().toISOString(), newDay = (t.opened || '').slice(0, 10) !== now.slice(0, 10);
  t.visits = (t.visits || 0) + (newDay ? 1 : 0);
  change(id, { opened: now, visits: t.visits });
  $('#view').innerHTML =
    `<div class="bar"><button class="icon" id="back" aria-label="Home">${BACK}</button><span class="grow"></span>` +
    `<button class="icon" id="pin" aria-pressed="${!!t.pinned}" aria-label="Pin">${PIN}</button></div>` +
    `<p class="when">${new Date(t.when).toLocaleString()}${t.source ? ' · ' + esc(t.source) : ''}</p>` +
    (krant() && t.title ? `<h1 class="note">${esc(t.title)}</h1>` : '') +
    `<p class="original">${esc(t.text)}</p>` +
    `<section class="fern" aria-label="Handover">${t.handover ? handoverForm(t) : askButton()}</section>`;
  $('#back').onclick = () => location.hash = '';
  $('#pin').onclick = e => { change(id, { pinned: !t.pinned }); t.pinned = !t.pinned; e.currentTarget.setAttribute('aria-pressed', t.pinned); };
  wireFern(t);
}

const askButton = () => `<button class="main" id="ask">Ask Fern</button>`;

// Fern's draft, as fields you edit. Nothing is kept until you tap Keep.
function handoverForm(d) {
  return `<h2>Handover${d.by ? ` <small class="when">· ${esc(d.by)}</small>` : ''}</h2>` +
    `<input id="h-title" aria-label="Title" value="${esc(d.title)}">` +
    `<textarea id="h-text" aria-label="Handover">${esc(d.handover)}</textarea>` +
    `<div class="row"><button id="h-drop">${d.kept === false ? 'Drop' : 'Remove'}</button><button class="main" id="h-keep">Keep</button></div>`;
}

function wireFern(t) {
  const area = $('#h-text');
  if (area) {   // grow with the text, so the whole handover is readable without scrolling inside the box
    const fit = () => { area.style.height = 'auto'; area.style.height = area.scrollHeight + 2 + 'px'; };
    fit(); area.addEventListener('input', fit);
  }
  if ($('#ask')) $('#ask').onclick = () => askFern(t);
  if ($('#h-keep')) $('#h-keep').onclick = () => {
    change(t.id, { title: $('#h-title').value.trim(), handover: $('#h-text').value.trim(), by: t.draftBy || t.by });
    note(t.id);
  };
  if ($('#h-drop')) $('#h-drop').onclick = () => {
    if (!t.draftBy) change(t.id, { title: undefined, handover: undefined, by: undefined });   // remove a kept one
    note(t.id);
  };
}

// ---- Ask Fern: first show where it goes and exactly what is sent; send only after Send.
function askFern(t) {
  const s = settings(), place = PLACES.find(x => x.id === s.place);
  if (place.later || !s.pc) return openModels();                    // nowhere to send yet: pick / set up first
  const url = new URL('/api/handover', s.pc); url.search = new URL(s.pc).search;   // keeps the ?k= key
  const body = { text: t.text };
  const blocked = location.protocol === 'https:' && url.protocol === 'http:' && !/^(localhost|127\.)/.test(url.hostname);
  const d = $('#send');
  d.innerHTML = `<h2>Send to ${esc(place.name)}?</h2>` +
    `<label>To</label><pre>${esc(url.origin + url.pathname)}</pre>` +
    `<label>Exactly this</label><pre>${esc(JSON.stringify(body, null, 2))}</pre>` +
    (blocked ? `<p class="warn">This page is https and your PC is http: Safari will likely block it.</p>` : '') +
    `<div class="row"><button id="s-no">Cancel</button><button class="main" id="s-yes">Send</button></div>`;
  d.showModal();
  $('#s-no').onclick = () => d.close();
  $('#s-yes').onclick = async () => {
    d.close();
    $('.fern').innerHTML = `<p class="when" role="status">Fern is thinking…</p>`;
    try {
      const r = await fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
      const out = await r.json();
      if (!r.ok) throw new Error(out.error || r.status);
      const draft = { ...t, title: out.title, handover: out.handover, draftBy: `${place.name} (${out.model})`, by: `${place.name} (${out.model})`, kept: false };
      $('.fern').innerHTML = handoverForm(draft);
      wireFern(draft);
    } catch (e) {
      $('.fern').innerHTML = `<p class="warn" role="alert">Fern could not be reached: ${esc(e.message)}</p>` + askButton();
      wireFern(t);
    }
  };
}

// ---- Model picker (top bar): shows where Fern runs, and lets you set the PC address
function openModels() {
  const s = settings(), d = $('#models');
  const opt = x => `<button class="opt" role="menuitemradio" data-p="${x.id}" aria-checked="${s.place === x.id}"${x.later ? ' disabled' : ''}>` +
    `<span>${x.name}</span><small class="when">${x.later ? 'later' : x.external ? 'external' : 'local'}</small></button>`;
  d.innerHTML = `<h2>Where Fern runs</h2>` + PLACES.filter(x => !x.external).map(opt).join('') +
    `<label for="pc">My PC address (from fern_web.py)</label><input id="pc" type="url" placeholder="http://192.168.…:8765/?k=…" value="${esc(s.pc)}">` +
    `<hr>` + PLACES.filter(x => x.external).map(opt).join('') +
    `<div class="row" style="margin-top:12px"><button class="main" id="m-ok">Done</button></div>`;
  d.showModal();
  d.querySelectorAll('[data-p]').forEach(b => b.onclick = () => {
    save(SETTINGS, { ...settings(), place: b.dataset.p }); openModels();
  });
  $('#m-ok').onclick = () => { save(SETTINGS, { ...settings(), pc: $('#pc').value.trim() }); d.close(); showWhere(); };
}

function showWhere() {
  const s = settings(), place = PLACES.find(x => x.id === s.place);
  $('#where-name').textContent = place.name;
  $('#where').classList.toggle('off', place.id === 'pc' && !s.pc);
  $('#where').setAttribute('aria-label', `Fern runs: ${place.name}${place.id === 'pc' && !s.pc ? ', not set up' : ''}`);
}
$('#where').onclick = openModels;

// ---- Menu (☰): every note, and the game that stayed
$('#open-menu').onclick = () => {
  const d = $('#menu');
  d.innerHTML = `<a href="#all">All notes</a><a href="manual/">Manual</a><a href="mausebunker/">Mausebunker</a>` +
    `<a href="#" id="look" role="switch" aria-checked="${krant()}">Newspaper ${krant() ? '✓' : ''}</a>` +
    `<div class="row"><button id="menu-x">Close</button></div>`;
  d.showModal();
  d.querySelectorAll('a').forEach(a => a.addEventListener('click', () => d.close()));
  $('#look').onclick = e => { e.preventDefault(); save(LOOK, krant() ? '' : 'krant'); applyLook(); route(); };
  $('#menu-x').onclick = () => d.close();
};
document.querySelectorAll('dialog').forEach(d => d.addEventListener('click', e => { if (e.target === d) d.close(); }));   // tap outside = close

// ---- Capture bar: type or dictate, edit, Save. Works offline; a half-typed thought survives a reload.
const field = $('#thought');
const grow = () => { field.style.height = '44px'; field.style.height = field.scrollHeight + 2 + 'px'; };
field.value = load(DRAFT, '');
field.oninput = () => { save(DRAFT, field.value); grow(); };
$('#capture form').onsubmit = e => {
  e.preventDefault();
  const text = field.value.trim();
  if (!text) return field.focus();
  save(TWIGS, [...twigs(), { id: newId(), text, when: new Date().toISOString(), nest: null }]);
  field.value = ''; save(DRAFT, ''); grow();
  location.hash = '' ; home();
};

// ---- Offline: a tiny service worker keeps a copy of this page, so it opens without network.
if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(() => {});

function applyLook() { document.body.classList.toggle('krant', krant()); }

applyLook();
showWhere();
grow();
route();
