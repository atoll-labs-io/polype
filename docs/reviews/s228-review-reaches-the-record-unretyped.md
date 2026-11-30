# Review — s228-review-reaches-the-record-unretyped

[Story](../stories.md) · [Plan](../plans/s228-review-reaches-the-record-unretyped.md) · [Verification](../verif/s228-review-reaches-the-record-unretyped.md)

Method version: 0.13.4
Recorded: 2026-11-30T12:27:26+01:00

Diff reviewed: `git diff main...story/s228-review-reaches-the-record-unretyped`, in a context that did not write it. Findings rated critical, major or minor.

Review status: complete
Fix loop: 0
Reviewed tree: cee7a88a2fda9a971dba948f55b4a7ce5ebd7bcb

## When blocked
- not blocked

## Ownership
Diff listed with `git diff --name-only main...story/s228-review-reaches-the-record-unretyped`. Each path was checked against the story's `Owns` using the overlap rule of the `review-antihallu` skill.
- [x] Every path is inside `Owns`. `po/` covers `po/Cargo.toml`, `po/Cargo.lock`, `po/src/record/mod.rs` and `po/src/record/status.rs`. Each of these is a named entry: `bin/polype`, the three method files, `method/hooks/po-bounds.sh`, `docs/interface-agent.md` and the three test files. `docs/decisions/` covers the added ADR-0146, which the plan also names. The research, plan, verif and tokens files are the story's own pipeline evidence; `method/AGENTS.md:107` lists `docs/tokens/<id>.md`.
- [x] Outside `Owns`: none.
- [x] Inside another running story's `Owns`: none. `git worktree list` shows only this story's worktree besides main.
- [x] The story has an `Owns` line (`docs/stories.md:3703`).

## Evidence reused
- [x] `po-gate verif-current s228-review-reaches-the-record-unretyped` exits 0, so the record is reused. `Verification mode: record`. The unit suite `bash tests/run.sh` exited 0 on tree `1e1e9e1…`, which matches the record's `Tree:` `3ad325c…` outside `docs/`. Type check, E2E and Build are `—` in `AGENTS.local.md`: the project has none of them, and I substituted nothing. "Not proven here" was read: the method prose and `docs/interface-agent.md` are judged by reading, below.
- [x] `po-gate qa-current`: not required. `QA stage: —`, so the story does not go to QA.

## Plan
- [x] Each task is present. Task 1 is `po/src/record/status.rs` plus `mod.rs:180-219`, with the version raised to 0.13.8 in three places. Task 2 is `po-bounds.sh`: `oracle_files`, the deny on `docs/` and oracle files in `check_write_reviewer`, the reviewer's `po record` arm in `check_bash`, and the header comment. Task 3 is `reviewer.md`, task 4 is `po-review.md` and `po-drive.md:92`, task 5 is `interface-agent.md:274`, and task 6 is the full suite through `po-run`.
- [x] Each run interdict was checked one by one:
  - No file outside `Owns` changed: `method/word-budget`, `method/templates/review.md`, `po-gate.sh`, `tests/journey-reaches-every-stop.test.sh`, `tests/review*.test.sh` and the two oracle tests the plan names are all untouched.
  - `tests/bounds.test.sh` is untouched.
  - `allowed-tools` of `po-review.md` and `tools:` of `reviewer.md` are unchanged.
  - The reviewer's Edit outside `docs/` and the oracle files keeps its behaviour, and no git rule changed.
  - `po record qa`, `po record tokens` and `--composed` skip both new checks (`mod.rs:180`, `!request.composed`).
  - Word ceilings are held by `bin/po-lint` in the suite.
  - `.claude/`, `.polype/` and the body of ADR-0146 are untouched.
- One change the plan did not ask for: the two `record-review-loose-ends` tests (see the finding).

## References
- [x] Every import, call, API and configuration key is confirmed: `compose::strip_own_header`, `project::git` (`po/src/project.rs:21`), `output::reply`, `Refusal`, `refuse`, `output::REFUSED`/`UNREADABLE`, and in the hook `try_story_of_dir`, `owns_line`, `resolve_path` and `lex_command`'s `r`/`q`/`c` word types (`po-bounds.sh:345-400`). `oracle_files` reproduces `table_rows` (`po-gate.sh:580-600`) for the first cell, including the first-matching-table rule and the stop at the next `##`.
- [x] No value only looks right without a source. The three status-line values match `method/templates/review.md`: its placeholders `<complete | blocked>`, `<0 for…>` and `<40 hex…>` are refused, as the oracle shows. Parsing `git status --porcelain=v1 -z` (`XY PATH`, with the original path as the next NUL field for R/C) matches git's documented format.

