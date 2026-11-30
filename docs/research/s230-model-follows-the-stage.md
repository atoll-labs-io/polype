# Research — s230-model-follows-the-stage

[Story](../stories.md)

## Structuring facts
- **Track.** `Story track: auto`, complexity 2 ≤ `Flow threshold: 3` would give the short track, but the story needs an ADR: ADR-0032 (`docs/decisions/ADR-0032-modele-choisi-selon-la-complexite.md:17-21`) weighed and **turned down** "un modèle par rôle, réglé dans `AGENTS.local.md`". Reversing part of an accepted ADR is a choice that deserves a new ADR → full track. ADR-0148 is drafted `status: proposed`; the plan waits for the owner.
- **A missing line must not stop anything.** `/po-execute` `## By hand` stops on "a setting this command reads missing" (`method/commands/po-execute.md:17`), `/po-qa` and `/po-review` route through it (`po-qa.md:20`, `po-review.md:20`), and `/po-drive` stops on any missing setting it reads (`po-drive.md:24`). Adding the new names to `Reads settings:` without a carve-out would stop every project that has not added the lines — this repository's own `AGENTS.local.md` included, which the story does not own. `defaults_unchanged` therefore needs "a missing `Model <stage>` line reads `auto`", like `Forge checks` (`method/templates/agents-local.md:75`).
- **Every file to edit is at its word ceiling** (`method/word-budget:16-27,49`): template 1114/1114, `po-execute` 614/614, `po-qa` 552/552, `po-plan` 627/627, `po-setup` 2272/2272, `po-design` 677/680, `po-drive` 2259/2266, `po-review` 773/886. `method/word-budget` is outside `Owns`, and a raise needs an owner decision: each file trades words.
- **`po` does not change.** No file under `po/src` reads a model setting (grep `model` in `po/src`: no hit); `bin/polype` lists template settings a project lacks generically (`bin/polype:611-635`). `version_raised` does not apply: `po` stays 0.13.9.
- **Plan and design delegate only through `/po-drive`.** `/po-plan` and `/po-design` write in their own context, on the session's model (ADR-0036, `po-plan.md:21`, `po-design.md:14`); only `/po-drive` passes a model to planner and designer (`po-drive.md:62-63`).

## Story
Give each stage (plan, design, execute, QA, review) a model setting of its own, on top of the complexity rule. Criteria: `stage_model_setting` (one setting per stage, read by the delegating command; absent → today's behaviour), `defaults_unchanged` (a project that sets nothing sees the same model per subagent), `version_raised` (only if `po` changes).

## Current code
- Template block: `Model strong: opus`, `Model light: sonnet`, `Light up to: 2` (`method/templates/agents-local.md:35-37`); values rows `:71-73`. Line format pinned by `tests/structure.test.sh:7-12` (`^[A-Z][A-Za-z0-9 ]*:[[:space:]]+[^[:space:]#][^#]*$`).
- `/po-execute` `## Model` (`po-execute.md:20-24`): implementer gets `Model light` up to `Light up to`, `Model strong` above; complexity read from the research, else the story, else strong; a model setting at `—` passes no `model`; a rejected name stops, never retried. `Reads settings:` `:13`.
- `/po-review` `## Delegation` (`po-review.md:25-30`): `model:` set to `Model strong` whatever the complexity; `Model strong` at `—` passes none. `Reads settings:` `:15`.
- `/po-qa` `## Delegation` (`po-qa.md:22-29`): same shape. `Reads settings:` `:13`.
- `/po-drive` `### Dispatching` (`po-drive.md:59-66`): planner and designer on `Model strong` (`:62-63`); implementer, qa and reviewer take "the model and the prompt" `/po-execute`, `/po-qa`, `/po-review` fix, word for word (`:64-66`). `Reads settings:` `:14`. Report states per lane the model passed (`:111`).
- `/po-plan` `:21` and `/po-design` `:14`: "start the session on `Model strong`" — advice only; neither declares `Model strong` in its `Reads settings:` (`po-plan.md:14`, `po-design.md:7`).
- `/po-setup` keeps the template value of every unasked setting and names the three model defaults (`po-setup.md:52`, `:62`).
- Subagents all carry `model: inherit` (`method/agents/*.md:5`); `tests/model-routing.test.sh:13-17` pins the implementer's.

## Attachment points
- `method/templates/agents-local.md` block (after `:37`) and values table (after `:73`).
- The `Reads settings:` lines above, and the four delegation sites: `po-execute.md:21`, `po-review.md:26,30`, `po-qa.md:25,29`, `po-drive.md:62-63`.
- The two missing-setting stops: `po-execute.md:17`, `po-drive.md:24`.

## Verified interfaces
- `template_settings` and `settings_read_by` (`tests/lib.sh:32-40`): names inside the template's fences; names in backticks on a file's first `Reads settings:` line.
- `po-lint` settings rule (`bin/po-lint:103-133`): each declared name must exist in the template. Fail-closed rule (`bin/po-lint:180-206`): in `## Checks`, `## Preconditions`, `## Step 0`, `## By hand`, a text before `→` naming an absence (`missing`, `none`, `—`…) must lead to `stop`, `ask`, `carry on` or `never blocks` — a carve-out must keep the `→ stop` outcome on its clause.
- Word ceilings: `po-lint` counts `{n += NF}` in the C locale per file and in total (`method/word-budget:1-3`); total today 49951/50157.
- `bin/polype` `missing_settings` (`:611-635`): prints `missing setting: <name>: <template value>` for each template setting the project lacks; never writes. Tests pinning that list build their own `AGENTS.local.md` from the template (`tests/installer.test.sh:154-170`, `tests/leftovers.test.sh:10`, `tests/platform-setting.test.sh:66`), so new template lines do not break them.

## Traps
- No existing test pins the phrases to edit (grep of `Model strong`, `start the session on`, `whatever the story's complexity`, `passes no` in `tests/`: only `model-routing.test.sh` and `installer.test.sh`, on template values and the missing list).
- `tests/model-routing.test.sh:19-23` pins the three current defaults: they must not move.
- A combined values row (`| Model plan · … |`) is read by no script; `tests/setup-modes.test.sh:7` greps rows only for framing settings.
- `docs/installation.md:527-530` says a missing setting stops the commands that read it; after this story the five stage lines are the exception. Outside `Owns`; the sentence stays true for every other setting.
- `docs/parite-killer-saas.md:106` (H04) describes ADR-0032's routing; its status cell stays `fait`. Outside `Owns`.
- `/po-drive` takes the implementer, qa and reviewer models from their commands word for word (`:64-66`): edit those three commands, not `/po-drive`, for those stages.

## Open questions
- The settings' shape and the meaning of a missing line — ADR-0148, `status: proposed`, options ranked 1 (five settings with `auto`), 2 (`strong`/`light` only), 3 (one list setting). The owner settles it.
- Whether a named `Model execute` overrides the complexity rule wholly (option 1 says yes: a name pins the implementer; `auto` keeps the rule).

## Complexity
2 → 3: eight method files at their word ceilings, two fail-closed stop clauses to carve out under `po-lint`, and an ADR reversing an option ADR-0032 turned down.

## Split
—
