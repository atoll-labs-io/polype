# Review — s220-po-dependencies-checked

[Story](../stories.md) · [Plan](../plans/s220-po-dependencies-checked.md) · [Verification](../verif/s220-po-dependencies-checked.md)

Method version: 0.13.0
Recorded: 2026-11-28T21:41:12+01:00

Diff reviewed: `git diff main...story/s220-po-dependencies-checked`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 33099f001797ab3cbdc3dde2e5978210eb5b9b33

## When blocked
- Failure cause: —
- Missing: —
- Required adaptation: —
- Next action: —

## Ownership
Diff listed with `git diff --name-only main...story/s220-po-dependencies-checked`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path is inside `Owns`. `deny.toml`, `.github/workflows/deny.yml` and `docs/ci.md` are file entries, and `tests/po-dependencies-checked.oracle.test.sh` is one too. `docs/decisions/ADR-0142-…` falls under the folder entry `docs/decisions/`; it is also an added ADR that the plan names. The plan, research and verification files are the story's own evidence.
- [x] No path is outside `Owns`.
- [x] No path is inside another running story's `Owns`.
- [x] The story has an `Owns` line.

## Evidence reused
- [x] `po-gate verif-current s220-po-dependencies-checked` → exit 0, so the record is reused: `bash tests/run.sh` exited 0 on code equal to `Tree:`. The project has no `Typecheck` command (`—`). I read the record's "Not proven here": cargo-deny's acceptance of `deny.toml` is proven only by the forge's `deny` check.
- [x] `po-gate qa-current` → not required, because `QA stage` is `—` and the story does not go to QA.

## Plan
- [x] Tasks 1 to 4 are all present (`deny.toml`, `deny.yml`, `docs/ci.md`, a full-suite run recorded through `po-run`), and nothing in the diff falls outside the plan.
- [x] Each run interdict holds:
  - `ci.yml` and `release.yml` have an empty diff.
  - `po/`, `bin/` and `method/` have an empty diff.
  - ADR-0142 is new, no other ADR changed, and ADR-0105 is not superseded.
  - The oracle checksum matches `2094719617 6475`, and `ci-on-every-pr.oracle.test.sh` is unchanged.
  - No `tests/po-dependencies-checked.test.sh` was created.
  - `po/Cargo.lock` has an empty diff.
  - `deny.yml` has no `schedule:` trigger.

## References
- [x] Every key and flag was confirmed against upstream at tag `0.22.2`, fetched read-only:
  - `-c, --config` and `--locked` are common options placed before the subcommand (`docs/src/cli/common.md`; in `src/cargo-deny/main.rs`, `CONFIG_PATH` and `locked` belong to `GraphContext`).
  - In `checks/advisories/cfg.md`, `yanked` defaults to `warn`, so setting `deny` is needed.
  - `[licenses.private] ignore`, `[bans] multiple-versions` and the `[sources]` keys all appear in `deny.template.toml`.
  - At the pinned commit, `action.yml` orders the arguments `--log-level`, `--manifest-path`, `arguments`, `command`, `command-arguments`. The command that runs is therefore `cargo-deny --log-level warn --manifest-path po/Cargo.toml --all-features --locked --config deny.toml check advisories bans licenses sources`, which is valid for 0.22.2. The Dockerfile at that commit installs cargo-deny 0.22.2.
  - `bin/po-release:121` and `bin/polype:877` both carry `--locked`.
  - `actions/checkout@11d5960a…` is the same pin `ci.yml` uses.
  - `po/Cargo.toml` has `publish = false` and no license, which is what `licenses.private ignore = true` covers.
  - `po/Cargo.lock` has 44 packages and no source other than crates.io.
- [x] No value only looks right:
  - The license allow-list covers every license string the research recorded. `memchr`'s `Unlicense OR MIT` is satisfied by `MIT`.
  - `multiple-versions = "warn"` matches the two `syn` versions in the lockfile.

## Rules
- [x] `AGENTS.md` conventions are respected: the docs are in French, and the config comments are in English, sparse and say why.
- [x] No accepted ADR is contradicted. `ci.yml` is still a plain call of `bin/po-ci` (ADR-0105). ADR-0142 lists the three options the criterion names (cargo-vet, a one-off read, doing nothing) with the reason each was turned down, plus forms A and B, so `adr_records_the_choice` holds on reading.

## Tests
- Oracle: `po-gate oracle-intact s220-po-dependencies-checked` → exit 0
- [x] Floor: `po-gate floor-guard s220-po-dependencies-checked main` → 0, nothing lowered.
- [x] Oracle: `po-gate oracle-intact` → 0, and the `## Oracle changes` table is empty.
- [x] The assertions pin `ci_runs_cargo_deny` and `release_builds_locked`. None of the six empty test shapes appears: the tests read the real files that GitHub, cargo-deny and the installer read.
- [x] Two tests, within `Test budget` 25.
- [x] Bite, each mutation undone and `git diff --exit-code` clean after each one:
  - `yanked = "deny"` → `"warn"` in `deny.toml`: 1 failing test (`ci_runs_cargo_deny`).
  - `--locked` removed from `bin/polype:877`: 1 failing test (`release_builds_locked`).
  - `advisories` dropped from `command-arguments`: 1 failing test (`ci_runs_cargo_deny`).
