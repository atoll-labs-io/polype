# Research — s228-review-reaches-the-record-unretyped

[Story](../stories.md)

## Structuring facts
- **False assumption of the story** — `judge_still_cannot_write_code` says the reviewer "still" cannot write a code file nor the review by hand. It can today: `po-bounds` lets the reviewer's Write and Edit through anywhere in its story worktree but `.git` (`method/hooks/po-bounds.sh:291-299`, ADR-0047, pinned by `tests/bounds.test.sh:421-422`), `docs/reviews/<id>.md` included; only prose forbids it (`method/agents/reviewer.md:35`). The code edit is the bite proof and must stay; the criterion is read as "no hand write of the review, and no `po record` but its own `review`". The story text should be corrected to say so.
- The reviewer's Bash is read by `po-bounds` for git calls only (`method/hooks/po-bounds.sh:762-777`): `po record review` run by the reviewer already passes today, `--composed`, `tokens` and `qa` too.
- `po record review` with `[security]` findings writes the `Private folder` and posts a sensitive decision to the inbox (`po/src/record/security.rs:149-190`): a reviewer that runs it writes, through `po`, outside both of its zones. That is a security bound → ADR-0146 `proposed`, `Technical choice: waiting for a human`.
- Nobody but the lead checks the status lines today: `po-review.md:35` asks the reading context for `Review status:`, `Fix loop:`, `Reviewed tree:`; `po record` checks only findings shape, `[security]` shape and the verdict block through `po-gate findings-shape` (`po/src/record/mod.rs:193-215`, `method/hooks/po-gate.sh:98-145`). Once the lead stops reading, that check must move into `po` — the story's "contrôle de forme compris", and the `po` change that raises the version.
- `method/` is at its word ceilings: `agents/reviewer.md` 1120/1120, `commands/po-review.md` 880/886, `commands/po-drive.md` 2262/2266, total 50061/50157 (`method/word-budget`, outside `Owns`). Every method edit must net zero words or fewer.

## Story
The reviewer's answer reaches `docs/reviews/<id>.md` through `po record review` without the lead reading and retyping it (#399).
- `answer_recorded_without_lead` — recorded by `po record review`, shape check included, its text never through the lead.
- `judge_still_cannot_write_code` — the reviewer writes no code file nor the review by hand; only `po record` writes the record (Law 2, `po-bounds`).
- `version_raised` — `po` goes above 0.13.7 (ADR-0122).

## Current code
- `method/commands/po-review.md:25-30` — dispatch: reviewer prompt asks for an answer shaped like `templates/review.md`, ending `Max severity:` / `Ship allowed:`.
- `method/commands/po-review.md:32-39` — `## Recording`: the lead pipes the whole body into `po record review <id>` through a quoted heredoc; exit 1 → re-dispatch the reviewer once with the refused lines; second exit 1 → blocked report `--composed`; other exit → blocked report "could not run"; failed subagent → blocked report.
- `method/commands/po-drive.md:66` — the drive copies the prompt of `/po-review` word for word; `:68` the lead records the reviewer's tokens before `/po-ship`; `:92` "You transcribe it, you do not author it".
- `method/agents/reviewer.md:35` "You write no file; the command that called you writes the report"; `:52-62` the answer's shape, its start below the header, the `[security]` mark, the two last lines.
- `po/src/record/mod.rs:144-310` — `po record review|qa <id>`: answer on stdin, worktree must be on `story/<id>` (`:105-136`), header stripped (`compose::strip_own_header`, `compose.rs:56-73`), security split (`:193-215`) before anything is written, oracle line, atomic write, then `findings-shape` (exit 1 → `written: true`, `refused`), security decision posted only once the shape passes.
- `po/src/record/mod.rs:65-70` `refuse(code, error, message, written)`; `Refusal` carries an optional `refused` list (`:56-63`), as `security-shape` uses it (`:198-206`).
- `method/hooks/po-bounds.sh:291-299` `check_write_reviewer`; `:685-807` `check_bash` walks simple commands, tracks `cd` into `cur` (`:722-731`), and judges only words that are `git` or end `/git`; reviewer branch `:762-777`. `try_story_of_dir` (`:68-77`) sets `TOP`/`STORY` from a directory; `owns_line` (`:157`).

