# Review — s223-ship-puts-issues-on-the-board

[Story](../stories.md) · [Plan](../plans/s223-ship-puts-issues-on-the-board.md) · [Verification](../verif/s223-ship-puts-issues-on-the-board.md)

Method version: 0.13.0
Recorded: 2026-11-28T21:35:54+01:00

Diff reviewed: `git diff main...story/s223-ship-puts-issues-on-the-board`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 6e78bd3b544e3805a0a5dd4f107bdb831f493297

## When blocked
- Failure cause: none, the review completed
- Missing: none
- Required adaptation: none
- Next action: /po-ship s223-ship-puts-issues-on-the-board

## Ownership
I listed the diff with `git diff --name-only main...story/s223-ship-puts-issues-on-the-board` and held each path against `Owns` (`po/`, `bin/polype`, `method/commands/po-ship.md`, `docs/interface-agent.md`, both `tests/ship-puts-issues-on-the-board*.test.sh`, `tests/journey/doubles/gh`).
- [x] Every path is inside `Owns`. `bin/polype`, `docs/interface-agent.md`, `method/commands/po-ship.md`, `po/Cargo.lock`, `po/Cargo.toml`, `po/src/ship/file.rs`, `tests/journey/doubles/gh` and the two test files are all covered. `tests/journey/doubles/gh` was added to `Owns` on main by e66e4f1. The research, plan and verif files are this story's own evidence.
- [x] Nothing is outside `Owns`.
- [x] Nothing is inside another running story's `Owns` that the exceptions do not cover. `docs/decisions/ADR-0143-une-issue-deposee-au-ship-va-sur-le-board-lie-au-depot.md` sits under `docs/decisions/`, which the running s220 lane owns (worktree `.worktrees/s220-po-dependencies-checked`, not merged). But the diff adds it (status `A`) and the plan names it, so it is in scope by construction. s220 writes a different file (ADR-0142, untracked in its worktree), so no edit can be lost at ship. ADR-0143 is `status: accepted` (owner decision d-0066).
- [x] This story has an `Owns` line.

## Evidence reused
- [x] `po-gate verif-current s223-ship-puts-issues-on-the-board` → exit 0. I reused the record: `bash tests/run.sh` exited 0 on the recorded code (794 s). The project has no type check (`Typecheck: —`); `cargo build --release --locked` runs inside the suite. Its "Not proven here" section says real GitHub was never exercised.
- [x] `po-gate qa-current`: not required. The story does not go to QA (`QA stage: —`).

## Plan
- [x] All six tasks are present, and nothing outside the plan was changed:
  - board step in `file.rs`, run before both returns;
  - journey double;
  - three tests of the story's own;
  - version raised to 0.13.4 in all three places;
  - contract rows `ship file`, `next` and `:105`;
  - `po-ship.md` finish, with the `git push origin --delete` aside removed to make room for the words added. `bin/po-lint` reports no breach.
- [x] Run interdicts, one by one:
  - `tests/ship-files-open-findings*.sh`: empty diff.
  - `method/word-budget`, `method/templates/agents-local.md`, `.claude/`, `.polype/`: empty diff.
  - `tests/journey/`: only `doubles/gh` changed.
  - The Taskwarrior branch keeps its behaviour. `on_board` is skipped there; `board: null` is added, as the plan and the contract state.
  - The new `gh` calls are `repo view` and `project item-add`, neither starting with `api`. No finding text goes into an argument: only the board number, the owner login and the issue URL.
  - Issues in `already_open` are not added to the board. The oracle's rerun check confirms it.

## References
- [x] Every call exists with the signature used: `push::gh`, `push::json`, `push::text` and `Gh::Ran` (`po/src/ship/push.rs:196-221`), `serde_json::Value` (imported at `file.rs:16`), and `unexpected` in the journey double (`tests/journey/doubles/gh:10`). I checked the contract text against the code it describes:
  - fetch of ADR-0141: `po/src/next/mod.rs:103-105,129-136`;
  - effective `merge-waiting`: `mod.rs:138-151` and `po/src/context/lanes.rs:376-398`;
  - `ask dependency cycle`: `po/src/next/lane.rs:59-63` and `mod.rs:197-219`.

  All three match the code.
- [x] Every value is pinned somewhere. The `Nodes`/`nodes` keys and the `resourcePath` shapes come from the research's real gh 2.105.0 answer, and lower-case `nodes` has its own test. The four reasons match the contract. The exit code and `state` are unchanged by any board failure: the oracle checks this for each of the four reasons.

## Rules
- [x] `AGENTS.md` conventions respected: method file in English, commit message in English, word ceiling held, version raised (ADR-0122).
- [x] No accepted ADR contradicted. The code implements option A of ADR-0143.

## Tests
- Oracle: `po-gate oracle-intact s223-ship-puts-issues-on-the-board` → exit 0
- [x] Floor: `po-gate floor-guard s223-ship-puts-issues-on-the-board main` → exit 0, nothing lowered. `po-gate oracle-intact` → exit 0, and `## Oracle changes` is empty.
- [x] The assertions pin the three acceptance criteria. Neither the fixtures nor the gh double answer for the code under test, and none of the six empty test shapes appears.
- [x] 6 tests, within `Test budget` 25.
- [x] Bite:
  - Closed boards counted as open (`Some(true) => open.push(node)`) → 2 failing tests (`filed_issue_lands_on_board`, `no_board_no_error`) → undone, `git diff --exit-code po/src/ship/file.rs` clean.
  - Every `item-add` treated as a success → 1 failing test (`no_board_no_error`) → undone, `git diff --exit-code` clean.
- [x] No test was made useless by the story.

## Neighbours
- [x] `Filed`, `Board`, `Reply` and `Tracker::board` are private to `file.rs`. The other gh doubles that file issues are the s195 oracles, whose fallback `exit 1` turns into `board-unreadable` without touching the state, and the journey double, which was updated. The full suite in the record is green.

## Lenses
Lenses run: dependencies — triggered by the path `po/Cargo.lock`. Only `po`'s own version entry moved; no dependency was added, removed or bumped, so nothing to grade.
- [x] Each lens finding graded and listed under Findings (none).

## Findings
- minor — po/src/ship/file.rs:664 — The board step that runs before the `file-failed` refusal (task 1: "before both returns") is never checked by any test. The s195 oracles go through it, since their double fails `repo view`, but they assert nothing about `board` or `on_board`. Deleting that call would leave every test green.

## Not verified
- Real GitHub was never exercised: neither `gh repo view github.com/<o>/<r> --json projectsV2` against a live repository in this run, nor `gh project item-add ... --format json` against a real board with and without the `project` scope. Only gh doubles were used. To cover it, a person ships one story on a repository with a single linked open board, then checks that the issue appears on the board and that the reply reads `board.reason: null`. They then repeat it with a token lacking `read:project` and expect `board-unreadable`.
- The real gh's JSON shape on versions other than 2.105.0, and whether its `--format json` output for `item-add` stays parseable. Not needed by the code, which only reads the exit status.
- The `po-ship.md` finish wording ("`board.reason` when not null") speaks to a model. I judged it by reading only; no test or control arm covers it.

Max severity: minor
Ship allowed: yes
