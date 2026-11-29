---
validated: yes
---
# Plan — s220-po-dependencies-checked

[Story](../stories.md) · [Research](../research/s220-po-dependencies-checked.md)

Branch `story/s220-po-dependencies-checked`. Read `docs/research/s220-po-dependencies-checked.md` first; this plan builds on it without repeating it. Track `full`, raised from `flow` by the planner: a new dependency (a third-party GitHub Action) and a choice that deserves an ADR, both already settled by the owner.

## Story
A RustSec advisory, a yanked crate, a source other than crates.io or a license outside the reviewed list in `po`'s dependencies turns CI red; release builds compile only the reviewed `Cargo.lock` (#250).
- `ci_runs_cargo_deny` — `.github/workflows/deny.yml` runs cargo-deny (advisories, sources, licenses, bans) on `po/` on every pull request, a red job blocks the merge, `ci.yml` stays a plain call of `bin/po-ci` (ADR-0105, d-0065).
- `release_builds_locked` — every release `cargo build` carries `--locked`.
- `adr_records_the_choice` — an ADR records the choice and the options turned down, with why.

ADR-0142 (`docs/decisions/ADR-0142-les-dependances-de-po-passent-par-cargo-deny-a-chaque-pull-request.md`, `status: accepted`) is already written by the planner from the owner's decisions of 2026-11-26 (#250) and 2026-11-28 (d-0065). No technical choice is left open.

## Reuse
No new code: two configuration files read by an existing tool, one doc section.

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| `deny.yml` | the official `EmbarkStudios/cargo-deny-action`, pinned on a commit; its layout copies `ci.yml:1-20` (triggers, `permissions`, pinned checkout) | nothing in the repository checks dependencies; installing cargo-deny by hand in a `run:` step would add a download and a version to keep in step |
| `deny.toml` | cargo-deny's own configuration format | — |

## Acceptance tests
`adr_records_the_choice` speaks to a person, not a script: no oracle test; the reviewer reads ADR-0142 against the criterion (the three options turned down are there, with why). Two tests, within `Test budget` 25.

| Oracle file | cksum |
| --- | --- |
| `tests/po-dependencies-checked.oracle.test.sh` | `2094719617 6475` |