## Attachment points
- `po/src/record/mod.rs` — a status-lines check after the empty-answer refusal (`:176-178`) and before the security split, for `Kind::Review` unless `--composed`.
- `method/hooks/po-bounds.sh` — `check_write_reviewer` (deny under `$TOP/docs/reviews/`), and a `po` branch in the reviewer arm of `check_bash`, beside the `git` branch.
- `method/agents/reviewer.md` `## Limits` and `## Your answer`; `method/commands/po-review.md` `## Delegation` and `## Recording`; `method/commands/po-drive.md:92`.
- `docs/interface-agent.md:274` — the `record review` row (new refusal `status-lines`, the reviewer as caller, ADR-0146 link).
- `po/Cargo.toml:3`, `po/Cargo.lock` (`name = "po"`), `bin/polype:28` `POLYPE_VERSION` — 0.13.7 → 0.13.8.

## Verified interfaces
- `output::REFUSED = 1`, `output::UNREADABLE = 2` (`po/src/output.rs:5-7`); every reply carries `"contract": 1`.
- `po record review` refusals so far: `usage`, `unknown-option`, `not-a-project`, `wrong-branch`, `no-method-version`, `no-template`, `unreadable-answer`, `empty-answer`, `security-shape`, `no-private-folder-setting`, `private-folder-unusable`, `unwritable`, `findings-shape`, `findings-shape-unrunnable` (`po/src/record/mod.rs`, `security.rs:201-240`).
- `po-gate findings-shape <id>`: 0 shape kept, 1 refused, 2 no review / unreadable / no `Ship allowed:` line (`method/hooks/po-gate.sh:17-19,98-106`). It reads the last block only, so a review left by a previous loop answers 0.
- `po next` routes a review without `Ship allowed:` to the ask `review without verdict` (`po/src/next/lane.rs:163-166`).
- Templates: `Review status: <complete | blocked>`, `Fix loop: <0 for the first review, then 1, 2>`, `Reviewed tree: <40 hex …>` (`method/templates/review.md:9-11`).
- Test helpers: `reviewer_lane`, `rev_status`, `rev_bash`, `expect` (`tests/bounds.test.sh:382-392,51`); `fixture`, `rec`, `review_answer`, `in_order`, `one_object`, `need_po` (`tests/record-writes-reports.oracle.test.sh`).

## Traps
- Tests outside `Owns` that pin text this story edits, all to be kept green unchanged:
  - `tests/delegating-commands-are-briefs.oracle.test.sh:21` and `tests/drive-executes-next.oracle.test.sh:53` pin the `allowed-tools` of `po-review.md`: the `po record review:*` and `findings-shape:*` permissions stay (the lead still records `--composed` and runs the gate).
  - `tests/review-findings-shape.test.sh:67-71,95-96` pin in `## Recording` the two `Next action:` phrases; `tests/review.test.sh:24-29` pins `` `Review status: blocked` `` and `` `Max severity: critical` `` in `po-review.md` and no bare `Bash`; `tests/review.test.sh:8-12` the reviewer without Write, with Edit.
  - `tests/journey-reaches-every-stop.test.sh:56-72` feeds `tests/journey/answers/no-verdict` (status lines present, verdict block absent) and expects the blocked report "could not run (exit 2)". The new check must therefore leave a missing verdict block to `findings-shape` exit 2, as today's lead did (`po-review.md:39`); it refuses only missing or placeholder status lines.
  - `tests/bounds.test.sh:418-430` expects the reviewer's Edit/Write in `src/` of the worktree to pass: the new deny is `docs/reviews/` only.
- Every existing `po record review` feeder carries the three status lines with real values (`tests/record-writes-reports.oracle.test.sh:65-85`, `tests/security-findings-stay-private.oracle.test.sh:20-37`, journey answers `Fix loop: @LOOP@` filled with a number); `tests/ship-order-and-closed-pr.oracle.test.sh:68` re-records a whole report onto itself, which still holds the lines.
- The reviewer's `po` word is `"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po"`, quoted and unexpanded in the lexer's output; the check matches a value equal to `po` or ending `/polype/po`, whatever its quoting.
- Fix loop freshness: after a fix run the previous review exists, so `findings-shape` answers 0 even when the reviewer recorded nothing. The lead must see that a block was added (count of `Recorded:` lines before and after, by Grep).
- Real run (ADR-0134 to ADR-0138) is parked: whether a sandboxed subagent may run `po` is not settled here.

## Open questions
- Which route the answer takes (ADR-0146: A reviewer runs `po record review`; B answer file passed by the lead; C harness transcript). A touches the security bound → the person decides; the plan is written for A.
- Whether a security-folder refusal hit by the reviewer (`no-private-folder-setting`, `private-folder-unusable`) still reaches the person: the plan has the reviewer hand back `po`'s JSON reply, which the lead routes on `error`.

## Complexity
3 → 3. One `po` check, one hook rule, three method files at constant words; the weight is the bound decision, not the code.

## Split
—
