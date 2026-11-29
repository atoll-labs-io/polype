---
validated: yes
---
# Plan — s227-tokens-are-measured

[Story](../stories.md) · [Research](../research/s227-tokens-are-measured.md)

Branch `story/s227-tokens-are-measured`. Read `docs/research/s227-tokens-are-measured.md` first; this plan builds on it without repeating it.

**Since the research** (a stage already recorded is resumed, never rewritten): its two `Owns` gaps are closed by `docs/stories.md` at c866236 (`tests/trust-signals.oracle.test.sh` and the four method files with expected-uncommitted lists added, the non-existent `method/templates/verif.md` removed). Its open question is settled: the owner chose option B on 2026-11-29 (decision d-0070), now [ADR-0145](../decisions/ADR-0145-les-tokens-de-chaque-etape-voyagent-non-commites-avec-la-story.md) `status: accepted`. Its writing-side facts about a commit door in `po/src/ship/git.rs` no longer apply: `po record tokens` commits nothing. Shifted lines: `commit_docs` is `po/src/ship/land.rs:432-452`; `record::worktree` returns a `PathBuf` (`po/src/record/mod.rs:104-135`); the s170 pins are `tests/trust-signals.oracle.test.sh:163-164` and `:194-195`.

## Story
Each stage of a story (plan, design, execute, QA, review) leaves the token total of its subagent, given by the lead, as one line of a file of the story that `po` reads; `po state` returns per shipped story the total and its detail per stage, `null` when nothing was recorded; `po`'s version rises.

- `stage_tokens_recorded` — a stage whose subagent total the lead gives is recorded, one line per stage, in a file of the story that `po` reads.
- `state_sums_tokens` — `po state` returns, per shipped story, the token total and its detail per stage, and `null` when nothing was recorded.
- `version_raised` — `po`'s version rises (ADR-0122).

