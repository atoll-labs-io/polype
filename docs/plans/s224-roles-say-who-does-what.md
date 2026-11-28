---
track: flow
validated: yes
---
# Plan (short track) — s224-roles-say-who-does-what

[Story](../stories.md)

Written by the planner. On the short track this one file stands in for both the research and the plan: there is no `docs/research/<id>.md`.

## Verified facts
No assumption of the story proved false. Line numbers below are those of `main` 535f63a.

- `method/commands/po-review.md:9` declares `  - Write`; `:34` ends with "Write nothing by hand." Recording goes only through `po record review` (`:34`), a blocked report too (`--composed`, `:34`): nothing in the file uses `Write`. Its tool set is pinned whole by `tests/delegating-commands-are-briefs.oracle.test.sh:21` (s198 oracle, now in `Owns`), and `tests/review.test.sh:29-30` pins that it lacks `Edit` and `Bash`.
- `method/commands/po-plan.md:20-21`: `## By hand` opens with "A subagent skips this paragraph.", but `:23` ("Everything below reads and writes inside…") and `:25` ("**A plan file already present?** Skip to "Approval"…") sit under the same heading until `## Inputs` at `:27`. The planner reads this file (`method/agents/planner.md:35`) and is dispatched with a plan already on disk on `plan-validated refuses` under `autonomous` (`po/src/next/lane.rs:104`), so `:25` is its line.
- `method/commands/po-design.md:13-16`: same shape; `:16` (what to read, and "Everything below reads and writes inside…") sits under `## By hand`. The designer reads this file (`method/agents/designer.md:28`) and already holds its own design-system and `Design source` stops (`designer.md:21-22`).
- `po-design.md:14` goes on on `plan` with reason `plan-validated refuses`, i.e. with a plan already on disk, and nothing makes that plan be redone. The planner already stops at research for a screen story with no design (`planner.md:32`), so research → design → plan is the normal order.
- The driver has a second route to a design after a plan: `po/src/next/lane.rs:89-95` answers `design` for a screen story with no `design.md` before it looks at the plan (`:98-99`). `po/` is not in `Owns`; with the stop of task 2 the designer stops there and the lane goes to a human. Making `po next` answer `ask` there is a follow-up issue, not this story.
- `po-plan.md` cannot refuse the same way: rerun on an existing plan it skips to Approval (`:25`), and the designer may write only under `docs/designs/<id>/` (`designer.md:48`). So the plan is redone by a person deleting it, then `/po-plan` writing it from the design.
- `method/hooks/po-bounds.sh:803-805` refuses `git commit` (and reset, merge, rebase…) outside a `story/<id>` branch, a throwaway repository included (#445). It stays as is (owner, 2026-11-26). `method/agents/implementer.md:55` names po-bounds refusals but not this case.
- Word ceilings (`method/word-budget`, checked by `bin/po-lint`): implementer 1141, po-review 886, po-plan 627, po-design 680; each file is exactly at its ceiling. Frontmatter words count. A raise needs an owner's decision, so each file trims what it adds.
- Pinned phrases that must stay: `tests/lint.test.sh:111-112` (the "no `AGENTS.local.md` → stop, naming `/po-setup`" stop stays inside `## By hand` of po-plan and po-design, a gate section for `bin/po-lint:194`); `tests/escalation-contract.test.sh:14` (marker line under `## Writing the plan` of po-plan); `tests/designer-browser.test.sh:28-29` ('It writes no source file.', 'never code: nothing in it is copied into source files'); `tests/bounds.test.sh:67` ('A po-bounds refusal is a stop'); `tests/bounds-messages.test.sh:76-77`; `tests/run-ledger.test.sh:150`; `tests/own-context-commands-are-briefs.oracle.test.sh:15-17` (po-plan tools unchanged, po-design without a tool list). None of the phrases removed below is pinned (checked with `grep -rn` over `tests/`, `bin/`, `po/src`).

## Escalation signals

| Signal | Before reading the code | After reading the code |
| --- | --- | --- |
| Migration | absent — story text | absent — only four method files change |
| New screen | absent — `Surface: command` | absent — no screen file touched |
| Authorization or tenant scope | absent — story text | absent — `po-bounds.sh` untouched (story note) |
| API contract | absent — story text | absent — `po next` output unchanged, `po/` untouched |
| New dependency | absent — story text | absent — prose and one bash test file |
| Technical choice that deserves an ADR | absent — story text | absent — the stop shape follows ADR-0016 / Law 1 stage order; ADR-0144 left unused |
| Defect to fix (`Fixes` / `Corrige`) | absent — no such line | absent — the review findings were filed as issues, not as a `Fixes` line |

## Story
As the owner, I want the implementer to know that a proof needing commits goes through a test or back to the reviewer, `/po-review` to lose the `Write` tool it never uses, and what a subagent needs to stop sitting under `## By hand` (#445, #266, #423, #425). Criteria: `review_has_no_write`, `subagent_reads_its_lines`, `design_after_plan_redoes_the_plan`, `implementer_probe_rule`. Remove as many words as are added.

## Reuse
The plan writes no new code: four prose files and two oracle files change; the oracle reuses `lacks_tool`, `require_file` and `fail` of `tests/lib.sh:29,42,12`.

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/roles-say-who-does-what.oracle.test.sh` | `3724724551 1936` |
| `tests/delegating-commands-are-briefs.oracle.test.sh` | `1830706794 1578` |

The second file is the s198 oracle: its line 21 lost `Write|` from po-review's expected tool set, because this story changes that clause.

| Criterion | Test |
| --- | --- |
| `review_has_no_write` | `test_review_has_no_write` (and `test_commands_still_lint` of the s198 oracle) |
| `subagent_reads_its_lines` | `test_subagent_reads_its_lines` — `## By hand` of both files holds one non-blank line starting "A subagent skips this paragraph.", and the moved lines exist outside it |
| `design_after_plan_redoes_the_plan` | `test_design_after_plan_redoes_the_plan` — no `plan-validated refuses` in po-design, and a `` `docs/plans/<id>.md` … → stop`` line outside `## By hand` |
| `implementer_probe_rule` | — speaks to a model: the reviewer judges it by reading; candidate for a `po-eval` control arm (#208) |

All four oracle tests were run by the planner: red on 535f63a, green on a scratch copy holding the text of the tasks below.

## Tasks
Texts in quotes are the planner's tested draft; the word counts given are those of that draft.

1. [x] `method/commands/po-review.md`: delete the line `  - Write` (`:9`) and the sentence " Write nothing by hand." ending `:34`. 886 → 880 words. Fails if wrong: `test_review_has_no_write`, `test_commands_still_lint` (s198).
2. [x] `method/commands/po-design.md`:
   - `:2` description → "Settles one story's screen from docs/design-system.md — a note of deltas, plus one artefact for a new screen, looked at in a browser, never measured".
   - `:11` → "This command writes down a story's screen. It writes no source file."
   - `:14`: drop " or `plan-validated refuses`" and the sentence " Do not set it for them." (the stop it follows already says "themselves"). Everything else of the paragraph stays, the `/po-setup` stop included.
   - Replace `:16` with a new section after the By hand paragraph:
     ```
     ## Checks
     Everything below reads and writes inside `<Worktree root><id>`. `docs/plans/<id>.md` on disk → stop, writing nothing: a person deletes that plan and the oracle files it names, so `/po-plan` writes it again from this design.

     Read the `design-doctrine` skill, the story, `docs/research/<id>.md` when present, and `docs/design-system.md`.
     ```
   680 → 677 words. Fails if wrong: `test_subagent_reads_its_lines`, `test_design_after_plan_redoes_the_plan`, `tests/lint.test.sh` (fail-closed mutation of po-design), `tests/designer-browser.test.sh`.
3. [x] `method/commands/po-plan.md`: remove the empty-line-separated `:23` and `:25` paragraphs from under `## By hand` and put them, unchanged and in that order, as the first two paragraphs under `## Inputs` (before "The story, `docs/research/<id>.md`…"). 627 → 627 words. Fails if wrong: `test_subagent_reads_its_lines`, `tests/lint.test.sh` (fail-closed mutation of po-plan), `tests/escalation-contract.test.sh`.
4. [x] `method/agents/implementer.md`, the probe rule and its word trim:
   - `:55`: append " It refuses `git commit` outside `story/<id>`, so a proof that needs commits goes in a test run by `Test`, or to the reviewer."
   - `:19` "skill. Apply it; it is not restated here." → "skill, not restated here."
   - `:25` → "- Read `docs/research/<id>.md`: it says what is true in the code and where the traps are."
   - `:37` "no invented component test: describe the check you made and what you saw." → "no invented test: describe what you checked and saw."; and "before you finish**: unit tests miss what makes a feature unusable." → "before you finish**."
   1141 → 1141 words. Judged by reading (`implementer_probe_rule`); `tests/bounds.test.sh`, `tests/bounds-messages.test.sh`, `tests/run-ledger.test.sh` keep their phrases.
5. [x] Run `bash bin/po-lint method` (word ceilings, fail-closed) and the focused tests: `bash tests/run.sh roles-say-who-does-what.oracle.test.sh delegating-commands-are-briefs.oracle.test.sh lint.test.sh escalation-contract.test.sh designer-browser.test.sh review.test.sh own-context-commands-are-briefs.oracle.test.sh bounds.test.sh bounds-messages.test.sh run-ledger.test.sh`.

Wording may differ from the drafts if a ceiling or a pinned phrase demands it; any such departure is announced in the final message, and no file may end above its ceiling.

## Scene viewpoints
—

## Run interdicts
- `method/hooks/po-bounds.sh` ends with an empty diff (owner's decision of 2026-11-26).
- `po/` ends with an empty diff: the driver's `design`-after-plan route (`lane.rs:89-95`) is a follow-up issue for the lead to file, not this story.
- `method/agents/designer.md`, `method/agents/planner.md`, `method/commands/po-drive.md` end with an empty diff (outside `Owns`).
- `method/word-budget` ends with an empty diff: no ceiling is raised.
- `.claude/` and `.polype/` (installed copies) are not edited.
- The oracle files keep the sums above unless a row under `## Oracle changes` of the record says why.

## Files touched
`method/commands/po-review.md`, `method/commands/po-design.md`, `method/commands/po-plan.md`, `method/agents/implementer.md`, `tests/roles-say-who-does-what.oracle.test.sh` (new, planner), `tests/delegating-commands-are-briefs.oracle.test.sh` (line 21, planner), this plan, `docs/verif/s224-roles-say-who-does-what.md`.

## Test strategy
Three oracle tests in the new file plus the updated s198 test, within `Test budget` 25. They read structure a script can check: a frontmatter tool list, the extent of a `## By hand` section, and a stop outside it; deleting the rule (re-adding `Write`, moving a line back under `## By hand`, dropping the stop) turns each red. `implementer_probe_rule` gets no test: it speaks to a model. The implementer adds no test of its own. Full suite once at the end through `po-run` (`Full suite: execute-end`); `Typecheck` is `—`.

## Done when
One commit on `story/s224-roles-say-who-does-what` with this plan, the oracle files, the record and the four method files; `bash tests/run.sh` green; `bin/po-lint method` clean; a review with no open critical finding; landed through a pull request.
