---
validated: yes
---
# Plan — s223-ship-puts-issues-on-the-board

[Story](../stories.md) · [Research](../research/s223-ship-puts-issues-on-the-board.md)

Branch `story/s223-ship-puts-issues-on-the-board`. Read `docs/research/s223-ship-puts-issues-on-the-board.md` first; this plan builds on it without repeating it.


The choice is [ADR-0143](../decisions/ADR-0143-une-issue-deposee-au-ship-va-sur-le-board-lie-au-depot.md) (`status: proposed`), ranked A (detect the board linked to the repository), B (an `Issue board` setting), C (the forge's auto-add workflow), D (board out of scope, already turned down by the owner). The tasks below are written for A.

**Owns gap, to settle before execute**: task 2 edits `tests/journey/doubles/gh`, outside the story's `Owns`. Without it `tests/journey-runs-to-a-landed-commit.oracle.test.sh` goes red (research, first fact). The lead adds `tests/journey/doubles/gh` to the `Owns` of s223 in `docs/stories.md`, as it did for s222 (`d0b1496`), or the story stops.

## Story
`po ship file <id> --file` adds each issue it files on GitHub to the board linked to the repository, when there is one; a missing board or a missing right never fails the filing (#104).
- `filed_issue_lands_on_board` — with a gh double exposing a board linked to the repository, each filed issue is added to it.
- `no_board_no_error` — with no board, or no right on it, filing still succeeds and the reply says why the issue is not on the board.
- `version_raised` — `po`'s version goes up (ADR-0122).

## Reuse
| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| Running the two `gh` calls | already here: `push::gh`, `push::json`, `push::text` (`po/src/ship/push.rs:196-221`) | — |
| The repository `<owner>/<repo>` | already here: the `Tracker::GitHub(repo)` value from `forge::github_repo` (`po/src/ship/forge.rs:446-449`, `file.rs:554-555`) | — |
| Reading `projectsV2` and the owner login from `resourcePath`, the board step, the `board` / `on_board` fields | new code in `po/src/ship/file.rs` | nothing in `po/` reads a board (research); `serde_json::Value` (installed) is enough, no new dependency |
| The journey's answer to `repo view` | new case in an existing double | the double answers only the calls it knows (`tests/journey/doubles/gh:98-100`) |

## Acceptance tests
| Oracle file | cksum |
| --- | --- |
| `tests/ship-puts-issues-on-the-board.oracle.test.sh` | `2950475482 8507` |

| Criterion | Test |
| --- | --- |
| `filed_issue_lands_on_board` | `test_filed_issue_lands_on_board` — a closed board 3 and an open board 7 of `acme` linked; both filed issues reach board 7 once each, `on_board: true`, `board.url` is board 7, `board.reason` `null`; `repo view` aimed at `github.com/acme/widget`; a rerun that files nothing adds nothing |
| `no_board_no_error` | `test_no_board_no_error` — no board, a closed board only, `repo view` refused (no `read:project`), `item-add` refused: each exits 0 with `state: filed`, both issues created, `on_board: false`, `board.reason` `no-board`, `no-board`, `board-unreadable`, `add-failed` |
| `version_raised` | `test_version_raised` — `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype` agree and are above 0.13.3 |

## Tasks
1. [x] **Board step in `po/src/ship/file.rs`.** `Filed` gains `on_board: Option<bool>` (`skip_serializing_if` none, so Taskwarrior replies do not change); `Reply` gains `board: Option<Board>`, serialised `null` when no issue was filed on GitHub, `Board { url: Option<String>, reason: Option<&'static str> }`. Under `Tracker::GitHub` and only when `reply.filed` is not empty, before both returns of the filing (the `state: filed` one at `:590` and the `file-failed` refusal at `:579-587`):
   - one `push::gh(top, ["repo", "view", "github.com/<owner>/<repo>", "--json", "projectsV2"], None)`; read `projectsV2.Nodes` (or `nodes`), keep the boards whose `closed` is `false`; `Unstartable`, a failed run or an answer that is not that shape → reason `board-unreadable`;
   - no open board → `no-board`; more than one → `several-boards`, no add; one → its `url` into `board.url`, its owner login from `resourcePath` (`/orgs/<login>/projects/<n>` or `/users/<login>/projects/<n>`; anything else → `board-unreadable`) and its `number`;
   - for each filed issue, `push::gh(top, ["project", "item-add", "<number>", "--owner", "<login>", "--url", "<html_url>", "--format", "json"], None)`: success → `on_board: true`, failure → `on_board: false` and reason `add-failed`;
   - every filed issue gets `on_board`; `reason` stays `null` only when all are on the board. Neither call starts with `api`, none carries text from the review, and the exit code and `state` stay what the filing decided.
   Fails if wrong: `test_filed_issue_lands_on_board`, `test_no_board_no_error`; the s195 oracles (`tests/ship-files-open-findings*.sh`) must stay green unchanged.
2. [x] **Journey double** (needs the `Owns` addition above). `tests/journey/doubles/gh` answers `repo view github.com/acme/project --json projectsV2` with `{"projectsV2":{"Nodes":[]}}`; any other `repo view` stays unexpected. Fails if wrong: `tests/journey-runs-to-a-landed-commit.oracle.test.sh` (its audit names `gh: repo view …`).
3. [x] **Own tests** in `tests/ship-puts-issues-on-the-board.test.sh` (a copy of the oracle's `project`/`doubles` scaffolding is fine): two open boards linked → `board.reason` `several-boards`, no `project item-add` call, exit 0; a gh answering `nodes` in lower case → issues added; a user-owned board (`/users/me/projects/2`) → `--owner me`. Fails if wrong: these three tests.
4. [x] **Version** 0.13.3 → 0.13.4 in `po/Cargo.toml`, `po/Cargo.lock` (the `po` entry), `bin/polype` (`POLYPE_VERSION`). Fails if wrong: `test_version_raised`.
5. [x] **Contract, `docs/interface-agent.md`.** Row `ship file` (`:276`): under `github` with at least one issue filed, the `repo view … --json projectsV2` and `project item-add` calls, `filed[].on_board`, `board` (`{url, reason}`, `null` otherwise), the four reasons, and that no board failure changes the state or the exit code. Small carry-over, asked by the lead and in this story's `Owns`: row `next` (`:271`) says that with `--remote`, under `Merge mode: pr` with an `origin`, `po` first runs `git fetch -q origin` (a failed fetch leaves the local refs; ADR-0141) and that a lane waiting for a merge gets its `merge-waiting` stop only when the effective `Ship confirmation` (as `ship forge` computes it, the forge read only when such a lane exists) is `human` (#545); `:105` says that a lane whose unshipped dependencies lead back to itself gets `ask`, reason `dependency cycle`, instead of `wait` (#564). Checked by the reviewer against `po/src/next/mod.rs:103-151`, `po/src/next/lane.rs:59-63` and task 1's code; no phrase test (direction: no test for a phrase no script reads).
6. [x] **`method/commands/po-ship.md:56`**: the finish names `board.reason` when it is not `null`, beside the issues filed; remove as many words from the same file (the file is at its ceiling 998, `method/word-budget:28`; candidate: the `as git push origin --delete refs/heads/story/<id> would` aside of `:54`, already stated in `docs/interface-agent.md:277`). Fails if wrong: `bash tests/run.sh lint.test.sh word-budget-is-linted.oracle.test.sh` (`bin/po-lint`).

## Scene viewpoints
—

## Run interdicts
- `tests/ship-files-open-findings.oracle.test.sh` and `tests/ship-files-open-findings.test.sh`: empty diff.
- `method/word-budget`, `method/templates/agents-local.md`, `.claude/`, `.polype/`: empty diff (no new setting under option A; installed copies are never edited).
- `tests/journey/` beyond `tests/journey/doubles/gh`: empty diff; that one file only once the lead extended `Owns`.
- The Taskwarrior branch of `po ship file` (`file.rs:417-426`, `:441-455`) keeps its behaviour and reply shape.
- No new `gh` call starting with `api`, no `gh api graphql`, no finding text in any argument.
- Issues found `already_open` are not added to the board.

## The pivot
The plan rests on reading the board GitHub links to the repository (`gh repo view --json projectsV2`) and treating every board failure as information, never as a refusal. Ways it could be wrong:
- The owner picks B or C in ADR-0143: task 1 changes (B adds a setting outside `Owns`; C removes the code), and the oracle's board double changes through `## Oracle changes` of the record.
- gh's JSON shape (`Nodes`, owner only in `resourcePath`) differs on another gh version: compare with the answer recorded in the research (gh 2.105.0) and with the lower-case test of task 3.
- A board failure leaks into the exit code or `state`: compare `test_no_board_no_error` and the s195 oracles, whose doubles fail `repo view`.

## Files touched
`po/src/ship/file.rs`, `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype`, `docs/interface-agent.md`, `method/commands/po-ship.md`, `tests/ship-puts-issues-on-the-board.test.sh`, `tests/journey/doubles/gh` (after the `Owns` addition); already written: `tests/ship-puts-issues-on-the-board.oracle.test.sh`, `docs/research/…`, this plan, ADR-0143.

## Test strategy
Adapter layer only (`po` is tested as a binary through gh doubles, the repository's habit): 3 oracle tests + 3 own tests = 6, within `Test budget` 25. The journey oracle and the s195 oracles run unchanged as regression. Full suite once at the end through `po-run`; no type check command (`Typecheck: —`), `cargo build` runs inside `tests/run.sh`. No visual check.

## Done when
One commit on `story/s223-ship-puts-issues-on-the-board`; the oracle and own tests green; full suite green; ADR-0143 accepted or rewritten by the owner; review with no open critical; landed through a pull request that also closes #104, #545 and #564.
