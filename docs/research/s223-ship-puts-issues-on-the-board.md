# Research — s223-ship-puts-issues-on-the-board

[Story](../stories.md)

## Structuring facts
- **Gap in `Owns`**: any new `gh` call that `po ship file --file` makes on GitHub breaks the replayed journey, whose gh double logs every unknown call as unexpected (`tests/journey/doubles/gh:98-100`) and whose `plain` review carries a minor finding that gets filed under `Merge mode: pr`, `Issue tracker: github` (`tests/journey/answers/plain/review.md:11`, `tests/journey/journey.sh:44-46`, `:381-383`). `tests/journey/doubles/gh` must answer the board lookup; `tests/journey/` is not in s223's `Owns`.
- The story's note holds: filing is `gh api --hostname github.com --method POST repos/<o>/<r>/issues --input <file>` (`po/src/ship/file.rs:434-439`), and nothing reads or writes a board anywhere in `po/` (grep `projectsV2`, `item-add`: none).
- How to find the board is a technical choice (story note): drafted as ADR-0143 (`status: proposed`), top-ranked option = detect the board linked to the repository with `gh repo view github.com/<o>/<r> --json projectsV2`, add with `gh project item-add`. The plan carries `Technical choice: waiting for a human`.
- Real `gh` 2.105.0 answers `{"projectsV2":{"Nodes":[{"id","title","number","resourcePath","closed","url"}]}}` — **capital `Nodes`**, owner only inside `resourcePath` (`/orgs/<login>/projects/<n>`), tried on this repository on 2026-11-28.
- The new calls must not start with `api`: both oracles of s195 count every `^api ` line of the gh log as an issue created (`tests/ship-files-open-findings.oracle.test.sh:92`, `tests/ship-files-open-findings.test.sh:74`); their doubles answer any other call with exit 1 (`:121`, `:97`), so a board lookup that fails without failing the filing keeps them green.

## Story
`po ship file <id> --file` adds each issue it files on GitHub to the repository's board when there is one (#104, owner's decision 2026-11-26: the board first, #92's full tracking agent set aside).
- `filed_issue_lands_on_board` — with a gh double exposing a board linked to the repository, each filed issue is added to it.
- `no_board_no_error` — with no board, or no right on it, filing still succeeds and the reply says why the issue is not on the board.
- `version_raised` — `po`'s version goes up (ADR-0122).

## Current code
- `po/src/ship/file.rs:461-592` `run`: settings, landing proof (`:476-482`), review parse, `pending` groups, then with `--file`: tracker resolution (`:553-563`, `forge::github_repo` gives `<owner>/<repo>` for a github.com origin), open titles listing (`:564-567`), owner-only scratch folder (`:568-570`), one `create` per group not already open (`:571-589`); a failed create returns `file-failed` with `filed` so far (`:579-587`); success `state: filed` (`:590-591`).
- `Tracker::create` (`:431-458`): GitHub branch reads `html_url` from the creation reply (`:439`); the reply also carries `number` (and, from GitHub, `node_id`), unused.
- `Filed` (`:64-72`): `lines`, `title`, optional `url`, optional `uuid`, both `skip_serializing_if` none. `Reply` (`:74-94`) has no board field.
- `refuse` (`:594-599`) turns a reply into exit 1 with `error` and `message`.
- `push::gh` (`po/src/ship/push.rs:196-213`): runs `PO_GH` or `gh` in `top`, `GH_PROMPT_DISABLED=1`, stdout captured, stderr inherited; `Gh::Ran{ok,stdout}` or `Gh::Unstartable`. `push::json` / `push::text` (`:215-221`) parse.
- Version: `po/Cargo.toml:3`, `po/Cargo.lock:164-165`, `bin/polype:28`, all `0.13.3`.

## Attachment points
- `po/src/ship/file.rs`: after the create loop (and before the `file-failed` refusal), under `Tracker::GitHub` only and only when `reply.filed` is not empty, one board step over `reply.filed`.
- `Filed` gains `on_board: Option<bool>` (skipped when none, so taskwarrior replies are unchanged); `Reply` gains `board: Option<Board>` with `url` and `reason`.
- `docs/interface-agent.md:276`, the `ship file` row: the contract of the two new fields and calls.
- `method/commands/po-ship.md:56` (finish line) names the board reason; the file sits at its word ceiling (998, `method/word-budget:28`, counted 998): every word added is removed from the same file.
- `tests/journey/doubles/gh`: a `repo view` case (no board linked) — needs `Owns`.

## Verified interfaces
- `gh repo view <host>/<owner>/<repo> --json projectsV2`: host bound by the argument (run against `github.com/atoll-labs-io/polype`, exit 0). Needs `read:project`.
- `gh project item-add [<number>] --owner <login> --url <issue url> [--format json]` (gh 2.105.0 help). No `--hostname` flag: the host comes from the issue URL and `GH_HOST`. Needs the `project` scope; GitHub's add mutation returns the existing item when the issue is already there.
- `forge::github_repo(&Project) -> Option<String>` (`po/src/ship/forge.rs:446-449`).
- `output::reply(body, code)` (`po/src/output.rs:31`) adds `contract: 1`.
- The oracle `tests/ship-puts-issues-on-the-board.oracle.test.sh` was run on the current binary: it builds, files 2 issues, and fails on the missing `repo view` call, the missing `board.reason` and the version — the three criteria.

## Traps
- `tests/journey-runs-to-a-landed-commit.oracle.test.sh:98-188` runs the journey under `pr` and fails on `journey_audit` (`tests/journey/journey.sh:175-185`): without the journey double change, it goes red.
- Do not route the lookup through `gh api graphql`: it starts with `api` (s195 oracles miscount creates) and the journey double's `api` branch rejects `POST graphql` too (`tests/journey/doubles/gh:79-98`).
- `Nodes` capitalised in gh's JSON; accept `nodes` too so a gh that fixes its casing still reads.
- A finding's text never travels in an argument (`file.rs:5-6`): `item-add` takes only the board number, the owner login and the issue URL — none from the review.
- `docs/decisions/` is in s220's `Owns` (`docs/stories.md:3578`); ADR-0143 is the number the driver reserved for this lane.
- Issues found `already_open` are not added (the story says "chaque issue déposée"); a rerun after a board failure therefore does not retry the board — the reply of the first run said why.
- `po` raises the version on every story touching `po/` (ADR-0122); s222 put it at 0.13.3.
- `docs/interface-agent.md` is in `Owns`: #545 (the `next --remote` row, `:271`, does not say the fetch of ADR-0141 `po/src/next/mod.rs:103-105,129-136` nor that `merge-waiting` follows the effective `Ship confirmation`, `:138-151`, `po/src/context/lanes.rs:390-398`) and #564 (`:105` says only `wait dependency <id>`; a lane on a cycle of unshipped dependencies gets `ask`, reason `dependency cycle`, `po/src/next/lane.rs:59-63`, `po/src/next/mod.rs:197-219`). Note: the reason is exactly `dependency cycle`, not the `dependency cycle: <a> -> <b>` that #545's comment suggests.

## Open questions
- The owner settles ADR-0143 (A detection, B setting, C forge auto-add). Under B, `method/templates/agents-local.md` and `/po-setup` leave `Owns` too.
- Several open boards linked: the plan adds to none (`several-boards`); adding to each is the other reading.

## Complexity
3 → 3. One module and its reply; the cost sits in the doubles (the oracle, the journey double) and the contract text, not in the logic.

## Split
—
