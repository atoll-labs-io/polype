# Verification — s226-po-leaves-chrono-for-jiff

[Story](../stories.md) · [Plan](../plans/s226-po-leaves-chrono-for-jiff.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: 7de44ae7d767d32488b857433e23e300cb25eb0a

## Checks
| Check | Command | Note |
| --- | --- | --- |
| Unit suite | `bash tests/run.sh` | |
| Type check | — | no such command in this project (`Typecheck: —`) |
| End to end | — | no such command in this project (`E2E: —`) |
| Build | — | no such command in this project (`Build: —`) |

A row with a command is a check you launch through `po-run`. A check not run at this stage, or one the project does not have, gets `—` as its command and says why in Note ("no such command in this project", "deferred to ship").

## Oracle changes
| Oracle file | What changes | Why |
| --- | --- | --- |

Each change the implementer makes to a file that `## Acceptance tests` of the plan names gets one row here, and the reviewer judges it. No row means no oracle file changed.

## Not proven here
- `bin/po-version-check` reads HEAD, so it runs after the commit (and in CI), not through `po-run`.
- cargo-deny is not installed here: only the `deny` workflow of the pull request proves that no advisory or licence refusal hits jiff's tree (licences checked locally with `cargo metadata`: every crate passes through MIT or Apache-2.0).
- The lock resolved jiff 0.2.46 (planning measured 0.2.37); the suite's `--locked` build and the oracle ran on 0.2.46.
- `adr_records_the_choice` is prose, judged in review.
- No type check, end-to-end or build exists in this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | 4484000a34c9bd0a48e90319f1d4293ca1f5a0b5 | 2026-11-29T14:56:54Z (733s) |
