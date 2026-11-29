# Research — s220-po-dependencies-checked

[Story](../stories.md)

Written by the planner. Track raised from `flow` to `full`: complexity 2 ≤ `Flow threshold` 3, but two escalation signals hold on the story text and after reading the code — **a new dependency** (a third-party GitHub Action, `EmbarkStudios/cargo-deny-action`, runs on every pull request) and **a technical choice that deserves an ADR** (the story's own criterion `adr_records_the_choice`). Both choices were already settled by the owner (#250 on 2026-11-26, d-0065 on 2026-11-28), so the ADR is written `accepted` and no `Technical choice: waiting for a human` line is needed.

## Structuring facts
- **Owns lists `ci.yml` and `release.yml`, but neither changes.** Since d-0065 cargo-deny runs in `.github/workflows/deny.yml`; `ci.yml` must keep only checkout, the jq install and `bin/po-ci` (`tests/ci-on-every-pr.oracle.test.sh:73-89`). Release builds already go through `bin/po-release` (`.github/workflows/release.yml:39`).
- **`release_builds_locked` already holds.** `bin/po-release:121` and `bin/polype:877` both run `cargo build --release --locked`; only the first is tested (`tests/po-prebuilt-and-verified.oracle.test.sh:123-124`). The story adds the guard for every `cargo build` of `bin/` and `.github/`, no code change.
- **A red check already blocks `/po-ship`.** `po ship push` reads every check of the pull request (`gh pr checks`, `po/src/ship/push.rs:461`) and refuses on any `fail` or `cancel` (`:466-484`), so a red `deny` job stops an automatic ship with `Forge checks: required` (`AGENTS.local.md`). A human merge is blocked only once the person adds `deny` to the required checks (`docs/ci.md:60-68`).
- **Polype has no `LICENSE` file** (repository root, `ls -a`) and `po` declares none (`po/Cargo.toml:1-5`, `publish = false`). "Incompatible license" is therefore read as "outside the reviewed allow-list of permissive licenses".

## Story
The owner wants a RustSec advisory, a yanked crate, a source other than crates.io or an incompatible license in `po`'s dependencies to turn CI red, and release builds to compile only the reviewed `Cargo.lock` (#250).
- `ci_runs_cargo_deny` — `.github/workflows/deny.yml` runs cargo-deny (advisories, sources, licenses, bans) on `po/` on every pull request; a red job blocks the merge; `ci.yml` stays a plain call of `bin/po-ci` (ADR-0105, d-0065).
- `release_builds_locked` — every release `cargo build` carries `--locked`.
- `adr_records_the_choice` — an ADR records the choice and the options turned down (cargo-vet, a one-off read, doing nothing), with why.

## Current code
- `.github/workflows/ci.yml:1-20` — `on: pull_request` (unfiltered) and `push` to `main`; `permissions: contents: read`; job `suite`: checkout pinned on `11d5960a…` (v4.4.0) with `fetch-depth: 0`, jq install, `bin/po-ci`.
- `.github/workflows/release.yml:1-40` — on `v*` tags; `bin/po-release dist` builds per platform.
- `po/Cargo.toml:1-10` — `po` 0.13.3, edition 2021, `publish = false`, no `license`; deps `serde`, `serde_json`, `chrono`.
- `po/Cargo.lock` — `version = 4` (`:3`), 44 packages, 43 with `source = "registry+https://github.com/rust-lang/crates.io-index"`, no git source. `syn` at 2.0.119 and 3.0.10.
- Licenses (`cargo metadata --locked --offline`): 37 `MIT OR Apache-2.0`, 2 `Apache-2.0 OR MIT`, 2 `MIT` (`slab`, `zmij`), `memchr` `Unlicense OR MIT`, `unicode-ident` `(MIT OR Apache-2.0) AND Unicode-3.0`, `po` none. An allow-list of `Apache-2.0`, `MIT`, `Unicode-3.0` covers every crate.
- `docs/ci.md:9-15` describes `ci.yml` and its single `suite` job; `:56-58` `Forge checks: required`; `:60-68` the person's gesture names only `suite`.
- Other `cargo build` lines: `evals/real/lib.sh:48` (`--locked`, an eval, not a release), `tests/run.sh:23` (`--locked`), `boilerplates/rust-cli/profile.md:27` (a profile's `Build` setting for other projects, not Polype's release). None is a release build of Polype.

## Attachment points
- New `deny.toml` at the repository root (in `Owns`).
- New `.github/workflows/deny.yml` (in `Owns`).
- `docs/ci.md` sections `## Où` (`:9-15`) and `## Le geste de la personne` (`:60-68`).
- `docs/decisions/ADR-0142-…` (reserved number, written by the planner).

## Verified interfaces
- `EmbarkStudios/cargo-deny-action`: tag `v2.1.5` → commit `bb119f768ea239e765aeaef5769558d4f21213aa` (`git ls-remote --tags`). Its `action.yml` at that commit: Docker action, inputs `command` (default `check`), `arguments` (default `--all-features`, placed before the command), `command-arguments` (after it), `manifest-path` (default `./Cargo.toml`, always passed), `log-level`, `rust-version`. Image `rust:1.85.0-alpine3.20`, `cargo-deny` 0.22.2, x86_64 musl binary. `entrypoint.sh` ends with `cargo-deny $*` unquoted, so space-separated values split into words.
- cargo-deny 0.22.2 docs: `-c, --config <CONFIG>` and `--locked` are common options (before `check`); `check [WHICH...]` runs all four checks when none is named. Without `--config`, the config is searched from the manifest's directory upwards (`deny.toml`, `.deny.toml`, `.cargo/deny.toml`, `.config/deny.toml`).
- cargo-deny 0.22.2 config keys (`deny.template.toml`, `docs/src/checks/advisories/cfg.md`): `[advisories] yanked` default `warn`, `unmaintained` default `workspace`, `ignore = []`; `[licenses] allow`, `confidence-threshold = 0.8`; `[licenses.private] ignore` (skips unpublished workspace members); `[bans] multiple-versions = "warn"`; `[sources] unknown-registry` and `unknown-git` default `warn`, `allow-registry = ["https://github.com/rust-lang/crates.io-index"]`, `allow-git = []`. No `version` key in 0.22.2's template.

## Traps
- **Defaults are too soft.** `unknown-registry`, `unknown-git` and `yanked` default to `warn`: without `deny`, a foreign source or a yanked crate leaves the job green.
- **`po` has no license**: without `[licenses.private] ignore = true` the licenses check fails on `po` itself.
- **Two `syn`**: `multiple-versions = "deny"` would fail today; keep `warn`.
- **The action cannot run locally** (cargo-deny is not installed here, `cargo deny` → "no such command"), and `tests/run.sh` does not run it. The only proof that `deny.toml` parses and passes is the `deny` check on the story's pull request, which `/po-ship` waits for.
- **A new advisory turns every PR red**, unrelated ones included; fixing it changes `po/Cargo.lock`, which raises `po`'s version (ADR-0122, `docs/ci.md:7`). Recorded in ADR-0142.
- **Forgejo** (ADR-0105): a Docker action may need adapting there (#75). Noted in the ADR.
- Tests that read workflows: `tests/ci-on-every-pr.oracle.test.sh` and `tests/po-change-needs-a-version.oracle.test.sh:5` read `ci.yml` only; `tests/first-release-holds*.sh` and `tests/release-tests-survive-landed-sums.oracle.test.sh:41` copy `.github/` and read `release.yml` only. A new `deny.yml` breaks none of them.

## Open questions
- Whether to run deny on a schedule as well, so an advisory shows up between pull requests: not asked by the story, left out; noted in ADR-0142.
- Polype ships no `LICENSE` file: the owner may want one. Outside this story; worth an issue.

## Complexity
2 → 2. Two new config files, one doc section, one test file; no code.

## Split
—
