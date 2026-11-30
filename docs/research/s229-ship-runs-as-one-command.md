# Research — s229-ship-runs-as-one-command

[Story](../stories.md)

Track: **full**. The driver passed `flow` (complexity 3, `Flow threshold: 3`), but two escalation signals are present: an **API contract** (a new form of the `ship` verb, with its own reply, enters the agent contract of `docs/interface-agent.md:276-280`) and a **technical choice that deserves an ADR** (ADR-0130 ranked "one command that chains everything" last; how the chain is built is drafted as ADR-0147, `status: proposed`).

## Structuring facts
- **Assumption to correct**: "finding de sécurité tenu" is no stop today. A held finding is left unfiled and reported, and the cleanup still runs (`method/commands/po-ship.md:51`, then `:54`). The plan keeps that: the call goes on to the cleanup and reports `held`.
- Every sub-step already exists and prints exactly one JSON object, then returns its exit code (`po/src/output.rs:31-43`). The errors are printed where they happen (`po/src/ship/land.rs:198`, `:210`, `:300`), so no sub-step can be called in-process without printing.
- A held line must open a finding of the review's last block. Today this is checked only after the landing (`po/src/ship/file.rs:553-573`). The text is the one `ship land` commits unchanged from the worktree (`land.rs:433-453`).
- `ship push` already resumes. The commit already on `origin` wins while it is still the landing, and an open pull request is reused (`push.rs:540-559`, `:574-594`). `ship land` rebuilds every time and reruns any check that is not `recorded` (`land.rs:377-386`).
- The landing proof with no gate is `po ship file <id>` without `--file`. It refuses `not-landed` (exit 1) before it reads the review or asks a tracker (`file.rs:552-559`). `ship land` runs the gate first (`land.rs:541`), so it cannot be that proof.

## Story
One `po` command takes a reviewed story through the whole ship. The model only writes the pull request description, and keeps the triage of security findings (`--hold`). Criteria:
- `one_call_lands_and_cleans`: with a forge double whose checks pass, one command takes a reviewed story to a proven merge, the findings filed and the worktree cleaned up.
- `every_stop_kept`: each of today's stops halts the command at the same place, for the same reason: gate refused, red check, conflict, closed pull request, held security finding, human confirmation.
- `version_raised`: `po`'s version goes up (ADR-0122).

## Current code
- `po/src/ship/mod.rs:93-100` dispatches `land|push|file|clean` and treats anything else as `forge`. Its `parse` refuses a first argument other than `forge` with `usage` (`:66-69`). `USAGE` is at `:20-22`, and `po ship --help` serves it (`po/src/help.rs:36`).
- `land.rs:537-645` runs in this order: worktree (`:134-160`), gate, settings, `--routes` required under `ship-if-route` (`:551-553`), remote check, title, base (`git fetch origin` under `pr`, `:307-321`). Then the landing by subject (`:563-566`, `already_landed`), the `merge-tree` probe (`conflict`, `:612-613`), the checks through `po-run` (`check-failed`, `:377-429`), the docs commit (`:616`) and `commit-tree` (`:621`). `--land` exists only under `local` and needs a line that reads `automatic` (`:472-488`, `:543-550`).
- `push.rs:496-638` runs the gate (`:500`), reads the forge and settles the effective value (`:508-512`), then the landed short-circuit (`:528-531`, `state: merged`). It sends with a lease (`:540-559`, `stale-landing`, `push-refused`), then reads the pull request (`closed`, `:585-590`). Under `human` it stops at `waiting-for-human` (`:614-620`). Otherwise it waits for the checks (`:622-624`, `checks-failed`, `checks-timeout`), reads the gate again (`:625`) and merges (`:626-636`, `merged` or `merging`). Each exit-0 state is one of `merged`, `merging`, `waiting-for-human`, `no-pull-request`. `--body-file` is required and must be non-empty (`:129-133`).
- `file.rs:538-672`: bare, it gives `state: listed`. With `--file` it gives `filed` or `no-tracker`, or refuses `tracker-unavailable`, `listing-failed`, `too-many-open` or `file-failed` (exit 1, `pending` kept). A line that opens no finding is `unknown-finding` (exit 2).
- `clean.rs:152-319` runs from any directory of the project; its git calls go to the root. It proves the landing itself (`:175-181`), refuses a dirty lane (`:206-226`), and gives `cleaned` (exit 0) or `remote-kept` (exit 1).
- `method/commands/po-ship.md` (995 words, ceiling 998 in `method/word-budget`) chains all of this in prose: Step 0 (`:18-21`), the forge rule (`:23-28`), Step 1 land (`:30-35`), Step 2 push or local (`:37-46`) and Step 3 file and clean (`:48-54`).

