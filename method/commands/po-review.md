---
description: Has the reviewer subagent judge a story in a fresh context and records its verdict
argument-hint: <story id or name>
allowed-tools:
  - Read
  - Glob
  - Grep
  - Agent
  - Bash(.polype/hooks/po-gate.sh findings-shape:*)
  - Bash("${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po" record review:*)
  - Bash("${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po" next)
---
# /po-review

Reads settings: `Target branch`, `Worktree root`, `Model strong`, `Model review`

Story: $ARGUMENTS

## By hand
`/po-drive` skips this section. Run `po next` and route as `## By hand` of `/po-execute` says, going on only on `review`, or on the `ask` `findings-shape refused`, `review without verdict` or `QA evidence committed twice` once the person has settled it. At the end, on the `ask` `Max attempts reached`: "Ship still blocked after two fix runs. Open findings: <list>. A human decides what happens next." On the `ask` `findings-shape refused`: "Review of <id> stopped: <the cause its Next action: gives — the reviewer's findings failed their shape twice, or the check could not run (exit <n>)>. A person settles it; no fix run is spent."

## Fix loop
Read the previous `docs/reviews/<id>.md` if there is one: its `Fix loop:` value plus one is this review's loop number (0 when there is none). When that previous review carries `Review status: blocked` and a `Next action:` naming `/po-qa` or the `<id>: QA evidence` commit, this review keeps the same `Fix loop:` value instead, because a QA return is not a fix run (ADR-0034, ADR-0041).

## Delegation
Agent tool, `subagent_type: reviewer`, `model:` set to `Model review`, or `Model strong` when that reads `auto` or is missing, description "Review <id>", prompt filled in:

> Story <id>. Worktree: <absolute path>. How to review is settled by your agent file and the review-antihallu skill; below are the details of this story. The scope is `git diff <Target branch>...story/<id>`, no wider. Answer with `Fix loop: <n>`, record your answer yourself as your agent file says, and hand back `po`'s reply. Report every finding now — none kept for later. Settings and project commands come from AGENTS.local.md, used verbatim; when a command is `—`, your report says the project has none and you do not substitute your own. Run git as `git -C <absolute path>`, every other command after `cd <absolute path> &&`.

A model setting at `—` passes no `model` at all. If the Agent tool rejects the model name, stop and report the setting and its value: write no `docs/reviews/<id>.md` and never retry with another model or with none.

## Recording
The reviewer records its own answer through `po record review <id>` (ADR-0146); this context never reads nor retypes it. Before dispatch, count the `^Recorded:` lines of `docs/reviews/<id>.md` with Grep, 0 when it is absent. After the handback, a handback whose `error` is `no-private-folder-setting` or `private-folder-unusable` stops for the person; otherwise a count that did not grow means the reviewer failed: the blocked report of the last paragraph. `po` writes the header, the `Method version:` stamp and the `Oracle:` line of `po-gate oracle-intact <id>`, and moves `[security]` findings to a sensitive inbox decision, the review keeping their count and its id.

Then run `.polype/hooks/po-gate.sh findings-shape <id>`. Exit 0 → recorded. Exit 1 → the reviewer's answer failed its shape twice, since its agent file records once more after a refusal: record a blocked report: `Review status: blocked`, the same `Fix loop:`, `Failure cause:` quoting the refused lines, `Missing:` findings in the shape of `templates/review.md`, `Required adaptation:` a person rewrites or files them, `Next action: a person settles the findings shape — po-gate findings-shape <id> refused the reviewer twice`, then `Max severity: critical` and `Ship allowed: no`. Any other exit — 2 when the check cannot run or the verdict lines are missing — is not a malformed review: the reviewer is not dispatched again, and the same blocked report is recorded, with `Failure cause:` the gate's exit and its message, `Missing:` a shape check that ran, `Required adaptation:` a person runs the check or repairs the installed gate, `Next action: a person runs po-gate findings-shape <id> — the check could not run (exit <n>)`. Any command that records a review "as `/po-review` says" applies this check and its stop before its own fix-loop rules.

A blocked report this context composes goes, only from here, through `cd <worktree> && "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po" record review <id> --composed`, by a quoted heredoc whose delimiter no line equals, and is never checked. `po` missing → stop, name `polype install`; any other `"written": false` → stop on its `error`.

If the subagent fails, times out, or returns nothing, record a blocked report: `Review status: blocked`, its cause, what is missing and must change, the loop number, then `Max severity: critical` and `Ship allowed: no`. Never turn a failure into "review failed" nor guess a severity.
