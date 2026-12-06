# Working on Birdhouse together

Noah decides what goes in. Everyone can try things.

## Branches

| Branch | What it is |
|---|---|
| `main` | What is live and usable: vvnoah.github.io/birdhouse/. Only Noah moves it |
| `stage` | For clients and investors: …/birdhouse/stage/. The last look before `main` |
| `test` | Being tried on real devices |
| `dev` | Where work comes together, for Noah: …/birdhouse/dev/ |
| `feature/<name>` | One idea, e.g. `feature/phone-screen`. Starts from `dev` |

Work flows one way: `feature/…` → `dev` → `test` → `stage` → `main`. Noah decides each step.

## As a friend

1. **Fork** the repo on GitHub (button top right). You get your own copy.
2. Clone your fork and start a branch for one idea from `dev`:
   `git switch dev` then `git switch -c feature/my-idea`
3. Small steps, one commit per step, in plain words: what it does, not how.
4. Push your branch and open a **Pull request** to `dev` of `vvnoah/birdhouse`.
5. Noah tries it and says: accept, change or discard.

## Rules

- The computer is a tool and never decides for a person.
- Loading never blocks the screen or loses what someone typed.
- Smallest screen first: watch, then phone, tablet, laptop.
- Plain HTML, CSS and JS. Colours only through the variables at the top of `style.css`.
- Never put passwords, tokens or someone's private notes in a commit.

## See the history as a tree

`git log --oneline --graph --all --decorate`
