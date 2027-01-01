# Roadmap

Each milestone ends with a playable build on a real phone. Tick boxes as tasks are done.
Run a milestone with `/milestone <number>` in Claude Code.

## Milestone 1: Prototype, night shift (3 weeks)

See "Milestone 1 prototype" in `docs/SPEC.md` for the rules.

- [x] GUT 9.7.1 installed and the existing test passing on Godot 4.8 (else use 4.7.1)
- [x] Android export setup: export templates, Android SDK and Java
- [x] Night scene: dark sea background, lighthouse 65% down, lit ship lanterns, faint rocks
- [x] Beam: 360 deg, aims toward the touch point with easing; cone `Area2D` + `PointLight2D`
- [x] Ships follow `Path2D` routes, ease away from rocks when lit, and leave the screen
- [x] Rocks as danger zones; danger meter per ship shown as a pulsing ring
- [x] Wreck and safe-pass outcomes with coin rewards
- [x] Oil gauge; lamp on/off tap; lamp turns off when oil runs out
- [x] 90-second night timer and a results card with "Play again"
- [x] Night picker with two hand-written night schedules (day-1 and harder)
- [x] Sound and vibration: wave loop, safe-exit chime, wreck thud
- [x] `data/balance.tres` holds every number used above (tank 75)
- [x] Tests: danger meter, oil use, reward bonus
- [x] Exported Android debug build runs on a real phone
- [x] Night scene in 3D: tilted camera, ship, cargo, rock and lighthouse models built in code
- [x] Hazards: random islands ringed by 1 to 6 small rocks each night; wrecks drift and sink
- [ ] 3D night checked on a real phone (60 fps, touch, readability)

**Gate:** 5 testers play both nights. Pass if at least 4 ask for or start another night unprompted
and at most 1 calls aiming frustrating. If not, up to two rework rounds before questioning the concept.

## Milestone 2: Core loop (4 weeks)

- [x] Fix the early-night economy (see "Economy targets" in SPEC)
- [x] Day hub scene with Shop, Repairs, Mailbox buttons and "Light the lamp"
- [x] Shop: buy oil and the first 3 upgrades
- [x] Upgrades change beam values through `GameState`
- [x] Day counter and difficulty curve from SPEC (ships per night, ship types)
- [x] SaveManager: save on phase change and app pause; load on start; temp file + rename
- [x] Title screen with Continue
- [x] Tests: economy, upgrade effects, save and load round trip

## Milestone 3: Vertical slice (4 weeks)

- [x] Final art and audio for days 1 to 3 (smooth vector style)
- [x] Rain weather
- [x] First 5 letters
- [x] Settings screen (volume, haptics, language)
- [ ] First outside playtest with 5 to 10 players

## Milestone 4: Content, alpha (6 weeks)

- [x] All 5 ship types
- [x] Fog and storm weather
- [x] All 8 upgrades and repairs
- [x] 6 random events
- [ ] 30 letters (English)
- [x] Island growth stages and the cat
- [ ] Game playable from day 1 to day 40
- [x] Varied ship routes: 13 nights (2-3 per day range), each played mirrored half the time;
  no timing shuffle (SPEC wording agreed: "hand-written routes … may be played mirrored")

## Milestone 5: Polish and beta (5 weeks)

- [ ] Remove French translation, use only english
- [ ] Accessibility options
- [ ] Icon buttons: symbols instead of words on the buttons (smooth vector icons, still with a tr() label for screen readers and where an icon alone is unclear), add back button
- [ ] Pause button on the night (SPEC: "pause" in the night HUD; none exists yet), opening a
  pause menu with resume and settings (whether it can also leave the night is still to decide)
- [ ] Performance: 60 fps on a low-end phone
- [ ] Tablets: own framing for the perspective night, or wider routes (on 3:4 the view reaches
  past where routes start, and very wide screens run past the sea and sky)
- [ ] In-app purchase: free trial + unlock + restore
- [ ] Store pages, privacy policy, ratings
- [ ] Google Play closed test and TestFlight beta

## Milestone 6: Release candidate (2 weeks)

- [ ] Bug fixes only
- [ ] Store review submitted
- [ ] Launch posts ready

## Phase 2: PC and web

- [ ] iOS test build (needs a Mac with Xcode; moved from Milestone 3)
- [ ] Mouse and keyboard controls
- [ ] Steam build
- [ ] Free web demo on itch.io
