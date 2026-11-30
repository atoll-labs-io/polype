# Review — s231-setup-writes-the-session-model

[Story](../stories.md) · [Plan](../plans/s231-setup-writes-the-session-model.md) · [Verification](../verif/s231-setup-writes-the-session-model.md)

Method version: 0.13.4
Recorded: 2026-11-30T18:27:55+01:00

Diff reviewed: `git diff main...story/s231-setup-writes-the-session-model`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 55039db573d628e51572bbd6d8d2dd7f0c74abf5

## Ownership
Diff listed with `git diff --name-only main...story/s231-setup-writes-the-session-model`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path inside `Owns`: `bin/polype`, `method/commands/po-setup.md`, `method/templates/agents-local.md`, `docs/installation.md`, the two test files are listed; ADR-0149 is added (status `A`) under `docs/decisions/`, which `Owns` lists and the plan names; research, plan, verif and `docs/tokens/<id>.md` are the story's own evidence (`method/AGENTS.md`, Law 4, lists `docs/tokens/<id>.md`).
- [x] Outside `Owns` → major: none
- [x] Inside another running story's `Owns` → critical: none (`git worktree list` shows no other story worktree)
- [x] No `Owns` line on this story: not the case

## Evidence reused
- [x] `po-gate verif-current s231-setup-writes-the-session-model` → exit 0, record reused: `bash tests/run.sh` exit 0 on tree `0ce54fd…`; `Typecheck: —`, the project has none. `po-lint` was run by hand per the record, not through `po-run`.
- [x] `po-gate qa-current` → not required: `QA stage: —`, the story does not go to QA.

## Plan
- [x] Each task present (1 to 7); nothing outside the plan beyond word trims in `method/templates/agents-local.md` the plan's task 4 allows (the `Decision inbox` row trim is one more, harmless).
- [x] Run interdicts checked one by one: `po/` empty diff; `method/word-budget` empty diff; ADR-0036 and ADR-0148 empty diff; oracle `cksum` intact (gate exit 0, no `## Oracle changes` row); `unwire_session_hook`, `unwire_the_project`, `cmd_remove` unchanged; `AGENTS.local.md` and `.gitignore` of the repository empty diff; no existing test changed; `po-research.md`, `po-plan.md`, `po-design.md` untouched.

## References
- [x] Every call confirmed: `local_setting` (`bin/polype:571`), `settings_file_is_usable` (`:746`, its two other callers `wire_session_hook`/`unwire_session_hook` print the same text as before through `${1#"$project"/}`), `wire_the_project` (`:830`, callers `:1129`, `:1192`), `missing_settings` reached from `cmd_check` (`:1242`), so the ADR's claim that `check` names a missing line holds.
- [x] Values: `—` compared byte-for-byte with the template's value; `jq --arg` keeps any model name safe; under `set -euo pipefail` the `[ -f ] && old=…` line does not abort (non-final member of an AND list), and the no-prior-file path is exercised by the oracle.

## Rules
- [x] `AGENTS.md` conventions respected: English method text, French doc, setting present in the template, `po-lint` ceilings unchanged.
- [x] No accepted ADR contradicted: ADR-0149 extends ADR-0036 without rewriting it; ADR-0043 (name, never write) respected for a missing line. ADR-0149 meets `adr_records_the_choice`: local file versus committed `settings.json`, separate setting versus `Model strong`, and what it adds to ADR-0036.

## Tests
- Oracle: `po-gate oracle-intact s231-setup-writes-the-session-model` → exit 0
- [x] Floor: `po-gate floor-guard s231-setup-writes-the-session-model main` → 0, nothing lowered
- [x] Oracle: `po-gate oracle-intact` → 0
- [x] Assertions pin the acceptance criteria on the real installer and `jq` in throwaway homes; none of the six empty shapes.
- [x] Within `Test budget` (3 of 25)
- [x] Bite: replacement message suppressed (`if [ -n "$old" ]` → `if false`) → 1 failing test (`other_keys_kept`) → undone, `git diff --exit-code bin/polype` clean
- [x] Bite: `.gitignore` append removed → 1 failing test (`session_model_written`) → undone, clean
- [x] Bite: target switched to `.claude/settings.json` → 2 failing tests → undone, clean
- [x] Tests the story made useless: none

## Neighbours
- [x] Callers of `settings_file_is_usable` and `wire_the_project` read; suite green on the record, nothing broken.

## Lenses
Lenses run: none
- [x] No lens trigger in the diff

## Findings
- minor — bin/polype:779 — This repository's own `AGENTS.local.md` carries `Session model: claude-fable-5-2`, but its `.gitignore` does not list `.claude/settings.local.json`, which the plan kept out of the diff. So the first `bin/polype-dev-install .` on `main` after the ship will append that line and leave the root checkout with an uncommitted `.gitignore` change. Someone has to commit that line separately (a `chore:` like fed7b5c), or the root stays dirty.

## Not verified
- That Claude Code actually starts a session on the model written into `.claude/settings.local.json`: that is Claude Code's behaviour, not exercised here. A person should open a session in a project installed with a `Session model` and confirm the model shown.
- The `/po-setup` wording (closing list naming `Session model: —`, never committing `.claude/settings.local.json`) speaks to a model; I judged it by reading only, and no run of `/po-setup` was made. It is a candidate for a `po-eval` control arm (#208), as the plan says.
- `po-lint` was not rerun here; the record says it passed by hand, not through `po-run`.
- The installer was not run on this repository or a real project, only on the tests' throwaway directories, as the plan forbids running it on the worktree.

Max severity: minor
Ship allowed: yes