## Reuse

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| Story worktree check of `po record tokens` | repository: `worktree` (`po/src/record/mod.rs:104-135`), reachable from a child module `record/tokens.rs` | — |
| Writing the tokens file | repository: `write_atomic` (`po/src/record/mod.rs:318-327`), which creates the folder | — |
| `Recorded` stamp of a row | repository: `clock::local_now` (`po/src/clock.rs:3-5`) | — |
| Refusal replies | repository: `refuse` (`po/src/record/mod.rs:64-69`) | — |
| Committing the file at ship | repository: one more path in `commit_docs` (`po/src/ship/land.rs:432-452`), which already skips clean or absent paths | — |
| Reading the landed tokens file | repository: `landed::read_blobs` (`po/src/trust/landed.rs:12`), one more folder at `po/src/trust/mod.rs:65` | — |
| Parsing token rows | new code: `signals::tokens`, cells split as `signals::duration` does (`po/src/trust/signals.rs:111-113`) | `duration` reads `## Runs` and time cells only; no table reader is shared |
| Per-stage sum | standard library: `BTreeMap<String, u64>` serialised by serde | — |

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/tokens-are-measured.oracle.test.sh` | `600781661 5295` |

| Criterion | Test |
| --- | --- |
| `stage_tokens_recorded` | `test_stage_tokens_recorded` — through `po record tokens`: the reply's `path` exists in the worktree and is left uncommitted, `story/<id>` does not move and nothing is staged, one line per recorded count naming its stage, refusals exit 2 with `written: false` and leave the file unchanged, `wrong-branch` outside the worktree |
| `state_sums_tokens` | `test_state_sums_tokens` — records in a lane, the implementer-like `git add -A` commit, the branch squashed to `<id>: Landed`, then `po state --all`: `{"stages":{"execute":500,"plan":1000,"review":50},"total":1550}`, and `null` for a story with no record |
| `version_raised` | `test_version_raised` — `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype` agree and stand above 0.13.6 |

The method prose of tasks 5-6 speaks to a model: no oracle and no phrase test, the reviewer judges it by reading, and it is a candidate for a `po-eval` control arm (#208).

## Tasks
1. [x] **`po record tokens <id> <stage> <count>`** (`po/src/record/tokens.rs`, routed from `parse`/`main` of `po/src/record/mod.rs` before the `.polype/version` and template reads, `:143-164`). `<stage>` is one of `plan`, `design`, `execute`, `qa`, `review`; `<count>` ASCII digits only, parsed as `u64`, above 0; anything else, a missing or extra argument → exit 2 `usage`, `written: false`, nothing written. Worktree through `worktree` (exit 2 `wrong-branch`). Create `docs/tokens/<id>.md` when absent (`# Tokens — <id>`, one sentence: `po record tokens` appends one row per subagent call, never edited by hand; then `| Stage | Tokens | Recorded |` and its separator), append `| <stage> | <count> | <clock::local_now()> |` through `write_atomic`; an I/O error → exit 2 `unwritable`, `written: false`. No git command runs: the file stays uncommitted (ADR-0145). Success → exit 0 `{"path": "docs/tokens/<id>.md", "stage", "tokens"}`. Extend `USAGE` (`:71`). — fails: `test_stage_tokens_recorded`.
2. [x] **`po ship land` commits the tokens file with the review**: add `docs/tokens/<id>.md` to the paths of `commit_docs` (`po/src/ship/land.rs:433`) and its doc comment; the message stays `<id>: review`. Nothing else in `po/src/ship/` changes. — fails: `test_journey_lands_with_its_tokens` (task 8: the review's row would miss the landing and `ship clean` would refuse `dirty-worktree`).
3. [x] **`trust.tokens`** (`po/src/trust/`). Add `"tokens"` to the folders of `po/src/trust/mod.rs:65`; a `Tokens { total: u64, stages: BTreeMap<String, u64> }` (Serialize) and `pub tokens: Option<Tokens>` in `Trust` after `cost_usd`; `signals::tokens(file("tokens"))`: table rows whose first cell is one of the five stages and second cell digits only, summed per stage; header, separator and any other row skipped; no row kept → `None`; a sum that overflows `u64` → `None`, never a wrapped number. — fails: `test_state_sums_tokens`; `test_unreadable_token_rows_are_skipped` (task 8).
4. [x] **s170's oracle follows the new field** (`tests/trust-signals.oracle.test.sh`, now in `Owns`): add `"tokens"` to the sorted key list of `test_shipped_stories_carry_trust` (`:163-164`) and `"tokens": null` to the bare story's object in `test_unknown_is_null_never_guessed` (`:194-195`); nothing else in the file moves, and the verification record says why. — fails: both s170 tests, until done.
5. [x] **The expected-uncommitted lists name the file** (ADR-0145): `method/agents/planner.md:22`, `method/agents/designer.md:20`, `method/agents/implementer.md:24` and Law 4 of `method/AGENTS.md:107` add `docs/tokens/<id>.md`. Each file sits at its word ceiling (`method/word-budget`: 1336, 959, 1141, 3731): each removes in the same file at least as many words as it adds, without dropping a rule (the planner's line can trade its first `and` for the path: net zero). `method/word-budget` is not raised. — fails: `bash bin/po-lint` (ceilings); the rule is judged in review.
6. [x] **The lead records each stage**. `method/commands/po-drive.md` `### Dispatching` (`:59-66`): one sentence after the numbered list — each subagent that returns has the total tokens the harness reported for its call recorded in its lane, `cd <worktree> && po record tokens <id> <plan|design|execute|qa|review> <total>`, before that lane's next stage, and the reviewer's before `/po-ship` (a later row would stay outside the landing and block `ship clean`); a refusal is reported and stops nothing. A planner's research-only call counts as `plan`, a fix run as `execute`. In `## By hand` of `po-qa.md:19`: one clause sending to that sentence. `po-execute.md` and `po-review.md` get none: their Bash may run only `po next` (ADR-0120), and `po record review`, `po next`, `po-gate findings-shape` for the review, so an execute or review run by hand leaves no token row, as ADR-0145's Neutral consequence already accepts for `/po-plan` and `/po-design`; no command's permissions change (lead's decision, 2026-11-29). Same word rule as task 5 (`po-drive.md` 2262/2266, `po-qa.md` 552/552). — fails: `bash bin/po-lint`; the rule is judged in review.
7. [x] **The contract says it** (`docs/interface-agent.md`): `"tokens": null` in the JSON example after `cost_usd` (`:86`); a trust-table row `tokens` after `:128` — `{"total", "stages"}` or `null`, read in `docs/tokens/<id>.md` as `po record tokens` writes it, each stage the sum of its rows; a lead-verbs row `record tokens <id> <stage> <count>` beside `record review|qa` (`:272`): what it writes, that it commits nothing, the refusals (`usage`, `wrong-branch`, `not-a-project`, `unwritable`, exit 2), ADR-0145; in the `ship land` row (`:274`), the commit on `story/<id>` names `docs/tokens/<id>.md` beside the review and the record. `contract` stays `1`: a field is added, none changes. — no automated test; the reviewer compares with tasks 1-3.
8. [x] **Tests of the story** (`tests/tokens-are-measured.test.sh`), **the journey records tokens** (`tests/journey/journey.sh`, `journey_apply` `:413-492`) and **the version**. In the journey, after each of `plan`, `design`, `execute`, `fix` (as `execute`), `qa`, `review` succeeds, `po record tokens <id> <stage> 1000` in the lane, a refusal stopping the journey through `journey_refused`. Tests: `test_unreadable_token_rows_are_skipped` — a landed `docs/tokens/<id>.md` holding a `ship` row, a `lots` count and one good `plan` row reports `{"plan": …}` only, and one holding only bad rows reports `null`; `test_journey_lands_with_its_tokens` — a full-track journey with QA and a fix loop, hooks on, lands as `<id>: <title>`, `ship clean` succeeds, and `po state --all` gives that story `stages` with `plan`, `execute`, `qa`, `review`, each a multiple of 1000 (the last `review` row reaches the landing only through task 2). Raise `po` to 0.13.7 in `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype:28`. — fails: those two tests, `test_version_raised`, `bin/po-version-check`.

## Scene viewpoints
—

## Run interdicts
- Empty diff: `.claude/`, `.polype/`, `AGENTS.md` at the root, `method/hooks/`, `method/templates/`, `method/word-budget`, `method/agents/qa.md`, `method/agents/reviewer.md`, `method/commands/po-ship.md`.
- `po/src/ship/`: only `land.rs` changes, and only the path list and doc comment of `commit_docs`; `git.rs`, `push.rs`, `clean.rs`, `file.rs` keep an empty diff.
- `po/src/record/` launches no git that writes: `grep -n "ship::git" po/src/record/` prints nothing.
- `cost_usd` stays a constant `null`; `contract` stays `1`; no `po state` field other than `trust.tokens` appears.
- `po/Cargo.toml` changes only its `version` line: no new dependency.
- `tests/trust-signals.oracle.test.sh`: only the two pins of task 4 change.
- `tests/tokens-are-measured.oracle.test.sh` changes only through `## Oracle changes` of the record.
- No test looks for a phrase of `method/` that no script reads.

## The pivot
ADR-0145 option B: the tokens file stays uncommitted like the research and the plan, the implementer's `git add -A` takes the rows written before it, and `po ship land`'s `commit_docs` takes those written after. It could be wrong in three ways:
- An agent or gate stops on an uncommitted file outside the four lists of task 5: compare `method/agents/qa.md:29,43-49` (only outside `docs/`, and a baseline taken before the walk), `/po-qa`'s commit of `docs/qa/<id>/` alone, every `code_matches` of `method/hooks/po-gate.sh:74-75`, and `po/src/ship/land.rs:275-295` (`root_clean` reads the root, not the lane).
- A row recorded after `po ship land` misses the landing and leaves the lane dirty, so `ship clean` refuses (`po/src/ship/clean.rs:206-224`): the po-drive sentence puts the reviewer's row before `/po-ship`; the journey of task 8 lands and cleans with every row in place.
- The fix run commits rows the review run did not see, or `commit_docs` finds nothing new: both are harmless since gates ignore `docs/`; the journey's fix loop exercises it.

## Files touched
`po/src/record/mod.rs`, `po/src/record/tokens.rs` (new), `po/src/ship/land.rs`, `po/src/trust/mod.rs`, `po/src/trust/signals.rs`, `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype`, `method/AGENTS.md`, `method/agents/planner.md`, `method/agents/designer.md`, `method/agents/implementer.md`, `method/commands/po-drive.md`, `method/commands/po-execute.md`, `method/commands/po-qa.md`, `method/commands/po-review.md`, `docs/interface-agent.md`, `tests/journey/journey.sh`, `tests/tokens-are-measured.test.sh` (new), `tests/trust-signals.oracle.test.sh`, and, already written here, `docs/research/…`, `docs/plans/…`, `docs/decisions/ADR-0145-…`, `tests/tokens-are-measured.oracle.test.sh`.

Not touched, out of `Owns`: `method/commands/po-ship.md:31` ("commits the review and record rows") stays true but no longer names every path; reported, not fixed here.

## Test strategy
Every rule lives in `po`, so every test goes through the binary's own interface (`po record tokens`, `po state`, the `po ship` sub-steps) in throwaway repositories — the adapter and the reader are the layer. Five tests in all, within `Test budget` 25: the oracle's three; `test_unreadable_token_rows_are_skipped`, the "never guessed" rule of `trust` applied to the new reader; `test_journey_lands_with_its_tokens`, the one end-to-end scenario, the only place where the uncommitted file meets the real agents' paths, the pre-commit, `commit_docs` and `ship clean`. Two existing s170 tests change only their expected key set (task 4). No mock of a service: git runs for real; the journey's `gh` and `cargo` doubles stay as they are. The method prose is judged by reading.

Automated: the five tests above, the two edited s170 tests, the full suite once at the end through `po-run`, `bin/po-lint`, `bin/po-version-check`. Visual checks: none.

## Done when
- one commit `s227-tokens-are-measured: Les tokens de chaque étape sont relevés` landed through a pull request;
- `bash tests/run.sh` green, `bin/po-lint` and `bin/po-version-check` pass;
- ADR-0145 accepted (option B, d-0070) and the tasks matching it;
- a review with no open critical finding.
