# Review — s224-roles-say-who-does-what

[Story](../stories.md) · [Plan](../plans/s224-roles-say-who-does-what.md) · [Verification](../verif/s224-roles-say-who-does-what.md)

Method version: 0.13.0
Recorded: 2026-11-28T22:35:46+01:00

Diff reviewed: `git diff main...story/s224-roles-say-who-does-what`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 17cc9fe98a35987cee8ed4806db14da6feeeabdc

## When blocked
- Failure cause: none
- Missing: none
- Required adaptation: none
- Next action: none

## Ownership
Diff listed with `git diff --name-only main...story/s224-roles-say-who-does-what`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path is inside `Owns`. The 4 method files and the 2 oracle files each match a file entry exactly. `docs/plans/s224-…md` and `docs/verif/s224-…md` are the story's own pipeline evidence.
- [x] No path is outside `Owns`.
- [x] No path is inside another running story's `Owns`.
- [x] The story has an `Owns` line (docs/stories.md:3637).

## Evidence reused
- [x] `po-gate verif-current s224-roles-say-who-does-what` exited 0, so I reused the record. The unit suite `bash tests/run.sh` exited 0 (run of 2026-11-28T21:33:42Z). The project has no type check (`Typecheck: —`). I read the record's "Not proven here": `implementer_probe_rule` is judged by reading below, and `bin/po-lint method` was run by hand. I reran `bash bin/po-lint method` here: no breach in 25 files.
- [x] `po-gate qa-current` is not required: `QA stage: —`, so the story does not go to QA.

## Plan
- [x] Tasks 1 to 4 are present and match the planner's drafts word for word. Task 5 (lint and focused tests) is covered by the record and by my lint rerun. Nothing in the diff is outside the plan.
- [x] Each run interdict, checked one by one:
  - `method/hooks/po-bounds.sh`: empty diff.
  - `po/`: empty diff.
  - `method/agents/designer.md`, `method/agents/planner.md`, `method/commands/po-drive.md`: empty diff.
  - `method/word-budget`: empty diff.
  - `.claude/` and `.polype/`: empty diff.
  - Oracle sums: intact (`oracle-intact` exited 0), and `## Oracle changes` of the record is empty.

## References
- [x] Every reference checks out:
  - The `Write` tool is used nowhere in po-review, which records only through `po record review`.
  - po-bounds really refuses `git commit` outside a story branch ("git $verb outside a story/<id> branch", method/hooks/po-bounds.sh:803-805), so the new implementer sentence at method/agents/implementer.md:55 is accurate.
  - The planner reads po-plan.md (planner.md:35) and the designer reads po-design.md (designer.md:28).
  - The driver dispatches the planner on `plan-validated refuses` under `autonomous` (po/src/next/lane.rs:103).
- [x] No value only looks right: the two phrases removed from po-review and po-design are not pinned by any test, and grep finds no stale reference to them in method/.

## Rules
- [x] `AGENTS.md` and `AGENTS.local.md` conventions are respected: word ceilings hold (lint is clean), and every phrase pinned by an existing test is still there.
- [x] No accepted ADR is contradicted. The new po-design stop keeps Law 1's order: research, then design, then plan.

## Tests
- Oracle: `po-gate oracle-intact s224-roles-say-who-does-what` → exit 0
- [x] Floor: `po-gate floor-guard s224-roles-say-who-does-what main` exited 0, so nothing was lowered.
- [x] The assertions pin the criteria, and none of the six empty test shapes appears. The tests read the frontmatter and the section structure of the real method files.
- [x] 4 oracle tests, within the `Test budget` of 25. The s198 oracle (tests/delegating-commands-are-briefs.oracle.test.sh:21) was changed because this story changes the clause it pins; the plan says so and the sum is recorded.
- [x] Bite: `  - Write` put back into method/commands/po-review.md → 2 failing tests (`review_has_no_write`, `commands_still_lint`) → undone.
- [x] Bite: the `docs/plans/<id>.md … → stop` sentence removed from method/commands/po-design.md → 1 failing test (`design_after_plan_redoes_the_plan`) → undone. After both, `git checkout --` and `git diff --exit-code` were clean.
- [x] No test became useless.

## Neighbours
- [x] I read the callers of the changed files: designer.md, planner.md, po-drive.md, po-lint's gate-section rule (bin/po-lint:194, which now also scans the new `## Checks` of po-design; lint is clean) and lane.rs. Nothing breaks. Two loose ends are listed below.

## Lenses
Lenses run: none. The diff is prose plus bash tests, and no lens trigger appears in it.
- [x] There are no lens findings to grade.

## Findings
- minor — method/commands/po-design.md:17 — The new stop (a plan already on disk ends `/po-design`) leaves two neighbours out of step. Both are outside this story's `Owns` and under its run interdicts.
  - First, `method/agents/designer.md:19` still lists `docs/plans/<id>.md` as an expected uncommitted file for the designer, which can no longer happen in practice.
  - Second, the route in `po/src/next/lane.rs:89-95` still answers `design` for a screen story that has a plan but no design, so that lane now reaches a designer who always stops, and only a human can move it on.
  - The plan names the driver route as a follow-up for the lead. Check that both items are filed in `Issue tracker`.

## Not verified
- `implementer_probe_rule` has no test because it speaks to a model. I judged it by reading only: the sentence is present and accurate at method/agents/implementer.md:55. Whether an implementer actually follows it can only be seen in a real run, or in a `po-eval` control arm (#208).
- I did not rerun the full unit suite. I relied on the `po-run` row of the record, whose code matches the reviewed tree (`verif-current` passed).
- I did not run the subagent flows themselves (a planner dispatched on `plan-validated refuses` now skipping to Approval, a designer stopping on an existing plan). A person should watch the next real screen story, or a re-plan under `autonomous`, to confirm that each role reads its lines outside `## By hand`.

Max severity: minor
Ship allowed: yes
