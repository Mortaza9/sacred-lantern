# Test fixtures

Frozen inputs for the logic tests, copied from `data/` on 2026-12-14.

| File | Copy of |
| --- | --- |
| `balance.tres` | `data/balance.tres` |
| `fishing_boat.tres` | `data/ships/fishing_boat.tres` |
| `cargo_ship.tres` | `data/ships/cargo_ship.tres` |
| `night_hazards.tres` | A hand-made night for `test_hazard_generator.gd`: three routes (two fishing boats, one cargo ship, copied from `data/nights/`) read only these fixture ships. Islands 2 to 4, `fallback_seed` 1 (checked) |
| `weather_clear.tres` | A hand-made clear weather (the fallback, chance 0.5, no look or icon) for `test_weather.gd` and `test_mailbox.gd` |
| `weather_rain.tres` | A hand-made rain weather (first and guaranteed day 4, chance 0.25, beam range x0.9, no look or icon) for the same tests and `test_hazard_generator.gd`. Not a copy of `data/weather/rain.tres` |
| `weather_fog.tres` | A hand-made fog weather (first day 11, guaranteed day 12, chance 0.15, beam range x0.7, hides hazards, no look or icon) for `test_weather.gd` and `test_night_view.gd`. Added 2026-12-31. Not a copy of `data/weather/fog.tres` |

`balance.tres` gained the Milestone 2 economy fields (`oil_ration_per_day` 50, `starting_coins` 0,
`oil_buy_step_units` 10) on 2026-12-15, for `test_economy.gd` and the day screens.

Logic tests read these instead of `data/`, so tuning the game never changes their results.
Do not tune these files, and do not update them to follow `data/`: they do not need to match
`data/` or `docs/SPEC.md`. Change a value here only when a test needs a different input,
and fix the tests that read it in the same change.

Three kinds of tests read `data/` on purpose:

- `test_spec_values.gd` checks the numbers `docs/SPEC.md` states.
- Content tests (`test_night_schedules.gd`, `test_night_players.gd`, `test_ship_meshes.gd`,
  `test_ship_content.gd`, `test_letter_content.gd`, `test_weather_content.gd`,
  `test_repair_content.gd`, `test_ghost_content.gd`, `test_event_content.gd`, `test_island_content.gd`,
  `test_long_game.gd`) check the shipped nights, ships,
  letters, weather, repairable parts, events, island stages and decorations against the spec's design rules.
  `test_economy_curve.gd` models days 1 to 60 of a good keeper on the shipped content and checks
  the spec's economy targets (night coins, the day the full set is affordable, days
  without a purchase). `test_long_game.gd` plays the real `GameState` from day 1 to day 40 on
  the shipped data with made-up night results (3 run seeds, saved to the test save file) and
  checks the night, weather, saving and loading, stock limits, cat, events, island, letters and
  that every text key of the shipped content is translated.
- Invariant tests (`test_sea_projection.gd`) check something that must hold for any values.

A tuning pass that breaks one of these has changed a spec number or broken a design rule.

Upgrade fixtures (added 2026-12-31, hand-made, for `test_economy.gd`, `test_upgrades.gd`,
`test_shop.gd` and `test_game_state.gd`; not copies of `data/upgrades/`):

| File | What it is |
| --- | --- |
| `upgrade_tank.tres` | A coin-only tank upgrade: 3 levels, +15 tank, costs 100, 250, 500 |
| `upgrade_wick.tres` | A coin-only wick upgrade: 2 levels, -0.2 oil use per level, costs 150, 400 |
| `upgrade_driftwood.tres` | A 2-level upgrade: level 1 costs 300 coins + 10 driftwood, level 2 costs 600 coins and no driftwood |

Ship-rule fixtures (added 2026-12-31, hand-made from the `docs/SPEC.md` ship table, for the
smuggler, visitor and rock-immunity tests; not copies of `data/ships/`). Speeds and sizes follow
the fishing boat and cargo ship's scale: slow 35-40, medium 55, fast 80 px/s; small 70, medium
110, large 150 px long. Each uses the shipped look of its own type (`data/ships/looks/`),
as the fishing boat and cargo ship copies do; looks change nothing in the rules.

| File | What it is |
| --- | --- |
| `ferry.tres` | Medium speed (55), medium size (110 x 40), reward 15, base danger rate, from day 11 |
| `smuggler.tres` | Fast (80), small (70 x 26), reward 25, `lit_reward` -10, flees when lit, no safe bonus, does not fear rocks (`danger_rate_multiplier` 0), from day 14 |
| `ghost_ship.tres` | Medium speed and size like the ferry, reward 0, a visitor, hidden in the dark, does not fear rocks, from day 21; leaves the `ghost_lantern` decoration when sighted (added 2027-01-01) |

`balance.tres` gained the ship-rule fields (`flee_after_lit_s` 0.3, `flee_speed_ratio` 1.6,
`visitor_sighted_after_lit_s` 1.0) on 2026-12-31.

`balance.tres` gained `ship_sway_shelter_px` 80 (how far beyond its danger reach a ship sways
fully on a stormy night) on 2026-12-31. `weather_storm.tres` (added the same day, hand-made, not
a copy of `data/weather/storm.tres`): first day 21, guaranteed day 22, chance 0.10, beam range
x1.0, sway 40 px every 6 s, 1-2 damaged parts, 8-12 driftwood, no look or icon, for
`test_weather.gd`, `test_ships.gd` and `test_ship_rules.gd`.

`weather_fog_ghost.tres` (added 2027-01-01, hand-made, not a copy of `data/weather/fog.tres`):
`weather_fog.tres` with a visitor, the `ghost_ship.tres` fixture on a straight far route
(x -330 to 1410 at y 450, 12 s after the first ship), coming on 1 in 10 nights from day 21, for
`test_weather.gd` and `test_ghost_visits.gd`.

Repair fixtures (added 2026-12-31, for `test_repairs.gd`, `test_repairs_screen.gd`,
`test_game_state.gd`, `test_save_manager.gd` and `test_day_hub.gd`; copies of `data/repairs/`
as first shipped):

| File | What it is |
| --- | --- |
| `repair_lens.tres` | The lens: `beam_range_ratio` -15% while damaged, fixed for 30 coins + 4 driftwood |
| `repair_gears.tres` | The gears: `beam_rotation_deg_s` -15% while damaged, fixed for 30 coins + 4 driftwood |

`balance.tres` gained `driftwood_per_wreck` 3 and lost `lens_damage_range_penalty` (now the
lens part's `penalty_ratio`) on 2026-12-31.

`balance.tres` gained the event fields (`event_first_day` 3, `event_chance_per_day` 0.3,
`follow_lane_apart_px` 200) on 2027-01-01. Event tests (`test_events.gd`,
`test_game_state_events.gd`, `test_shop.gd`, `test_day_hub.gd`) make their events in code.
