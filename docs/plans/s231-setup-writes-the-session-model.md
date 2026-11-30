---
validated: yes
---
# Plan — s231-setup-writes-the-session-model

[Story](../stories.md) · [Research](../research/s231-setup-writes-the-session-model.md)

Branch `story/s231-setup-writes-the-session-model`. Read `docs/research/s231-setup-writes-the-session-model.md` first; this plan builds on it without repeating it.

## Story
The installer — and `/po-setup` through it — writes `"model": "<Session model>"` into the project's untracked `.claude/settings.local.json`; `Session model: —` writes nothing (#398, owner's decisions of 2026-11-29, recorded in [ADR-0149](../decisions/ADR-0149-le-modele-de-la-session-s-ecrit-dans-le-fichier-local-du-projet.md), `status: accepted`, written by the planner on the number the driver reserved).
- `session_model_written` — with `Session model: <value>` the file gets `"model": "<value>"`, and the run says what it wrote and where.
- `other_keys_kept` — the file's other keys stay; a value set by hand is never replaced without saying so.
- `adr_records_the_choice` — an ADR records the choice (local file, separate setting) and what it adds to ADR-0036.

Settled here, inside the owner's frame (ADR-0149, "Ce que le plan de s231 a fixé"): a differing value is replaced and both values are named; a missing line reads `—`; the template carries `Session model: —`; `remove` leaves the file and its `.gitignore` line.

## Reuse
| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| Reading `Session model` | in the repository: `local_setting` (`bin/polype:571-574`) | — |
| Merging `"model"` into a JSON file, refusing a non-object, temp file then `mv` | in the repository: the shape of `wire_session_hook` + `settings_file_is_usable` (`bin/polype:746-770`), with `jq` already required there | — |
| Adding the `.gitignore` line and saying so | in the repository: the shape of `ignore_decision_inbox` (`bin/polype:598-608`) | `ignore_local_sums`' `git check-ignore` (`:590`) would accept the owner's global excludes, which collaborators and CI lack (research, fact 3) |
| One function `write_session_model` tying the three | new code, about 25 lines | no existing function writes a key other than the hook |

## Acceptance tests
| Oracle file | cksum |
| --- | --- |
| `tests/setup-writes-the-session-model.oracle.test.sh` | `124873381 3397` |

| Criterion | Test |
| --- | --- |
| `session_model_written` | `test_session_model_written` — install with a value: file holds it, output names value and path, `.gitignore` lists the file, git does not see it, `settings.json` gets no `model`; install with `—`: no file |
| `other_keys_kept` | `test_other_keys_kept` — a file with `permissions`, `env` and `model: hand-model`: keys kept, model replaced, one output line names both values; a second run (`update`) is silent about it and changes nothing |
| `adr_records_the_choice` | no test: ADR-0149 is a document no script reads; the reviewer judges it against the criterion |

## Tasks
1. [x] **`settings_file_is_usable` names its file.** `bin/polype:751`: replace the literal `.claude/settings.json` with `${1#"$project"/}`, so the same check serves `settings.local.json`. `wire_session_hook` and `unwire_session_hook` keep calling it unchanged. — fails: `tests/project-lead.test.sh` (`test_installer_without_jq_skips_only_the_hook`), and task 3's test on an invalid file.
2. [x] **`write_session_model`**, defined after `wire_session_hook` (`bin/polype:770`), called from `wire_the_project` right after `wire_session_hook` (`:810`), before `missing_settings`:
   - `value="$(local_setting 'Session model')"`; empty or `—` → return 0, nothing written, nothing said (a missing line is named by `missing_settings`).
   - `settings_file_is_usable "$project/.claude/settings.local.json" "Session model was not written to .claude/settings.local.json"` || return 0.
   - First the ignore line: `touch "$project/.gitignore"`; when `grep -qxF '.claude/settings.local.json'` fails, append it and print `polype: added .claude/settings.local.json to .gitignore: the session's model stays on this machine`. Before the write, so a failed write never leaves the file unignored.
   - `old="$(jq -r '.model // empty' <file>)"` when the file exists. `old` equal to `value` → return 0, silent.
   - `mkdir -p "$project/.claude"`; `jq --arg m "$value" '.model = $m'` on the file or `{}` into `<file>.polype-next`, then `mv -f`; on jq failure remove the temp file and say the file was left untouched (as `:765-768`).
   - Then one stderr line holding the path and the value: `polype: .claude/settings.local.json: model set to <value> (Session model)`; when `old` was non-empty: `polype: .claude/settings.local.json: model <old> replaced by <value> (Session model); set Session model: — to keep a model of your own`.
   - Comments: one line on why the file is the local one (ADR-0149), nothing else.
   — fails: `test_session_model_written`, `test_other_keys_kept`.
