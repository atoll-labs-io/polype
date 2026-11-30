---
validated: yes
---
# Plan — s229-ship-runs-as-one-command

[Story](../stories.md) · [Research](../research/s229-ship-runs-as-one-command.md)

Branch `story/s229-ship-runs-as-one-command`. Read `docs/research/s229-ship-runs-as-one-command.md` first; this plan builds on it without repeating it.


The choice is [ADR-0147](../decisions/ADR-0147-le-ship-se-lance-en-une-commande-qui-enchaine-ses-sous-etapes.md) (`status: proposed`). Its options are ranked A, then B, C, D. The tasks below are written for **A**: `po ship <id>` runs its own sub-steps as child processes.

## Story
One `po` command takes a reviewed story through the whole ship: the landing proof, the forge's rule, the landing commit, the pull request, the wait for the checks, the merge, the filing and the cleanup. The model writes only the pull request description and chooses the findings it holds back (#399).
- `one_call_lands_and_cleans`: with a forge double whose checks pass, one call takes the story to a proven merge, the findings filed and the worktree cleaned up.
- `every_stop_kept`: each of today's stops halts the call at the same place, for the same reason.
- `version_raised`: `po`'s version goes up (ADR-0122).

## Reuse

| New code | Rung that holds | Why each rung above fails |
| --- | --- | --- |
| The chain of the five steps | in this repository: each sub-step's `main` runs unchanged as a child (`po/src/ship/mod.rs:93-100`), spawned with the platform's `std::process::Command` on `std::env::current_exe()`; each reply is read with `push::json` (`po/src/ship/push.rs:215`) | No existing code chains them: `/po-ship` does it in prose (`method/commands/po-ship.md:30-54`). In-process calls would print one object per sub-step, because errors print where they occur (`land.rs:198`, `:300`) |
| Checking `--hold`/`--fixed` before any write | in this repository: `parse_review` (`file.rs:213`), made `pub(super)` with `Parsed.items` and `Item.line` | — |
| The resume read of `origin` | in this repository: `push::ls_remote` (`push.rs:166`) | — |
| Argument parsing | new code, shaped like `file.rs:300-335` and `push.rs:104-135` | Those parsers print their own command's `usage` and return its `Request` |
| The reply | `output::reply` and `output::error` (`output.rs:31-43`) | — |

## Acceptance tests

| Oracle file | cksum |
| --- | --- |
| `tests/ship-runs-as-one-command.oracle.test.sh` | `1320089155 8584` |

