---
track: flow
validated: yes
---
# Plan (short track) — s222-next-names-a-dependency-cycle

[Story](../stories.md)

Written by the planner. On the short track this one file stands in for both the research and the plan: there is no `docs/research/s222-next-names-a-dependency-cycle.md`.

**Amended on 2026-11-28.** The first run's full suite failed two tests of `tests/journey-reaches-every-stop*.test.sh`: the reason `dependency cycle: <a> -> <b> -> <a>` was built with `format!`, and every `ask` of `po/src/next/` must be a literal that a stop journey reaches. The lead settled the reason as the literal `dependency cycle`, each lane of the cycle carrying its own entry. Tasks 1, 2, 4, 5 and 6 are new or rewritten; task 3 stands. `docs/stories.md` now gives this story `tests/journey/stops.sh`.

## Verified facts
- **Story assumptions, both true.** `waiting_dependency` is checked before every other rule but `landed` (`po/src/next/lane.rs:56-61` on `main`), so a `merge-waiting` lane never reaches `ship()`'s `merge waiting` (`lane.rs:212`): criterion `merge_waiting_with_dependency_pinned` already holds in code and only lacks a case. Confirmed by running the oracle against `main`'s `po`: `test_merge_waiting_with_dependency_pinned` passes, `test_cycle_is_a_stop` fails with `wait dependency s02-bravo` / `wait dependency s01-alpha`. Nothing under `po/src/` on `main` detects a cycle.
- `waiting_dependency` (`po/src/next/mod.rs:191-195`) returns the first declared dependency that has not landed. It reads `context.landed` (`Landed::contains`, `po/src/context/lanes.rs:116-124`, full id or bare `s<n>`) and `Stories::find`, exact id only (`po/src/context/stories.rs:166-168`). `depends_on` holds the ids of the `Dépend de` line (`stories.rs:151-152`).
- A lane in a cycle on `main`: both lanes `wait`. They free their `Parallel` slot and their `Owns` (`po/src/next/wave.rs:20-24`), and leave the ship order (`lane.rs:221`) and the closed-PR check (`mod.rs:174`). Every `wait` and `ask` ends a wave (`method/commands/po-drive.md:30`), so the fleet sits still with no stop shown (#346).
- `ask` goes to the person through `po inbox add` and then a message (`po-drive.md:42`, `:68`). The reason is free text that "names the gate or the file that decides" (`docs/interface-agent.md:105`). Some `ask` reasons have no `stops` code: `pull request closed` (`lane.rs:209`), `findings-shape refused` (`lane.rs:195`). `stops` lists only codes read from files (`docs/interface-agent.md:104`, `po/src/context/lanes.rs:33-54`).
- `po state` puts in `lanes[].next` the same `lane::next` that `po next` computes (`po/src/state/mod.rs:85` → `next::lane_next`, `mod.rs:158-159`). One change in `lane::next` reaches both outputs.
- Under `Merge mode: pr` with `Ship confirmation: human` written, a lane whose review allows the ship and whose `origin/story/<id>` exists carries `merge-waiting` without `--remote` (`po/src/context/lanes.rs:376-384`; `case_ships_02`, `tests/fixtures/driver-cases/ships.cases:20`).
- Version: `0.13.2` on `main` at `po/Cargo.toml:3`, at the `po` entry of `po/Cargo.lock:165` and at `bin/polype:28`; already `0.13.3` in the worktree (task 3 done).
- `test_every_routing_case_is_a_fixture` replays every `case_*` of `tests/fixtures/driver-cases/*.cases` and requires 56 or more (`tests/driver-next-action.oracle.test.sh:302-327`). The three cases added here count there too.
- **Every `ask` reason is a literal reached by a journey.** `journey_ask_reasons` (`tests/journey/journey.sh:201-212`) reads `act("ask", "<literal>")` in every `.rs` of `po/src/next/` and fails on a line holding an `"ask"` that is not such a call: the `format!` of the first run is that line (`lane.rs:61` in the worktree). `test_every_ask_reason_is_reached` (`tests/journey-reaches-every-stop.oracle.test.sh:170-185`) runs every `stop_*` of `tests/journey/stops.sh` and fails when a reason no run reached is left. `journey_loop` appends each `ask` entry's reason to `$J/asks` before any stop (`journey.sh:525-533`).
- **What a stop journey can and cannot set.** `journey_story` (`journey.sh:143-152`) writes no `Dépend de` line, and `journey_story_set` (`:123-132`) only rewrites a field that exists (`END {exit !found}`). A story whose dependency has not landed and has no lane is `held` and gives no entry, so the journey would end `done`: the lanes must be opened by the stop itself, with `journey_open_lane` (`journey.sh:331-341`). A worktree on `story/<id>` under `Worktree root` is a lane, research or not (`po/src/context/lanes.rs:219-231`). `journey_commit_setup` (`journey.sh:107-112`) commits a setup change on `main`.
- **The contract file states the stops, and this story does not own it.** `docs/interface-agent.md:104` lists the `stops` codes, and `:105` says `wait` carries `dependency <id>`. The new reason adds no `stops` code, so `:104` stays true; `:105` should add that a lane in a cycle gets `ask`, `dependency cycle`. `docs/interface-agent.md` is not in `Owns`: a **gap in the story**, reported to the lead.

## Escalation signals

| Signal | Before reading the code | After reading the code |
| --- | --- | --- |
| Migration | absent — story text: no stored data | absent — `po` reads files and git only (`po/src/next/mod.rs:1-2`) |
| New screen | absent — `Surface: command` | absent — CLI JSON only |
| Authorization or tenant scope | absent — story text | absent — `po/src/next/` has no access rule |
| API contract | absent — story text: one new stop, `contract` stays 1 | absent — the JSON shape, the `action` list and the `stops` codes stay as they are (`docs/interface-agent.md:104-105`). Only a new free-text `reason` appears, as `pull request closed` did. The sentence at `:105` is the `Owns` gap above, not a contract change |
| New dependency | absent — story text | absent — a walk over `depends_on` in std Rust, nothing added to `po/Cargo.toml` |
| Technical choice that deserves an ADR | absent — story text | absent — the reason's wording and where the check goes are implementation details inside `lane::next`, the wording settled by the lead. ADR-0143 is not used |
| Defect to fix (`Fixes` or `Corrige` line) | absent — no `Corrige` line (`docs/stories.md:3601-3614`) | absent |

## Story
As the owner, I want two lanes that depend on each other to stop the fleet and say why, and a lane awaiting a merge that also waits on a dependency to be held by a case, so that a fleet never sits still with no reason shown (#346).
- `cycle_is_a_stop`: two open lanes that depend on each other give a named stop that goes to the person, in `po next` and in `po state`.
- `merge_waiting_with_dependency_pinned`: a `merge-waiting` lane with a dependency not shipped gets `wait dependency <id>`, and a case of `tests/fixtures/driver-cases/` holds it.
- `version_raised`: po's version goes up (ADR-0122).

## Reuse

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| `dependency_cycle(context, id) -> bool` in `po/src/next/mod.rs`, beside `waiting_dependency` | new code (about 20 lines) built on `Stories::find` (`stories.rs:166`) and `Landed::contains` (`lanes.rs:116`) | the repository has no graph walk; std has no cycle search; no graph crate is installed (`po/Cargo.toml`), and adding one for a walk this small would be a new dependency |
| the `ask` branch in `lane::next` | existing code: `act` (`lane.rs:13`) inside the existing `waiting_dependency` branch (`lane.rs:59`) | — |
| `stop_dependency_cycle` in `tests/journey/stops.sh` | existing helpers: `journey_kind`, `journey_story`, `journey_commit_setup`, `journey_open_lane`, `journey_run`, `journey_stopped_on_ask` (`tests/journey/journey.sh`) | only the `Dépend de` lines are new: no helper adds a field (`journey_story_set` rewrites one that exists), and `journey.sh` is not in `Owns` |

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/next-names-a-dependency-cycle.oracle.test.sh` | `4205303024 3093` |
| `tests/fixtures/driver-cases/ready-set.cases` | `959734827 8043` |
| `tests/fixtures/driver-cases/ships.cases` | `1950768778 4334` |

| Criterion | Test |
| --- | --- |
| `cycle_is_a_stop` | `test_cycle_is_a_stop` replays `case_ready_set_21_dependency_cycle_is_a_stop` (two lanes s01 ⇄ s02, both researched). `po next` must give each lane its own entry `ask`, `dependency cycle`, the entry's `story` naming the lane, and `po state`'s `lanes[].next` must give the same. `case_ready_set_22_lane_outside_a_cycle_waits`, replayed by the driver oracle, keeps a lane that only reaches a cycle on `wait dependency s01-alpha` and checks that `po next` returns |
| `merge_waiting_with_dependency_pinned` | `test_merge_waiting_with_dependency_pinned` replays `case_ships_07_merge_waiting_names_its_dependency`. `po next` must give `wait`/`dependency s01-alpha`, and `po state` must show the lane `blocked_by: merge-waiting` with that same `next`, which proves the case really is a merge-waiting lane. It already passes on `main`'s `po`: it pins the order at `lane.rs:59` against a future reorder |
| `version_raised` | `test_version_raised`: the three places agree and the version is above 0.13.2 |

## Tasks

1. [x] **Find the cycle.** In `po/src/next/mod.rs`, next to `waiting_dependency` (`:191`), keep `dependency_cycle` but make it `fn dependency_cycle(context: &Context, id: &str) -> bool`: `true` when a path of unshipped dependencies leads from `id` back to `id`. The worktree's version returns `Option<Vec<String>>` and builds a path no one reads any more: drop the path, keep the walk — depth-first, each story's `depends_on` in declared order, landed ids (`landed.contains`) and ids `Stories::find` does not know skipped, a visited set so that a cycle which does not pass through `id` ends the walk. `false` when `landed` or `stories` cannot be read, as `waiting_dependency` does. Doc comment: one line on what it answers. — Test: `case_ready_set_22` (the walk ends, no false cycle) and `test_cycle_is_a_stop`.
2. [x] **Stop on it.** In `lane::next` (`po/src/next/lane.rs:59-63` in the worktree), inside the `waiting_dependency` branch and before its `wait`, `return act("ask", "dependency cycle");` when `dependency_cycle(context, id)` holds — the reason a literal on one line, so `journey_ask_reasons` reads it. Keep the import next to `waiting_dependency` (`lane.rs:9`). Leave `wave.rs`, `ship()` and `closed_pull_requests` as they are: a cycle lane still frees its slot and its `Owns` and stays out of the ship order, since `waiting_dependency` is still `Some` for it. — Test: `test_cycle_is_a_stop`; `test_reason_reader_reads_every_ask` (`tests/journey-reaches-every-stop.test.sh:8`); cases `ready_set_16`–`20` keep their `wait`.
3. [x] **Raise po's version** to `0.13.3` at `po/Cargo.toml:3`, at the `po` entry of `po/Cargo.lock` (`:165`) and at `POLYPE_VERSION` (`bin/polype:28`). `PO_SUMS` stays as it is. — Test: `test_version_raised`.
4. [x] **Reach the stop in a journey.** Append `stop_dependency_cycle` to `tests/journey/stops.sh`, in the shape of the stops above it: `journey_kind local`; `journey_story s01-stop 'Un arrêt'` and `journey_story s02-stop 'Un autre arrêt'`; insert under each story's `- **Complexité** :` line a `- **Dépend de** :` line naming the other (one `awk` over `$R/docs/stories.md` keyed on `### <id> — `, written to a `.new` file then moved, as `journey_story_set` does), then `journey_commit_setup 'stories depend on each other'`; open both lanes with `journey_open_lane s01-stop` and `journey_open_lane s02-stop`, since a story held on a dependency never gets `plan`; then `if journey_run; then return 1; fi` and `journey_stopped_on_ask`. One comment line says why the lanes are opened by hand. — Test: `test_every_ask_reason_is_reached` (`tests/journey-reaches-every-stop.oracle.test.sh:170`).
5. [x] **Record the oracle change.** Under `## Oracle changes` of `docs/verif/s222-next-names-a-dependency-cycle.md`, add one row per changed oracle file: `tests/next-names-a-dependency-cycle.oracle.test.sh` (`test_cycle_is_a_stop` awaits `dependency cycle` for both lanes instead of the `<a> -> <b> -> <a>` path) and `tests/fixtures/driver-cases/ready-set.cases` (case 21 awaits the same), both because every `ask` reason must be a literal a stop journey reaches (`tests/journey/journey.sh:201-212`), lead's decision of 2026-11-28. The planner already rewrote both files; their sums above are the new ones. — Test: none; the reviewer reads the row.
6. [x] **Run the suite once** when the tasks are done, through `po-run --story s222-next-names-a-dependency-cycle --label 'Unit suite' -- 'bash tests/run.sh'`. Focused runs after tasks 1–2 and 4: `bash tests/run.sh next-names-a-dependency-cycle.oracle.test.sh driver-next-action.oracle.test.sh next-waits-on-dependencies.oracle.test.sh journey-reaches-every-stop.test.sh journey-reaches-every-stop.oracle.test.sh`.

## Scene viewpoints
—

## Run interdicts
- These files end with an empty diff: `po/src/next/wave.rs`, `po/src/context/`, `po/src/state/`, `tests/journey/journey.sh`. The cycle lives in `po/src/next/mod.rs` and `lane.rs` only.
- The existing `stop_*` functions of `tests/journey/stops.sh` keep their text: the diff of that file only adds `stop_dependency_cycle`.
- No `"ask"` in `po/src/next/` other than `act("ask", "<literal>")` on one line: `journey_ask_reasons` must accept the tree as it is.
- Outside `Owns`, nothing is touched: no `method/`, no `docs/interface-agent.md` (the gap above goes to the lead), no `tests/driver-next-action*.sh`, no `tests/next-waits-on-dependencies.oracle.test.sh`, no `tests/journey-reaches-every-stop*.test.sh`.
- The three oracle files keep the sums above, unless a further change is written under `## Oracle changes` of the verification record.
- No new `stops` code, no new `blocked_by` value, no new `held` reason. Cycles among stories that are not open lanes stay `held`/`dependency`: out of scope.
- No crate added to `po/Cargo.toml` `[dependencies]`.

## Files touched
`po/src/next/mod.rs`, `po/src/next/lane.rs`, `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype`, `tests/journey/stops.sh`, `docs/verif/s222-next-names-a-dependency-cycle.md`; written by the planner: `tests/next-names-a-dependency-cycle.oracle.test.sh`, `tests/fixtures/driver-cases/ready-set.cases` (cases 21, 22), `tests/fixtures/driver-cases/ships.cases` (case 07), `docs/plans/s222-next-names-a-dependency-cycle.md`.

## Test strategy
Three oracle tests and three routing cases, all run through the real `po` binary on a scratch git project, the layer where the rule lives (`lane::next`), plus one stop journey that the existing `test_every_ask_reason_is_reached` requires of any new `ask` reason. Far below `Test budget` 25. The implementer adds no other test file. Bite checks for the reviewer: removing the `ask` branch of task 2 turns `test_cycle_is_a_stop` red; turning its reason back into a `format!` turns `test_reason_reader_reads_every_ask` and `test_every_ask_reason_is_reached` red; deleting `stop_dependency_cycle` leaves `dependency cycle` unreached and turns `test_every_ask_reason_is_reached` red; dropping the visited set turns case 22 into a hang that the suite's time bound catches; moving `ship()`'s `merge waiting` before `waiting_dependency` turns `test_merge_waiting_with_dependency_pinned` red.

## Done when
`po next` and `po state` give each lane of a dependency cycle its own `ask`, `dependency cycle`; a stop journey reaches that reason; the merge-waiting case holds; the version is 0.13.3 in all three places; the oracle change is recorded; the full suite is green through `po-run`; one commit on `story/s222-next-names-a-dependency-cycle`, a review with no open critical finding, and a landing through a pull request.
