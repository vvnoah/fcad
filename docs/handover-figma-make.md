# Handover: Birdhouse in Figma Make

Paste everything below the line into Figma Make. Build step 1 first; ask for step 2 only when 1 looks right.

---

## What
fcad Birdhouse: a braindump app. You are the bird. A thought is a **twig**. Twigs that belong together make a **nest**.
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
Words: shortest clear ones: **Type**, **Speak**, **Send**, **Done**, **Back**, **Nest**, **Loose**, **Like**, **Dislike**.
Style cue: the iOS "Verse of the day" widget: black card, small caps label on top ("TWIG"), the text itself in a calm serif, nothing else.

## Step 1: Apple Watch 40 mm (162 × 197 pt), the MVP
Opens straight into capture: no home screen. Made for one hand, in the cold, a sleeve half over the screen.
1. **Capture**: two equal, full-width buttons stacked: **Type** and **Speak**. Count ("3 twigs") small in muted at the top.
2. **Edit**: the text (from typing or dictation) is shown and can be fixed. Accent **Send**, quiet **Back**.
3. **Sent**: one-second tick "Sent", then back to Capture for the next thought.
Sorting waits for the phone: on the watch you only catch the thought.
Rules: text ≥ 15 pt; buttons ≥ 52 pt tall (gloves, cold fingers); keep buttons in the lower two thirds; no scrolling.
Also design: a complication (one tap → Capture) and a lock-screen widget in the same black-card style.
Check it also fits 46 mm (208 × 248 pt), the size actually worn.

## Step 2: iPhone 12 mini (375 × 812 pt, safe area top 50, bottom 34)
Same Capture, Edit and Sent as the watch, plus sorting. Sent twigs land in **Loose**:
4. **Loose**: list of twigs not in a nest; tap one to place it.
5. **Place**: the twig on top, list of nests below, field + **Nest** to make a new one, quiet **Loose** to leave it.
6. **Nests**: list with twig counts. **Nest**: its twigs.
7. **Feedback** (small link on every screen): **Like** / **Dislike** toggles, optional words, **Send**. Stored on the device.
Capture stays the first screen (Type and Speak in thumb reach at the bottom); **Loose** and **Nests** sit above them, side by side.

## Later (don't build yet)
Fern, a helper on the device, may *suggest* a nest under the twig ("Fern: Garden?"). The user taps to accept; ignoring it does nothing.

## Done when
- Each step fits its screen without sideways scroll; Type, Speak and Send reachable by one thumb.
- Contrast passes WCAG AA (yellow on black, white on black, black on yellow).
- Only the colours above; one accent button per screen.
