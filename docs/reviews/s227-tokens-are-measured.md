# Review — s227-tokens-are-measured

[Story](../stories.md) · [Plan](../plans/s227-tokens-are-measured.md) · [Verification](../verif/s227-tokens-are-measured.md)

Method version: 0.13.4
Recorded: 2026-11-29T18:30:45+01:00

Diff reviewed: `git diff main...story/s227-tokens-are-measured`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 62bd026f2238fa1c6fba4f9f10121d06b31498b0

## When blocked
- Failure cause: none
- Missing: none
- Required adaptation: none
- Next action: none

## Ownership
Diff listed with `git diff --name-only main...story/s227-tokens-are-measured`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path inside `Owns`. `po/**`, `bin/polype`, `method/AGENTS.md`, `method/agents/{planner,designer,implementer}.md`, `method/commands/{po-drive,po-qa}.md`, `docs/interface-agent.md`, `tests/journey/journey.sh`, `tests/trust-signals.oracle.test.sh` and `tests/tokens-are-measured{,.oracle}.test.sh` are all listed. ADR-0145 is added (status `A`) under `docs/decisions/`, which is in `Owns`, and the plan names it. The research, plan and verif files are the story's own pipeline evidence.
- [ ] Outside `Owns` → major: none
- [ ] Inside another running story's `Owns` → critical: none. `git worktree list` shows only the root and this lane.
- [ ] No `Owns` line on this story: not the case

## Evidence reused
- [x] `po-gate verif-current s227-tokens-are-measured` → exit 0. I reused the record: `Verification mode: record`, status complete, the `Unit suite` (`bash tests/run.sh`) row exited 0. The project has no `Typecheck`, `E2E` or `Build` command (`—`), and I substituted none. I read the record's "Not proven here". I ran `bin/po-lint` (exit 0) and `bin/po-version-check` ("po at 0.13.7, consistent with origin/main") myself.
- [x] `po-gate qa-current`: not required, because `QA stage: —` sends no story to QA.

## Plan
- [x] Each task present; nothing outside the plan. The comparison is against the plan in the worktree, whose task 6 was rewritten after the implementer's commit (see Findings).
  - Tasks 1–3: `po record tokens`, `commit_docs` and `trust.tokens` match the plan.
  - Task 4: only the two s170 pins change.
  - Task 5: the four expected-uncommitted lists name `docs/tokens/<id>.md`.
  - Task 6: the sentence is in `po-drive.md` `### Dispatching` and the clause in `/po-qa` `## By hand`.
  - Task 7: the contract rows match the code. That covers the refusal codes, the fact that nothing is committed, and the `ship land` path list.
  - Task 8: the journey records every stage, and the two story tests are present. The version is 0.13.7 in all three places.
- [x] Each run interdict checked, one by one:
  - These paths have an empty diff: `.claude/`, `.polype/`, root `AGENTS.md`, `method/hooks/`, `method/templates/`, `method/word-budget`, `method/agents/qa.md`, `method/agents/reviewer.md`, `method/commands/po-ship.md`.
  - In `po/src/ship/`, only the path list and doc comment of `commit_docs` in `land.rs` change.
  - `grep ship::git po/src/record/` prints nothing.
  - `cost_usd` is still `None`, `contract` is unchanged, and `trust.tokens` is the only new field.
  - `po/Cargo.toml` changes only its version.
  - `tests/trust-signals.oracle.test.sh` changes only its two pins.
  - The oracle is untouched.
  - No test looks for a phrase of `method/`.

## References
- [x] Every import, call, API and configuration key confirmed:
  - `refuse`, `worktree`, `write_atomic` and `USAGE` in `po/src/record/mod.rs:64,71,104,321`, reachable from the child module.
  - `crate::clock::local_now` in `po/src/clock.rs:3`.
  - `output::UNREADABLE`/`OK` and `landed::read_blobs` via the folder list in `po/src/trust/mod.rs:74`.
  - `STAGES` is `pub(crate)` in a `pub(crate)` module.
  - `ship clean`'s `dirty-worktree` check is at `po/src/ship/clean.rs:206-224`.
- [x] No value that only looks right:
  - Counts must be ASCII digits and above 0 on write.
  - On read, a row with an unknown stage or a non-digit count is skipped.
  - An overflow in a count or a sum gives `null`, as the plan and the contract say.
  - The header row is skipped because `Tokens` is not digits.

## Rules
- [x] `AGENTS.md` conventions respected. The word ceilings hold (`po-lint` exit 0). The removed `po-drive` sentences restate rules that the opening paragraph of `### Dispatching` already gives ("every subagent of a stage is started before any of them is waited on", "counting messages proves nothing"), so no rule is dropped.
- [x] No accepted ADR contradicted. ADR-0145 option B is implemented. ADR-0120 holds: no command's permissions change.