3. [x] **The implementer's tests**, in `tests/setup-writes-the-session-model.test.sh` (same fixture shape as the oracle, its helpers renamed so the two files never clash): `test_unusable_local_settings_left_untouched` — a `settings.local.json` holding `[]` keeps its `cksum` after install, the run succeeds and stderr names `.claude/settings.local.json`; a project with no `Session model` line gets no file and its install output holds `missing setting: Session model: —`. — fails if task 1 or the empty-value branch of task 2 is wrong.
4. [x] **The template**, `method/templates/agents-local.md`: after `Model review:` (`:42`) the line `Session model:     —`; after the `Model plan · …` row (`:79`) one row, e.g. `| Session model | the session's default model, which the installer writes as `"model"` into the project's `.claude/settings.local.json`, kept out of git: a name Claude Code accepts · `—` writes nothing; a missing line reads `—` (ADR-0149) |`. Ceiling 1114, now 1112: trim as many words as added, from this file. Candidates that drop no rule: the `Platform` row's clause after its values (`:62`, "it decides which boilerplate profiles … may declare"), keeping `(ADR-0054, ADR-0055)` and exactly its seven backticked values; the `Project CLAUDE file` row's tail (`:80`) after "as `## Installed files` of `AGENTS.md` says", which that section already holds, keeping `absorbed` and `kept`. — fails: `bash bin/po-lint` (ceiling, settings), `tests/platform-setting.test.sh`, `tests/claude-md-setting.test.sh`, `tests/model-routing.test.sh`, `tests/model-follows-the-stage.oracle.test.sh`, `tests/structure.test.sh`.
5. [x] **`/po-setup`**, `method/commands/po-setup.md`: step 3.3 (`:59`) adds that the rerun writes `Session model`, unless `—`, into `.claude/settings.local.json`, which the installer keeps out of git; step 3.4 (`:60`) commits `.claude/` but never `.claude/settings.local.json`; the closing list (`:62`) adds `Session model: —` and that a model name there makes the next install write it. Ceiling 2272, now 2270: trim as many words from this file. Candidate: `:52` enumerates every follow-up again ("these five questions, the `Platform` follow-up, … and the catalogue offer") and repeats the model defaults that `:62` lists; "Nothing else is asked beyond the questions, follow-ups and offer above" and "and so do the model defaults" say the same. Keep every phrase the research lists as quoted by tests. — fails: `bash bin/po-lint`; `tests/claude-md-setting.test.sh`, `tests/no-claude-md.test.sh`, `tests/install-collisions.test.sh`, `tests/hooks-installer-docs-cleanup.test.sh`; the wording is judged in review.
6. [x] **`docs/installation.md`**: after the `SessionStart` bullet (`:327-331`) a bullet for `Session model` (the file, the merge, `—` and a missing line, the replacement named, the `.gitignore` line); `:157` and `:607` count the `.gitignore` lines with the new one; `:333` says `.claude/settings.local.json` is never committed; the `remove` paragraphs (`:600-610`) say the file and its line stay. French, as the rest. — judged in review.
7. [x] **Full suite and lint**, once, at the end: `po-run --story s231-setup-writes-the-session-model --label test -- 'bash tests/run.sh'` and `bash bin/po-lint` (word ceilings, settings).

