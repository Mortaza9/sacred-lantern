# Roadmap

Each milestone ends with a playable build on a real phone. Tick boxes as tasks are done.
Run a milestone with `/milestone <number>` in Claude Code.

## Milestone 1: Prototype, night shift (3 weeks)

- [ ] Night scene: dark sea background, lighthouse, placeholder shapes
- [ ] Beam: aims toward the touch point with easing; cone `Area2D` + `PointLight2D`
- [ ] Ships follow `Path2D` routes and leave the screen
- [ ] Rocks as danger zones; danger meter per ship (rise and fall rules from SPEC)
- [ ] Wreck and safe-pass outcomes with coin rewards
- [ ] Oil gauge; lamp on/off tap; lamp turns off when oil runs out
- [ ] 90-second night timer and a simple results card
- [ ] `data/balance.tres` holds every number used above
- [ ] Tests: danger meter, oil use, reward bonus
- [ ] Exported Android debug build runs on a real phone

**Gate:** 5 people play it. Is aiming the beam fun? If not, rework before going on.

## Milestone 2: Core loop (4 weeks)

- [ ] Day hub scene with Shop, Repairs, Mailbox buttons and "Light the lamp"
- [ ] Shop: buy oil and the first 3 upgrades
- [ ] Upgrades change beam values through `GameState`
- [ ] Day counter and difficulty curve from SPEC (ships per night, ship types)
- [ ] SaveManager: save on phase change and app pause; load on start; temp file + rename
- [ ] Title screen with Continue
- [ ] Tests: economy, upgrade effects, save and load round trip

## Milestone 3: Vertical slice (4 weeks)

- [ ] Final art and audio for days 1 to 3 (smooth vector style)
- [ ] Rain weather
- [ ] First 5 letters
- [ ] Settings screen (volume, haptics, language)
- [ ] iOS test build
- [ ] First outside playtest with 5 to 10 players

## Milestone 4: Content, alpha (6 weeks)

- [ ] All 5 ship types
- [ ] Fog and storm weather
- [ ] All 8 upgrades and repairs
- [ ] 6 random events
- [ ] 30 letters (English)
- [ ] Island growth stages and the cat
- [ ] Game playable from day 1 to day 40

## Milestone 5: Polish and beta (5 weeks)

- [ ] French translation
- [ ] Accessibility options
- [ ] Performance: 60 fps on a low-end phone
- [ ] In-app purchase: free trial + unlock + restore
- [ ] Store pages, privacy policy, ratings
- [ ] Google Play closed test and TestFlight beta

## Milestone 6: Release candidate (2 weeks)

- [ ] Bug fixes only
- [ ] Store review submitted
- [ ] Launch posts ready

## Phase 2: PC and web

- [ ] Mouse and keyboard controls
- [ ] Steam build
- [ ] Free web demo on itch.io