## Tests
- Oracle: `po-gate oracle-intact s227-tokens-are-measured` → exit 0
- [x] Oracle: `po-gate oracle-intact s227-tokens-are-measured` → 0, the oracle is intact.
- [x] Floor: `po-gate floor-guard s227-tokens-are-measured main` → 0, nothing lowered.
- [x] Assertions pin the acceptance criteria; none of the six empty test shapes:
  - The tests go through the real `po` binary and real git in throwaway repositories, with no mock of `po`.
  - `test_state_sums_tokens` pins the exact object.
  - The journey test checks that the second review row reaches `main` and that `ship clean` succeeds.
- [x] Within `Test budget`: 5 new tests plus 2 edited ones, against a budget of 25.
- [x] Bite 1: removed `docs/tokens/{id}.md` from the paths of `commit_docs` (`po/src/ship/land.rs:434`). 1 test failed (`test_journey_lands_with_its_tokens`, stopped by `dirty-worktree: … M docs/tokens/s01-greeting.md`). Undone; `git diff --exit-code` was clean.
- [x] Bite 2: removed the `STAGES.contains(&stage)` filter in `signals::tokens` (`po/src/trust/signals.rs:157`). 1 test failed (`test_unreadable_token_rows_are_skipped`, got `{"plan":700,"ship":10}`); the 3 oracle tests still passed, as expected. Undone; `git diff --exit-code` was clean. I then rebuilt `po` from the restored sources, and both story tests passed.
- [x] Tests the story made useless: none.

## Neighbours
- [x] Callers of the changed code read; nothing broken:
  - Every other dirty-tree check leaves `docs/tokens/` alone or now lists it: `qa.md:29,43-49` looks only outside `docs/` and against a baseline, `po-gate.sh:224` looks only at `docs/qa/<id>/`, `root_clean` reads the root, and `lanes.rs` has no dirty check.
  - `/po-qa`'s evidence commit names `docs/qa/<id>/` only.
  - The implementer's `git add -A` and the fix run take pending rows, and `commit_docs` takes the rows written after them.
  - The other journey suites go through the new `journey_record_tokens` and stayed green in the recorded full suite.

## Lenses
Lenses run: dependencies, triggered by `po/Cargo.lock` and `po/Cargo.toml`. Only the `po` package's own version moves: no dependency entry is added, removed or bumped, so there is nothing to grade.
- [x] Each lens finding graded and listed under Findings (none)

## Findings
- minor — docs/plans/s227-tokens-are-measured.md:52 — The plan was changed after the implementer's commit and is still uncommitted in the worktree. In the validated, committed plan, task 6 also asked for a clause in `po-execute.md` and `po-review.md`. The implementer left those out and the task unchecked, and the lead then rewrote task 6 to drop them.
  - The stated reason holds: `/po-execute` may run only `po next`, and `/po-review` only `po record review`, `po next` and `findings-shape` (their `allowed-tools`).
  - `## Files touched` (line 75) still lists `method/commands/po-execute.md` and `method/commands/po-review.md`.
  - At ship, `commit_docs` commits only `docs/reviews`, `docs/verif` and `docs/tokens`, so this uncommitted plan change would make `po ship clean` refuse `dirty-worktree` for this lane, as bite 1 showed for a stray docs file. It has to land on `story/<id>` before ship, or be dropped.
- minor — method/commands/po-drive.md:68 — Only `/po-drive` and `/po-qa` record tokens. An `/po-execute` or `/po-review` run by hand does get a subagent total, but leaves no row, and `trust.tokens` then under-counts with nothing to show it. ADR-0145's Neutral consequence (line 30) accepts that gap only for `/po-plan` and `/po-design`, which really have no subagent total. The lead extended it to execute and review without the ADR or the contract saying so. Either give those two commands a narrow `po record tokens` permission, or state the gap in `docs/interface-agent.md`'s `tokens` row. This is an issue to file, not a fix for this story.

## Not verified
- The method prose of tasks 5–6 (the expected-uncommitted lists, the `po-drive` recording sentence, the `/po-qa` clause) speaks to a model. I judged it by reading only. Whether a real lead records the harness total at the right moment, before `/po-ship` in particular, needs a real drive or a `po-eval` control arm (#208).
- That the Agent tool reports a subagent's total tokens to the lead comes only from the story note and the research. No test or capture shows it. A person should run one real `/po-drive` wave and check that the rows match the harness figures.
- The journey records a flat 1000 per stage. Real counts, and a lead that forgets a row or records one twice, were not exercised.
- `po record tokens` was not run against a read-only or unreadable `docs/tokens/` (the `unwritable` refusal). I checked that path only by reading `tokens.rs`.
- No type check, end-to-end or build command exists in this project (`—`), so none was run.

Max severity: minor
Ship allowed: yes
