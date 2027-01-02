# sacred-lantern: condensed spec

This is the working copy of the design spec for development. The full document with
rationale lives in the "Tiny Lighthouse Keeper: development plan and specs" doc.
All numbers are starting values: tune them in `data/balance.tres`, not in code.

## Pillars

1. Calm with gentle tension: failure is soft and recoverable, never game over.
2. Atmosphere first: light, weather, water and sound carry the game.
3. Short sessions: one day + night cycle fits in 3 to 5 minutes.
4. Visible progress: every session leaves a mark on the island.

## Night shift (90 seconds)

1. Night starts; lamp lit; first ship after 5 s.
2. 4 to 8 ships per night (by day number) follow hand-written routes from screen edges.
   Each day range has a few nights to pick from, and a night may be played mirrored left to
   right (mirror chance 50%).
3. A short tap on the lamp switches it on or off (generous tap area). Any other tap or drag
   aims the beam. Lifting the finger leaves the beam in place.
4. A ship is saved as soon as it leaves the screen. The night ends after 90 s or when the last ship
   has left the screen. Any ship still afloat at 90 s counts
   as saved. Results card: ships saved, coins, damage.

### Layout and visibility

- The lighthouse is centred horizontally, about 65% of the way down the screen. The beam turns 360 deg.
- Each night has a few small islands, each ringed by small rocks. How many there are and where
  they sit changes every night; every route passes one, except ships that do not fear rocks.
- In the dark, ships show their own lanterns, and islands and their rocks show as faint shapes.
  The beam reveals them all. Fog is the exception: islands and rocks stay hidden until lit.

### Beam

| Property | Start | Max (upgraded) |
| --- | --- | --- |
| Cone angle | 30 deg | 51 deg |
| Range | 60% of screen height | 90% |
| Rotation speed | 180 deg/s, eased | 270 deg/s |
| Oil use while lit | 1 unit/s | 0.6 units/s |
| Tank size | 75 units | 120 units |

A ship is lit if any part of it touches the cone. Islands and rocks cast no shadow.

### Danger

- Each ship has a danger meter 0 to 100.
- Within 1.5 ship-lengths of an island or rock AND outside the beam: +25/s.
- Inside the beam: -40/s. The ship eases sideways away from the nearest island or rock, then drifts back to its route.
- Outside the beam and clear of islands and rocks: danger holds its value.
- Feedback: a pulsing ring fills around the ship, with a wobble above 50. No numbers or bars.
  A wrecking ship drifts on a little, heels over and sinks; its ring bursts the moment the ship is lost.
- At 100: the ship is wrecked and sinks. No game over: reward lost, crew rows to the lighthouse,
  a grumpy letter arrives next day.
- Safe exit pays the ship's reward; +20% bonus if danger never passed 50.

### Oil

- Oil carries over from night to night. Each dawn a supply boat brings 50 units free, up to
  the tank size, so a keeper can always light the lamp; more is bought in the shop.
- Running out turns the lamp off for the rest of the night.
- Target: a keeper who leaves the lamp on while ships are in view ends most nights with 10 to 30% of
  the tank left. An attentive keeper who switches off between ships keeps more, so oil stays a
  light decision: no ship is lost for want of oil unless the lamp is wasted.
- The gauge starts warning at 10% of the tank.
- Switching the lamp off is a real but light decision. With 75 units, a full night needs at least
  15 s dark, and hitting the target means about 22 to 38 s dark.

### Difficulty curve (capped at day 25)

| Days | Ships/night | New ship types | New weather |
| --- | --- | --- | --- |
| 1-3 | 4 | Fishing boat | Clear |
| 4-10 | 5-6 | Cargo ship | Rain |
| 11-20 | 6-7 | Ferry, smuggler | Fog |
| 21+ | 7-8 | Ghost ship (rare) | Storm |

## Day phase (no timer)

Activities: Shop, Repairs, Mailbox; the island itself shows its growth stage, decorations and the cat. Big "Light the lamp" button starts the night.

### Resources

