---
description: Lands a reviewed story on Target branch as one commit through a pull request, then cleans up once the merge is proven
argument-hint: <story id or name>
allowed-tools:
  - Read
  - Write
  - Bash
  - AskUserQuestion
---
# /po-ship

Reads settings: `Merge mode`, `Target branch`, `Ship confirmation`, `Worktree root`, `E2E stage`, `Build stage`, `Issue tracker`, `Forge checks`

Story: $ARGUMENTS

Match the id in `docs/stories.md`; the worktree is `<Worktree root><id>`. Run commands there by Law 4, unless a step names the repository root.

One `po` call ships the story (ADR-0147); you write only the description and the findings it must not file.

## Step 0 — The verdict first
A story `po next` answers `ship` with reason `landed`, or whose worktree is gone, goes straight to Step 2 with nothing written.

Otherwise `po-gate ship-allowed <id>` from the worktree; a refusal or no hook → stop with "Cannot ship <id>: the review is missing or blocks it. Run /po-review <id>."

## The forge's review rule
It settles the **effective** `Ship confirmation` and never opens, skips or replaces `po-gate ship-allowed <id>`. The call reads it before any landing, through its `forge` step, the same `po ship forge` that runs alone; that step's `effective` is the value acted on. Its `verdict`, `signals` and `failed` go to the finish, which says when the forge overrides a `(chosen)` line. A `rewrite` that is not null goes to the finish, which asks a person for what its `next` names.

## Step 1 — What you write before the call
- **Description** — under `Merge mode: pr`, until the landing. Write it with the file tool into a fresh `mktemp -d` folder: what changed, why, how to test, the review verdict (max severity, findings summary minus any finding held below, any `Security findings:` line as written). It becomes `--body-file <file>`.
- **Findings** — read the last block of `docs/reviews/<id>.md` in the worktree, by line number. A finding whose text bears on security — a secret or a token, an authorization or tenant check, an injection — is held with `--hold <line>`, for the person. A finding or `critical` the last block marks fixed is named with `--fixed <line>`. The call checks that each line opens a finding before it sends anything.
- **Routes** — under `Build stage: ship-if-route`: `--routes yes` when `git diff --name-only <Target branch>...story/<id>` touches routing, a manifest or file-based routes, else `--routes no`, and the finish says why.

## Step 2 — The call
From the worktree, or from the repository root once it is gone, run `"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po" ship <id>` with those options, in the background, since its wait for the forge's checks may last 30 minutes. It proves the landing, reads the forge, runs the checks once and builds the landing commit, sends it and opens its pull request, merges under an effective `automatic`, files the findings and cleans up. Each sub-step is one entry of `steps`. A cut call is run again as it is; it resumes. Remove the folder afterwards. `po` missing → stop, naming `polype install`.

`po-gate ship-allowed <id>` is required before any merge, whatever the value of `Ship confirmation`: the call reads it again before merging. It alone decides the merge.

Read `state`, then `stop` (`step`, `exit`, `error`, `state`, `message`):
- `shipped` → Step 3.
- `gate-refused` → Step 0's line.
- `check-failed` or `checks-failed` → **One failure and the ship stops**: stop, naming each failed check with its link and `/po-execute <id>` as a fix run.
- `waiting-for-human` at `push` → stop with "Pull request ready: <url>. Land it with Rebase and merge — one commit, no merge commit — then run /po-ship <id> again for cleanup."
- `waiting-for-human` at `land`: `Merge mode: local`, only for a repository without a remote, under `human`. AskUserQuestion "Land <id> on <Target branch> as one commit?", Merge / Not now; Merge → `po ship land <id> --sha <sha>`, the `sha` of the `land` step, then the call again; `stale-landing` → the call again, then ask. Under `automatic` the call fast-forwards the root itself; nothing is pushed.
- `file-failed` → run the call again, which files only what is missing.
- `conflict` (with `paths`), `pull-request-closed`, `checks-timeout`, `checks-unreadable`, `push-refused`, `merging`, `no-pull-request`, `remote-kept` or any other stop → a human, quoting `message`.

## Step 3 — Cleanup, only after proof
1. Proof. The call's `file` and `clean` steps read the landing commit on `Target branch` themselves, and file or remove nothing without it.
2. The open findings are filed from the worktree before it goes (Law 7, ADR-0090); `po` skips what is already open. Report from the `file` step:
   - each held line, marked "not filed: security (ADR-0077)", goes to the person;
   - each `unrecognised` line, and each `critical` left, is marked "not filed: shape not recognised";
   - `security` is quoted by its count and decision only, with the `Security findings:` line as written, never opening that decision;
   - under `no-tracker`, `listing-failed`, `too-many-open` or `tracker-unavailable`, nothing is filed and the finish lists `pending`.
   Under `Issue tracker: taskwarrior`, each finding is one task in `project:<name>` tagged `+issue`, `<name>` being the last path segment of `origin` without `.git`, or, with no remote, the folder holding the main repository — never the worktree folder.
3. The `clean` step, from the repository root, removes the worktree, then `story/<id>` locally and on `origin`; a rerun finishes what is left.

Finish with one of: "<id> shipped: <hash or url>. Next: /po-status" · "Pull request ready: <url>." · the exact step that stopped, what is missing, and the command to run next. Read it from the `forge`, `push`, `file` and `clean` entries of `steps`. Every finish names the effective `Ship confirmation` with its `verdict`, `signals` and `failed`, any rewritten line with its draft URL, a null `forge_checks`, and the checks' outcome when it waited. After a proven merge it also names the issues filed (`filed`, each with its URL or task uuid), the ones skipped (`already_open`), `board.reason` when not null, and the findings held, with why.
