# High Noon: Anatomy of a Duel

A pixel-art western reaction duel for Godot 4.8. Wait for the bell, draw, and
shoot before the outlaw does. Every hit cuts to a slow-motion anatomical
cross-section of the wound.

## Play

- **On iPhone:** open https://cartparti.github.io/high-noon/ in Safari, tap
  Share, then *Add to Home Screen*. It runs full screen and offline, and picks
  up new versions on its own (close and reopen it once or twice after an
  update). The version number is in the bottom-left corner of the title screen.

- **In Godot:** open Godot 4.8, choose *Import*, select this folder's
  `project.godot`, then press **F5**.
- **Controls:** mouse or touch. Aim while you wait, click/tap to fire once the
  bell rings. Space/Enter also fire (at wherever the mouse is). Clicking during
  the intro skips shots.

## Rules

- Shooting before the bell is a **foul** and costs a life. Crows and
  tumbleweeds are there to bait you.
- Your reticle sways; it sways more against tougher outlaws.
- Gun hand = **disarm** (x2 bounty). Hat or head = **hat trick** (x1.5, no
  blood). Anywhere else on the body = **outlaw down**. Miss and you can fire
  again until he finishes his draw.
- 3 lives (hats, top-left). Beat all 5 outlaws to become the fastest gun in
  the territory.

| Outlaw | Draws in | Bounty |
|---|---|---|
| Dusty Pete | 800 ms | $50 |
| Widow Marlow | 680 ms | $100 |
| Two-Bit Tobias | 580 ms | $200 |
| Silas Crane | 500 ms | $400 |
| The Undertaker | 430 ms | $1000 |

## How it's built

There are no image or audio files. Everything is generated in code:

- `scripts/art.gd`: all drawing. Shapes are rasterised into a 480x270
  viewport and scaled up with nearest-neighbour filtering, which gives the
  hi-res pixel look. Close-ups re-draw the same character at a larger scale,
  so they gain detail instead of getting blurry. The tissue cross-section is
  generated once into an image (skin cells, capillary loops, nerves, fat
  cells, muscle fibres).
- `scripts/main.gd`: game states, timing, hit detection, camera cuts,
  hit-cam, HUD. Outlaws (names, speeds, outfits) are in the `OUTLAWS` list at
  the top. Tweak `t_ai` to change difficulty.
- `scripts/sfx.gd`: synthesized bell, gunshot, heartbeat, crow, ricochet,
  wind.
- `scripts/pixfont.gd`: 5x7 bitmap font for the lab-style labels.

## Updating the phone version

Run `tools/build_web.sh <path to Godot 4.8>`, then commit and push. GitHub
Pages serves the `docs/` folder.

## Exporting

`export_presets.cfg` has Web (no threads, so it runs on any static host),
Windows and macOS presets. Install the 4.8 export templates from
*Editor > Manage Export Templates* first.