| Resource | Earned by | Spent on |
| --- | --- | --- |
| Coins | Ships passing safely | Oil, upgrades, decorations |
| Oil | Free daily ration of 50 units (up to the tank), then bought: 10 coins per 10 units | Burned at night |
| Driftwood | 3 per wreck and 8-12 after a storm, washed up by dawn; 5 for guiding a lost rowboat home | Repairs, some upgrades |

### Upgrades (8 upgrades, 16 levels)

| Upgrade | Levels | Effect per level | Cost (coins) |
| --- | --- | --- | --- |
| Wider lens | 3 | Cone +7 deg | 60 / 150 / 340 |
| Brighter flame | 3 | Range +10% | 60 / 150 / 340 |
| Smooth gears | 2 | Rotation +45 deg/s | 90 / 225 |
| Larger oil tank | 3 | Tank +15 units | 75 / 190 / 375 |
| Efficient wick | 2 | Oil use -20% | 115 / 300 |
| Fog horn | 1 | Tap: slow all ships 5 s, once per night | 265 |
| Rowboat | 1 | Rescued crews give half reward | 225 + 10 driftwood |
| Storm shutters | 1 | Halves storm damage | 190 + 15 driftwood |

Fog horn (starting values): for 5 s every ship sails at 50% speed and danger near rocks rises
at 50% of its rate (it still falls as fast in the beam). Its button sits at the bottom right.
Rowboat: a wrecked ship's rescued crew pays 50% of its base reward (no bonus); it still counts
as a wreck.

Repairs: storms damage 1-2 different parts of the lighthouse, ready to fix the next day.
A damaged lens shortens the beam by 15% and damaged gears slow its turning by 15%, until fixed
(30 coins + 4 driftwood each). A part is either damaged or not: damage does not stack.
Storm shutters block each damage half the time.

Island stages by total ships saved: Bare rock (0), Keeper's home (50), Harbour light (150).

### Economy targets

- Night coins: a perfect night (every ship saved with the bonus, smugglers kept dark) pays 40 on
  day 1 and 120-200 from day 14 on; a good keeper (about 85% of perfect) earns 40-80 on days 4-10.
- Full upgrade set (3,150 coins) reached around day 30-35 (~3 hours of play).
- The player can afford one meaningful purchase almost every day.

**Early nights (solved in Milestone 2):** a perfect day-1 night pays 40 coins (4 fishing boats,
each round(8 x 1.2) = 10). Hitting the oil target burns 52 to 68 units; the free dawn ration of
50 covers most of it, so the night nets about +22 to +38 coins.

**Closed in Milestone 4:** with the first upgrade costs (4,180 coins in all) a good keeper (85% of a
perfect night) needed until about day 44 for the full set. Content alone could not close that
(event amounts are spec numbers, and more cargo ships would end the calm), so every upgrade's coin
cost was cut by a quarter (3,150 coins in all; driftwood costs unchanged). `tests/test_economy_curve.gd`
models days 1 to 60 and checks it.

## Milestone 1 prototype

These rules apply to the prototype only. Its goal is to prove that aiming the beam is fun.

- The tank starts full and free every night. Coins are only a score: the results card shows that
  night's coins and nothing carries over.
- Two hand-written nights: ships, routes and timings are the same every time; the islands are
  placed anew each night.
  - Day-1 night: 4 fishing boats. It is forgiving about oil.
  - Harder night: 4 fishing boats and 2 cargo ships, with at least two moments where two ships are
    in danger together. Wasting oil costs a boat.
- Every route passes close enough to an island or its rocks that the ship wrecks if it is never lit.
  A fishing boat needs about 6 s in danger to wreck, so speeds and island sizes must allow that.
- Sound: a wave loop (it carries on under the results card), a safe-exit chime, a wreck thud and vibration as the ship starts to sink.
- Screens: a two-button night picker, the night, and a results card (saved, wrecked, coins, oil left,
  "Play again"). No title screen, pause or saving features.

**Fun gate**

- Five testers, on an Android phone, each play the day-1 night and then the harder one. Then say
  "that's all" and watch silently.
- Pass: at least 4 of 5 ask for or start another night unprompted, and at most 1 calls aiming frustrating.
- Fail: up to two rounds of rework, a week each at most, before questioning the concept. Milestone 2
  waits until the gate passes.

