---
description: Works through one roadmap milestone end to end - plan, build, test, review - using the project subagents. Run it as /milestone 1, /milestone 2, and so on.
argument-hint: "[milestone-number]"
disable-model-invocation: true
---

# Work on milestone $ARGUMENTS

1. Read `docs/ROADMAP.md` and find "Milestone $ARGUMENTS". List its unticked items.
   If it does not exist or is all ticked, say so and stop.
   If the milestone before it ends with a **Gate** that `docs/PLAYTESTS.md` does not record as
   passed, say so and ask whether to go on: the spec makes the next milestone wait for the gate.
2. Ask the **godot-architect** subagent for a plan covering the unticked items that need code.
   Show the plan to the user in a short summary and WAIT for their go-ahead or changes.
3. Work through the plan one step at a time with the **gameplay-programmer** subagent.
   It starts without this conversation: give it the approved plan, the step number and
   anything the user decided. After each step:
   - run `/run-checks`;
   - for a change you can see, run `/snapshot` and look at the frame;
   - tell the user in one or two lines what to try in the game to see the step working.
4. When logic is added (danger, oil, economy, saving), ask the **test-writer** subagent
   for tests and make them pass.
5. When all steps are done, ask the **code-reviewer** subagent to review the full change
   (`git diff HEAD`, new files, and `git diff main...HEAD` on a milestone branch).
   Fix every important finding.
6. Tick the finished items in `docs/ROADMAP.md`. Items that need a person - a real phone,
   testers, a store - are ticked only when the user confirms them: ask instead of ticking.
7. Finish with: what was built, how to try it on a phone (`/export-build android debug`, then
   `/device-test`), what is left in the milestone, and a suggested commit message.
   Do not commit unless the user asks.
8. When every item is ticked and the milestone has a **Gate**, say what the gate needs (see
   `docs/SPEC.md`) and offer to prepare `docs/PLAYTESTS.md` for it.

Stop and ask the user whenever the spec is unclear or a choice would change how the game plays.
