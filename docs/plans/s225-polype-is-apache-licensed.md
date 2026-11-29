---
track: flow
validated: yes
---
# Plan (short track) — s225-polype-is-apache-licensed

[Story](../stories.md)

Branch `story/s225-polype-is-apache-licensed`. Owner's decisions (2026-11-29, #567): Apache-2.0, copyright holder "ATOLL LABS". No human reviewed this plan (`Plan validation: autonomous`).

## Verified facts
- **Trap the story does not name: the README sits exactly on its word ceiling.** `method/word-budget:66` gives `../README.md 1598`, and `LC_ALL=C awk '{n+=NF}' README.md` counts 1598 today. `bin/po-lint` fails above it, and `tests/cli-api-profiles.test.sh:56-57` runs `po-lint` in the suite. Raising the ceiling needs an owner decision `d-NNNN` and an edit of `method/word-budget`, outside `Owns`. So the README line must be paid for by removing as many words elsewhere in `README.md`.
- No `LICENSE` at the repository root today (`ls` of the worktree root: `AGENTS.local.md AGENTS.md README.md bin boilerplates deny.toml docs evals method po tests`).
- `po/Cargo.toml:1-5`: `[package]` holds `name`, `version = "0.13.4"`, `edition`, `publish = false`, and no `license` key.
- `deny.toml:8-13`: `[licenses] allow = ["Apache-2.0", "MIT", "Unicode-3.0"]`, then `[licenses.private]` with the comment `# po is publish = false and declares no license.` and `ignore = true`. Apache-2.0 is already allowed, as the story says.
- Version lives in three places, raised together on every `po/` change (ADR-0122): `po/Cargo.toml:3`, `po/Cargo.lock:165` (the `version` after `name = "po"` at `:164`), `bin/polype:28` `POLYPE_VERSION="0.13.4"`. `bin/po-version-check:33-37` reads those three. The last raise (f9ae0ae, s223) touched exactly those three lines.
- The official text: `https://www.apache.org/licenses/LICENSE-2.0.txt`, 202 lines, 11358 bytes, `cksum` `1627374496 11358`, sha256 `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30`. Its appendix line 190 reads `   Copyright [yyyy] [name of copyright owner]` (three leading spaces). A byte-identical copy is on this machine: `~/.cargo/registry/src/index.crates.io-*/cmov-0.5.4/LICENSE-APACHE`. `/usr/share/licenses/spdx/Apache-2.0.txt` is a reflowed SPDX version (73 lines): **not** the one to take.
- **The caller's worry is unfounded**: no test outside `Owns` pins the absence of a licence. `tests/po-dependencies-checked.oracle.test.sh:96-99` reads only `[licenses] allow` (non-empty, no copyleft); nothing reads `[licenses.private]`. `grep -rln -i licen tests/` finds only that file and boilerplate-profile tests, which read `boilerplates/`. Nothing in `bin/` or `tests/` refers to a root `LICENSE`.
- `docs/ci.md:15` speaks of "une licence hors de la liste de `deny.toml`", which stays true; no doc says `po` declares no licence, so none goes stale.
- cargo-deny is not installed on this machine: only the `deny` workflow (`.github/workflows/deny.yml`) proves the check passes with `po` no longer exempted.

## Escalation signals

