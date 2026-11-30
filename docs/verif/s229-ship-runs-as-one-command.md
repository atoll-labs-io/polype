# Verification — s229-ship-runs-as-one-command

[Story](../stories.md) · [Plan](../plans/s229-ship-runs-as-one-command.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: 699fa11a4d693cbe7df97ad72df63fd73979ee7f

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
- `method/commands/po-ship.md` speaks to a model (what goes into the description, which finding to hold, how each stop is read): no test reads it beyond the existing phrase, tool and lint checks and the word ceiling; the review judges it.
- `docs/interface-agent.md`, the `ship <id>` row: no test; the review compares it with `po/src/ship/chain.rs`.
- The `step-unreadable` stop (a child that cannot start or prints other than one JSON object) is not exercised by a test.
- Nothing runs against a real forge: `gh` is a double everywhere.
- `cargo clippy`: run by hand, same 7 warnings as on `main`, none in `chain.rs`. No type check, end-to-end or build command in this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | a24e70782d78f9176640a97a870919f9a86bf8fb | 2026-11-30T13:33:15Z (978s) |
