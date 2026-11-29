# Verification — s227-tokens-are-measured

[Story](../stories.md) · [Plan](../plans/s227-tokens-are-measured.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: dbb8d9342dfcc6b1f5816d4525343d3cfe57cf72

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
| `tests/trust-signals.oracle.test.sh` (s170's oracle, not this plan's) | `"tokens"` joins the sorted key list of `test_shipped_stories_carry_trust`, `"tokens": null` joins the bare story's object in `test_unknown_is_null_never_guessed`; nothing else moves | task 4: both pin the exact `trust` object, which gains `tokens` (`state_sums_tokens`); the file is in the story's `Owns` |

Each change the implementer makes to a file that `## Acceptance tests` of the plan names gets one row here, and the reviewer judges it. No row means no oracle file changed.

## Not proven here
- The method prose of tasks 5-6 (expected-uncommitted lists, the lead's record sentence in `/po-drive`, the by-hand clause of `/po-qa`) speaks to a model: no test reads it; `bin/po-lint` checked only the word ceilings; the review judges it.
- `docs/interface-agent.md` (task 7): no test; the review compares it with the code.
- `bin/po-version-check` reads HEAD: run after the commit.
- No type check, end-to-end or build command in this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | e471ca158f5f4975ed3e4d641a2df3e8a5df251d | 2026-11-29T17:25:03Z (855s) |
