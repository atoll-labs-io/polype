# Verification — s230-model-follows-the-stage

[Story](../stories.md) · [Plan](../plans/s230-model-follows-the-stage.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: 16ec1fdbe8290c2a8f3a06eeac92fbaf555fefca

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
- Which model each command passes, the `Model <stage>` carve-outs and the advice of `/po-plan`, `/po-design`, `/po-setup` speak to a model: judged in review.
- `bash bin/po-lint` (no breach in 25 files) was run by hand, not through `po-run`: it is not a declared check of this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 1 | f12daf27f3af8a489e6797d6a0f6edadd5affd35 | 2026-11-30T15:45:27Z (814s) |
| Unit suite | `bash tests/run.sh` | 0 | c8c70b2abbe565a12a876d0d72ca3ae529cc84a0 | 2026-11-30T16:18:22Z (853s) |