- [x] The story made no test useless.

## Neighbours
- [x] Callers and readers checked, nothing broken:
  - The tests that read `.github/` (`ci-on-every-pr`, `po-change-needs-a-version`, `release-tests-survive-landed-sums`, `first-release-holds*`) read only `ci.yml` and `release.yml`.
  - `po ship push` (`po/src/ship/push.rs:451-490`) refuses on any `fail` or `cancel` check and waits until all checks pass or are skipped, so a red `deny` blocks an automatic ship, as ADR-0142 says.
  - The full suite is green per the record.

## Lenses
Lenses run: dependencies — a new third-party GitHub Action, `EmbarkStudios/cargo-deny-action`, added in `.github/workflows/deny.yml`
- [x] Each lens finding is graded and listed under Findings. This is a single new dependency, and the plan's `## Reuse` gives its reason. As a new addition it has no old version, so there is no changelog to read. I read its Docker build and entrypoint at the pinned commit.

## Findings
Security findings: 1 — decision d-0067

## Not verified
- **Whether tag `v2.1.5` of `EmbarkStudios/cargo-deny-action` resolves to `bb119f76…`, and `v4.4.0` of `actions/checkout` to `11d5960a…`.** `po-bounds` refused `git ls-remote --tags` in reviewer mode. I did not try another route. I did read files at the pinned action commit, which shows the commit exists, but not the tag mapping. A person can run `git ls-remote --tags https://github.com/EmbarkStudios/cargo-deny-action v2.1.5` to check.
- **Whether cargo-deny 0.22.2 accepts `deny.toml` and passes on today's lockfile.** cargo-deny is not installed here, and the project's `Test` command does not run it. Only the `deny` check on the story's pull request proves it. That run must pass before landing, and `/po-ship` waits for it under `Forge checks: required`.
- **Whether `deny` is a required check in `main`'s branch protection.** That is a person's step, described in `docs/ci.md`. Until it is done, only a `/po-ship` merge waits for the check.
- **Whether the Docker action runs on Forgejo Actions (#75).** It was not tried; ADR-0142 notes it.
- The project has no `Typecheck`, `E2E` or `Build` command (`—`), so none was run.

Max severity: minor
Ship allowed: yes

Method version: 0.13.0
Recorded: 2026-11-29T09:38:05+01:00

Diff reviewed: `git diff main...story/s220-po-dependencies-checked`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 1
Reviewed tree: e9861fe525998ebbab61bb28434f411c1293fa1f

## When blocked
- Failure cause: —
- Missing: —
- Required adaptation: —
- Next action: —

## Ownership
Diff listed with `git diff --name-only main...story/s220-po-dependencies-checked`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path is inside `Owns`:
  - `deny.toml`, `.github/workflows/deny.yml`, `docs/ci.md` and `tests/po-dependencies-checked.oracle.test.sh` are file entries.
  - `docs/decisions/ADR-0142-…` is under the folder entry `docs/decisions/`. It is also an added ADR that the plan names.
  - The research, plan, verification and review files are the story's own evidence.
- [x] No path is outside `Owns`.
- [x] No path is inside another running story's `Owns`. `git worktree list` shows only the root worktree and this one.
- [x] The story has an `Owns` line.

## Evidence reused
- [x] `po-gate verif-current s220-po-dependencies-checked` → exit 0, so the record is reused. The fix run added a second `po-run` row: `bash tests/run.sh`, exit 0, at 2026-11-29T08:35:40Z, on the code after the fix. The project has no `Typecheck` command (`—`). The record's "Not proven here" says cargo-deny's acceptance of `deny.toml` is proven only by the forge's `deny` check.
- [x] `po-gate qa-current` is not required: `QA stage` is `—`, so the story does not go to QA.

## Plan
- [x] Tasks 1 to 4 are present. The fix commit `0eb25d2` changes only `deny.toml`: `ignore = []` becomes `ignore = ["RUSTSEC-2026-0543"]`, with a comment giving the reason and owner decision d-0068.
  - Task 1 said to leave `ignore` empty. The plan's `## The pivot` foresaw this case: an advisory the research did not see "is fixed by a `deny.toml` line with its reason, never `continue-on-error` or a dropped check".
  - The owner chose option `a` in d-0068 (answered, and consumed with ref `deny.toml`). The change follows that choice.
- [x] Each run interdict still holds:
  - The fix touched neither `ci.yml` nor `release.yml`.
  - `po/`, `bin/` and `method/` are unchanged.
  - ADR-0142 is unchanged and no other ADR changed.
  - The oracle sum is intact, per `oracle-intact`.
  - No `tests/po-dependencies-checked.test.sh` was created.
  - `po/Cargo.lock` is unchanged.
  - `deny.yml` has no `schedule:` trigger.
  - No check was dropped and no `continue-on-error` was added.

## References
- [x] The forge's `deny` run on PR #570 (run 46188821022, read with `gh run view --log-failed`) confirms what the first review could not:
  - cargo-deny accepts `deny.toml`.
  - `bans`, `licenses` and `sources` pass. `bans` passes with only the expected `syn` duplicate warning.
  - `advisories` failed on exactly one entry, `error[unmaintained]` for chrono, ID RUSTSEC-2026-0543. That is the ID the fix ignores. I treated the log as data.
- [x] chrono is a direct dependency of `po` (`po/Cargo.toml:10`), which matches the reason in the comment. `ignore` accepts plain advisory IDs in cargo-deny 0.22.2's `[advisories]` section. The first review checked the rest of the keys against the 0.22.2 template.

## Rules
- [x] `AGENTS.md` conventions are respected: the config comment is in English, short, and gives the why. The commit message is in English.
- [x] No accepted ADR is contradicted. ADR-0142's consequences name "ignorer l'avis dans `deny.toml` avec sa raison" as the expected answer to a new advisory, and `docs/ci.md` says the same. ADR-0142 lists the three options the criterion names, each with its reason, so `adr_records_the_choice` holds on reading.

## Tests
- Oracle: `po-gate oracle-intact s220-po-dependencies-checked` → exit 0
- [x] Floor: `po-gate floor-guard s220-po-dependencies-checked main` → 0, nothing lowered.
- [x] Oracle: `po-gate oracle-intact s220-po-dependencies-checked` → 0, and the `## Oracle changes` table is empty.
- [x] The assertions pin `ci_runs_cargo_deny` and `release_builds_locked` against the real files that GitHub, cargo-deny and the installer read. None of the six empty test shapes appears.
- [x] Two tests, within `Test budget` 25.
- [x] Bite: `unknown-git = "deny"` → `"warn"` in `deny.toml` → 1 failing test (`ci_runs_cargo_deny`). Undone with `git checkout -- deny.toml`, and `git diff --exit-code deny.toml` was clean. The first review's three bites (yanked, `--locked`, `advisories`) cover code the fix did not touch.
- [x] The story made no test useless. Note: the oracle does not look at the `[advisories] ignore` list. ADR-0142 allows ignoring an advisory with its reason, so whether an ignore line is acceptable is judged by reading and by the owner, not by a test.

## Neighbours
- [x] The fix changes only `deny.toml`, and `deny.yml` is its only reader. The first review found no other neighbours: the `.github/` tests read only `ci.yml` and `release.yml`, and `po ship push` waits on every forge check.

## Lenses
Lenses run: dependencies — triggered by the new third-party action `EmbarkStudios/cargo-deny-action` in `.github/workflows/deny.yml`, and by the fix's advisory exception for the existing dependency chrono in `deny.toml`.
- [x] Each lens finding is graded and listed under Findings.
  - The ignore covers one advisory ID, not a whole class, and it is an unmaintained notice, not a vulnerability.
  - The owner decided it in d-0068; option `c`, downgrading every unmaintained advisory, was turned down.
  - No dependency was added or bumped by the fix.

## Findings
Security findings: 1 — decision d-0069
Security findings: 1, marked again. The previous review's decision d-0067 (answered `ship-later`) is not lifted: `.github/workflows/deny.yml` is unchanged since that review.

## Not verified
- **Whether the `deny` check passes on the fixed tree.** PR #570's head is `4bb5113…`, not the story's `0eb25d2`. Its `deny` check is the failing run read above. The fix has not been pushed and checked on the forge yet.
  - The log makes a pass likely: the only error was the ignored ID.
  - It is still not proven. `/po-ship` must see `deny` green under `Forge checks: required` before merging.
- **Whether tag `v2.1.5` of the action resolves to `bb119f76…`, and tag `v4.4.0` of checkout to `11d5960a…`.** This review did not check the tag-to-commit mapping. A person can run `git ls-remote --tags https://github.com/EmbarkStudios/cargo-deny-action v2.1.5` to check.
- **Whether `deny` is a required check in `main`'s branch protection.** That is a person's step, described in `docs/ci.md`.
- **Whether the follow-up for chrono exists.** Option `a` of d-0068 calls for a story or issue to move `po` to jiff or time. Filing it is the lead's job, outside this diff, and I did not check that it was filed. Until it lands, chrono stays unmaintained in `po`.
- **Whether the Docker action runs on Forgejo Actions (#75).** Not tried.
- The project has no `Typecheck`, `E2E` or `Build` command (`—`), so none was run.

Max severity: minor
Ship allowed: yes
