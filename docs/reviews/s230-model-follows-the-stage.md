# Review — s230-model-follows-the-stage

[Story](../stories.md) · [Plan](../plans/s230-model-follows-the-stage.md) · [Verification](../verif/s230-model-follows-the-stage.md)

Method version: 0.13.4
Recorded: 2026-11-30T17:20:49+01:00

Diff reviewed: `git diff main...story/s230-model-follows-the-stage`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: 9ca4012d1ac4e0ca00321c3a417d2b873222d371

## When blocked
- Failure cause: none
- Missing: none
- Required adaptation: none
- Next action: none

## Ownership
Diff listed with `git diff --name-only main...story/s230-model-follows-the-stage`, each path held against the story's `Owns` by the overlap rule of the `review-antihallu` skill.
- [x] Every path inside `Owns`: the seven `method/commands/po-*.md` and `method/templates/agents-local.md` are listed by name; `docs/decisions/ADR-0032-*` (frontmatter `superseded-by` only) and `docs/decisions/ADR-0148-*` fall under `docs/decisions/`; the oracle file is listed; research, plan, verif and `docs/tokens/<id>.md` are the story's own pipeline evidence.
- [x] Outside `Owns` → major: none
- [x] Inside another running story's `Owns` → critical: none (`git worktree list` shows only this story's worktree beside the main checkout)
- [ ] No `Owns` line on this story → not the case

## Evidence reused
- [x] `po-gate verif-current s230-model-follows-the-stage` → exit 0, record reused: `Unit suite` `bash tests/run.sh` exit 0 on code equal to `Tree: 16ec1fd…` outside `docs/`; `Typecheck`, `E2E` and `Build` are `—` in `AGENTS.local.md`: the project has none.
- [x] `po-gate qa-current` → not required: `QA stage: —`, the story does not go to QA.

## Plan
- [x] Each task present; nothing outside the plan. Tasks 1 to 5 match the diff clause by clause (five template lines at `auto`, one table row, the `Model strong`/`Model light` rows rewritten; `Model execute` in `/po-execute` with the `auto`-or-missing fallback to the complexity rule; `Model review`/`Model qa` with fallback to `Model strong`; `Model plan`/`Model design` in `/po-drive` items 1 and 2 with the `## Checks` carve-out; advice lines of `/po-plan`, `/po-design`, `/po-setup`). The word trims (`/po-drive` "Parallel buys nothing there", the `Ship confirmation` and `Project CLAUDE file` rows now citing `AGENTS.md`, the `/po-setup` catalogue sentences merged) drop no rule: each cited rule exists in `AGENTS.md` (`## Reading settings`, `## Merging`, `## Installed files`).
- [x] Each run interdict checked, named one by one: empty diff under `po/`, `bin/`, `method/word-budget`, `method/agents/`, `method/AGENTS.md`, `AGENTS.md`, `AGENTS.local.md`, `.claude/`, `.polype/`; no existing test file touched; ADR-0036 untouched; ADR-0032 body and `status` unchanged, only `superseded-by: [ADR-0148]`, ADR-0148 being `accepted` (owner's decision d-0073); template values `opus`, `sonnet`, `2` kept; `/po-intake` and `/po-stories-review` still on `Model strong`; `docs/installation.md` and `docs/parite-killer-saas.md` not edited. `version_raised`: `po/` untouched, so `po` stays 0.13.9 and no rise is due.

## References
- [x] Every import, call, API and configuration key confirmed: `template_settings` and `settings_read_by` exist in `tests/lib.sh:33,38`; the five settings exist in the template and sit on the `Reads settings:` lines of their delegating commands; `bash bin/po-lint` run here: "no breach in 25 file(s) of method/" (ceilings, declared settings, fail-closed clauses). `/po-qa` and `/po-review` route their `## By hand` through `/po-execute`'s, which carries the `Model <stage>` carve-out.
- [x] No value that only looks right: by reading, `auto` gives each stage today's model (planner, designer, qa, reviewer on `Model strong`; implementer on `Model light` up to `Light up to`, `Model strong` above or with no score), and `/po-drive` items 3 to 5 still take the model the commands fix, word for word.

## Rules
- [x] `AGENTS.md` conventions respected: a missing `Model <stage>` line reads `auto` as the template writes down, the same pattern as `Forge checks`; ADR-0148 names the cost (a misspelt name reads `auto`, only `polype check` names it, which `bin/polype:611-635` confirms).
- [x] No accepted ADR contradicted: ADR-0148 supersedes ADR-0032 in part and says ADR-0032 stays `accepted`, consistent with `AGENTS.md` Law 6 (status `superseded` only when replaced wholly); ADR-0036 kept (`/po-plan`, `/po-design` advice only).

## Tests
- Oracle: `po-gate oracle-intact s230-model-follows-the-stage` → exit 0
- [x] Floor: `po-gate floor-guard s230-model-follows-the-stage main` → 0 nothing lowered
- [x] Assertions pin the acceptance criteria; none of the six empty test shapes. `po-gate oracle-intact` → 0. The routing prose is judged by reading, as the plan and the owner's 2026-11-13 rule say.
- [x] Within `Test budget`: 2 tests of 25.
- [x] Bite: `Model execute` removed from `/po-execute`'s `Reads settings:` → 1 failing test (`stage_model_setting`) → undone, `git diff --exit-code method/commands/po-execute.md` clean
- [x] Bite: template `Model qa: auto` set to `opus` → 1 failing test (`defaults_unchanged`) → undone, `git diff --exit-code method/templates/agents-local.md` clean
- [x] Tests the story made useless removed, or kept with a reason: none made useless.

## Neighbours
- [x] Callers of the changed code read; nothing broken: every other reader of `Model strong` (`/po-intake`, `/po-stories-review`, `/po-research` advice) stays on it by design; `po/` and `bin/` read no model setting; `bin/polype` `missing_settings` lists the five new lines for a project lacking them without stopping. One stale document is reported below.

## Lenses
Lenses run: none
- [x] Each lens finding graded and listed under Findings: no lens trigger in the diff (method prose, a template, a bash test, ADRs).

## Findings
- minor — docs/installation.md:528 — the page still says a command reading a missing setting stops and naming it, and that the s59 model settings stop every delegating command; the five `Model <stage>` lines now read `auto` when missing and stop nothing. The file is outside this story's `Owns` (the plan says so), so it needs a follow-up issue rather than a change here.
- minor — method/commands/po-plan.md:21 — the advice reads "`Model strong` at `auto`" without "or missing", where `/po-drive`, `/po-qa` and `/po-review` say "at `auto` or missing" (same in method/commands/po-design.md:14). Equivalent through the template's "a missing line reads `auto`", so wording only.

## Not verified
- Which model a lead actually passes to each subagent under `auto`, a named value, `—` or a missing line: a rule for a model, judged here by reading only; no dispatch was run. A person, or a `po-eval` control arm (#208), should run one wave with `Model review` set to another name and check the reviewer's model.
- The full unit suite was not rerun: the verification record covers it (`Verification mode: record`).
- `polype check` naming a missing `Model <stage>` line was read in `bin/polype`, not run against a project.

Max severity: minor
Ship allowed: yes