| Criterion | Test |
| --- | --- |
| `ci_runs_cargo_deny` | `test_ci_runs_cargo_deny`: `deny.yml` runs on unfiltered `pull_request`, top-level read-only `permissions`, no `continue-on-error`, `runs-on: ubuntu-*`, every `uses:` pinned on 40 hex, exactly one `EmbarkStudios/cargo-deny-action@<sha>` step whose `with:` has `manifest-path: po/Cargo.toml`, `--config deny.toml` in `arguments`, `command` absent or `check`, `command-arguments` absent or naming all four checks with no `-A`/`-W`; `deny.toml` has `[sources] unknown-registry = "deny"`, `unknown-git = "deny"`, no `allow-git` entry, no registry but crates.io, `[advisories] yanked = "deny"`, a non-empty `[licenses] allow` with no GPL-family, SSPL, EUPL or OSL entry. `ci.yml` staying plain is held by the existing `tests/ci-on-every-pr.oracle.test.sh` (`test_workflow_only_calls_the_entry`). |
| `release_builds_locked` | `test_release_builds_locked`: every non-comment `cargo build` line of `bin/` and `.github/` carries `--locked`, and `bin/po-release` and `bin/polype` are among them. Passes on the start point (regression guard); fails when `--locked` leaves either line. |
| `adr_records_the_choice` | — no test: the ADR is read by people; the reviewer judges it by reading. Candidate for a `po-eval` control arm (#208): none useful, the ADR is written once. |

On the start point `test_ci_runs_cargo_deny` fails ("missing file: .github/workflows/deny.yml"); the planner checked it against a throwaway copy holding the files of tasks 1 and 2: it passes, and fails on each of these mutations — `unknown-git = "warn"`, `yanked = "warn"`, a `GPL-3.0` entry, an `allow-git` entry, `@v2` instead of the sha, no `--config deny.toml`, `advisories` left out, a `branches:` filter on `pull_request`, another `manifest-path`, `continue-on-error: true`. `test_release_builds_locked` fails when `--locked` is removed from `bin/polype:877` or `bin/po-release:121`.

## Tasks
1. [x] **`deny.toml`** at the repository root, from the keys of the 0.22.2 template (research, "Verified interfaces"), nothing else. Comments in English, sparse, only the why:
   - `[advisories]`: `yanked = "deny"`; leave `ignore` empty and the other keys at their defaults (vulnerabilities always fail).
   - `[licenses]`: `allow = ["Apache-2.0", "MIT", "Unicode-3.0"]` (covers every crate of today's lockfile, research "Current code"); `[licenses.private]` `ignore = true` (`po` is `publish = false` and declares no license).
   - `[bans]`: `multiple-versions = "warn"` (two `syn` today).
   - `[sources]`: `unknown-registry = "deny"`, `unknown-git = "deny"`, `allow-registry = ["https://github.com/rust-lang/crates.io-index"]`, `allow-git = []`.
   No `version` key. Test: `bash tests/run.sh po-dependencies-checked.oracle.test.sh` (the `deny.toml` half of `test_ci_runs_cargo_deny`).
2. [x] **`.github/workflows/deny.yml`**: `name: deny`; `on:` `pull_request:` (no filter) and `push:` `branches: [main]`, as `ci.yml:3-6`; `permissions: contents: read`; one job `deny`, `runs-on: ubuntu-latest` (the action is a Docker image with an x86_64 binary); steps: `actions/checkout@11d5960a326750d5838078e36cf38b85af677262 # v4.4.0` (no `fetch-depth`), then `EmbarkStudios/cargo-deny-action@bb119f768ea239e765aeaef5769558d4f21213aa # v2.1.5` with `manifest-path: po/Cargo.toml`, `arguments: --all-features --locked --config deny.toml`, `command: check`, `command-arguments: advisories bans licenses sources`. Test: `bash tests/run.sh po-dependencies-checked.oracle.test.sh ci-on-every-pr.oracle.test.sh`.
3. [x] **`docs/ci.md`** (French, like the file): in `## Où` (`:9-15`), a short paragraph saying that `.github/workflows/deny.yml` runs `cargo-deny check` on `po/` at each pull request and push on `main`, in its own job `deny` so `ci.yml` stays a plain call of `bin/po-ci` (ADR-0105); what makes it red (RustSec advisory, yanked crate, source other than crates.io, license outside `deny.toml`'s list); that the action and checkout are pinned on commits; that a new advisory turns every pull request red until the crate is updated (which raises `po`'s version, ADR-0122) or the advisory is ignored in `deny.toml` with its reason; a link to ADR-0142. In `## Le geste de la personne` (`:60-68`), step 3 adds the checks `suite` and `deny`, and the last line says both are offered only after running once. No test: a page read by people; the reviewer reads it.
4. [x] **Full suite** through `po-run` as `/po-execute` says (`Full suite: execute-end`), then commit. The `deny` check of the story's pull request is the first real run of cargo-deny on this config; `/po-ship` waits for it (`Forge checks: required`).

## Scene viewpoints
—

## Run interdicts
- `.github/workflows/ci.yml` and `.github/workflows/release.yml` end with an empty diff, though `Owns` lists them (d-0065: `ci.yml` stays a plain call of `bin/po-ci`; release builds already go through `bin/po-release`).
- `po/`, `bin/`, `method/` end with an empty diff (story note: "Ne touche pas à `po/`"; `bin/` already has `--locked`).
- `docs/decisions/ADR-0142-…` ends as the planner wrote it, and no other ADR changes (ADR-0105 is not superseded).
- `tests/po-dependencies-checked.oracle.test.sh` keeps its sum; `tests/ci-on-every-pr.oracle.test.sh` is not changed. No `tests/po-dependencies-checked.test.sh` is created unless it holds a test.
- No `cargo install cargo-deny`, no `cargo update`: `po/Cargo.lock` ends with an empty diff.
- No scheduled trigger (`schedule:`) in `deny.yml`: not asked by the story.

## The pivot
Everything rests on cargo-deny 0.22.2, inside the pinned action, accepting `deny.toml` and passing on today's lockfile — and nobody can run it before the pull request. Ways it could be wrong:
- A key of `deny.toml` is unknown or misplaced for 0.22.2: compare each key with `deny.template.toml` at tag `0.22.2` of `EmbarkStudios/cargo-deny`; the `deny` check of the pull request fails with a config error.
- A license or a crate trips a check the research did not see (an advisory published since 2026-11-28, a license string the SPDX parser reads otherwise): the `deny` job's log names it; the fix is a `deny.toml` line with its reason, never `continue-on-error` or a dropped check.
- The `arguments`/`command-arguments` split puts `--config` after `check`: compare with `entrypoint.sh` at the pinned commit (`cargo-deny $*`, inputs ordered `--log-level`, `--manifest-path`, `arguments`, `command`, `command-arguments`).

## Files touched
- `deny.toml` (new)
- `.github/workflows/deny.yml` (new)
- `docs/ci.md`
- already written by the planner: `docs/research/s220-po-dependencies-checked.md`, this plan, `docs/decisions/ADR-0142-les-dependances-de-po-passent-par-cargo-deny-a-chaque-pull-request.md`, `tests/po-dependencies-checked.oracle.test.sh`

## Test strategy
Automated, two tests in the oracle file, both reading files a tool reads (GitHub reads `deny.yml`, cargo-deny reads `deny.toml`, the release and installer run `bin/`):
- `test_ci_runs_cargo_deny` — the workflow's shape and the config's lint levels.
- `test_release_builds_locked` — the `--locked` guard over `bin/` and `.github/`.
Kept green untouched: `tests/ci-on-every-pr.oracle.test.sh` (`ci.yml` stays plain), `tests/po-prebuilt-and-verified.oracle.test.sh`.
Not tested here, by design: whether cargo-deny accepts the config, which only the `deny` check on the forge proves; the ADR and `docs/ci.md`, read by the reviewer.

## Done when
One commit `s220-po-dependencies-checked: Les dépendances de \`po\` sont vérifiées à chaque pull request` landed through a pull request whose `suite` and `deny` checks pass; the full suite green; a review with no open critical finding; nothing to deploy.
