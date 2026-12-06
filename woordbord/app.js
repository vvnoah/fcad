// Woordbord — your own word game. Drag words onto the board: words that belong together for you,
// lie close together. Where a word lies IS its meaning: two numbers (left–right, top–bottom).
// tree/twigs.py --board reads the saved file and gives each twig the average place of its words.
//
// Words come from your Birdhouse twigs (same site, so this page can read them), plus your own.
// Everything stays in this browser until you tap "Bewaar als bestand".

// Same rule as Birdhouse: /dev/ and /stage/ keep their own data, apart from the live app.
const PART = location.pathname.includes('/stage/') ? '-stage.' : location.pathname.includes('/dev/') ? '-dev.' : '.';
const PLACES = 'woordbord' + PART + 'places';   // { word: [x, y] }  x, y from 0 to 1
const OWN = 'woordbord' + PART + 'words';       // words you added yourself
const TWIGS = 'birdhouse' + PART + 'twigs';     // read only: Birdhouse's twigs
const NESTS = 'birdhouse' + PART + 'nests';

// Little words that mean nothing on their own, so they don't become tiles.
const SKIP = new Set(('de het een en of in op aan te van voor met is dat die dit niet wat als ik je mijn ' +
  'the a an and or in on at to of for with is that this it not what if i my me be then than').split(' '));

const $ = s => document.querySelector(s);
const load = (key, fallback) => { try { return JSON.parse(localStorage.getItem(key)) ?? fallback; } catch { return fallback; } };
const save = (key, value) => { try { localStorage.setItem(key, JSON.stringify(value)); } catch { /* private window */ } };

const wordsOf = text => text.toLowerCase().split(/[^\p{L}\p{N}]+/u).filter(w => w.length > 1 && !SKIP.has(w));

function allWords() {
  const fromTwigs = load(TWIGS, []).flatMap(twig => wordsOf(twig.text));
  const words = [...new Set([...fromTwigs, ...load(OWN, [])])];
  return words.length ? words : ['vrede', 'vorst', 'bidden', 'huis', 'camera', 'knop', 'nest', 'licht'];   // no twigs yet: a few to start
}

function tile(word) {
  const el = document.createElement('div');
  el.className = 'tile';
  el.textContent = word;   // always as text, never as HTML
  el.addEventListener('pointerdown', event => drag(event, el, word));
  return el;
}

function draw() {
  const places = load(PLACES, {});
  const words = allWords();
  $('#board').replaceChildren(...Object.entries(places).map(([word, [x, y]]) => {
    const el = tile(word);
    el.style.left = x * 100 + '%';
    el.style.top = y * 100 + '%';
    return el;
  }));
  const waiting = words.filter(w => !(w in places));
  $('#tray').replaceChildren(...waiting.map(tile));
  const n = Object.keys(places).length;
  $('#status').textContent = n === 0 ? 'Leg woorden die voor jou bij elkaar horen dicht bij elkaar.'
    : `${n} op het bord, ${waiting.length} te gaan.`;
}

// Drag: the tile follows the finger; let go on the board = placed there, anywhere else = back in the tray.
function drag(event, el, word) {
  event.preventDefault();
  try { el.setPointerCapture(event.pointerId); } catch { /* not a real finger (tests): fine */ }   // keep getting moves when the finger leaves the tile
  el.classList.add('dragging');
  const follow = e => { el.style.left = e.clientX + 'px'; el.style.top = e.clientY + 'px'; };
  follow(event);
  el.addEventListener('pointermove', follow);
  el.addEventListener('pointerup', e => {
    el.removeEventListener('pointermove', follow);
    const box = $('#board').getBoundingClientRect();
    const x = (e.clientX - box.left) / box.width, y = (e.clientY - box.top) / box.height;
    const places = load(PLACES, {});
    if (x >= 0 && x <= 1 && y >= 0 && y <= 1) places[word] = [+x.toFixed(3), +y.toFixed(3)];
    else delete places[word];
    save(PLACES, places);
    draw();
  }, { once: true });
}

$('#add').addEventListener('submit', event => {
  event.preventDefault();
  const words = wordsOf($('#word').value);
  if (words.length) save(OWN, [...new Set([...load(OWN, []), ...words])]);
  $('#word').value = '';
  draw();
});

// One file with the board and the twigs, for tree/twigs.py. (Also a way to get your twigs off the phone.)
$('#save').addEventListener('click', () => {
  const file = { made: new Date().toISOString(), places: load(PLACES, {}), twigs: load(TWIGS, []), nests: load(NESTS, []) };
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([JSON.stringify(file, null, 1)], { type: 'application/json' }));
  a.download = 'woordbord.json';
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);   // Safari needs the link a moment longer
});

draw();