| Signal | Before reading the code | After reading the code |
| --- | --- | --- |
| Migration | absent — story text, no data | absent — no persisted format touched |
| New screen | absent — `Surface: —` | absent — no UI in the diff |
| Authorization or tenant scope | absent — story text | absent — `deny.toml` is a CI config, not an access rule |
| API contract | absent — story text | absent — `po`'s commands and JSON unchanged; only a manifest key |
| New dependency | absent — story text | absent — `po/Cargo.toml:7-10` unchanged |
| Technical choice that deserves an ADR | absent — licence and holder already decided by the owner (#567, atoll-0001) | absent — removing `[licenses.private]` follows from the criterion, no option left open |
| Defect to fix (`Fixes` or `Corrige` line) | absent — no such line in the story | absent |

## Story
As the owner, the repository carries an Apache-2.0 licence in the name of ATOLL LABS, `po` declares it and cargo-deny checks dependencies against it.
- `license_file_is_apache` — root `LICENSE` is the Apache-2.0 text, with the line "Copyright 2026 ATOLL LABS".
- `po_declares_its_license` — `po/Cargo.toml` declares `license = "Apache-2.0"`, and `deny.toml` no longer exempts `po` (`[licenses.private]`).
- `version_raised` — `po`'s version goes up (ADR-0122).

## Reuse
No new code: one text file copied verbatim, one manifest key, one TOML table removed, three version strings, one README line.

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/polype-is-apache-licensed.oracle.test.sh` | `2885752539 3252` |

| Criterion | Test |
| --- | --- |
| `license_file_is_apache` | `test_license_file_is_apache` — exactly one line `^[[:space:]]*Copyright 2026 ATOLL LABS$`, no placeholder left; with the placeholder put back on that line, `cksum` must equal the apache.org text's `1627374496 11358` |
| `po_declares_its_license` | `test_po_declares_its_license` — `[package] license` is `Apache-2.0`; `[licenses.private] ignore` is not `true`; `allow` still holds `Apache-2.0`; no exception names `po` |
| `version_raised` | `test_version_raised` — the three versions agree and are above 0.13.4 |

Checked by the planner on a scratch copy outside the worktree: all three fail on the current tree, pass once the tasks below are applied, and the licence test turns red on a trailing space after the copyright line and on one word changed in the body.

## Tasks
1. [x] Create `LICENSE` at the root: copy the apache.org text byte for byte (the cargo-registry copy above, or a download checked against the sha256), and change only appendix line 190 to `   Copyright 2026 ATOLL LABS`, keeping its three leading spaces and the file's final newline. — `test_license_file_is_apache`.
2. [x] In `po/Cargo.toml` `[package]`, add `license = "Apache-2.0"` (after `publish = false`). — `test_po_declares_its_license`.
3. [x] In `deny.toml`, delete the whole `[licenses.private]` table, its comment and `ignore = true`, leaving a single blank line between `[licenses]` and `[bans]`. Do not touch `allow` or any other table. — `test_po_declares_its_license`; `tests/po-dependencies-checked.oracle.test.sh` stays green.
4. [x] Raise `po` to `0.13.5` in `po/Cargo.toml:3`, `po/Cargo.lock:165` and `bin/polype:28`, by hand on those three lines (no `cargo update`). — `test_version_raised`; `bin/po-version-check` passes.
5. [x] `README.md`: one line saying the repository is under Apache-2.0, ATOLL LABS, pointing at `LICENSE` — for instance a bullet `` - `LICENSE` — la licence Apache-2.0 d'ATOLL LABS. `` in `## Dans le dépôt`, in French like the rest. Remove at least as many words elsewhere in `README.md` without losing a fact (e.g. a redundant clause), so `LC_ALL=C awk '{n+=NF} END{print n}' README.md` stays ≤ 1598. Leave the sections that `tests/readme-onboarding.test.sh` reads (`## Démarrage rapide`, `## Ce que Polype fait de ta configuration`) as they are. — `tests/cli-api-profiles.test.sh` (`po-lint`) fails above the ceiling.
6. [x] Run the oracle file, then the full suite through `po-run`.

## Scene viewpoints
—

## Run interdicts
- `method/word-budget`: empty diff (the ceiling is not raised).
- `tests/polype-is-apache-licensed.oracle.test.sh`: sum unchanged (`2885752539 3252`).
- `tests/po-dependencies-checked.oracle.test.sh`, `.github/workflows/deny.yml`, `docs/ci.md`: empty diff.
- `po/src/`: empty diff; `po/Cargo.lock` changes on line 165 only; `po/Cargo.toml` gains one line and changes its version, nothing else.
- `deny.toml`: only the `[licenses.private]` table goes; `[advisories]` and its RUSTSEC-2026-0543 ignore stay (s226 owns that).
- No `cargo update`, no edit under `.claude/` or `.polype/`.
- `LICENSE`: no word of the apache.org text reworded, reflowed or translated.

## Files touched
`LICENSE` (new), `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype`, `deny.toml`, `README.md`, `tests/polype-is-apache-licensed.oracle.test.sh` (already written).

## Test strategy
Three oracle tests, one per criterion, well within `Test budget: 25`; no other test file (none would hold a test, and `tests/run.sh` fails an empty file). The README line is not in a criterion and speaks to a reader: the reviewer judges it by reading; its word ceiling is already held by `po-lint` in the suite. Whether cargo-deny accepts `po` once checked is proven only by the `deny` workflow on the pull request, not locally.

## Done when
The three oracle tests and the full suite are green, `bin/po-version-check` passes, the `deny` workflow is green on the pull request, a review with no open critical finding, one commit landed through a pull request.
