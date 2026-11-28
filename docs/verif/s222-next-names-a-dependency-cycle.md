# Verification — s222-next-names-a-dependency-cycle

[Story](../stories.md) · [Plan](../plans/s222-next-names-a-dependency-cycle.md)

The link line under the title is part of this template: it is copied with it, never edited after the copy, and is not one of the implementer's lines.

Tree: 11472692e17f51c4b6b0a3cb18dc0a42172b03f8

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
| `tests/next-names-a-dependency-cycle.oracle.test.sh` | `test_cycle_is_a_stop` awaits `dependency cycle` for both lanes instead of the `<a> -> <b> -> <a>` path | every `ask` reason must be a literal a stop journey reaches (`tests/journey/journey.sh:201-212`); lead's decision of 2026-11-28 |
| `tests/fixtures/driver-cases/ready-set.cases` | case 21 awaits the same reason | same |

## Not proven here
End to end and build do not exist here. The PO_SUMS of the release are not touched: they change at release time.

Verification status: complete

## Runs
Written by `po-run`, one row per launch. Never edit, reorder or delete a row.

| Check | Command | Exit | Tree | Time (UTC) |
| --- | --- | --- | --- | --- |
| Unit suite | `bash tests/run.sh` | 1 | c8e5721db54d22034bc51bc06e2710648a4d41f0 | 2026-11-28T13:05:32Z (799s) |
| Unit suite | `bash tests/run.sh` | 0 | 271046d9c97452eaa8d9fde6e2a92f5a55849594 | 2026-11-28T14:01:02Z (738s) |
