#!/usr/bin/env bash
# s229 — task tests of `po ship <id>`: the refusals that come before any write, a rerun that resumes
# from the commit origin holds, and Merge mode: local. The oracle's fixture is sourced inside each
# test, so its own tests stay its own.

oracle() {
  # shellcheck source=/dev/null
  source "$ROOT/tests/ship-runs-as-one-command.oracle.test.sh"
}

# refused_before_any_write <error> <case>
refused_before_any_write() {
  [ "$STATUS" -eq 2 ] || fail "$2 exited $STATUS, not 2: $OUT"
  one_object "$2"
  is ".error == \"$1\"" "$2 is not refused as $1"
  [ ! -s "$D/pushed" ] || fail "$2 still sent $(cat "$D/pushed")"
  [ -d "$W" ] || fail "$2 removed the lane"
}

test_refusals_send_nothing() {
  oracle
  ship_fixture 'automatic (chosen)'
  ship_in "$W" --body-file "$SCRATCH/body.md" --hold 2
  refused_before_any_write unknown-finding "a held line that opens no finding"
  ship_in "$W"
  refused_before_any_write usage "a story not landed under pr with no description"
  ship_in "$W" --body-file "$SCRATCH/body.md" --bogus
  refused_before_any_write unknown-option "an unknown option"
}

test_rerun_resumes_at_the_push() {
  oracle
  ship_fixture 'automatic (chosen)'
  touch "$D/fail-create"
  ship_in "$W" --body-file "$SCRATCH/body.md"
  [ "$STATUS" -eq 1 ] || fail "a failed pull request creation exited $STATUS: $OUT"
  is '.state == "stopped" and .stop.step == "push" and .stop.error == "pr-failed"' "the call did not stop at push"
  local sent; sent="$(origin_ref story/s01-a)"
  [ -n "$sent" ] || fail "the landing commit was not sent before the pull request failed"

  ship_in "$W" --body-file "$SCRATCH/body.md"
  shipped_and_clean "the rerun"
  is '[.steps[].step] | index("land") == null' "the rerun built the landing again"
  is "[.steps[] | select(.step == \"push\")] | last | .reply.sha == \"$sent\"" "the rerun did not merge the commit already on origin"
}

# local_project <Ship confirmation line>: the oracle's fixture with no remote, under Merge mode: local.
local_project() {
  ship_fixture "$1"
  git -C "$R" remote remove origin
  sed -i 's/^Merge mode: pr$/Merge mode: local/' "$R/AGENTS.local.md"
  git -C "$R" commit -qm local -- AGENTS.local.md
}

landed_locally() {
  [ "$(git -C "$R" log --format=%s main | grep -cx 's01-a: Un titre')" = 1 ] || fail "$1: the story is not on main once"
  [ ! -e "$W" ] || fail "$1: the lane is still on disk"
  ! git -C "$R" rev-parse -q --verify refs/heads/story/s01-a >/dev/null || fail "$1: story/s01-a is still a branch"
}

test_local_lands_and_waits() {
  oracle
  local_project 'automatic (chosen)'
  ship_in "$W"
  [ "$STATUS" -eq 0 ] || fail "local automatic exited $STATUS: $OUT $(cat "$SCRATCH/stderr")"
  is '.state == "shipped"' "local automatic did not ship"
  landed_locally "local automatic"

  local_project 'human (chosen)'
  local main sha
  main="$(git -C "$R" rev-parse main)"
  ship_in "$W"
  [ "$STATUS" -eq 0 ] || fail "local human exited $STATUS: $OUT $(cat "$SCRATCH/stderr")"
  is '.state == "waiting-for-human" and .stop.step == "land"' "local human does not wait at land"
  [ "$(git -C "$R" rev-parse main)" = "$main" ] || fail "local human moved main before the person's answer"
  sha="$(jq -r '[.steps[] | select(.step == "land")] | last | .reply.sha' <<< "$OUT")"
  (cd "$W" && "$PO" ship land s01-a --sha "$sha" >/dev/null 2>&1) || fail "po ship land --sha refused the person's Merge"
  ship_in "$W"
  [ "$STATUS" -eq 0 ] || fail "the rerun after the person's Merge exited $STATUS: $OUT"
  is '.state == "shipped"' "the rerun after the person's Merge did not ship"
  landed_locally "local human"
}
