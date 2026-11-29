# Research — s227-tokens-are-measured

[Story](../stories.md)

## Structuring facts
- **False assumption (Owns)**: the story owns `method/templates/verif.md`, which does not exist; the record template is `method/templates/verification-record.md` (`method/word-budget:65`). The plan does not need it, so the entry is only dead.
- **False assumption (Owns)**: adding a field to `trust` breaks s170's oracle, which pins the exact key set and the whole `trust` object of a bare story (`tests/trust-signals.oracle.test.sh:163-165`, `:191-192`). That file is outside `Owns`: the story must add `tests/trust-signals.oracle.test.sh` before execute.
- **No existing file of the story lives from the first measured stage to the last**: the record is written at execute (`method/templates/verification-record.md:7`), a story with a screen has no plan during research and design (`method/agents/planner.md:32`), the short track has no research. A new file left uncommitted stops the designer and the implementer, whose lists of expected uncommitted work are closed (`method/agents/designer.md:20`, `method/agents/implementer.md:24`, `method/AGENTS.md:107`). Where the line lives is therefore structural: drafted as ADR-0145 (`status: proposed`), track raised to `full`.
- Reading side is ready: `po state` reads each shipped story's `reviews`, `plans`, `verif` blobs at its landed commit in one batch (`po/src/trust/mod.rs:62-67`) and fills `Trust` (`po/src/trust/mod.rs:13-23`, `:79-89`); `cost_usd` is a constant `None` (`:88`).
- Writing side: only `po/src/ship/` may launch a writing git (`po/src/ship/git.rs:1-4`, ADR-0130, widened by ADR-0141 for `fetch_origin`, `:31-33`); `po record` already resolves and checks the story worktree (`po/src/record/mod.rs:104-135`).

## Story
The lead gives `po` each stage's subagent token total; one line per stage lands in a file of the story that `po` reads; `po state` returns per shipped story the total and its detail per stage, `null` when nothing was recorded; `po`'s version rises (ADR-0122).

Criteria: `stage_tokens_recorded`, `state_sums_tokens`, `version_raised`.

## Current code
- `po/src/main.rs:32` routes `record` to `record::main`; `po/src/record/mod.rs:73-101` parses `review|qa <id> [--composed]`, `USAGE` at `:71`; `main` at `:143` reads `.polype/version` (`:153`) and the template (`:156`) before stdin — a `tokens` kind needs neither.
- `record::worktree(id)` (`po/src/record/mod.rs:104-135`): finds the project through the git common dir (`po/src/project.rs:39-49`), takes `--show-toplevel`, refuses `wrong-branch` (exit 2) unless HEAD is `story/<id>`.
- `write_atomic` (`po/src/record/mod.rs:318-327`): temp file beside the target then rename; `roll_back` (`:309-314`).
- `crate::clock::local_now()` (`po/src/clock.rs:3-5`): `%Y-%m-%dT%H:%M:%S%:z`, the review's `Recorded:` stamp (`po/src/record/mod.rs:231-232`).
- `po state` → `trust::shipped` (`po/src/trust/mod.rs:51-94`): stories of the milestone (or all with `--all`) that `Landed` finds by subject `<id>:` on the target branch (`po/src/context/lanes.rs:76-95`); blobs `<commit>:docs/<folder>/<id>.md` read by `landed::read_blobs` (`po/src/trust/landed.rs:12`).
- `signals::duration` (`po/src/trust/signals.rs:96-131`) parses a markdown table section by section, cells split on `|` from both ends (`:111-118`): the pattern a tokens reader follows.
- `ship::git::run` is `pub(super)` (`po/src/ship/git.rs:27-29`); `fetch_origin` is the one `pub(crate)` door (`:31-33`). `ship land` already commits `docs/reviews/<id>.md` and `docs/verif/<id>.md` on `story/<id>` as `<id>: review` (`po/src/ship/land.rs:431-452`).
- Version 0.13.6 in `po/Cargo.toml:3`, `po/Cargo.lock:61`, `bin/polype:28`; `bin/po-version-check` requires all three to move together.

