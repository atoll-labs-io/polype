#!/usr/bin/env bash
# s227 — the oracle of the story: the lead gives po the token total of a stage's subagent, po keeps
# it as one line of a file of the story that it leaves uncommitted, like the research and the plan
# (ADR-0145, owner's decision d-0070), and po state sums those lines per shipped story, with null
# when nothing was recorded (#399).

# The fixture builders of s164's oracle, loaded inside a test only, so its tests are not listed here.
s164_fixtures() {
  # shellcheck source=/dev/null
  source "$ROOT/tests/state-as-json.oracle.test.sh"
  need_po
}

# record_tokens <id> <stage> <count>: po record tokens run in the lane $W; sets OUT and STATUS.
record_tokens() { po_in "$W" record tokens "$@"; }

test_stage_tokens_recorded() {
  s164_fixtures
  STORIES="s01-alpha"
  fixture
  lane s01-alpha
  plan_in s01-alpha yes
  local head
  head="$(git -C "$W" rev-parse HEAD)"

  record_tokens s01-alpha plan 48211
  [ "$STATUS" -eq 0 ] || fail "po record tokens plan exited $STATUS: $OUT"
  one_object "po record tokens"
  local rel
  rel="$(jq -r '.path // empty' <<< "$OUT")"
  [ -n "$rel" ] || fail "po record tokens names no path: $OUT"
  case "$rel" in /*|*..*) fail "the path is not relative to the worktree: $rel" ;; esac
  [ -f "$W/$rel" ] || fail "$rel is not in the story worktree"
  [ -n "$(git -C "$W" status --porcelain -- "$rel")" ] \
    || fail "$rel is not left uncommitted, as the research and the plan are"

  record_tokens s01-alpha execute 9137
  [ "$STATUS" -eq 0 ] || fail "po record tokens execute exited $STATUS: $OUT"
  record_tokens s01-alpha execute 2203
  [ "$STATUS" -eq 0 ] || fail "po record tokens execute, a fix run, exited $STATUS: $OUT"
  [ "$(git -C "$W" rev-parse HEAD)" = "$head" ] || fail "po record tokens moved story/s01-alpha: it commits nothing"
  [ -z "$(git -C "$W" diff --cached --name-only)" ] || fail "po record tokens staged something: it leaves the index alone"

  local stage count line
  for stage in plan:48211 execute:9137 execute:2203; do
    count="${stage#*:}"
    [ "$(grep -cw -- "$count" "$W/$rel")" = 1 ] || fail "$rel does not hold exactly one line for $count: $(cat "$W/$rel")"
    line="$(grep -w -- "$count" "$W/$rel")"
    grep -qw -- "${stage%%:*}" <<< "$line" || fail "the line of $count does not name its stage ${stage%%:*}: $line"
  done

  local before bad
  before="$(cat "$W/$rel")"
  for bad in "ship 10" "plan lots" "plan -5"; do
    # shellcheck disable=SC2086
    record_tokens s01-alpha $bad
    [ "$STATUS" -eq 2 ] || fail "po record tokens s01-alpha $bad exited $STATUS, not 2: $OUT"
    jq -e '.written == false' <<< "$OUT" >/dev/null || fail "po record tokens s01-alpha $bad does not say written: false: $OUT"
  done
  [ "$(cat "$W/$rel")" = "$before" ] || fail "a refused record changed $rel"

  po_in "$F" record tokens s01-alpha plan 77
  [ "$STATUS" -eq 2 ] || fail "po record tokens outside the story worktree exited $STATUS, not 2: $OUT"
  jq -e '.error == "wrong-branch"' <<< "$OUT" >/dev/null || fail "outside the worktree, the refusal is not wrong-branch: $OUT"
}

test_state_sums_tokens() {
  s164_fixtures
  STORIES="s01-alpha s02-bare"
  fixture
  lane s01-alpha
  local pair
  for pair in "plan 1000" "execute 300" "execute 200" "review 50"; do
    # shellcheck disable=SC2086
    record_tokens s01-alpha $pair
    [ "$STATUS" -eq 0 ] || fail "po record tokens s01-alpha $pair exited $STATUS: $OUT"
  done
  # The implementer's one commit takes every expected uncommitted file with the code (git add -A).
  echo alpha > "$W/src/alpha.txt"
  git -C "$W" add -A
  git -C "$W" commit -qm "s01-alpha: code"

  # Both stories land as one commit `<id>: Landed`, the landed tree of s01-alpha being its branch's.
  git -C "$F" merge -q --squash story/s01-alpha || fail "cannot squash story/s01-alpha onto main"
  git -C "$F" commit -qm "s01-alpha: Landed"
  git -C "$F" worktree remove --force "$W"
  echo bare > "$F/src/bare.txt"
  git -C "$F" add -A
  git -C "$F" commit -qm "s02-bare: Landed"

  po_in "$F" state --all
  [ "$STATUS" -eq 0 ] || fail "po state --all exited $STATUS: $OUT"
  one_object "po state --all"
  local got
  got="$(jq -cS '[.shipped[]? | select(.story == "s01-alpha")] | first | .trust.tokens' <<< "$OUT")"
  [ "$got" = '{"stages":{"execute":500,"plan":1000,"review":50},"total":1550}' ] \
    || fail "s01-alpha: trust.tokens is $got, not its total and its detail per stage"
  jq -e '[.shipped[]? | select(.story == "s02-bare")] | first | .trust | has("tokens") and .tokens == null' \
    <<< "$OUT" >/dev/null || fail "s02-bare recorded nothing, its trust.tokens is not null: $(jq -c .shipped <<< "$OUT")"
}

test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.6 ] && [ "$(printf '0.13.6\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.6 ] \
    || fail "po's version $toml is not above 0.13.6"
}
