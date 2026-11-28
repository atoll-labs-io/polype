#!/usr/bin/env bash
# s222 — the oracle of the story: two lanes that depend on each other each get the stop `dependency
# cycle`, which goes to a person, in `po next` and `po state`, each lane's own entry naming its story;
# a lane awaiting a human merge whose dependency has not shipped gets `wait dependency <id>`; po's
# version goes up (ADR-0122, #346). The routing states are case_ready_set_21 of ready-set.cases and
# case_ships_07 of ships.cases, under tests/fixtures/driver-cases/.

# replay <cases file> <case> [then]: builds the case's project with the helpers of the driver oracle,
# checks its expectations against `po next`, then runs the shell code <then> in the same project.
replay() {
  local file="$1" name="$2" then="${3:-:}"
  # Sourced inside a subshell, so this file does not take on the driver oracle's test_ functions.
  ( # shellcheck source=/dev/null
    source "$ROOT/tests/driver-next-action.oracle.test.sh"
    project
    : > "$SCRATCH/expect"
    # shellcheck source=/dev/null
    source "$CASES/$file"
    declare -F "$name" >/dev/null || fail "$name is not a case of $file"
    "$name"
    po_in "$F" next
    next_shape "$name"
    check_expectations
    [ -z "$BAD" ] || fail "$name: $BAD"
    eval "$then"
  ) || exit 1
}

test_cycle_is_a_stop() {
  replay ready-set.cases case_ready_set_21_dependency_cycle_is_a_stop '
    po_in "$W" state
    [ "$STATUS" -eq 0 ] || fail "po state exited $STATUS: $OUT"
    jq -e "[.lanes[] | {story} + .next] | sort_by(.story) == [
        {\"story\": \"s01-alpha\", \"action\": \"ask\", \"reason\": \"dependency cycle\"},
        {\"story\": \"s02-bravo\", \"action\": \"ask\", \"reason\": \"dependency cycle\"}]" \
      <<< "$OUT" >/dev/null \
      || fail "po state does not give the lanes of a cycle the stop po next gives: $(jq -c .lanes <<< "$OUT")"'
}

test_merge_waiting_with_dependency_pinned() {
  replay ships.cases case_ships_07_merge_waiting_names_its_dependency '
    po_in "$W" state
    [ "$STATUS" -eq 0 ] || fail "po state exited $STATUS: $OUT"
    jq -e "[.lanes[] | select(.story == \"s02-bravo\") | [.blocked_by, .next.action, .next.reason]]
        == [[\"merge-waiting\", \"wait\", \"dependency s01-alpha\"]]" <<< "$OUT" >/dev/null \
      || fail "the lane is not awaiting a merge while it waits on its dependency: $(jq -c .lanes <<< "$OUT")"'
}

# The three places that carry po's version agree, and it is above the 0.13.2 that s218 left.
test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.2 ] && [ "$(printf '0.13.2\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.2 ] \
    || fail "po's version $toml is not above 0.13.2"
}