## Rules
- [x] `AGENTS.md` conventions are respected: method files are in English, the version is raised (ADR-0122), and the commit message has no co-author trailer.
- [x] No accepted ADR is contradicted. ADR-0146 is accepted and the code follows option A. Shell writes into `docs/` or onto an oracle file pass the hook (my probes: `echo x > docs/reviews/foo.md` and `sed -i … <oracle>` both exit 0), but this is a bypass ADR-0146 explicitly accepts in addition to ADR-0052's list, so it is not a finding.

## Tests
- Oracle: `po-gate oracle-intact s228-review-reaches-the-record-unretyped` → exit 0
- `po-gate oracle-intact s228-review-reaches-the-record-unretyped`: exit 0. The oracle `tests/review-reaches-the-record-unretyped.oracle.test.sh` is intact. The record's `## Oracle changes` concerns s180's oracle, judged below.
- `po-gate floor-guard s228-review-reaches-the-record-unretyped main`: exit 0, nothing lowered.
- Test count: 3 oracle tests, well within `Test budget: 25`. They use the real `po` binary, the real hook and real git worktrees, with no mocks. Fixtures and the bounds harness were read, and none of the six kinds of test that prove nothing appears.
- The s180 oracle change (`test_reply_is_true_when_the_last_write_fails` commits its doctored hook before recording) leaves its assertions intact and does not weaken the criterion it tests. It is documented in `## Oracle changes` with the lead's decision.
- Bite proofs. Only the oracle file was rerun unless stated; each mutation was undone with `git checkout -- <file>` and proven by `git diff --exit-code`:
  1. `mod.rs:182`, status-lines refusal disabled (`if false && …`): 1 failure (`answer_recorded_without_lead`).
  2. `mod.rs` code-left-behind refusal disabled: 1 failure (`judge_cannot_write_by_hand`).
  3. `po-bounds.sh`, oracle-file deny disabled (`true || deny`): 1 failure (`judge_cannot_write_by_hand`, "Edit of tests/demo.oracle.test.sh").
  4. `po-bounds.sh`, the `po record` story-id comparison removed: 1 failure (`judge_cannot_write_by_hand`, `record review s03-en`).
  5. `mod.rs:180`, the `!request.composed` exemption removed, with `tests/record-writes-reports.test.sh` run: 1 failure (`composed_report_is_not_checked`).
  Every rule bit.

Lenses run: Security (path `method/hooks/po-bounds.sh`, a permission/policy hook; content: a check on who may write a review record). Dependencies (lockfile `po/Cargo.lock` changed: only `po`'s own version moved, with no dependency entry added, removed or bumped, so nothing to judge).

## Findings
- minor — method/agents/reviewer.md:64 — `po record review` now refuses any reviewer answer without a 40/64-hex `Reviewed tree:` (`po/src/record/status.rs:22`), and the reviewer hands back only `po`'s JSON. A reviewer whose blocked report comes from failing to take the tree (for example a refused `git rev-parse`) can therefore never record it. The lead then writes a generic "reviewer failed" report via `po-review.md:39`, and the blocked report's `Failure cause:` is lost. Requiring the tree is not new, since the old `po-review.md` prose already did. What changed is that the lead no longer holds the text to salvage it.
- minor — tests/record-review-loose-ends.oracle.test.sh:73 — This change, and the matching line at `tests/record-review-loose-ends.test.sh:20`, is absent from the plan's tasks and `## Files touched`: task 1 only said these files "stay green". The files are inside `Owns` (main 5e074bf) and the change is justified in the record's `## Oracle changes` by the lead's decision. Its absence from the plan is a gap in the plan, not in the code.

## Not verified
- The new prose was never run by a real model session. That covers the reviewer recording its own answer through a heredoc, the in-context re-ask after a `status-lines`, `findings-shape` or `security-shape` refusal, and the hand-back of only the JSON line. This review itself was dispatched with the installed (pre-s228) agent file and prompt, so it hands its answer back for the caller to record. To cover it, a person should run one `/po-review` on a later story once `polype update` installs these files, and confirm that `Recorded:` grows and the lead never sees the text.
- The lead's `^Recorded:` before/after count in `po-review.md` `## Recording` is prose only, with no script reading it (plan: candidate for a `po-eval` control arm, #208). It was judged by reading only.
- I did not check whether Claude Code's permission layer lets the reviewer subagent's Bash run `"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po"` without a prompt. Only `po-bounds` was exercised. A person should check this in a real run.
- The journey suite (`tests/journey/`) and the rest of the unit suite were not rerun here. Both rely on the record's passing `po-run` row.
- The `worktree-unreadable` path (git status failing) has no test and was not provoked. It was read only.

Max severity: minor
Ship allowed: yes
