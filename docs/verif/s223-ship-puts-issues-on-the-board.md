# Verification — s223-ship-puts-issues-on-the-board

[Story](../stories.md) · [Plan](../plans/s223-ship-puts-issues-on-the-board.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: c94968584a965ca2ed836a60ec94f81cdf77a9bc

## Checks
| Check | Command | Note |
| --- | --- | --- |
| Unit suite | `bash tests/run.sh` | builds `po` (`cargo build --release --locked`) before the suite |
| Type check | — | no such command in this project (`Typecheck: —`); the Rust compiler runs inside the unit suite |
| End to end | — | no such command in this project (`E2E: —`) |
| Build | — | no such command in this project (`Build: —`) |

A row with a command is a check you launch through `po-run`. A check not run at this stage, or one the project does not have, gets `—` as its command and says why in Note ("no such command in this project", "deferred to ship").

## Oracle changes
| Oracle file | What changes | Why |
| --- | --- | --- |

Each change the implementer makes to a file that `## Acceptance tests` of the plan names gets one row here, and the reviewer judges it. No row means no oracle file changed.

## Not proven here
Real GitHub: the board step ran only against gh doubles (the oracle's and the journey's); the real `gh repo view --json projectsV2` shape comes from the research (gh 2.105.0), and `gh project item-add` against a real board, with and without the `project` scope, is not exercised. The contract text of `docs/interface-agent.md` (`next`, `ship file`) is checked by reading, by the reviewer. No type check, end to end or build command exists in this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | 01278f137dac7417faf11d60df231dbd05b73ebb | 2026-11-28T20:32:32Z (794s) |
