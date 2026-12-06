# Handover: Birdhouse in Figma Make

Paste everything below the line into Figma Make. Build step 1 first; ask for step 2 only when 1 looks right.

---

## What
Birdhouse: a braindump app. You are the bird. A thought is a **twig**. Twigs that belong together make a **nest**.
Local only: nothing leaves the device. Nothing happens without a tap. Never score the user.

## Look
One dark theme. Use only these colours, by role:

| Role | Hex | Use |
|---|---|---|
| bg | #000000 | every screen |
| text | #FFFFFF | main text |
| muted | #C0C0C0 | hints, counts |
| accent | #FDDA24 | the one main button per screen (text on it: #000000) |
| accent-dim | #978215 | pressed main button |
| field | #5A5A5A | text inputs, quiet buttons |
| focus | #EF3340 | focus ring, delete warning |
| focus-dim | #891D25 | pressed delete |
| line | #737373 | dividers only (too dark for text) |
| soft | #D9D9D9 | selected list row text |

Pill buttons (fully round). System font (SF Pro). One main action per screen, big and at the bottom where the thumb is.
Words: shortest clear ones: **New**, **Keep**, **Done**, **Back**, **Nest**, **Loose**, **Like**, **Dislike**, **Send**.

## Step 1: Apple Watch 40 mm (162 × 197 pt), the MVP
Only capture. Three screens:
1. **Home**: count ("3 twigs") in muted, one accent button **New**.
2. **New**: dictate or scribble field, accent **Keep** (saves, stays here for the next twig), quiet **Done** (back to Home).
3. **Kept**: one-second tick "Kept", then back to New.
Rules: text ≥ 15 pt, buttons ≥ 44 pt tall, full width, no scrolling on Home, Digital Crown scrolls lists.

## Step 2: iPhone 12 mini (375 × 812 pt, safe area top 50, bottom 34)
Same screens and words as the watch, plus sorting:
4. **Loose**: list of twigs not in a nest; tap one to place it.
5. **Place**: the twig on top, list of nests below, field + **Nest** to make a new one, quiet **Loose** to leave it.
6. **Nests**: list with twig counts. **Nest**: its twigs.
7. **Feedback** (small link on every screen): **Like** / **Dislike** toggles, optional words, **Send**. Stored on the device.
Home grows to: count, accent **New**, quiet **Loose** and **Nests** side by side.

## Later (don't build yet)
Fern, a helper on the device, may *suggest* a nest under the twig ("Fern: Garden?"). The user taps to accept; ignoring it does nothing.

## Done when
- Each step fits its screen without sideways scroll; main button reachable by thumb.
- Contrast passes WCAG AA (yellow on black, white on black, black on yellow).
- Only the colours above; one accent button per screen.
