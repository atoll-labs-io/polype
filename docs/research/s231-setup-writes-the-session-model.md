# Research — s231-setup-writes-the-session-model

[Story](../stories.md)

## Structuring facts
- No false assumption in the story; one gap: `/po-setup` writes nothing into `.claude/` itself, it reruns the installer (`method/commands/po-setup.md:59`), so "setup and installer write it" means the installer writes it and `/po-setup` says so. The installer reaches every project pose through `wire_the_project` (`bin/polype:801-812`), called by `cmd_install` (`:1099`, hence `init`) and `cmd_update` (`:1162`), never in the global pose (`:802`).
- The settings merge to reuse is `settings_file_is_usable` + `wire_session_hook` (`bin/polype:746-770`): jq, a missing file read as `{}`, a non-object left untouched, a `.polype-next` file then `mv`. Its message hard-codes `.claude/settings.json` (`:751`), so reusing it for a second file means naming the file from its argument.
- `.claude/settings.local.json` is not in the project's `.gitignore` (`.gitignore:1-8`); here it is ignored only by the owner's global excludes (`~/.config/git/ignore:7`), which a collaborator's machine and the tests (`tests/lib.sh:10` resets the global config, not `XDG_CONFIG_HOME`) do not share. The installer must add the line itself, as it does for `.claude/.polype-checksums` (`bin/polype:588-594`) and the decision inbox, which says so on stderr (`:598-608`).
- Word ceilings leave no room: `method/commands/po-setup.md` 2270/2272, `method/templates/agents-local.md` 1112/1114, total 49960/50157 (`method/word-budget`, counted `LC_ALL=C awk '{n+=NF}'`). `method/word-budget` is not in `Owns`: every word added is trimmed from the same file (Direction, `AGENTS.local.md`).
- The template default decides who is affected: `tests/journey/journey.sh:56-66` and `evals/real/lib.sh:288` build `AGENTS.local.md` from the template and install it, and `tests/real-run-before-a-release.test.sh:279` flags any change to `.claude/settings.local.json`. A default of `—` writes nothing anywhere a project did not choose a value.

