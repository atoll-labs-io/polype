# Verification — s220-po-dependencies-checked

[Story](../stories.md) · [Plan](../plans/s220-po-dependencies-checked.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

Tree: ec4b3e570f15db6a52f3058a81d6f6639db30ed5

## Checks
| Check | Command | Note |
| --- | --- | --- |
| Unit suite | `bash tests/run.sh` | |
| Type check | — | no such command in this project |
| End to end | — | deferred to ship |
| Build | — | deferred to ship |

## Oracle changes
| Oracle file | What changes | Why |
| --- | --- | --- |

## Not proven here
Whether cargo-deny 0.22.2 accepts `deny.toml` and passes on the lockfile: only the `deny` check of the pull request proves it. ADR-0142 and `docs/ci.md` are read by the reviewer.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | 076e2e5d3a20b43145d46ae412249e1680792275 | 2026-11-28T20:37:53Z (833s) |
| Unit suite | `bash tests/run.sh` | 0 | d26ba4e614183d5403911f8b1c68ebcc7338618f | 2026-11-29T08:35:40Z (777s) |
