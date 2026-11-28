# Review — s222-next-names-a-dependency-cycle

[Story](../stories.md) · [Plan](../plans/s222-next-names-a-dependency-cycle.md) · [Verification](../verif/s222-next-names-a-dependency-cycle.md)

Method version: 0.13.0
Recorded: 2026-11-28T15:05:11+01:00

Diff reviewed: `git diff main...story/s222-next-names-a-dependency-cycle`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: c93a7c8b8d7ae80282b2f22f93518103171fec8e

## When blocked
- Failure cause: none
- Missing: none
- Required adaptation: none
- Next action: none

## Ownership
I listed the diff with `git diff --name-only main...story/s222-next-names-a-dependency-cycle` (12 paths) and held each path against `Owns`: `po/`, `bin/polype`, `tests/fixtures/driver-cases/`, `tests/next-names-a-dependency-cycle.oracle.test.sh`, `tests/journey/stops.sh`.
- [x] Every path inside `Owns`, with one exception: `po/Cargo.toml`, `po/Cargo.lock`, `po/src/next/{lane,mod}.rs`, `bin/polype`, both `.cases` files, `tests/journey/stops.sh` and the oracle file are covered. `docs/plans/<id>.md` and `docs/verif/<id>.md` are pipeline evidence and count as in scope.
- [x] Outside `Owns` → major: `docs/stories.md`. It is not covered by the story's `Owns` line (see Findings).
- [x] Inside another running story's `Owns` → none. `git worktree list` shows one other lane, s220. Its `Owns` (`deny.toml`, workflows, `docs/ci.md`, `docs/decisions/`, its own tests) shares no path with this diff, and `story/s220-po-dependencies-checked` is an ancestor of `main`. s223 owns `po/` too, but it has no worktree and depends on s222.
- [ ] No `Owns` line: not applicable.

## Evidence reused
- [x] `po-gate verif-current s222-next-names-a-dependency-cycle` → exit 0, record reused. The last `Unit suite` run (`bash tests/run.sh`) exited 0 on code equal to `Tree:` outside `docs/`. The project has no type check command (`Typecheck: —`), so none was run. I read "Not proven here": the record has no end-to-end run and no build, and the project has neither. `PO_SUMS` is left for the release.
- [x] `po-gate qa-current`: not required. `QA stage: —`, so the story does not go to QA.

## Plan
- [x] Each task is present.
  - Task 1: `dependency_cycle(context, id) -> bool` is a depth-first walk with a visited set. It skips landed dependencies and unknown ids, and returns false when `landed` or `stories` cannot be read.
  - Task 2: `act("ask", "dependency cycle")` is a one-line literal inside the `waiting_dependency` branch.
  - Task 3: the version is 0.13.3 in all three places.
  - Task 4: `stop_dependency_cycle` is appended to `tests/journey/stops.sh`.
  - Task 5: both oracle changes are recorded under `## Oracle changes`.
  - Task 6: the `po-run` row exists.
  - Nothing in the diff falls outside the plan apart from the `docs/stories.md` amendment, which the plan announces.
- [x] Each run interdict checked:
  - `po/src/next/wave.rs`, `po/src/context/`, `po/src/state/` and `tests/journey/journey.sh` all have an empty diff.
  - The existing `stop_*` functions are unchanged; the file only gains new lines.
  - Every `"ask"` under `po/src/next/` is an `act("ask", "<literal>")` call (checked with grep).
  - No `method/`, `docs/interface-agent.md`, `tests/driver-next-action*.sh`, `tests/next-waits-on-dependencies.oracle.test.sh` or `tests/journey-reaches-every-stop*.test.sh` is touched.
  - The oracle sums hold: `oracle-intact` exits 0.
  - No new `stops` code, `blocked_by` value or `held` reason.
  - No crate added to `[dependencies]`.

## References
- [x] Every import, call, API and configuration key confirmed:
  - `Stories::find` and `Landed::contains` are used as the plan cites them.
  - `act` is at `po/src/next/lane.rs:13`.
  - The import at `lane.rs:9` resolves to the private `fn` in `po/src/next/mod.rs:198`, which a child module can reach.
  - The journey helpers `journey_kind`, `journey_story`, `journey_commit_setup`, `journey_open_lane`, `journey_run` and `journey_stopped_on_ask` exist in `tests/journey/journey.sh`. The awk in the stop keys on the `### <id> — ` header and the `- **Complexité** :` line that `journey_story` writes (`journey.sh:143-152`).
  - The fixture helpers (`story`, `lane`, `research_in`, `recorded_lane`, `review_in`, `pushed`, `expect_*`) are used the way the existing cases use them.
- [x] No value that only looks right: 0.13.3 matches in `po/Cargo.toml:3`, the `po` entry of `po/Cargo.lock` and `bin/polype:28`. A dependency on itself is caught, because `next.id == id` holds on the first step.

## Rules
- [x] `AGENTS.md` conventions respected (ADR-0122 version bump, tests in bash, one implementer commit), apart from the `docs/stories.md` finding below.
- [x] No accepted ADR contradicted.

