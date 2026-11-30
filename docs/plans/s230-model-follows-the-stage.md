---
validated: yes
---
# Plan — s230-model-follows-the-stage

[Story](../stories.md) · [Research](../research/s230-model-follows-the-stage.md)

Branch `story/s230-model-follows-the-stage`. Read `docs/research/s230-model-follows-the-stage.md` first; this plan builds on it without repeating it.

The shape of the settings is [ADR-0148](../decisions/ADR-0148-le-modele-de-chaque-etape-se-regle-a-part.md) (`status: proposed`): it reverses in part an option ADR-0032 turned down. Its options are ranked 1, then 2, then 3. The tasks below are written for **option 1**: five settings `Model plan`, `Model design`, `Model execute`, `Model qa`, `Model review`, each `auto` · a model name · `—`, a missing line reading `auto`.


## Story
Each stage (plan, design, execute, QA, review) gets a model setting of its own, read by the command that delegates it; with nothing set, every subagent keeps today's model (`Model strong`, `Model light`, `Light up to`).
- `stage_model_setting` — one setting per stage, read by the delegating command, chooses that subagent's model; absent, today's behaviour holds.
- `defaults_unchanged` — a project that sets nothing sees each subagent on the same model as before.
- `version_raised` — `po`'s version rises if `po` changes. It does not change here (research, `## Structuring facts`): `po` stays 0.13.9.

## Reuse
This plan writes no new code: five settings lines and prose. The missing-line reading copies `Forge checks` ("a missing line reads `—`", `method/templates/agents-local.md:75`); the `—` meaning copies `po-execute.md:23`; `bin/polype` names the new lines in a project that lacks them with no change (`bin/polype:611-635`).

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| — | — | — |

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/model-follows-the-stage.oracle.test.sh` | `4201880526 1714` |

| Criterion | Test |
| --- | --- |
| `stage_model_setting` | `test_stage_model_setting` — each of the five names is a template setting and sits on the `Reads settings:` line of its delegating command (`po-drive` for plan and design, `po-execute`, `po-qa`, `po-review`), as `po-lint` reads it. Which model the lead passes, and that a missing line does not stop, speak to a model: no oracle test, the reviewer judges by reading, a candidate for a `po-eval` control arm (#208). |
| `defaults_unchanged` | `test_defaults_unchanged` — the five template values read `auto`, as `bin/polype` and `/po-setup` take them, and `Model strong: opus`, `Model light: sonnet`, `Light up to: 2` stay. That `auto` and a missing line give today's model is judged in review. |
| `version_raised` | none: `po/` is untouched, so no version rises; the reviewer checks `git diff main...story/s230-model-follows-the-stage -- po/ bin/` is empty. |

## Tasks
Every edited file is at or near its ceiling in `method/word-budget` (research, `## Structuring facts`): each task removes, in the same file, at least as many words as it adds, never a rule, and `method/word-budget` is not raised. `bash bin/po-lint` fails a task that breaks this.

1. [x] **The template** (`method/templates/agents-local.md`). After `Light up to:       2` (`:37`) add, aligned like their neighbours:
   ```
   Model plan:        auto
   Model design:      auto
   Model execute:     auto
   Model qa:          auto
   Model review:      auto
   ```
   After the `Light up to` row (`:73`) add one row: `| Model plan · Model design · Model execute · Model qa · Model review | the model of that stage's subagent: `auto` — the rule above, `Model strong`, the implementer by complexity · a name the Agent tool accepts · `—` for the session's model; a missing line reads `auto` (ADR-0148) |`. The `Model strong` row (`:71`) now says it serves every `auto` stage and the stories-reviewer. Trim candidates that drop no rule: the `Ship confirmation` row (`:49`) and the `Project CLAUDE file` row (`:74`) restate `AGENTS.md`, which they can cite. — fails: `test_stage_model_setting`, `test_defaults_unchanged`, `tests/structure.test.sh` (line format), `bash bin/po-lint` (ceiling 1114).
