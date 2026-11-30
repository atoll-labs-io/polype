# Review — s229-ship-runs-as-one-command

[Story](../stories.md) · [Plan](../plans/s229-ship-runs-as-one-command.md) · [Verification](../verif/s229-ship-runs-as-one-command.md)

Method version: 0.13.4
Recorded: 2026-11-30T14:37:38+01:00

Diff reviewed: `git diff main...story/s229-ship-runs-as-one-command`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 48819ebbaee9ba005fffa1cf721b28c15b7ae46c

## When blocked
- Failure cause: not blocked
- Missing: nothing
- Required adaptation: none
- Next action: /po-ship s229-ship-runs-as-one-command

## Ownership
Diff listed with `git diff --name-only main...story/s229-ship-runs-as-one-command`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path inside `Owns`: `po/`, `bin/polype`, `method/commands/po-ship.md`, `docs/interface-agent.md`, `tests/journey/journey.sh`, both `tests/ship-runs-as-one-command.*` files; research, plan and verif are the story's own evidence; ADR-0147 is added (status `A`) and named by the plan. One path, `docs/tokens/s229-ship-runs-as-one-command.md`, is outside `Owns`: see the minor finding.
- [x] Outside `Owns` → major: none by the implementer
- [x] Inside another running story's `Owns` → critical: none (`git worktree list` shows only `main` and this lane)
- [x] No `Owns` line on this story → not the case

## Evidence reused
- [x] `po-gate verif-current s229-ship-runs-as-one-command` → exit 0, record reused: `Verification mode: record`, `bash tests/run.sh` exit 0 on tree a24e707… whose code outside `docs/` equals `Tree:` 699fa11…. `Typecheck: —`: the project has none. "Not proven here" read: `step-unreadable` untested, no real forge, clippy run by hand.
- [x] `po-gate qa-current` → not required: `QA stage: —`, the story does not go to QA

## Plan
- [x] Each task present; nothing outside the plan. Tasks 1–7 found in the diff: `chain.rs` follows the order (a)–(f), the refusals, the reply and the exit codes of task 1; dispatch on `land::is_id` placed after the named sub-steps; `file.rs` changes visibility only; version 0.13.9 in the three places; `po-ship.md` at 995 words (ceiling 998); the `ship <id>` row of `docs/interface-agent.md` read against `chain.rs` and found to match; `journey_ship` calls the chain.
- [x] Each run interdict checked, named one by one: `land.rs`, `push.rs`, `clean.rs`, `forge.rs`, `git.rs` — empty diff; `file.rs` — `pub(super)` only; `chain.rs` holds no `git::run`, no `push::gh`, one `Command::new(&self.exe)`; `po-setup.md`, `docs/harnais.md`, `method/word-budget`, `po-drive.md`, `tests/fixtures/driver-cases/` — empty diff; oracle sum intact; no real forge touched.

## References
- [x] Every import, call, API and configuration key confirmed: `push::json` (`push.rs:215`), `push::ls_remote` (`push.rs:166`), `land::setting` (`land.rs:208`), `land::is_id` (`land.rs:81`), `file::parse_review` (`file.rs:213`), `output::{OK, REFUSED, UNREADABLE, reply, error}` (`output.rs:5-7`, `:31`, `:36`); reply fields `landed`, `already_landed`, `sha` of `land` (`land.rs:52-57`), `stale-landing` of `push` (`push.rs:555`), `not-landed` of `file` (`file.rs:556`).
- [x] No value that only looks right: `FILING_UNAVAILABLE` matches the three refusals `po-ship.md` lets through to cleanup; exit 1 for a stop whose sub-step exited 0 (`merging`, `no-pull-request`, `remote-kept`) is the plan's rule.

## Rules
- [x] `AGENTS.md` conventions respected: code and method in English, interface doc in French, version raised (ADR-0122), no prose rule added to `po-ship.md` without words removed (995 under 998).
- [x] No accepted ADR contradicted: ADR-0147 is `accepted` with the owner's decision d-0072 and records how it revisits ADR-0130's ranking; ADR-0130 stays accepted as the sub-steps remain.

