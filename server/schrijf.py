"""schrijf.py — keeps your books on this laptop, so the phone and the laptop write in the same place.

    python3 server/schrijf.py          # prints the set-up link for the phone

The books are plain Markdown files:  ~/boeken/<book>/<chapter>.md
You can also open and edit them in any editor on the laptop.
~/boeken is a git repo (local only, never pushed): every save is a commit, so nothing is ever lost.

The page (fcad/schrijf/) talks to this server over Tailscale. A secret key in ~/boeken/.key guards it.

Two places writing the same chapter: each save says which version it started from ("base").
If the file changed since then, your text is NOT written over it: it is saved next to it as a copy,
"<chapter> (kopie <time>).md", and you merge by hand. Nothing is thrown away.
Only the Python standard library: nothing to install.
"""
import hashlib, json, os, re, secrets, subprocess, time
from http.server import HTTPServer, BaseHTTPRequestHandler
from urllib.parse import urlparse, parse_qs

PORT = 8766
ROOT = os.path.expanduser(os.environ.get("BOEKEN", "~/boeken"))
os.makedirs(ROOT, exist_ok=True)


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True)


if not os.path.isdir(os.path.join(ROOT, ".git")):        # first start: make the history
    git("init", "-q")
    open(os.path.join(ROOT, ".gitignore"), "w").write(".key\n")
KEY_FILE = os.path.join(ROOT, ".key")
if not os.path.exists(KEY_FILE):
    open(KEY_FILE, "w").write(secrets.token_urlsafe(12))
KEY = open(KEY_FILE).read().strip()

# A name is letters (any language), digits, spaces and - _ . ( ) , ! ?  — no slashes, so no escaping ~/boeken.
NAME = re.compile(r"^[\w\- .(),!?']{1,80}$")
rev = lambda text: hashlib.sha1(text.encode()).hexdigest()[:12]   # a short fingerprint of a version


def path(book, chapter):
    if not (NAME.match(book) and NAME.match(chapter)) or book.startswith(".") or chapter.startswith("."):
        raise ValueError("bad name")
    return os.path.join(ROOT, book, chapter + ".md")


def chapters():
    """Every chapter of every book: [{book, name, text, rev}]."""
    out = []
    for book in sorted(os.listdir(ROOT)):
        d = os.path.join(ROOT, book)
        if book.startswith(".") or not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if f.endswith(".md"):
                text = open(os.path.join(d, f), encoding="utf-8").read()
                out.append({"book": book, "name": f[:-3], "text": text, "rev": rev(text)})
    return out


def save(book, name, text, base):
    """Write a chapter. base = the rev it was edited from (None = new). Returns the answer for the page."""
    p = path(book, name)
    if os.path.exists(p):
        now = open(p, encoding="utf-8").read()
        if now == text:
            return 200, {"rev": rev(now)}
        if rev(now) != base:                                  # changed elsewhere meanwhile: keep both
            name = f"{name} (kopie {time.strftime('%d-%m %H.%M')})"
            p = path(book, name)
            open(p, "w", encoding="utf-8").write(text)
            commit(p, f"{book}: {name} (conflict copy)")
            return 409, {"copy": name, "rev": rev(now), "text": now}
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w", encoding="utf-8").write(text)
    commit(p, f"{book}: {name}")
    return 200, {"rev": rev(text)}


def commit(p, message):
    git("add", p)
    git("commit", "-q", "-m", message)


class Handler(BaseHTTPRequestHandler):
    def answer(self, code, body):
        data = json.dumps(body, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")   # the page lives on github.io; the key guards it
        self.end_headers()
        self.wfile.write(data)

    def route(self):
        url = urlparse(self.path)
        if parse_qs(url.query).get("k", [""])[0] != KEY:
            self.answer(403, {"error": "key"})
            return None
        return re.sub(r"^/schrijf", "", url.path)               # Tailscale may pass the /schrijf prefix on

    def do_GET(self):
        if (p := self.route()) is None: return
        if p == "/api/chapters":
            return self.answer(200, chapters())
        self.answer(404, {"error": "not found"})

    # POST with a text/plain body: the browser then sends it straight away (no extra "may I?" request)
    def do_POST(self):
        if (p := self.route()) is None: return
        if p != "/api/save":
            return self.answer(404, {"error": "not found"})
        try:
            d = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
            self.answer(*save(d["book"], d["name"], d["text"], d.get("base")))
        except (ValueError, KeyError) as e:
            self.answer(400, {"error": str(e)})

    def log_message(self, *a):                                 # quiet: the texts are private
        pass


if __name__ == "__main__":
    host = subprocess.run(["tailscale", "serve", "status"], capture_output=True, text=True).stdout
    base = (re.search(r"https://\S+", host) or [f"http://127.0.0.1:{PORT}"])[0]
    print(f"Schrijf: open once on the phone →  https://vvnoah.github.io/fcad/dev/schrijf/#schrijf={base}/schrijf?k={KEY}",
          flush=True)
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()   # 127.0.0.1: only via Tailscale serve, not the Wi-Fi