## Story
`/po-setup` and the installer write the session's default model as `"model": "<value>"` into the project's `.claude/settings.local.json`, from a `Session model` setting (#398, owner's decisions of 2026-11-29: local, untracked file; separate setting, not `Model strong`; `—` writes nothing). Criteria: `session_model_written` (written, and the run says what and where), `other_keys_kept` (other keys intact; a hand-set value never replaced silently), `adr_records_the_choice` (ADR-0149, reserved by the driver, records the choice and what it adds to ADR-0036).

## Current code
- `local_setting <name>` (`bin/polype:571-574`): first value of a line `Name: value` of `AGENTS.local.md`, trimmed; empty when the file or the line is missing.
- `wire_session_hook` (`:755-770`): merges the `SessionStart` hook into `.claude/settings.json` with jq; `mkdir -p "$project/.claude"`; other keys kept; on jq failure removes the temp file and says so.
- `unwire_session_hook` (`:772-799`) is `remove`'s counterpart; `unwire_the_project` (`:1216-1232`) touches neither `.gitignore` nor any other `.claude/` file.
- `missing_settings` (`:611-638`) prints `missing setting: <Name>: <template value>` for every name of the template's fenced blocks absent from `AGENTS.local.md`; it writes nothing (ADR-0043). A new template line is therefore named in every project lacking it, on install, update and `check` (`:1212`).
- `/po-setup` copies the template (`po-setup.md:57`), asks nothing about models (`:52`), reruns the installer (`:59`), commits `.claude/` among other paths (`:60`, through `git add`, which honours `.gitignore`), and closes by listing the model defaults (`:62`).
- `docs/installation.md:157-158` and `:607` count "les trois lignes de `.gitignore`"; `:327-334` document the `SessionStart` merge and say `.claude/settings.json` is committed; `:600-605` document what `remove` undoes.
- ADR-0036 (`docs/decisions/ADR-0036-*.md`): the session's model is nobody's choice, commands advise starting it on `Model strong`. ADR-0148 left default values to the owner.

## Attachment points
- `bin/polype`: a new function beside `wire_session_hook`, called from `wire_the_project` after `wire_session_hook` (`:810`), ignoring the file in `.gitignore` before writing it.
- `bin/polype:746-753`: `settings_file_is_usable` names the file it was given instead of `.claude/settings.json`.
- `method/templates/agents-local.md`: one line in the `## Pipeline` block after `Model review:` (`:42`), one row in the values table after the `Model plan · …` row (`:79`).
- `method/commands/po-setup.md:59` and `:62`: the rerun writes the model; the closing list names `Session model`.
- `docs/installation.md:157`, `:318-334`, `:600-610`.
- `docs/decisions/ADR-0149-<slug>.md` (number reserved by the driver).

## Verified interfaces
- `local_setting 'Session model'` returns `—` verbatim for `Session model: —` and empty for a missing line (`bin/polype:573`).
- `settings_file_is_usable <file> <what was skipped>` → 0 when jq exists and the file is absent or a JSON object; 1 with a stderr line otherwise (`:746-753`).
- Messages go to stderr prefixed `polype: ` (`:607`, `:751`); tests capture `2>&1` (`tests/claude-md-setting.test.sh:22-25`).
- Test fixture for an installed project: `scratch_repo` (`tests/lib.sh:49-57`), `framed_project` with a throwaway `HOME`/`CLAUDE_CONFIG_DIR` (`tests/claude-md-setting.test.sh:9-20`), `bash bin/polype install <dir>`.
- Template settings are read by `po-lint` (`bin/po-lint:108-111`) and `template_settings` (`tests/lib.sh:33-35`); `po/src` reads neither the template nor any `Session model` (grep: no match), so `po/` needs no change and its version does not move.

## Traps
- `tests/installer.test.sh:154-170` asserts the exact list of missing settings of a project built from the template minus two lines: unaffected, since the new line stays in the copied template.
- `tests/platform-setting.test.sh:11-14` reads exactly the seven backticked lower-case words of the `| Platform |` row; `tests/claude-md-setting.test.sh:39` needs `absorbed` and `kept` in its row; `tests/model-routing.test.sh:20-22` and `tests/model-follows-the-stage.oracle.test.sh:31-40` pin the other model defaults. Trims must keep those.
- po-setup phrases quoted by tests (`claude-md-setting.test.sh:120`, `no-claude-md.test.sh:108`, `install-collisions.test.sh:236`, `hooks-installer-docs-cleanup.test.sh:31`) must survive the trims; line `:52`'s enumeration of follow-ups is quoted by none.
- `tests/project-lead.test.sh:246-265` runs install with no jq and expects `jq not found` and no `.claude/settings.json`: a second jq message is harmless, a crash is not.
- jq rewrites the file in its own formatting; "intact" means values, as for `settings.json` today.
- A lane worktree has no `.claude/settings.local.json` (untracked), so a session opened inside a worktree does not get the model; subagents get theirs from the Agent tool anyway (ADR-0148).
- `remove` prunes `.claude/` only when empty (`docs/installation.md:594`): a `settings.local.json` keeps it.

## Open questions
- Template default: `—` (nothing changes for any project until it chooses) or a model name. ADR-0148 leaves defaults to the owner; the owner's own wish (Fable) is his projects' value, not the method's (Direction: no owner-specific setup). The plan takes `—` and says so in the ADR.
- A value already in the file that differs from `Session model`: replace it and name both values, or keep it and say so. The criterion allows either; the plan replaces and names, the setting being the project's single source, `—` keeping a hand-set value.
- `remove`: leave `settings.local.json` and its `.gitignore` line, as it leaves the other `.gitignore` lines (`docs/installation.md:607`).

## Complexity
3 → 3. One installer function, a template line, two doc passages and an ADR; the cost is in the word ceilings, not the code.

## Split
—
