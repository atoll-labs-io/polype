# Review — s225-polype-is-apache-licensed

[Story](../stories.md) · [Plan](../plans/s225-polype-is-apache-licensed.md) · [Verification](../verif/s225-polype-is-apache-licensed.md)

Method version: 0.13.4
Recorded: 2026-11-29T15:05:59+01:00

Diff reviewed: `git diff main...story/s225-polype-is-apache-licensed`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: a4dd34ad5a56a222e69af0e73a8a3e42b5f239d0

## When blocked
- Failure cause: n/a
- Missing: n/a
- Required adaptation: n/a
- Next action: n/a

## Ownership
I listed the diff with `git diff --name-only main...story/s225-polype-is-apache-licensed` and held each path against the story's `Owns`, using the overlap rule of the `review-antihallu` skill.
- [x] Every path is inside `Owns`. `LICENSE`, `README.md`, `bin/polype`, `deny.toml`, `po/Cargo.lock`, `po/Cargo.toml` and `tests/polype-is-apache-licensed.oracle.test.sh` all match an entry of `Owns`. `docs/plans/s225-…md` and `docs/verif/s225-…md` are the story's own pipeline evidence.
- [x] Nothing is outside `Owns`.
- [x] Nothing is inside another running story's `Owns`. s226 shares `po/`, `bin/polype` and `deny.toml`, but `git worktree list` shows no s226 worktree, so it is not running.
- [x] The story has an `Owns` line.

## Evidence reused
- [x] `po-gate verif-current s225-polype-is-apache-licensed` passed (exit 0), so I reused the record. It holds one unit-suite run (`bash tests/run.sh`) that exited 0. The project has no type check (`Typecheck: —`). The record's "Not proven here" says that only the `deny` workflow on the PR can show cargo-deny accepts `po` without the exemption.
- [x] `po-gate qa-current` is not required: `QA stage: —`, `Surface: —`.

## Plan
- [x] Tasks 1 to 6 are all present, and nothing lies outside the plan.
- [x] Run interdicts, one by one:
  - `method/word-budget` is not in the diff.
  - The oracle's checksum is intact (`oracle-intact` exit 0).
  - `tests/po-dependencies-checked.oracle.test.sh`, `.github/workflows/deny.yml` and `docs/ci.md` are not in the diff.
  - `po/src/` is not in the diff.
  - `po/Cargo.lock` changes only the `po` version line.
  - `po/Cargo.toml` changes only its version and gains the one `license` line.
  - In `deny.toml` only the `[licenses.private]` table is gone; `[advisories]`, with its RUSTSEC-2026-0543 ignore, is untouched.
  - Nothing under `.claude/` or `.polype/` is touched.
  - `LICENSE` differs from the official text only on line 190 (shown below).

## References
- [x] `LICENSE` matches the official Apache-2.0 text byte for byte, except appendix line 190, which now reads `   Copyright 2026 ATOLL LABS`. I checked it with `diff` against the cargo-registry copy `cmov-0.5.4/LICENSE-APACHE`, whose sha256 is `cfc7749b…3d30`, the same as apache.org. The final newline is kept.
- [x] `license = "Apache-2.0"` is a valid SPDX id and is already in `deny.toml`'s `allow`. Version 0.13.5 is consistent in all three places, and `bin/po-version-check` reports "po at 0.13.5, consistent with origin/main".
- [x] The README is at 1598 words, exactly its ceiling of 1598 (`method/word-budget`).

## Rules
- [x] The `AGENTS.md` conventions are respected: ADR-0122 (version raised) and atoll-0001 (Apache-2.0).
- [x] No accepted ADR is contradicted.

## Tests
- Oracle: `po-gate oracle-intact s225-polype-is-apache-licensed` → exit 0
- [x] Floor: `po-gate floor-guard s225-polype-is-apache-licensed main` → 0, nothing lowered.
- [x] The assertions pin the three criteria, and none of the six empty test shapes appear. The licence test puts the placeholder back and compares the checksum against apache.org's.
- [x] There are 3 tests, within the `Test budget` of 25.
- [x] Bite checks, each undone and confirmed clean with `git diff --exit-code`:
  - I put `[licenses.private] ignore = true` back into `deny.toml`. 1 failing test (`po_declares_its_license`).
  - I added a trailing space after the copyright line in `LICENSE`. 1 failing test (`license_file_is_apache`).
  - I set the `po` version in `Cargo.lock` back to 0.13.4. `tests/run.sh` stopped before any test ran, because the `--locked` build refused the mismatched lock, so the mismatch is caught either way.
  - The worktree status is clean afterwards.
- [x] The story makes no existing test useless.

## Neighbours
- [x] `bin/po-version-check` reads the three version places and passes. Nothing in `bin/`, `tests/`, `method/` or `po/src` still pins 0.13.4 apart from this story's oracle, and no doc says that `po` has no licence.

## Lenses
Lenses run: dependencies — set off by the paths `po/Cargo.lock` and `po/Cargo.toml`. It found nothing: no dependency was added, removed or bumped; only the `po` crate's own version and its `license` key changed.
- [x] The lens produced no finding.

## Findings
- minor — README.md:157 — To pay for the new line, `bin/polype-dev-install` went from "un alias pour les scripts existants" to "un alias pour les scripts". The deleted word "existants" carried the reason the alias exists (backward compatibility with older scripts). The plan's task 5 asked to remove words "without losing a fact". A wording-only finding, not worth a story.

## Not verified
- I could not check whether cargo-deny accepts `po` now that `[licenses.private]` is gone. cargo-deny is not installed here; only the `deny` workflow on the pull request proves it. A person should confirm that check is green before merging.
- End-to-end checks and the build: the project has no `E2E` or `Build` command (`—`).
- I did not compare `LICENSE` against a fresh download from apache.org. I used the local cargo-registry copy, whose sha256 matches the one the plan records for apache.org.

Max severity: minor
Ship allowed: yes
