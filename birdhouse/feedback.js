// Feedback: Like, Dislike and your words about one screen, the way vvnoah.be does it.
// You are the judge. Nothing is scored or decided by the computer.
// On the published page your verdict goes to a small store Claude can read;
// opened as a local file it stays in this browser.

const FEEDBACK = KEY + 'feedback';   // local copy when there is no store

const feedback = document.querySelector('#feedback');
const about = document.querySelector('#fb-about');
const like = document.querySelector('#fb-like');
const dislike = document.querySelector('#fb-dislike');
const words = document.querySelector('#fb-words');
const status = document.querySelector('#fb-status');
let cameFrom = null;
let store = null;   // the shared store, once the page is published and you are signed in

window.claude?.use?.('db').then(db => { store = db; }).catch(() => {});

function choose(button, other) {
  const on = button.getAttribute('aria-pressed') !== 'true';
  button.setAttribute('aria-pressed', String(on));
  if (on) other.setAttribute('aria-pressed', 'false');
}

for (const open of document.querySelectorAll('.feedback-open')) {
  open.addEventListener('click', () => {
    cameFrom = open.closest('.screen');
    about.textContent = `About: ${open.dataset.about}`;
    about.dataset.about = open.dataset.about;
    status.textContent = '';
    show(feedback);
  });
}

like.addEventListener('click', () => choose(like, dislike));
dislike.addEventListener('click', () => choose(dislike, like));
document.querySelector('#fb-back').addEventListener('click', () => show(cameFrom));   // your words stay

document.querySelector('#fb-send').addEventListener('click', async () => {
  const verdict = like.getAttribute('aria-pressed') === 'true' ? 'like'
    : dislike.getAttribute('aria-pressed') === 'true' ? 'dislike' : '';
  const text = words.value.trim();
  if (!verdict && !text) { status.textContent = 'Tap Like or Dislike, or write a few words.'; return; }

  const entry = { screen: about.dataset.about, verdict, words: text, when: new Date().toISOString() };
  status.textContent = 'Sending…';
  try {
    if (store) {
      await store.collection('feedback').add(entry);
      status.textContent = 'Sent. Claude can read it.';
    } else {
      save(FEEDBACK, [...load(FEEDBACK, []), entry]);
      status.textContent = 'Kept on this device.';
    }
  } catch {
    status.textContent = 'Not sent. Your words are still here; try Send again.';
    return;
  }
  words.value = '';
  like.setAttribute('aria-pressed', 'false');
  dislike.setAttribute('aria-pressed', 'false');
});
