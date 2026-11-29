---
validated: yes
---
# Plan — s226-po-leaves-chrono-for-jiff

[Story](../stories.md) · [Research](../research/s226-po-leaves-chrono-for-jiff.md)

Branch `story/s226-po-leaves-chrono-for-jiff`. Read `docs/research/s226-po-leaves-chrono-for-jiff.md` first; this plan builds on it without repeating it. Full track: the story adds a dependency and records an ADR. The owner chose jiff on 2026-11-29 (#576); ADR-0144 is written `accepted`. No human reviewed this plan (`Plan validation: autonomous`).

## Story
`po` dates and stamps with jiff, and `deny.toml` no longer ignores RUSTSEC-2026-0543.
- `no_chrono_left` — neither `po/Cargo.toml` nor `po/Cargo.lock` names chrono; `deny.toml` has no entry for RUSTSEC-2026-0543.
- `timestamps_unchanged` — the stamps `po` writes keep their format, offset included, and read back as before.
- `adr_records_the_choice` — an ADR records jiff, the options turned down (time, keeping chrono) and why.
- `version_raised` — `po`'s version goes up (ADR-0122).

## Reuse

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| `po/src/clock.rs`: `local_now()`, `utc_compact_now()`, `epoch_seconds(&str)` | new code, three one-line functions over jiff | Repository: `inbox::rewrite::now()` (`po/src/inbox/rewrite.rs:29`) already holds the local stamp but lives in the inbox and `run/mod.rs:276` copies it; the UTC stamp and the parser exist only as inline chrono calls. One module makes the format a single line instead of four copies, which is what `timestamps_unchanged` protects. Std: no local time zone, no RFC 3339 parser. Installed dependency: jiff, added by this story, does the work; the functions only fix the format strings. |

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/po-leaves-chrono-for-jiff.oracle.test.sh` | `1204153171 6325` |

| Criterion | Test |
| --- | --- |
| `no_chrono_left` | `test_no_chrono_left` — no word `chrono` in `po/Cargo.toml` or `po/Cargo.lock`; no `RUSTSEC-2026-0543` in `deny.toml`; `[dependencies]` declares `jiff`; the lock's `jiff` comes from the crates.io registry |
| `timestamps_unchanged` | `test_timestamps_unchanged` — under `TZ=XYZ-05:30`, `TZ=America/St_Johns` (offset asked of `date`) and `TZ=UTC0`, `po inbox add` writes `asked` and `po answer` writes `answer.at` as `YYYY-MM-DDTHH:MM:SS±hh:mm` with that offset (`+00:00`, never `Z`), naming the instant `po` ran; then s170's trust fixture with two run rows rewritten to the same instants under `+01:00` and `-05:00` still gives `duration_s` 1200 through `po state` |
| `adr_records_the_choice` | no test: prose for a reader, which no script reads (Direction, 2026-11-13); the reviewer judges ADR-0144 by reading. Already written by the planner. |
| `version_raised` | `test_version_raised` — the three versions agree and are above 0.13.5 |

Checked by the planner on a scratch copy outside the worktree: on the current tree `no_chrono_left` and `version_raised` fail and `timestamps_unchanged` passes (chrono writes the right shape; the test guards the move). With the tasks below applied, all three pass, and `timestamps_unchanged` turns red on each of three mutations of `clock.rs`: UTC offset instead of local, `Display` (`Z` and nanoseconds) instead of `strftime`, and an offset ignored on read.

## Tasks
1. [x] **Dependency.** In `po/Cargo.toml:11`, replace the chrono line with `jiff = { version = "0.2", default-features = false, features = ["std", "tz-system", "tzdb-zoneinfo"] }`, and raise `version` (`:3`) to `0.13.6`. Run one `cargo build --release --manifest-path po/Cargo.toml` **without** `--locked`, so cargo rewrites `po/Cargo.lock` minimally (chrono's tree out, jiff 0.2.x's in, `po` at 0.13.6, `serde`/`serde_json` untouched); no `cargo update`. Check every new `source` line is `registry+https://github.com/rust-lang/crates.io-index` and the lock holds 26 packages or close (jiff 0.2.37 at planning time). — `test_no_chrono_left`; `tests/run.sh:23` builds `--locked` and fails on a stale lock.
2. [x] **Clock module.** Create `po/src/clock.rs` with a one-line `//!` doc and three functions:
   - `pub fn local_now() -> String` → `jiff::Zoned::now().strftime("%Y-%m-%dT%H:%M:%S%:z").to_string()`;
   - `pub fn utc_compact_now() -> String` → `jiff::Timestamp::now().strftime("%Y%m%dT%H%M%SZ").to_string()`;
   - `pub fn epoch_seconds(text: &str) -> Option<i64>` → `text.parse::<jiff::Timestamp>().ok().map(|at| at.as_second())`.
   Add `mod clock;` to `po/src/main.rs:1-11` in alphabetical order. Never use jiff's `Display` for a written stamp: it prints `Z`, nanoseconds or a bracketed zone. — `test_timestamps_unchanged` (writing legs).
3. [x] **Writers.** Replace the chrono calls with `crate::clock::local_now()` at `po/src/inbox/add.rs:231` (drop `use chrono::SecondsFormat;` at `:7`), `po/src/inbox/rewrite.rs:30`, `po/src/run/mod.rs:277`, `po/src/record/mod.rs:232`; and with `crate::clock::utc_compact_now()` at `po/src/record/security.rs:249` and `po/src/ship/file.rs:453`. Either keep `rewrite::now()` and `run::now()` as one-line wrappers or call `clock::local_now()` at their callers (`inbox/mod.rs:96`, `:120`, `run/mod.rs:147`); no other change to those files. — `test_timestamps_unchanged`; `tests/run-from-outside.oracle.test.sh` (`started`), `tests/ship-order-and-closed-pr.oracle.test.sh` (`Recorded:` shape), `tests/security-findings-stay-private*.sh` (file name).
4. [x] **Readers.** `po/src/next/lane.rs:262-263` → `.filter_map(|value| crate::clock::epoch_seconds(value.trim())).map(|seconds| (seconds, 0))`; `po/src/trust/signals.rs:141` → `Some((crate::clock::epoch_seconds(time)?, length))` and drop `use chrono::DateTime;` at `:4`. `grep -rn chrono po/` must print nothing. — `test_timestamps_unchanged` (reading leg); `tests/trust-signals.oracle.test.sh`, `tests/ship-order-and-closed-pr.test.sh`.
5. [x] **deny.toml.** Delete `deny.toml:4-6` (the two comment lines and `ignore = ["RUSTSEC-2026-0543"]`), leaving `[advisories]` with its `yanked` comment and line, then one blank line before `[licenses]`. Touch nothing else: jiff's licences pass through the `MIT` already allowed. — `test_no_chrono_left`; `tests/po-dependencies-checked.oracle.test.sh` stays green.
6. [x] **Version and ADR.** Set `bin/polype:28` to `POLYPE_VERSION="0.13.6"`, the only line of `bin/polype` that changes. In `docs/decisions/ADR-0118-les-dependances-du-crate-po.md:9`, set `superseded-by: [ADR-0144]`; its `status` stays `accepted` and its body is not touched (replaced in part). — `test_version_raised`; `bin/po-version-check` passes.
7. [x] Run the oracle file, then the full suite and `bin/po-version-check` through `po-run`.

## Scene viewpoints
—

## Run interdicts
- `tests/po-leaves-chrono-for-jiff.oracle.test.sh`: sum unchanged (`1204153171 6325`).
- `docs/decisions/ADR-0144-po-date-et-horodate-avec-jiff.md`: written by the planner; changed only to correct a fact the implementation contradicts, and said in the record.
- `docs/decisions/ADR-0118-…`: only line 9 changes.
- No other test file changes, no file under `tests/journey/` changes, and `.github/` has an empty diff.
- `bin/polype`: only line 28 changes. `deny.toml`: only lines 4-6 go.
- No `cargo update`, no version bump of `serde` or `serde_json` in the lock, no jiff feature beyond `std`, `tz-system`, `tzdb-zoneinfo`.
- No change to what `po` prints other than through the clock: JSON fields, file names and `Recorded:` lines keep their shape.
- No edit under `.claude/` or `.polype/`.

## The pivot
Everything rests on `clock::local_now()` writing exactly what `to_rfc3339_opts(Secs, false)` wrote, and `epoch_seconds` reading at least what `parse_from_rfc3339` read. Ways it could be wrong:
- **The zone lookup differs.** Measured identical for unset, empty, POSIX, IANA and path `TZ`; it differs for an unreadable `TZ` (jiff: UTC, like `date(1)`; chrono: `/etc/localtime`), accepted and written in ADR-0144. Compare `TZ=<x> po inbox add` with `TZ=<x> date +%:z`.
- **A newer jiff resolves differently.** The lock pins the version the build tests; compare the lock's `jiff` entry with the version the review's suite ran.
- **The `deny` check finds an advisory or a licence in jiff's tree** that cargo-deny, absent on this machine, could not show locally. Compare with the `deny` workflow of the pull request, which must be green before ship.

## Files touched
`po/Cargo.toml`, `po/Cargo.lock`, `po/src/clock.rs` (new), `po/src/main.rs`, `po/src/inbox/add.rs`, `po/src/inbox/rewrite.rs`, `po/src/run/mod.rs`, `po/src/record/mod.rs`, `po/src/record/security.rs`, `po/src/ship/file.rs`, `po/src/next/lane.rs`, `po/src/trust/signals.rs`, `deny.toml`, `bin/polype`, `docs/decisions/ADR-0118-les-dependances-du-crate-po.md`; already written: `docs/decisions/ADR-0144-po-date-et-horodate-avec-jiff.md`, `tests/po-leaves-chrono-for-jiff.oracle.test.sh`, the research and this plan.

## Test strategy
Three oracle tests, one per criterion a script can check, well within `Test budget: 25`. `test_timestamps_unchanged` goes through `po`'s commands (`inbox add`, `answer`, `state`), never through `clock.rs`, and pins the zone with `TZ` so it means the same on any machine. The existing shape tests (research, Traps) cover `started`, `Recorded:`, the security file name and the run rows unchanged. No `tests/po-leaves-chrono-for-jiff.test.sh`: no further test is needed, and `tests/run.sh` fails a file without a test. `adr_records_the_choice` speaks to a reader: judged in review. The `deny` workflow on the pull request is the only proof that cargo-deny accepts the new tree.

## Done when
The oracle and the full suite are green, `bin/po-version-check` passes, the `deny` workflow is green on the pull request, a review with no open critical finding, one commit landed through a pull request.
