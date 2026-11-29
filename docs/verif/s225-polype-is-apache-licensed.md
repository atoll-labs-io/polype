# Verification — s225-polype-is-apache-licensed

[Story](../stories.md) · [Plan](../plans/s225-polype-is-apache-licensed.md)

Tree: 8660c8bf4225beb3ce4be76a45c8f5938641f7fd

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
Whether cargo-deny accepts `po` without the `[licenses.private]` exemption: only the `deny` workflow on the pull request proves it (cargo-deny is not installed here). End to end and build are deferred to ship.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 0 | 567123c7d56a297d6224cb9565e35b554c9503be | 2026-11-29T14:03:42Z (804s) |
