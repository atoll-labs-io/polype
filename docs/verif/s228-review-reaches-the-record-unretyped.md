# Verification — s228-review-reaches-the-record-unretyped

[Story](../stories.md) · [Plan](../plans/s228-review-reaches-the-record-unretyped.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

The implementer writes this file before its final runs, then edits only `Tree:`, the `## Checks` table, `## Oracle changes`, "Not proven here" and the status line. `po-run` writes the `## Runs` section, one row per launch; no one else touches it. The gate compares the tree of each run with `Tree:` outside `docs/`: a declared check counts only through its runs on that code, and the last of them must have exited 0. Commands are copied exactly from `AGENTS.local.md`.

Order that produces `Tree:` — `git add -A`, then `git write-tree`. The hash therefore names the exact code the checks ran on. This file and the plan's ticks live inside `docs/`, which the comparison leaves out.

Tree: 3ad325c5d050ae776bd81f50847b3040c93c4937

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
| `tests/record-review-loose-ends.oracle.test.sh` (s180's oracle, in `Owns` since main 5e074bf) | `test_reply_is_true_when_the_last_write_fails` commits its doctored `.polype/hooks/po-gate.sh` in the fixture worktree (`git -C "$W" commit -qam hook`) before `po record review`; assertions unchanged | the new `code-left-behind` refusal (ADR-0146) refused the uncommitted fault injection before the path under test was reached; lead's decision, option (a), on the implementer's blocker (exempting `.polype/` turned down as contrary to ADR-0146). The same line is added to `test_folder_that_appears_after_prepare_is_refused` of `tests/record-review-loose-ends.test.sh`, not an oracle file |

Each change the implementer makes to a file that `## Acceptance tests` of the plan names gets one row here, and the reviewer judges it. No row means no oracle file changed.

## Not proven here
- The method prose (`reviewer.md`, `po-review.md`, `po-drive.md`) speaks to a model: no test reads it; `bin/po-lint` checked the word ceilings only; the review judges it.
- `docs/interface-agent.md`: no test; the review compares it with the code.
- The first unit-suite row (exit 1) predates the loose-ends fixture change; `test_existing_artifacts_backfilled` failed in it only because the plan was edited under `docs/` during the run.
- No type check, end-to-end or build command in this project.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 1 | 712c80003d7e0c16274cc8f2352413fefe6158e6 | 2026-11-30T10:47:51Z (918s) |
| Unit suite | `bash tests/run.sh` | 0 | 1e1e9e1be93aa9234347a1389dd07e706a1e794d | 2026-11-30T11:21:57Z (880s) |
