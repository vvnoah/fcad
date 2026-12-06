// Birdhouse. You are the bird; each thought is a twig you bring; twigs that belong together
// make a nest. Nothing happens unless you tap. Everything stays in this browser for now
// (localStorage); later it goes to fcad's notes/ folder on your own computer.

// /stage/ (for clients and investors) and /dev/ (work in progress) run on the same site as the
// live app, so each keeps its own data: trying things there never touches your real twigs.
const KEY = location.pathname.includes('/stage/') ? 'birdhouse-stage.'
  : location.pathname.includes('/dev/') ? 'birdhouse-dev.' : 'birdhouse.';
const TWIGS = KEY + 'twigs';   // [{ id, text, when, nest }]   nest: a nest id, or null = loose
const NESTS = KEY + 'nests';   // [{ id, name, when }]
const DRAFT = KEY + 'draft';   // what you are typing, so a reload never loses it
const OLD_BIRDS = KEY + 'birds';   // before twigs, thoughts were called birds

const $ = selector => document.querySelector(selector);

function load(key, fallback) {
  try { return JSON.parse(localStorage.getItem(key)) ?? fallback; } catch { return fallback; }
}

function save(key, value) {
  try { localStorage.setItem(key, JSON.stringify(value)); } catch { /* private window: keep going */ }
}

const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 6);

// Birds kept before the rename become loose twigs, once. The old list is left as it was.
if (localStorage.getItem(TWIGS) === null && load(OLD_BIRDS, []).length) {
  save(TWIGS, load(OLD_BIRDS, []).map(bird => ({ id: newId(), text: bird.text, when: bird.when, nest: null })));
}

// Show one screen, hide the others.
function show(screen) {
  for (const each of document.querySelectorAll('.screen')) each.hidden = each !== screen;
}

const plural = (n, one, many) => `${n} ${n === 1 ? one : many}`;

function showCount() {
  const twigs = load(TWIGS, []);
  const loose = twigs.filter(twig => !twig.nest).length;
  const nests = load(NESTS, []).length;
  $('#count').textContent = twigs.length === 0 ? 'No twigs yet'
    : `${plural(twigs.length, 'twig', 'twigs')}, ${plural(nests, 'nest', 'nests')}, ${loose} loose`;
}

// A list item you can tap. Text is always set as text, never as HTML.
function item(text, small, onTap) {
  const li = document.createElement('li');
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'twig';
  if (small) {
    const note = document.createElement('small');
    note.textContent = small;
    button.append(note);
  }
  button.append(text);
  button.addEventListener('click', onTap);
  li.append(button);
  return li;
}

function empty(text) {
  const li = document.createElement('li');
  li.className = 'twig twig--empty';
  li.textContent = text;
  return li;
}

const shortDate = iso => new Date(iso).toLocaleString([], { dateStyle: 'short', timeStyle: 'short' });

// A list of twigs, newest first. Tapping one opens "place this twig".
function fillTwigs(list, twigs, emptyText, backTo) {
  const newest = twigs.slice().reverse();
  list.replaceChildren(...newest.map(twig => item(twig.text, shortDate(twig.when), () => openPlace(twig.id, backTo))));
  if (newest.length === 0) list.replaceChildren(empty(emptyText));
}

// ---- Write: Keep clears the field and stays, so the next thought can follow straight away.
$('#new-twig').addEventListener('click', () => {
  $('#thought').value = load(DRAFT, '');
  $('#write-status').textContent = '';
  show($('#write'));
  $('#thought').focus();
});

$('#thought').addEventListener('input', () => save(DRAFT, $('#thought').value));

$('#keep').addEventListener('click', () => {
  const text = $('#thought').value.trim();
  if (!text) { $('#thought').focus(); return; }   // an empty twig is not kept
  save(TWIGS, [...load(TWIGS, []), { id: newId(), text, when: new Date().toISOString(), nest: null }]);
  save(DRAFT, '');
  $('#thought').value = '';
  $('#write-status').textContent = `Kept. ${plural(load(TWIGS, []).filter(t => !t.nest).length, 'loose twig', 'loose twigs')}. Next?`;
  $('#thought').focus();
  showCount();
});

$('#write-done').addEventListener('click', () => show($('#house')));   // the draft stays

// ---- Loose twigs
function openTwigs() {
  fillTwigs($('#twig-list'), load(TWIGS, []).filter(twig => !twig.nest), 'No loose twigs. All are in nests.', openTwigs);
  show($('#twigs'));
}
$('#see-twigs').addEventListener('click', openTwigs);
$('#twigs-back').addEventListener('click', () => show($('#house')));

// ---- Place one twig. backTo reopens the list you came from, so you can place the next one.
let placing = null;   // { id, backTo }

function openPlace(id, backTo) {
  const twig = load(TWIGS, []).find(t => t.id === id);
  if (!twig) return backTo();
  placing = { id, backTo };
  $('#place-text').textContent = twig.text;
  const nests = load(NESTS, []).filter(nest => nest.id !== twig.nest);
  $('#place-nests').replaceChildren(...nests.map(nest => item(nest.name, 'Put in', () => placeIn(nest.id))));
  $('#place-loose').hidden = !twig.nest;   // already loose: nothing to undo
  $('#nest-name').value = '';
  show($('#place'));
}

function placeIn(nestId) {
  save(TWIGS, load(TWIGS, []).map(t => t.id === placing.id ? { ...t, nest: nestId } : t));
  showCount();
  placing.backTo();
}

$('#new-nest').addEventListener('submit', event => {
  event.preventDefault();
  const name = $('#nest-name').value.trim();
  if (!name) { $('#nest-name').focus(); return; }
  const nest = { id: newId(), name, when: new Date().toISOString() };
  save(NESTS, [...load(NESTS, []), nest]);
  placeIn(nest.id);
});

$('#place-loose').addEventListener('click', () => placeIn(null));
$('#place-back').addEventListener('click', () => placing.backTo());

// ---- Nests
function openNests() {
  const twigs = load(TWIGS, []);
  const nests = load(NESTS, []).slice().reverse();
  $('#nest-list').replaceChildren(...nests.map(nest =>
    item(nest.name, plural(twigs.filter(t => t.nest === nest.id).length, 'twig', 'twigs'), () => openNest(nest.id))));
  if (nests.length === 0) $('#nest-list').replaceChildren(empty('No nests yet. Place a loose twig to make one.'));
  show($('#nests'));
}
$('#see-nests').addEventListener('click', openNests);
$('#nests-back').addEventListener('click', () => show($('#house')));

function openNest(id) {
  const nest = load(NESTS, []).find(n => n.id === id);
  if (!nest) return openNests();
  $('#nest-title').textContent = nest.name;
  fillTwigs($('#nest-twigs'), load(TWIGS, []).filter(t => t.nest === id), 'This nest is empty.', () => openNest(id));
  show($('#nest'));
}
$('#nest-back').addEventListener('click', openNests);

showCount();