## Attachment points
- `po/src/ship/mod.rs:93-100`: a first argument that `land::is_id` accepts (`land.rs:81-89`) goes to a new module. `USAGE` (`:20-22`) gains the new form.
- New `po/src/ship/` module: it runs `std::env::current_exe()` with `ship <step> …`, captures stdout, and inherits stderr, which carries the checks' output (`land.rs:177-181`). It parses each reply with `push::json` (`push.rs:215-217`).
- `file.rs:213` `parse_review` together with `Parsed` and `Item` (`:109-124`) become `pub(super)`, so the new module can check `--hold`/`--fixed` before any write.
- Settings read in-process, without printing: `Project::find` and `Project::setting` (`po/src/project.rs:39-68`), and `project::git` for quiet reads (`:20-33`). `push::ls_remote` returns `Err(Ran)` without printing (`push.rs:166-175`).
- `docs/interface-agent.md`: one row after `:280` for `ship <id>`. The `usage` refusal of `ship forge` (`:276`, "pas d'étape, ou une autre que …") must mention the id.
- `tests/journey/journey.sh:350-393` (`journey_ship`) replays `/po-ship` sub-step by sub-step and can call the new command instead. It must keep the `pr-waiting\t<id>\t<url>` line in `$JOURNEY_LOG` (`:379`), which `tests/journey-reaches-every-stop.oracle.test.sh:153` reads.
- Version: `po/Cargo.toml:3`, `po/Cargo.lock:61`, `bin/polype:28`, all at 0.13.8.

## Verified interfaces
- `pub fn main(args: &[String]) -> i32` in each sub-step (`land.rs:647`, `push.rs:640`, `file.rs:681`, `clean.rs` end). Exit codes: `output::OK` 0, `REFUSED` 1, `UNREADABLE` 2 (`output.rs:5-7`).
- `pub(super) fn is_id(text: &str) -> bool` (`land.rs:81`). `pub(super) fn github_repo(project: &Project) -> Option<String>` (`forge.rs:446`).
- `fn parse_review(id: &str, text: &str) -> Result<Parsed, &'static str>` (`file.rs:213`). It is private, pure and prints nothing.
- Reply fields that the chain reads: `forge.effective` (`mod.rs:24-33`); `land.sha`, `land.already_landed`, `land.landed` (`land.rs:47-58`); `push.state` and `push.pull_request.url` (`push.rs:73-86`); `file.state` (`file.rs:84-104`); `clean.state` (`clean.rs:21-31`). Every refusal carries `error` and `message`.

## Traps
- Tests outside `Owns` that the change must keep green:
  - `tests/everything-in-issues.test.sh:14-16` reads the section `## Step 3 — Cleanup, only after proof` of `po-ship.md` and needs `"not filed: security (ADR-0077)"` in it.
  - `tests/ship-cleans-the-lane.oracle.test.sh:145` forbids `gh pr (view|list)` in `po-ship.md`.
  - `tests/ship.test.sh:6-8` needs `AskUserQuestion` in its tools.
  - `tests/lanes-run-git-with-dash-c.oracle.test.sh` (through `bin/po-lint`) forbids `cd <path> && git`.
  - `tests/ship-reads-the-forge.test.sh:119-122` needs `po ship` with no argument, and `po ship land` with no id, to stay `usage` refusals.
  - `tests/next-gives-lane-commands.oracle.test.sh:97` needs `po ship --help` to contain `po ship`.
  - `method/commands/po-setup.md:75` and `:90` cite `## The forge's review rule` of `po-ship.md`, so that heading must stay. `po-setup.md` is not in `Owns`.
  - `docs/harnais.md:127` and `:136` describe the five sub-steps and are not in `Owns`. Both stay true, since the sub-steps still run.
- Word ceiling: `po-ship.md` must stay at or below 998 words. Raising it needs an owner's decision (`method/word-budget` header).
- `ship file` requires `Issue tracker` (`file.rs:546`). The landing proof through `file` therefore needs that setting before the landing, where today it is needed only at Step 3.
- Under `local` with an effective `human`, the chain builds the landing and stops. The person's Merge stays `po ship land <id> --sha <sha>` (`land.rs:583-610`), and a rerun of the chain then finds the landing.
- A rerun under `pr` that rebuilt the landing would rerun the checks (`land.rs:377-386`). To avoid that, the chain first tries `push` with the head that `origin` holds when one exists, and falls back to `land` on `stale-landing`, as `po-ship.md:42` does today.
- The worktree that `clean` removes may be the chain's own cwd. The chain runs `clean` with `current_dir(project.root)` and uses absolute paths afterwards.
- No migration, no new dependency (`serde_json` is already used, `push.rs:13`).

## Open questions
- ADR-0147: is the chain built from child processes (A, recommended), in-process (B), or in two phases (C)? The owner decides. The plan is written for A.
- Should a held `[security]` count stop the call? The story lists it among the stops; today it does not stop (see Structuring facts). Kept as today unless the owner says otherwise.

## Complexity
3 → 3. All of the logic exists. The work is wiring, resuming, the hold check moved earlier, one contract row and one `/po-ship` rewrite.

## Split
—