## Tests
- Oracle: `po-gate oracle-intact s229-ship-runs-as-one-command` → exit 0
- [x] Floor: `po-gate floor-guard s229-ship-runs-as-one-command main` → 0, nothing lowered. `po-gate oracle-intact` → 0, oracle intact.
- [x] Assertions pin the acceptance criteria; none of the six empty test shapes: tests run the real binary against a real repository and a bare `origin`, only `gh` doubled (stated in the plan's test strategy); each stop is checked to be the sub-step's own `error` and exit code.
- [x] Within `Test budget`: 6 tests of 25.
- [x] Bite 1: `push_step` falls back to `land` on any `push` refusal instead of `stale-landing` alone (`chain.rs:249`) → 0 failing tests in the two story files → undone, `git diff --exit-code` clean. Finding below.
- [x] Bite 2: every `file --file` refusal stops the call, `FILING_UNAVAILABLE` ignored (`chain.rs:223`) → 1 failing test (`local_lands_and_waits`) → undone, `git diff --exit-code` clean, binary rebuilt from the committed code.
- [x] Tests the story made useless: none; journey tests keep passing through the chain per the record.

## Neighbours
- [x] Callers of the changed code read; nothing broken: no other method file calls a `po ship` sub-step; `po ship` alone and `po ship land` alone still reach the old `usage` path; `journey_ship` is the only test caller besides the story's own files.

## Lenses
Lenses run: dependencies — `po/Cargo.lock` and `po/Cargo.toml` changed (only the `po` package's own version moves; no dependency entry added, removed or bumped, nothing to judge)
- [x] Each lens finding graded and listed under Findings: none from the lens

## Findings
- major — po/src/ship/chain.rs:249 — The fallback from a resumed `push` to `land` on `stale-landing` alone, which the plan names as pivot 3 ("never on another refusal"), is tested by nothing: widening it to every `push` refusal fails no test of the story. A later change could rebuild and re-run the checks after `pull-request-closed`, `checks-failed` or `push-refused` on a resume without any test noticing. A test that leaves a commit on `origin` and makes the resumed `push` refuse with something other than `stale-landing` (e.g. a closed pull request) and asserts that no `land` step follows would hold it.
- minor — po/src/ship/chain.rs:286 — The `usage` refusal for a not-landed story under `pr` without `--body-file` is printed after the `file` landing-proof child has run, while task 1 says "A printing helper may only run before the first child"; the one object printed is right, but the `steps` of that run are dropped. Harmless today (`file` without `--file` writes nothing); the plan's own order (c) contradicts its rule, so the wording of the plan or the interface row should say this refusal comes after the landing proof.
- minor — docs/tokens/s229-ship-runs-as-one-command.md:1 — The path lies outside `Owns` and outside the story-evidence list of the `review-antihallu` skill, yet `method/AGENTS.md` (Law 4) names `docs/tokens/<id>.md` as a story's legitimate pipeline file written by `po record tokens` (s227). A gap in the evidence list, not a breach by the implementer; the code stays as it is.

## Not verified
- No run against a real forge: `gh` is a double everywhere; a person should ship one real story under `Merge mode: pr` with this call and watch the pull request, the checks wait and the merge.
- The `step-unreadable` stop (a child that cannot start or prints other than one JSON object) is exercised by no test and was only read.
- The background run of the call from `/po-ship` (Step 2) and the model's reading of `state`/`stop`, of which findings to `--hold`, and of what goes into the description speak to a model: judged by reading only, never run.
- The resume path when `git ls-remote origin` fails (network down): read only — the call falls through to `land`, and `push` then reports the git failure itself.
- The full suite was not rerun here; the record's run was reused. `cargo clippy` was not run by this review.

Max severity: major
Ship allowed: yes