## Tests
- Oracle: `po-gate oracle-intact s222-next-names-a-dependency-cycle` → exit 0
- [x] Floor: `po-gate floor-guard s222-next-names-a-dependency-cycle main` → exit 0, nothing lowered. `oracle-intact` → exit 0. Both recorded oracle changes (the reason becomes the literal `dependency cycle`) keep the criterion's strength.
- [x] Assertions pin the acceptance criteria, and none of the six empty test shapes appears.
  - `test_cycle_is_a_stop` checks both `po next` and `po state`, each entry naming its own lane.
  - `test_merge_waiting_with_dependency_pinned` checks `blocked_by: merge-waiting`, which proves the fixture really is a merge-waiting lane.
  - Case 22 guards against a false cycle.
- [x] Within `Test budget` (3 oracle tests, 3 routing cases, 1 stop journey; budget 25).
- [x] Bite:
  - Removed the `ask` branch at `lane.rs:60-62` → 2 failing tests (`cycle_is_a_stop`, `every_routing_case_is_a_fixture`) → undone, `git diff --exit-code` clean.
  - Removed `stack.push` in `dependency_cycle`, so the walk stops at direct dependencies → 2 failing tests (same two) → undone, clean.
  - Renamed `stop_dependency_cycle` so no journey runs it → 1 failing test (`every_ask_reason_is_reached`: "dependency cycle" unreached) → undone, clean.
  - Final `git status --short` in the worktree is empty.
- [x] Tests the story made useless: none.

## Neighbours
- [x] Callers of the changed code read, nothing broken.
  - `waiting_dependency` keeps its callers at `mod.rs:174` (closed-PR check), `lane.rs:224` (ship order), and `wave.rs:23` and `wave.rs:57` (slots, `Owns`, held). A lane in a cycle still frees its slot and its `Owns` and stays out of the ship order.
  - `po state` reaches the new branch through `next::lane_next`, as the plan states.

## Lenses
Lenses run: dependencies — set off by `po/Cargo.lock` and `po/Cargo.toml`. The only change in either is the `po` package's own version (0.13.2 → 0.13.3): no dependency was added, removed or bumped, so the lens found nothing. Security, migration and performance did not run: the diff has no auth, routes, migrations or server code; `po` is a local CLI.
- [x] Each lens finding graded and listed under Findings (none).

## Findings
- major — docs/stories.md:3607 — Path outside the story's `Owns`. Commit `d0b1496` edits a framing file on the story branch to add `tests/journey/stops.sh` to the `Owns` line. The `Owns` line it missed is: `po/`, `bin/polype`, `tests/fixtures/driver-cases/`, `tests/next-names-a-dependency-cycle.oracle.test.sh` (the version on `main`).
    - Law 6 of `AGENTS.md` routes `docs/stories.md` to `main` through a framing pull request. Here the edit lands inside this story's ship commit instead.
    - The widening itself looks deliberate and justified: the plan's amendment explains why the stop journey must live there. The fault is the route the edit takes.
    - Two ways out: land the `Owns` change through a framing PR, or accept it explicitly as part of this story's scope.
- major — po/src/next/lane.rs:60 — The published contract now contradicts the code. `docs/interface-agent.md:105` still says "`wait` porte `dependency <id>` quand une story dont celle de la lane dépend n'est pas livrée" ("a lane gets `wait` with `dependency <id>` when a story it depends on has not shipped").
    - With this diff, a lane in a dependency cycle gets `ask`, reason `dependency cycle`, instead.
    - An external agent following the contract (`docs/interface-agent.md`) will expect `wait` for those lanes.
    - The plan flags this as an `Owns` gap reported to the lead, but the diff leaves the contract untouched. `docs/interface-agent.md` belongs to s223's `Owns`, so the sentence needs a later story or that one.
- minor — po/src/next/mod.rs:198 — No test covers a cycle of three or more stories, nor a lane in a cycle with a story that has no open lane. The walk handles both by reading, but only the two-lane cycle (case 21) and the no-false-cycle case (case 22) are tested. A bug that limited the walk depth to two would pass the suite.

## Not verified
- I did not rerun the full unit suite: I relied on the passing `Unit suite` row of the verification record, which `verif-current` accepts. A person who doubts the record can run `bash tests/run.sh` once on the branch.
- No type check exists in this project (`Typecheck: —`). `cargo build --release --locked` ran as part of the focused test runs and compiled cleanly.
- I did not run end-to-end tests or a build: `E2E` and `Build` are `—`, and ship handles neither.
- I did not run a real `/po-drive` wave with a cycle. The `ask` reaching `po inbox add` and a message to the person was not watched; only the scripted stop journey shows the fleet stopping on `ask`. A person should run `/po-drive` once on a scratch project with two lanes that depend on each other and confirm the inbox entry appears.
- Cycles among stories with no open lane (`held`/`dependency`, and a lane that waits on such a cycle, as in case 22) still sit still with no stop shown. The plan rules this out of scope; whether it deserves an issue is the lead's call.
- QA: the story does not go to QA (`QA stage: —`), so there is no `## Not seen` to carry over.

Max severity: major
Ship allowed: yes
