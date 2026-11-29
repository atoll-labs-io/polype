# Review — s226-po-leaves-chrono-for-jiff

[Story](../stories.md) · [Plan](../plans/s226-po-leaves-chrono-for-jiff.md) · [Verification](../verif/s226-po-leaves-chrono-for-jiff.md)

Method version: 0.13.4
Recorded: 2026-11-29T16:00:10+01:00

Diff reviewed: `git diff main...story/s226-po-leaves-chrono-for-jiff`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 69a4a568085dfff928de50e1924a1bc7f88874ac

## When blocked
- Failure cause: none
- Missing: none
- Required adaptation: none
- Next action: none

## Ownership
I listed the diff with `git diff --name-only main...story/s226-po-leaves-chrono-for-jiff` and checked each path against `Owns`: `po/`, `bin/polype`, `deny.toml`, `docs/decisions/`, `tests/po-leaves-chrono-for-jiff.oracle.test.sh`, `tests/po-leaves-chrono-for-jiff.test.sh`.
- [x] Every path is inside `Owns`. The paths under `po/` are `Cargo.toml`, `Cargo.lock` and `src/**`. Then `bin/polype`, `deny.toml`, ADR-0144 (added, and named by the plan), ADR-0118 (frontmatter only, under `docs/decisions/`) and the oracle. The plan, research and verification files are the story's own evidence.
- [x] Nothing is outside `Owns`.
- [x] Nothing is inside another running story's `Owns`. `git worktree list` shows only `main` and this story.
- [x] The story has an `Owns` line.

## Evidence reused
- [x] `po-gate verif-current s226-po-leaves-chrono-for-jiff` exited 0, so I reused the record. Its `bash tests/run.sh` run exited 0 on this code. The project has no type check (`Typecheck: —`). I read its "Not proven here" section: `po-version-check` runs after the commit, cargo-deny is absent on this machine, and the lock resolved jiff 0.2.46.
- [x] `po-gate qa-current`: not required. `QA stage: —`, so the story does not go to QA.

## Plan
- [x] Tasks 1–7 are present, and nothing in the diff falls outside the plan. `clock.rs` has the three functions the plan names, and they match it exactly. The 10 chrono call sites are replaced. `mod clock;` comes first in `main.rs`. `rewrite::now()` and `run::now()` are kept as one-line wrappers, which the plan allows. The table in `## Reuse` matches the diff.
- [x] Each run interdict holds:
  - The oracle's checksum is unchanged (`oracle-intact` exit 0).
  - ADR-0118 changes on line 9 only (`superseded-by: [ADR-0144]`).
  - `bin/polype` changes on line 28 only.
  - `deny.toml` loses lines 4–6 only.
  - No other test file changes, nothing under `tests/journey/`, and `.github/` has an empty diff.
  - No `cargo update`: `serde`, `serde_json` and their tree keep their versions in the lock.
  - jiff is built with `std`, `tz-system` and `tzdb-zoneinfo` only.
  - Nothing under `.claude/` or `.polype/`.
  - One interdict is only partly kept: ADR-0144 was not corrected for a fact the implementation contradicts (see Findings).