## Scene viewpoints
—

## Run interdicts
- `po/`: empty diff; `po` stays at its version (ADR-0122 does not apply).
- `method/word-budget`: empty diff (not in `Owns`); `bash bin/po-lint` passes with the ceilings as they are.
- `docs/decisions/ADR-0036-*.md`, `docs/decisions/ADR-0148-*.md`: empty diff; ADR-0149 changes only if the review finds it wrong about what the code does.
- `tests/setup-writes-the-session-model.oracle.test.sh`: `cksum` stays `124873381 3397`, unless `## Oracle changes` of the record says why.
- `unwire_session_hook`, `unwire_the_project`, `cmd_remove` (`bin/polype:772-799`, `:1216-1287`): unchanged.
- No installer run on the worktree itself (`bin/polype`, `bin/polype-dev-install` with the worktree or the repository as target): it would write `.claude/`, `AGENTS.md` and this machine's `settings.local.json` into the story. Only throwaway directories.
- `AGENTS.local.md` and the repository's `.gitignore`: empty diff.
- Existing tests: unchanged.
- Other commands' advice to "start the session on `Model strong`" (`po-research.md`, `po-plan.md`, `po-design.md`): out of `Owns`, untouched.

## The pivot
The installer writes the value, and `AGENTS.local.md` wins over whatever the file holds: a differing model is replaced and named, never kept silently. Ways it could be wrong:
1. **A hand-set model lost.** Compare with `other_keys_kept`: "not overwritten without saying so" allows a named replacement; `Session model: —` is the way to keep one's own, and ADR-0149 states the cost. If the owner reads the criterion as "never overwritten", the replacement branch becomes "kept, and said".
2. **The file not ignored on another machine.** The `.gitignore` line is added on an exact-line check, not `git check-ignore`, which reads the owner's global excludes (research, fact 3). A project ignoring `.claude/` wholesale gets a redundant line, harmless.
3. **The default `—` against the owner's wish.** #398 wants Fable in his Polype-built projects; those set `Session model` in their own `AGENTS.local.md`, as this repository does (`AGENTS.local.md:41`). A model name in the template would reach every project built from it, the journey and the real-run fixtures included (research, fact 5). ADR-0149 says the default is the plan's, open to the owner.

## Files touched
`bin/polype`, `method/templates/agents-local.md`, `method/commands/po-setup.md`, `docs/installation.md`, `tests/setup-writes-the-session-model.test.sh` (new), and, written by the planner: `tests/setup-writes-the-session-model.oracle.test.sh`, `docs/decisions/ADR-0149-le-modele-de-la-session-s-ecrit-dans-le-fichier-local-du-projet.md`, the research and this plan.

## Test strategy
Automated, at the installer's own layer, on throwaway projects through `bash bin/polype install|update` (no mock: the real installer and `jq`):
- oracle: `test_session_model_written`, `test_other_keys_kept` (2);
- implementer: `test_unusable_local_settings_left_untouched` (1).
Three tests, within `Test budget` 25. The template line, the `/po-setup` prose and the installation doc are read by no script beyond `po-lint` and the existing phrase tests: the reviewer judges them; the `/po-setup` finish naming `Session model` is a candidate for a `po-eval` control arm (#208). Bite checks for the reviewer: drop the `.gitignore` append, drop the `old` message, write `$value` into `settings.json` — each must turn an oracle test red.

## Done when
Tasks ticked; `po-lint` clean with unchanged ceilings; the full suite green through `po-run`; a review with no open critical; the story lands as one commit `s231-setup-writes-the-session-model: L'installation écrit le modèle de la session du projet` through a pull request; `po` unchanged.
