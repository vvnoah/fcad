// fcad capture: catch a thought, save it to the Inbox.
// Add it to a page with:  <script src="../capture.js"></script>  (end of <body>)
// Two ways to show it:
//   - the page has <div id="capture"></div>: the card sits right there, always open (the start page)
//   - otherwise: a small green pill at the bottom right that opens step by step:
//
// Three steps, from the Figma "fcad" file:
//   pill  (mic, keyboard)                → tap one to open
//   bar   (mic, "A thought…", expand, ↑) → ↑ saves straight away
//   card  ("fern", text, mic, source, ↑) → for a longer thought
// Icons, not words: the layout should speak for itself; every button still has a label for screen readers.
//
// "Inbox" = the loose twigs in Birdhouse. The text is saved exactly as you typed it
// ("original kept"): Fern may suggest later, but never rewrites it.
(() => {
  const me = document.currentScript.src;   // to find birdhouse/ next to this file, on any branch
  // Same storage keys as birdhouse/app.js, so live, stage and dev each keep their own twigs.
  const p = location.pathname;
  const KEY = p.includes('/stage/') ? 'birdhouse-stage.' : p.includes('/dev/') ? 'birdhouse-dev.' : 'birdhouse.';
  const TWIGS = KEY + 'twigs';
  const DRAFT = KEY + 'capture-draft';   // what you are typing here, so a reload never loses it
  const load = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } };
  const save = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} };

  // Tiny line icons, drawn here so nothing is loaded from elsewhere.
  const svg = d => `<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
  const MIC = svg('<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>');
  const KEYS = svg('<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M7 10h.01M11 10h.01M15 10h.01M7 14h10"/>');
  const GROW = svg('<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>');
  const UP = svg('<path d="M12 19V5M6 11l6-6 6 6"/>');
  const X = svg('<path d="M6 6l12 12M18 6L6 18"/>');
  const LINK = svg('<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>');

  const css = `
  #fcap{--g:#2f6b4f;--ink:#1d211f;--mu:#6b706c;--soft:#eef1ec;position:fixed;z-index:2147482000;
    right:16px;left:16px;bottom:calc(16px + env(safe-area-inset-bottom));display:flex;justify-content:flex-end;
    font:14px/1.45 Inter,system-ui,-apple-system,sans-serif;color:var(--ink);pointer-events:none}
  #fcap>*{pointer-events:auto;max-width:440px}
  #fcap button{display:grid;place-items:center;border:0;cursor:pointer;font:inherit;color:inherit;background:none}
  #fcap :focus-visible{outline:2px solid var(--g);outline-offset:2px}
  #fcap .pill{display:flex;gap:4px;padding:6px;border-radius:16px;background:var(--g);box-shadow:0 6px 20px #2f6b4f40}
  #fcap .pill button{width:44px;height:44px;border-radius:12px;color:#fff}
  #fcap .pill button:active{background:#ffffff26}
  #fcap .bar{flex:1;display:flex;align-items:center;gap:8px;padding:6px;border-radius:16px;background:#fff;
    box-shadow:0 6px 24px #0000001f}
  #fcap .bar input{flex:1;min-width:0;border:0;outline:0;background:none;font:inherit;font-size:16px;color:inherit}
  #fcap .soft{width:40px;height:40px;border-radius:12px;background:var(--soft);color:var(--g)}
  #fcap .send{width:40px;height:40px;border-radius:12px;background:var(--g);color:#fff}
  #fcap .plain{width:40px;height:40px;color:var(--mu)}
  #fcap .card{flex:1;display:flex;flex-direction:column;gap:10px;padding:16px;border-radius:18px;background:#fff;
    box-shadow:0 8px 32px #00000024}
  #fcap .top{display:flex;justify-content:space-between;align-items:center}
  #fcap .top b{color:var(--g);font-weight:600}
  #fcap textarea{min-height:120px;border:0;outline:0;resize:vertical;font:inherit;font-size:16px;color:inherit}
  #fcap input.src{border:1px solid #e3e1da;border-radius:10px;padding:8px 10px;font:inherit;font-size:16px}
  #fcap .row{display:flex;align-items:center;gap:8px}
  #fcap .row .grow{flex:1}
  #fcap.inline{position:static;display:block;pointer-events:auto}
  #fcap.inline>*{max-width:none}
  #fcap.inline .card{box-shadow:0 1px 0 #e3e1da,0 8px 32px #0000000f}
  #fcap.inline textarea{min-height:34vh}
  #fcap.inline .done{display:inline-block;margin-top:12px}
  #fcap .done{text-decoration:none;padding:10px 14px;border-radius:12px;background:var(--g);color:#fff;font-size:13px}`;

  const box = document.createElement('div');
  box.id = 'fcap';
  const style = document.createElement('style');
  style.textContent = css;
  document.head.append(style);
  const spot = document.getElementById('capture');   // a place on the page for the card, or none: then the pill
  if (spot) { box.className = 'inline'; spot.append(box); } else document.body.append(box);

  let text = load(DRAFT, '');
  let source = '';
  const keepDraft = v => { text = v; save(DRAFT, v); };

  // Save one loose twig into Birdhouse (the Inbox). An empty thought is not kept.
  function keep() {
    const t = text.trim();
    if (!t) return false;
    const twig = { id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
                   text: t, when: new Date().toISOString(), nest: null };
    if (source.trim()) twig.source = source.trim();   // where it came from: a link, a book, a person
    save(TWIGS, [...load(TWIGS, []), twig]);
    keepDraft(''); source = '';
    return true;
  }

  // Each step redraws the box. Small enough that this stays simple.
  function pill() {
    box.innerHTML = `<div class="pill"><button data-a="mic" aria-label="Speak a thought">${MIC}</button>` +
      `<button data-a="keys" aria-label="Type a thought">${KEYS}</button></div>`;
    box.querySelector('[data-a=mic]').onclick = bar;
    box.querySelector('[data-a=keys]').onclick = bar;
  }

  // The mic does not record anything itself: it opens the field so you can use your keyboard's own
  // dictation (the mic key on the iPhone keyboard). No audio goes anywhere new.
  function bar() {
    box.innerHTML = `<div class="bar"><button class="soft" data-a="mic" aria-label="Speak">${MIC}</button>` +
      `<input placeholder="A thought…" aria-label="A thought" enterkeyhint="send">` +
      `<button class="plain" data-a="grow" aria-label="Open larger">${GROW}</button>` +
      `<button class="send" data-a="send" aria-label="Save to Inbox">${UP}</button></div>`;
    const input = box.querySelector('input');
    input.value = text;
    input.oninput = () => keepDraft(input.value);
    input.onkeydown = e => { if (e.key === 'Enter') send(); if (e.key === 'Escape') pill(); };
    input.onblur = () => setTimeout(() => { if (!box.contains(document.activeElement) && !text) pill(); }, 150);
    const send = () => keep() ? done() : input.focus();
    box.querySelector('[data-a=send]').onclick = send;
    box.querySelector('[data-a=grow]').onclick = card;
    box.querySelector('[data-a=mic]').onclick = () => input.focus();
    input.focus();
  }

  function card() {
    box.innerHTML = `<div class="card" role="${spot ? 'group' : 'dialog'}" aria-label="fern">` +
      (spot ? '' : `<div class="top"><b>fern</b><button class="plain" data-a="close" aria-label="Close">${X}</button></div>`) +
      `<textarea placeholder="A thought…" aria-label="A thought"></textarea>` +
      `<input class="src" placeholder="Source" aria-label="Source" hidden>` +
      `<div class="row"><button class="soft" data-a="mic" aria-label="Speak">${MIC}</button>` +
      `<button class="soft" data-a="src" aria-label="Add source">${LINK}</button><span class="grow"></span>` +
      `<button class="send" data-a="save" aria-label="Save to Inbox">${UP}</button></div></div>`;
    const area = box.querySelector('textarea');
    const src = box.querySelector('.src');
    area.value = text;
    area.oninput = () => keepDraft(area.value);
    src.oninput = () => { source = src.value; };
    if (!spot) box.querySelector('[data-a=close]').onclick = pill;   // the draft stays
    box.querySelector('[data-a=mic]').onclick = () => area.focus();
    box.querySelector('[data-a=src]').onclick = () => { src.hidden = false; src.focus(); };
    box.querySelector('[data-a=save]').onclick = () => keep() ? done() : area.focus();
    // On the start page only grab the field with a mouse/keyboard: on a phone the keyboard would jump up uninvited.
    if (!spot || matchMedia('(pointer: fine)').matches) area.focus();
  }

  // ✓ and how many loose twigs wait in the Inbox (tap to go there).
  // Pill: then back to the pill. Start page: a fresh empty card, ready for the next thought.
  function done() {
    const n = load(TWIGS, []).filter(t => !t.nest).length;
    const link = `<a class="done" href="${new URL('birdhouse/', me).href}" aria-label="Kept. ${n} in Inbox">✓ ${n} →</a>`;
    if (spot) { card(); box.insertAdjacentHTML('beforeend', link); box.querySelector('textarea').focus(); return; }
    box.innerHTML = link;
    setTimeout(pill, 2500);
  }

  spot ? card() : pill();   // a half-typed thought waits for the next tap
})();
