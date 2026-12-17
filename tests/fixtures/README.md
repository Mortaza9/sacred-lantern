# Test fixtures

Frozen inputs for the logic tests, copied from `data/` on 2026-12-14.

| File | Copy of |
| --- | --- |
| `balance.tres` | `data/balance.tres` |
| `fishing_boat.tres` | `data/ships/fishing_boat.tres` |
| `cargo_ship.tres` | `data/ships/cargo_ship.tres` |
| `night_hazards.tres` | A hand-made night for `test_hazard_generator.gd`: three routes (two fishing boats, one cargo ship, copied from `data/nights/`) read only these fixture ships. Islands 2 to 4, `fallback_seed` 1 (checked) |

`balance.tres` gained the Milestone 2 economy fields (`oil_ration_per_day` 50, `starting_coins` 0,
`oil_buy_step_units` 10) on 2026-12-15, for `test_economy.gd` and the day screens.

Logic tests read these instead of `data/`, so tuning the game never changes their results.
Do not tune these files, and do not update them to follow `data/`: they do not need to match
`data/` or `docs/SPEC.md`. Change a value here only when a test needs a different input,
and fix the tests that read it in the same change.

Three kinds of tests read `data/` on purpose:

- `test_spec_values.gd` checks the numbers `docs/SPEC.md` states.
- Content tests (`test_night_schedules.gd`, `test_night_players.gd`, `test_ship_meshes.gd`)
  check the shipped nights and ships against the spec's design rules.
- Invariant tests (`test_sea_projection.gd`) check something that must hold for any values.

A tuning pass that breaks one of these has changed a spec number or broken a design rule.