## Attachment points
- New kind in `po/src/record/mod.rs` (`Kind`, `parse`, `USAGE`), handled before the template read, or a sibling module `po/src/record/tokens.rs`.
- A `pub(crate)` commit door in `po/src/ship/git.rs` beside `fetch_origin`, committing one path with `git commit -q -m <msg> -- <path>` after `git add -- <path>`.
- `po/src/trust/mod.rs`: add `"tokens"` to the folders of `:65`, a `tokens: Option<Tokens>` field in `Trust`, filled by a new `signals::tokens`.
- `method/commands/po-drive.md` `### Dispatching` (`:60-68`): the lead records each subagent's total after it returns. By hand: `## By hand` of `po-execute.md:17-18`, `po-qa.md:19-20`, `po-review.md:19-20`.
- `docs/interface-agent.md`: JSON example (`:77-87`), trust table (`:118-128`), lead verbs table (`:265-280`, the `record review|qa` row).
- `tests/journey/journey.sh` `journey_apply` (`:413-492`): one place per stage where a replayed journey can record tokens.

## Verified interfaces
- `po_in`, `one_object`, `fixture`, `lane`, `plan_in` (`tests/state-as-json.oracle.test.sh:18-79`): a Polype project at `$F` with `.worktrees/` ignored and `Worktree root: .worktrees/`; `lane` makes `$F/.worktrees/<id>` on `story/<id>`.
- `output::OK/REFUSED/UNREADABLE` = 0/1/2 (`po/src/output.rs:5-7`); usage refusals reply `{"error","message","written": false}` with exit 2 (`po/src/record/mod.rs:64-69`).
- The Agent tool reports, at the end of each call, the subagent's total tokens to the lead; `po` cannot see it (story note).
- Gates leave `docs/` out of every tree comparison (`method/hooks/po-gate.sh:74-75`); the pre-commit lets a docs-only commit through before plan approval (`method/hooks/po-gate.sh:394-402`).
- Word ceilings: `po-drive.md` 2262/2266, `po-execute.md` 614/614, `po-qa.md` 552/552, `po-review.md` 880/886 (`method/word-budget`, counted with `LC_ALL=C awk '{n+=NF}'`).

## Traps
- `tests/trust-signals.oracle.test.sh:163` and `:191` fail as soon as `tokens` joins `Trust` (see Structuring facts): Owns gap.
- A tokens commit after `po ship land` makes the landing stale (`po ship push` re-derives the tree, `stale-landing`) and `ship clean` refuses a branch head the landing does not hold (`branch-not-landed`): the review's line is recorded before `/po-ship`.
- `git commit -- <path>` commits that path only, leaving the planner's research and plan uncommitted (the designer and implementer expect them so).
- With hooks on (`core.hooksPath .polype/hooks`), the pre-commit scans added lines for tokens and keys: a row `| plan | 48211 | <date> |` holds none.
- `tests/journey/` is replayed by several suites (`tests/journey-runs-to-a-landed-commit*.sh`, `tests/journey-reaches-every-stop*.sh`): a record step that fails must stop the journey loudly, never silently change other suites' outcomes.
- `docs/direction.md`: no prose rule added to `method/` without removing as many words from the same file; `bin/po-lint` enforces the ceilings.
- `.claude/` and `.polype/` are installed copies: never edited.
- No migration; no new dependency (serde, serde_json, jiff already there, `po/Cargo.toml:8-10`).

## Open questions
- ADR-0145: the owner settles where the line lives (options ranked there). The plan is written for option 1.
- Count `0`: refused here (a subagent call is never free); a later measure may want it.
- By-hand `/po-plan` and `/po-design` run in the session and leave no line: accepted by ADR-0145, Neutral.

## Complexity
3 → 3: one new `po record` kind, one parser and one field in `trust`, prose in two to four commands; the extra weight is the ADR and the Owns correction, not the code.

## Split
—