## References
- [x] Every API call is confirmed. `jiff::Zoned::now().strftime`, `jiff::Timestamp::now().strftime`, `str::parse::<jiff::Timestamp>` and `Timestamp::as_second` all build (the suite's `--locked` build, and my own runs). `bool::then(crate::clock::local_now)` takes a function item. In `po/src/trust/signals.rs` and `po/src/next/lane.rs`, the `Option` chaining keeps chrono's behaviour: input that does not parse is skipped.
- [x] I checked the values against sources:
  - `%:z` writes `+00:00` in UTC and never `Z`. The UTC0 leg of the oracle and `tests/ship-order-and-closed-pr.oracle.test.sh:8` pin this.
  - The compact form `%Y%m%dT%H%M%SZ` is unchanged.
  - Every crate in the lock comes from crates.io. Their licences (`cargo metadata --offline`) all pass `deny.toml`'s allow list through their MIT or Apache-2.0 arm.
  - jiff 0.2.46 and jiff-core 0.1.8 have no `build.rs`.
  - On Linux, `cargo tree` shows only `jiff → jiff-core`. `jiff-static` and its `syn 2` belong to another target.

## Rules
- [x] The `AGENTS.md` conventions are respected. The version is raised in all three places (ADR-0122). The commit message is in English. The code has one doc comment, and it says why.
- [x] No accepted ADR is contradicted. ADR-0118 gets only its `superseded-by` link and stays `accepted`, which fits a partial replacement. ADR-0144 records jiff, the two options turned down (time, keeping chrono) and why. That satisfies `adr_records_the_choice`, which I judged by reading. Its claim that ADR-0118 had already measured jiff matches ADR-0118 lines 25 and 37.

## Tests
- Oracle: `po-gate oracle-intact s226-po-leaves-chrono-for-jiff` → exit 0
- [x] Floor: `po-gate floor-guard s226-po-leaves-chrono-for-jiff main` exited 0, so nothing was lowered. `oracle-intact` exited 0, and `## Oracle changes` is empty.
- [x] The assertions pin the criteria, and I found none of the six empty test shapes. `test_timestamps_unchanged` drives the real `po` binary (`inbox add`, `answer`, `state`) under three fixed `TZ` values. It reuses s170's real fixture and rewrites two rows to other offsets.
- [x] 3 tests, within `Test budget: 25`.
- [x] Bite 1: `local_now` forced to UTC (`Timestamp::now().to_zoned(TimeZone::UTC)`). 1 failing test (`timestamps_unchanged`) across the oracle, `decision-inbox.oracle` and `answer-comes-back.oracle`. Undone with `git checkout -- po/src/clock.rs`, and `git diff --exit-code` is clean.
- [x] Bite 2: `epoch_seconds` ignores the offset (it parses the first 19 characters as a civil time, as UTC). 2 failing tests (`timestamps_unchanged`, `ships_follow_the_written_date`) across the oracle, `trust-signals.oracle` and `ship-order-and-closed-pr{,.oracle}`. Undone; `git diff --exit-code` and `git status --short` are clean.
- [x] The story made no test useless.

## Neighbours
- [x] The callers of `inbox::rewrite::now()` (`inbox/mod.rs:96`, `:120`) and of `run::now()` (`run/mod.rs:147`) are unchanged and still receive a `String` of the same shape. The readers in `next/lane.rs` and `trust/signals.rs` keep their return types. Nothing else in `po/` still names chrono (`grep -rni chrono po/` finds nothing outside `target/`).

## Lenses
Lenses run: dependencies — `po/Cargo.lock` and `po/Cargo.toml` changed (chrono removed, jiff added)
- [x] I graded the lens: the plan and ADR-0144 justify the one swap. All the lock's movement comes from that swap, and serde's tree is untouched. Licences and build scripts are checked as above. The only finding is the package count below.

## Findings
- minor — docs/decisions/ADR-0144-po-date-et-horodate-avec-jiff.md:19 — The ADR says `po/Cargo.lock` "passe de 44 à 26 paquets", but the committed lock holds 20 `[[package]]` entries. 26 was the planner's measurement with jiff 0.2.37; the lock resolved 0.2.46. The plan's run interdict allows correcting ADR-0144 when the implementation contradicts a fact, and the record notes the version shift. The ADR was not corrected, though. Once it lands as `accepted` it can no longer be rewritten. The binary sizes in the same sentence (0.72 MB against 0.44 MB) were also measured on 0.2.37, and I did not check them.

## Not verified
- **cargo-deny on jiff's tree.** cargo-deny is not installed here, and I did not query the RustSec database for jiff 0.2.46, jiff-core 0.1.8 or the portable-atomic crates. A person must see the pull request's `deny` workflow green before merging, as the plan's "Done when" requires.
- **`bin/po-version-check`.** It reads HEAD, and I did not run it. CI runs it on the pull request.
- **The UTC compact stamp.** I did not mutate `utc_compact_now`, so I did not prove that a test fails if its shape changes. The plan points to `tests/security-findings-stay-private*.sh` and the Taskwarrior annotation in `ship/file.rs`. The code is a one-line `strftime` with the same format string chrono used.
- **macOS.** The release builds macOS too (`bin/po-release:74`), but only Linux was exercised. Local-zone lookup there relies on `/usr/share/zoneinfo` through `tzdb-zoneinfo`. Someone should run `TZ=Europe/Paris po inbox add` on a Mac and compare with `date +%:z`.
- **An unreadable `TZ`.** jiff falls back to UTC where chrono fell back to `/etc/localtime`. ADR-0144 accepts this as Neutral, and I did not test it.
- **A full-suite rerun.** I relied on the record and ran only the four test files touched by the two bites.

Max severity: minor
Ship allowed: yes