## Content

### Ship types

| Ship | From day | Speed | Size | Reward | Rule |
| --- | --- | --- | --- | --- | --- |
| Fishing boat | 1 | Slow | Small | 8 | Danger rises 30% slower |
| Cargo ship | 4 | Slow | Large | 20 | Turns slowly; light it early |
| Ferry | 11 | Medium | Medium | 15 | Comes in pairs |
| Smuggler | 14 | Fast | Small | 25 if dark, -10 if lit | Lighting scares it off |
| Ghost ship | 21 | Medium | Medium | Rare decoration | 1 in 10 foggy nights from day 21; visible only in the beam; never in danger and not counted; seeing it (1 s in the beam) leaves a ghost lantern on the island |

### Weather

| Weather | Effect | Frequency after unlock |
| --- | --- | --- |
| Clear | Normal, stars | 50% |
| Rain | Beam range -10% | 25% |
| Fog | Beam range -30%; rocks hidden until lit | 15% |
| Storm | Waves sway ships off route (±40 px, calm near rocks); 1-2 repairs next day | 10% |

Next night's weather is shown during the day. Day 4, the first day rain can come, is always
rainy, so every keeper meets rain early. Day 12, the day after fog can first come, is always
foggy. Day 22, the day after storms can first come, is always stormy.

### Events (max one per day)

Message in a bottle; seagull steals then returns a coin with a shell; lost rowboat to guide;
supply boat sale (20% off one item); shooting star wish; stray cat arrives (unlocks pet, once).

Starting values: from day 3, a 30% chance a day, at most one a day. The stray cat comes once
and by day 10 at the latest.

| Event | What it brings |
| --- | --- |
| Message in a bottle | +20 coins |
| Seagull | +5 coins, and a shell decoration the first time |
| Lost rowboat | An extra slow rowboat tonight, trailing a fishing boat's lane; guiding it home gives 5 driftwood and no coins. It counts as a ship saved or wrecked |
| Supply boat sale | 20% off the coin price of one upgrade not yet maxed, today only, for one purchase (driftwood unchanged). No sale when every upgrade is maxed |
| Shooting star | The oil tank filled for free |
| Stray cat | The cat can be petted on the island (once) |

### Letters

30 letters, 40-80 words, unlocked by milestones. Threads: fisherman's family, a cargo captain
who warms up, clues about the previous keeper (resolved around day 40). English and French.

## Screens

Title; Night (oil gauge top left, coins top right, pause, and the fog horn button once bought;
nothing else); Night results;
Island day hub (Shop, Repairs, Mailbox, Light the lamp); Settings (music, effects, haptics,
language, colour-blind aid, reduced motion).

Controls: drag = aim; tap lamp / Space = lamp on/off; horn button / H = fog horn; Esc = pause.

## Art and audio

- Night: low-poly 3D with faceted shapes and soft lighting, seen by a fixed perspective camera
  behind the lighthouse, out to a horizon with sky; far things show smaller. Ships, cargo,
  rocks and lighthouse are built in code.
- Day screens and UI: smooth vector illustration. No pixel art, no visible pixels.
- Base 1080 x 1920 portrait; 2D art drawn at 2x; Linear Mipmap filtering; MSAA 2x (2D and 3D).
- Palette ~24 colours: deep blues/teals at night, warm amber lamp, soft pastels by day.
- Animation: waves, bobbing ships and surf at night; cut-out animation for the cat and day scenes.
- Audio: ambience (waves, wind, rain, gulls), 3-4 music tracks, effects, optional haptics.

## Accessibility

Touch targets >= 48 dp; danger shown by shape and motion, not colour alone; text size option;
reduced motion option; no time pressure in menus or the day phase.

## Technical budgets

60 fps on a 3 GB RAM Android phone; beam + at most 6 small lights; download < 200 MB;
cold start < 5 s. Save: `user://save.json`, written at every phase change and on app pause,
via temp file + rename. Full-game unlock is confirmed with the store on launch.

## Monetization

Free for the first 7 in-game days, then a single 4.99 EUR unlock. No ads, no timers.
