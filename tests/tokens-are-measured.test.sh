#!/usr/bin/env bash
# s227 — the story's own tests beside its oracle: po state never guesses a token count from a row
# po record tokens did not write, and a replayed journey lands every row it recorded (ADR-0145).

s164_fixtures() {
  # shellcheck source=/dev/null
  source "$ROOT/tests/state-as-json.oracle.test.sh"
  need_po
}

# landed_tokens <id> <rows>: lands <id> on main with a docs/tokens/<id>.md holding <rows>.
landed_tokens() {
  mkdir -p "$F/docs/tokens"
  printf '# Tokens — %s\n\n| Stage | Tokens | Recorded |\n| --- | --- | --- |\n%s\n' "$1" "$2" > "$F/docs/tokens/$1.md"
  git -C "$F" add -A
  git -C "$F" commit -qm "$1: Landed"
}

test_unreadable_token_rows_are_skipped() {
  s164_fixtures
  STORIES="s01-mixed s02-unreadable"
  fixture
  landed_tokens s01-mixed "$(printf '%s\n' '| ship | 10 | 2026-11-29T10:00:00+01:00 |' \
    '| plan | lots | 2026-11-29T10:01:00+01:00 |' '| plan | 700 | 2026-11-29T10:02:00+01:00 |')"
  landed_tokens s02-unreadable "$(printf '%s\n' '| ship | 10 | 2026-11-29T10:00:00+01:00 |' \
    '| review | -5 | 2026-11-29T10:01:00+01:00 |' '| execute | 99999999999999999999999 | 2026-11-29T10:02:00+01:00 |')"

  po_in "$F" state --all
  [ "$STATUS" -eq 0 ] || fail "po state --all exited $STATUS: $OUT"
  one_object "po state --all"
  local got
  got="$(jq -cS '[.shipped[]? | select(.story == "s01-mixed")] | first | .trust.tokens' <<< "$OUT")"
  [ "$got" = '{"stages":{"plan":700},"total":700}' ] || fail "s01-mixed: trust.tokens is $got, not its one readable row"
  got="$(jq -c '[.shipped[]? | select(.story == "s02-unreadable")] | first | .trust.tokens' <<< "$OUT")"
  [ "$got" = null ] || fail "s02-unreadable holds no readable row, yet trust.tokens is $got"
}

test_journey_lands_with_its_tokens() {
  command -v jq >/dev/null 2>&1 || fail "jq is required by this test"
  [ -x "$PO" ] || fail "po is not built at $PO (tests/run.sh builds it before the suite)"
  # shellcheck source=/dev/null
  source "$ROOT/tests/journey/journey.sh"
  local answers="$ROOT/tests/journey/answers" once
  journey_init
  journey_kind screen
  journey_story s01-greeting 'Une salutation'
  journey_story_set s01-greeting Surface screen
  # The first review refuses the ship, the second passes it: one fix run between them.
  once="$J/tmp/refused-once"
  mkdir -p "$once"
  cp "$answers/refused/review.md" "$answers/refused/fix.patch" "$once/"
  sed 's/^Fix loop: 0$/Fix loop: @LOOP@/' "$answers/plain/review.md" > "$once/review.2.md"
  journey_answers s01-greeting "$once" "$answers/screen" "$answers/plain"
  journey_run || fail "the journey stopped: $(cat "$JOURNEY_LOG")"

  grep -q $'entry\t[0-9]*\ts01-greeting\tfix\t' "$JOURNEY_LOG" || fail "the journey took no fix run: $(cat "$JOURNEY_LOG")"
  [ "$(git -C "$R" log -1 --format=%s main)" = 's01-greeting: Une salutation' ] \
    || fail "main does not end with the story's landing: $(git -C "$R" log --format=%s -3 main)"
  [ "$(git -C "$R" worktree list --porcelain | grep -c '^worktree ')" = 1 ] \
    || fail "po ship clean left the lane: $(git -C "$R" worktree list)"

  local state tokens stage
  state="$(cd "$R" && "$PO" state --all)" || fail "po state --all failed: $state"
  tokens="$(jq -c '[.shipped[]? | select(.story == "s01-greeting")] | first | .trust.tokens' <<< "$state")"
  for stage in plan design execute qa review; do
    jq -e --arg s "$stage" '.stages[$s] | type == "number" and . > 0 and . % 1000 == 0' <<< "$tokens" >/dev/null \
      || fail "the landed tokens of s01-greeting miss the $stage stage: $tokens"
  done
  # Two reviews and two QA walks were recorded; the second review's row reaches main only through
  # the commit po ship land makes.
  jq -e '.stages.review == 2000 and .stages.qa == 2000 and .stages.execute == 2000
      and .total == ([.stages[]] | add)' <<< "$tokens" >/dev/null \
    || fail "the landed tokens of s01-greeting do not hold every recorded row: $tokens"
}