2. [x] **`/po-execute`** (`method/commands/po-execute.md`). `Reads settings:` (`:13`) gains `Model execute`. `## By hand` (`:17`): "or a setting this command reads missing → stop, naming it" becomes "or a setting this command reads missing, a `Model <stage>` line apart → stop, naming it" — the outcome stays `→ stop` on that clause, or `po-lint`'s fail-closed rule fires. `## Model` **Rule.** (`:21`): the implementer gets `Model execute`; at `auto`, or with that line missing, it gets `Model light` when the story's complexity is at most `Light up to`, `Model strong` above it. The `—` and **Refusal** bullets stay in meaning (the `—` bullet already says "a model setting"). Ceiling 614. — fails: `test_stage_model_setting`, `bash bin/po-lint`; the rule is judged in review.
3. [x] **`/po-review` and `/po-qa`**. `Reads settings:` gains `Model review` (`po-review.md:15`), `Model qa` (`po-qa.md:13`). `## Delegation`: "`model:` set to `Model strong` whatever the story's complexity" (`po-review.md:26`, `po-qa.md:25`) becomes "`model:` set to `Model review` (`Model qa`), `Model strong` when it reads `auto` or its line is missing". "`Model strong` at `—` passes no `model`" (`po-review.md:30`, `po-qa.md:29`) becomes "A model setting at `—` passes no `model`"; the refusal sentence keeps naming "the setting and its value". Ceilings 886 and 552. — fails: `test_stage_model_setting`, `bash bin/po-lint`; the rule is judged in review.
4. [x] **`/po-drive`** (`method/commands/po-drive.md`). `Reads settings:` (`:14`) gains `Model plan`, `Model design`. `## Checks` (`:24`): "One of the settings above missing → stop and name it, never guessing." becomes "One of the settings above missing, a `Model <stage>` line apart → stop and name it, never guessing." Items 1 and 2 (`:62-63`): `model:` set to `Model plan` (planner) and `Model design` (designer), `Model strong` when it reads `auto` or its line is missing. Items 3 to 5 (`:64-66`) stay: they already take the model `/po-execute`, `/po-qa`, `/po-review` fix, word for word. Ceiling 2266. — fails: `test_stage_model_setting`, `bash bin/po-lint`; the rule is judged in review.
5. [x] **The advice of the commands that delegate nothing.** `/po-plan` `:21` and `/po-design` `:14`: "start the session on `Model strong`" becomes "start the session on `Model plan`, `Model strong` at `auto`" (`Model design` in `/po-design`). Their `Reads settings:` lines stay as they are: like `Model strong` today, the name is advice for the person, the session's model being nobody's choice (ADR-0036). `/po-setup` `:62`: the closing list of model defaults adds "and `auto` for each `Model <stage>`"; `:52` stays, since every unasked setting already keeps the template's value. Ceilings 627, 680, 2272. — fails: `bash bin/po-lint`; judged in review.
6. [x] **Full suite and lint.** `bash bin/po-lint` reports no breach; the full suite runs once through `po-run` (`Full suite: execute-end`). — fails: any test or lint rule above.

## Scene viewpoints
—

## Run interdicts
- Empty diff under `po/`, `bin/`, `method/word-budget`, `method/agents/`, `method/AGENTS.md`, `AGENTS.md`, `AGENTS.local.md`, `.claude/`, `.polype/`.
- `tests/model-routing.test.sh` and every other existing test file: empty diff. The oracle file keeps the sum above.
- `docs/decisions/ADR-0036-*.md`: empty diff. `docs/decisions/ADR-0032-*.md`: body and `status` unchanged; only its `superseded-by` gains `ADR-0148`, when the owner accepts ADR-0148.
- The template values of `Model strong`, `Model light`, `Light up to` stay `opus`, `sonnet`, `2`.
- `/po-intake` and `/po-stories-review` keep the stories-reviewer on `Model strong`: not a stage of this story.
- `docs/installation.md:527-530` and `docs/parite-killer-saas.md:106` are outside `Owns`: not edited (see the pivot).

## The pivot
**A missing `Model <stage>` line reads `auto` and stops nothing.** Without it, every project that has not added the five lines — this repository included, whose `AGENTS.local.md` the story does not own — would stop at its next `/po-execute`, `/po-qa`, `/po-review` or `/po-drive`, which is s59's major finding again (`docs/reviews/s59-model-by-complexity.md:70`). It could be wrong in three ways:
1. **It contradicts "an agent never fills a missing setting with a guess"** (`AGENTS.md`, `## Reading settings`). Compare with `Forge checks` (`agents-local.md:75`) and `Ship confirmation` without a suffix: a reading the method writes down is not a guess. The ADR's Bad consequence names the cost: a misspelt name reads `auto`.
2. **A stop clause still fires.** Read `po-execute.md:17` and `po-drive.md:24` after the change: both carve out the stage lines, and `/po-qa`, `/po-review` route through the first (`po-qa.md:20`, `po-review.md:20`). A clause that names absence without `→ stop` fails `po-lint`'s fail-closed rule (`bin/po-lint:180-206`).
3. **`auto` does not reproduce today's model.** For each stage compare the `auto` reading with `main`: planner, designer, qa, reviewer on `Model strong`; the implementer on `Model light` up to `Light up to`, `Model strong` above. A named `Model execute` pins the implementer whatever the complexity: that is option 1 of ADR-0148, "en plus de la règle par complexité" meaning the rule stays the default.

## Files touched
`method/templates/agents-local.md`, `method/commands/po-execute.md`, `method/commands/po-review.md`, `method/commands/po-qa.md`, `method/commands/po-drive.md`, `method/commands/po-plan.md`, `method/commands/po-design.md`, `method/commands/po-setup.md`, `tests/model-follows-the-stage.oracle.test.sh` (written), `docs/decisions/ADR-0148-le-modele-de-chaque-etape-se-regle-a-part.md` (written, `proposed`), the research and this plan.

## Test strategy
Two oracle tests, within `Test budget: 25`; no other test file (the story owns none). They check what a script reads: the template's settings and values (`bin/polype`, `/po-setup`) and the `Reads settings:` lines (`po-lint`). Which model each command passes, the carve-outs and the advice to the person are rules for a model: no phrase test (owner, 2026-11-13), the reviewer judges them by reading, and they are candidates for a `po-eval` control arm (#208). `bash bin/po-lint` guards ceilings, declared settings and fail-closed clauses. Visual checks: none.

## Done when
ADR-0148 is settled by the owner (accepted, or rewritten for the option chosen; the plan reworked if not option 1; ADR-0032's `superseded-by` set) and the marker line removed. The tasks are ticked, `po-lint` is clean, the full suite is green through `po-run`, the review has no open critical, and the story lands as one commit through a pull request. `po` stays 0.13.9.