| Criterion | Test |
| --- | --- |
| `one_call_lands_and_cleans` | `test_one_call_lands_and_cleans`. s194's fixture with `Issue tracker: github` and one finding. One call from the lane ships, merges once, files the finding once, sends the description file as the body, and removes the lane and both branches. A rerun from the root writes nothing more |
| `every_stop_kept` | `test_every_stop_kept`. It checks a refused gate (nothing sent), a red check (`/po-execute` named), a conflict, a closed pull request, a human confirmation (stop at `push` / `waiting-for-human`, then a rerun after the person's merge cleans up), and a held finding (not filed, `held` reported, ship completed). Each stop is the sub-step's own `error` and exit code |
| `version_raised` | `test_version_raised`. The three version places agree and are above 0.13.8 |

## Tasks
1. [x] **The chain, `po/src/ship/chain.rs`.** `pub fn main(args: &[String]) -> i32`, form `po ship <id> [--body-file <file>] [--routes yes|no] [--hold <line>]... [--fixed <line>]...`.
   - **Refusals before any step, exit 2, one `output::error`.**
     - Parsing: `usage` (bad or missing id; `--body-file` not an existing non-empty file, canonicalised as in `push.rs:130-133`; `--routes` other than yes/no, or given twice; a line that is not a positive integer, or given twice) and `unknown-option`.
     - Setup: `not-a-project`; `missing-setting`/`unreadable-setting` for `Merge mode` (`pr`|`local`) and `Worktree root`, through `land::setting`.
     - With the lane present and a `--hold`/`--fixed` given: `<lane>/docs/reviews/<id>.md` is read and parsed by `file::parse_review`. It is `no-review` when unreadable, and `unknown-finding` when a line opens no item.
     - A printing helper may only run before the first child.
   - **Child runner.** It runs `current_exe()` with `["ship", step, ...]` and `stdin` null. stdout is captured and stderr inherited. `current_dir` is the lane, and the repository root for `clean`. Each run is appended as `{step, args, exit, reply}` (`args` are the arguments after `step`). If the child cannot start, or its stdout is not exactly one JSON object, the call stops with `{step, exit: 2, error: "step-unreadable", message}` and `reply: null`.
   - **Order.** The lane is `<root>/<Worktree root><id>`.
     - (a) No lane → `clean <id>` alone.
     - (b) `file <id>` is the landing proof. Exit 0 → go to (e). Exit 1 with `error: not-landed` → go on. Anything else → stop.
     - (c) Not landed, `Merge mode: pr` and no `--body-file` → `usage` exit 2: the description is needed until the landing. Otherwise `forge`, and stop on a non-zero exit. Its `effective` is read.
     - (d) Under **`pr`**: when `push::ls_remote(lane, "refs/heads/story/<id>")` gives a head, run `push <id> --sha <head> --body-file <f>` first. Its `stale-landing` → `land`. Without a head → `land <id> [--routes r]`. `already_landed` → (e). Otherwise `push <id> --sha <sha> --body-file <f>`. `push` gives:
       - `merged` → (e);
       - `waiting-for-human` → state `waiting-for-human`;
       - any other exit-0 state (`merging`, `no-pull-request`) → stop;
       - a non-zero exit → stop.
     - (d) Under **`local`**: `land <id> --land [--routes r]` when `effective` is `automatic`, or `land <id> [--routes r]` otherwise. `landed` or `already_landed` → (e). A landing built but not landed → state `waiting-for-human`, at `land`.
     - (e) `file <id> --file` with each `--hold`/`--fixed`. Exit 0 → (f). Exit 1 with `tracker-unavailable`, `listing-failed` or `too-many-open` → (f), as `po-ship.md:53` says. Anything else → stop.
     - (f) `clean <id>`: `state: cleaned` → `shipped`. Anything else (`remote-kept` included) → stop.
   - **Reply**, through `output::reply`: `{id, state: shipped|waiting-for-human|stopped, steps, stop}`.
     - `stop` is `null` only for `shipped`. Otherwise it is `{step, exit, error, state, message}`, copied from the last child's reply, with `null` for a field it lacks.
     - Exit code: 0 for `shipped` and `waiting-for-human`. For `stopped`, `stop.exit` when it is non-zero, and 1 otherwise.
   - `chain.rs` never runs `git::run`, `push::gh` or a tool of its own: every write belongs to a child.
   - Fails if wrong: `test_one_call_lands_and_cleans`, `test_every_stop_kept`, and the task tests of task 6.
2. [x] **Dispatch, visibility, version.**
   - `po/src/ship/mod.rs`: `mod chain;`. In `main`, `Some(arg) if land::is_id(arg) => return chain::main(args)`, placed before the `parse` fallback. `po ship` alone and `po ship land` alone stay `usage`.
   - `USAGE` (`:20-22`) gains `po ship <id> [--body-file <file>] [--routes yes|no] [--hold <line>]... [--fixed <line>]...`. The module comment (`:1-4`) names the chain.
   - `file.rs`: `pub(super)` on `parse_review`, `Parsed` with `items`, and `Item` with `line`. Nothing else changes in that file.
   - Raise 0.13.8 → 0.13.9 in `po/Cargo.toml:3`, `po/Cargo.lock:61` and `bin/polype:28`.
   - Fails if wrong: `test_version_raised`; `tests/ship-reads-the-forge.test.sh` (`test_ship_refuses_unknown_step_and_option`); `tests/next-gives-lane-commands.oracle.test.sh`.
3. [x] **`method/commands/po-ship.md`, rewritten around the call, at most 998 words.** Keep the frontmatter tools (AskUserQuestion included), the `Reads settings:` line and the headings `## The forge's review rule` (cited by `po-setup.md:75`, `:90`) and `## Step 3 — Cleanup, only after proof`.
   - **What the model still writes, before the call.**
     - Under `pr`, until the landing, the description goes into a fresh `mktemp -d` folder with the file tool: what changed, why, how to test, and the review verdict (current `:40` content).
     - `--hold <line>` and `--fixed <line>`, read from the last block of `docs/reviews/<id>.md` by line number. The security criteria of `:51` move here.
     - `--routes` under `Build stage: ship-if-route` (`:32`).
   - **The call.** `po ship <id>` from the worktree, run in the background since the wait may last 30 minutes. A cut call is run again as it is. The folder is removed afterwards.
   - **Reading `state` and `stop`.**
     - `gate-refused` → Step 0's line;
     - `check-failed` or `checks-failed` → `/po-execute <id>` as a fix run (**One failure and the ship stops**);
     - `waiting-for-human` at `push` → "Pull request ready: <url>…" (`:41`);
     - `waiting-for-human` at `land` (local) → the AskUserQuestion Merge / Not now, then `po ship land <id> --sha <sha>` and `po ship <id>` again;
     - `conflict`, `pull-request-closed`, `checks-timeout`, `checks-unreadable`, `push-refused`, `merging`, `no-pull-request`, `remote-kept`, `file-failed` or any other stop → a human, quoting `message`; `file-failed` is first run again.
   - **Step 3** keeps:
     - "not filed: security (ADR-0077)" for a held finding;
     - "not filed: shape not recognised" for `unrecognised` and `critical`;
     - the `security` count and decision quoted, never opened;
     - `pending` listed under `no-tracker`, `listing-failed`, `too-many-open` and `tracker-unavailable`.
   - The finish (`:56`) keeps its content, read from the `forge`, `push`, `file` and `clean` entries of `steps`. No `gh pr view|list` and no `cd <path> && git`.
   - Fails if wrong: `tests/everything-in-issues.test.sh`, `tests/ship.test.sh`, `tests/ship-cleans-the-lane.oracle.test.sh`, `tests/word-budget-is-linted*.sh` and `tests/lint.test.sh` (`bin/po-lint`).
4. [x] **`docs/interface-agent.md`.**
   - Add a row after `:280`, `ship <id> [--body-file <fichier>] [--routes yes|no] [--hold <ligne>]… [--fixed <ligne>]…`, in French, in the house style of `:277-280`. It covers:
     - the refusals before any step;
     - the order (a)–(f) of task 1, the resume through the head that `origin` holds, and what passes on to the cleanup;
     - the reply (`id`, `state`, `steps[{step, args, exit, reply}]`, `stop{step, exit, error, state, message}`) and the exit codes;
     - "n'écrit rien elle-même : chaque écriture est celle d'une sous-étape".
   - Cite `method/commands/po-ship.md` and ADR-0147.
   - In `:276`, the `usage` refusal becomes "pas d'étape ni d'id, ou une autre étape que …".
   - Check: the reviewer reads the row against `chain.rs`.
5. [x] **`tests/journey/journey.sh` `journey_ship` (`:350-393`) calls the chain.**
   - Under `pr`, when an answer `ship/pr-body.md` exists (`journey_answer_find`, quiet), it fills it into `$J/tmp` and passes `--body-file`.
   - Run `(cd <lane or $R> && "$PO" ship "$id" …)`, from the lane when it exists, else from `$R`. stderr goes to `$J/po.err`.
   - Replies: `shipped` → return 0. `waiting-for-human` at `push` → log `pr-waiting\t<id>\t<url>` as today. Anything else → `journey_refused "$id" "po ship $id" "$reply"`.
   - Update the header comment (`:3-4`).
   - Fails if wrong: `tests/journey-runs-to-a-landed-commit*.sh`, `tests/journey-reaches-every-stop*.sh`, `tests/tokens-are-measured.test.sh`.
6. [x] **Task tests, `tests/ship-runs-as-one-command.test.sh`**, using the oracle's `ship_fixture` and `ship_in`, sourced inside each test:
   - `test_refusals_send_nothing`: an unknown `--hold` line → `unknown-finding`, exit 2; `pr` without `--body-file` → `usage`, exit 2; `--bogus` → `unknown-option`. Each time `$D/pushed` stays empty and the lane remains.
   - `test_rerun_resumes_at_the_push`: with `touch "$D/fail-create"`, the first call stops at `push` with `pr-failed`. The rerun has no `land` in `[.steps[].step]`, merges the commit already on `origin`, and ships.
   - `test_local_lands_and_waits`: a project with no remote under `Merge mode: local`. `automatic` lands on `main` and cleans. `human` stops `waiting-for-human` at `land` with `main` unmoved; then `po ship land s01-a --sha <sha>` and a rerun → `shipped`.
7. [x] **Full suite**, through `po-run --story s229-ship-runs-as-one-command --label 'full suite' -- 'bash tests/run.sh'`. `cargo clippy` stays as clean as on `main`.

## Scene viewpoints
—

## Run interdicts
- `po/src/ship/land.rs`, `push.rs`, `clean.rs`, `forge.rs` and `git.rs`: empty diff. `file.rs`: visibility only. No reply of an existing sub-step changes.
- `chain.rs` holds no `git::run`, no `push::gh`, no `Command::new` other than the one on `current_exe()`, and no write of its own.
- Empty diff for `method/commands/po-setup.md`, `docs/harnais.md`, `method/word-budget`, `method/commands/po-drive.md`, `tests/fixtures/driver-cases/`, and every test outside `Owns`.
- The oracle file keeps the sum above. A change goes through `## Oracle changes` of the record.
- No `git push` and no `gh` run by hand against a real forge. Tests use only the doubles.

## The pivot
The chain treats each sub-step as a black box and decides only from the `error`/`state` of each reply. Three ways it could be wrong:
1. **The landing proof through `file`.** It needs `Issue tracker` before the landing (`file.rs:546`), where it was only needed at Step 3 before. Compare with `file.rs:538-559`. A missing setting must stop the call before `forge`, with nothing sent.
2. **Holds checked on the worktree's review.** They are only right if `land` lands that very text: compare `land.rs:433-453` (it commits the file as is) with `file.rs:561` (it reads it from the landing). A review edited between the call and its rerun would shift the lines; `file --file` then refuses `unknown-finding` after the merge, as it does today.
3. **The resume through `origin`'s head.** `push` reads the forge and may open its rewrite draft before it answers `stale-landing` (`push.rs:508-512`, `:553-558`). The fallback to `land` must happen on `stale-landing` alone, never on another refusal.

## Files touched
`po/src/ship/chain.rs` (new), `po/src/ship/mod.rs`, `po/src/ship/file.rs`, `po/Cargo.toml`, `po/Cargo.lock`, `bin/polype`, `method/commands/po-ship.md`, `docs/interface-agent.md`, `tests/journey/journey.sh`, `tests/ship-runs-as-one-command.test.sh` (new), `tests/ship-runs-as-one-command.oracle.test.sh` (written), `docs/decisions/ADR-0147-…` (written, `proposed`), `docs/research/` and `docs/plans/` of the story.

## Test strategy
The command is tested at its own layer: the binary is run against a real git repository and a bare `origin`, with only `gh` doubled, as s194's oracle does. The sub-steps' own rules stay covered by their own tests and are not replayed here, except where the criterion is precisely that their stop passes through unchanged.
- Oracle: three tests.
- Task tests: three. They cover the refusals that happen before any write, resuming without rebuilding, and `local`.
- The journey re-proves the whole cycle through the chain.

Six tests in all, within `Test budget` (25). The rules that speak to a model (what goes into the description, which finding to hold) get no phrase test; the reviewer judges them by reading.

## Done when
The plan's tasks are ticked. `po` is 0.13.9 in the three places. The full suite is green through `po-run`. The review has no open critical. ADR-0147 is settled by the owner (accepted, or rewritten for the option chosen), the plan is reworked if the choice is not A, and the marker line is removed. The story lands as one commit through a pull request.
