#!/usr/bin/env bash
# s229 — the oracle of the story: `po ship <id>` runs the whole ship of a reviewed story in one call
# (landing proof, forge's rule, landing commit, pull request, wait for the checks, merge, filing of
# the findings, cleanup) through the `po ship` sub-steps, and stops where a sub-step stops, with that
# sub-step's own reason and exit code (ADR-0147, #399). The fixture is s194's: origin is a github.com
# URL rewritten to a local bare repository and gh is a double; it is sourced inside each test, so its
# own tests stay its own. This file adds an issue tracker and a review holding one finding.

# ship_fixture <Ship confirmation line>
ship_fixture() {
  # shellcheck source=/dev/null
  source "$ROOT/tests/ship-lands-through-a-pull-request.oracle.test.sh"
  need_po
  project "$1"
  printf 'Issue tracker: github\n' >> "$R/AGENTS.local.md"
  printf '# Review\n\n## Findings\n\n- minor — a.sh:1 — a finding to file marker-f1\n\nReview status: complete\nReviewed tree: %s\nShip allowed: yes\n' \
    "$(git -C "$W" rev-parse 'HEAD^{tree}')" > "$W/docs/reviews/s01-a.md"
  # gh answers the issue listing and the issue creation; everything else goes to s194's double.
  mv "$D/bin/gh" "$D/bin/gh-forge"
  cat > "$D/bin/gh" <<'EOF'
#!/usr/bin/env bash
case "${1:-} ${2:-}" in
  "issue list") printf '%s\n' "$*" >> "$DOUBLES/calls/gh"; echo '[]' ;;
  "api "*)
    input="" prev=""
    for a in "$@"; do [ "$prev" = --input ] && input="$a"; prev="$a"; done
    [ -n "$input" ] || exec "$DOUBLES/bin/gh-forge" "$@"
    printf 'issue create\n' >> "$DOUBLES/calls/gh"
    jq -r .title "$input" >> "$DOUBLES/calls/issues"
    echo '{"number":1,"html_url":"https://github.com/acme/project/issues/1"}' ;;
  *) exec "$DOUBLES/bin/gh-forge" "$@" ;;
esac
EOF
  chmod +x "$D/bin/gh"
  : > "$D/calls/issues"
}

# ship_in <dir> [option]...: `po ship s01-a` run from <dir>, every forge tool doubled.
ship_in() {
  local dir="$1"; shift
  STATUS=0
  OUT="$(cd "$dir" && env PATH="$D/bin:$PATH" HOME="$SCRATCH/home" GH_CONFIG_DIR="$SCRATCH/home/gh" \
    PO_GH="$D/bin/gh" PO_CURL="$D/bin/curl" PO_GLAB="$D/bin/glab" PO_TEA="$D/bin/tea" \
    PO_SHIP_POLL_SECONDS=0 DOUBLES="$D" "$PO" ship s01-a "$@" 2>"$SCRATCH/stderr" </dev/null)" || STATUS=$?
}

shipped_and_clean() {
  [ "$STATUS" -eq 0 ] || fail "$1 exited $STATUS: $OUT $(cat "$SCRATCH/stderr")"
  one_object "$1"
  is '.state == "shipped" and .stop == null' "$1 did not ship the story"
  is '.steps[-1].step == "clean" and .steps[-1].reply.state == "cleaned"' "$1 does not end with the cleanup"
  [ "$(git -C "$ORIGIN" log --format=%s main | grep -cx 's01-a: Un titre')" = 1 ] || fail "$1: the story is not on origin's main once"
  [ ! -e "$W" ] || fail "$1: the lane is still on disk"
  ! git -C "$R" rev-parse -q --verify refs/heads/story/s01-a >/dev/null || fail "$1: story/s01-a is still a local branch"
  [ -z "$(origin_ref story/s01-a)" ] || fail "$1: story/s01-a is still on origin"
}

# stopped_by <error> <case>: the call stopped on that sub-step's error, with its exit code, before any
# merge, any filing or any cleanup.
stopped_by() {
  [ "$STATUS" -ne 0 ] || fail "$2: the call exited 0: $OUT"
  one_object "$2"
  is ".state == \"stopped\" and .stop.error == \"$1\"" "$2: not stopped as $1"
  is '.stop.step as $s | ([.steps[] | select(.step == $s)] | last) as $r | $r.reply.error == .stop.error and $r.exit == .stop.exit' \
    "$2: the stop is not the sub-step's own reason"
  [ "$STATUS" -eq "$(jq .stop.exit <<< "$OUT")" ] || fail "$2: exit $STATUS is not the sub-step's"
  [ "$(gh_calls '^pr merge')" = 0 ] || fail "$2: a merge was asked"
  [ ! -s "$D/calls/issues" ] || fail "$2: a finding was filed"
  [ -d "$W" ] || fail "$2: the lane was removed"
}

test_one_call_lands_and_cleans() {
  ship_fixture 'automatic (chosen)'
  ship_in "$W" --body-file "$SCRATCH/body.md"
  shipped_and_clean "po ship s01-a"
  [ "$(gh_calls '^pr merge')" = 1 ] || fail "not exactly one merge: $(cat "$D/calls/gh")"
  [ "$(cat "$D/calls/issues")" = 's01-a: minor — a.sh:1 — a finding to file marker-f1' ] \
    || fail "the finding was not filed once: $(cat "$D/calls/issues")"
  cmp -s "$SCRATCH/body.md" "$D/calls/body.1" || fail "the pull request body is not the description file"

  # Run again once everything is done: it writes nothing more.
  local writes pushed
  writes="$(gh_calls '^pr \(create\|merge\)\|^issue create')" pushed="$(cat "$D/pushed")"
  ship_in "$R"
  [ "$STATUS" -eq 0 ] || fail "a rerun after the cleanup exited $STATUS: $OUT"
  is '.state == "shipped"' "a rerun after the cleanup does not say shipped"
  [ "$(gh_calls '^pr \(create\|merge\)\|^issue create')" = "$writes" ] && [ "$(cat "$D/pushed")" = "$pushed" ] \
    || fail "a rerun after the cleanup wrote again"
}

test_every_stop_kept() {
  # The gate refuses: nothing is sent.
  ship_fixture 'automatic (chosen)'
  printf '\nShip allowed: no\n' >> "$W/docs/reviews/s01-a.md"
  ship_in "$W" --body-file "$SCRATCH/body.md"
  stopped_by gate-refused "a review that refuses the ship"
  [ ! -s "$D/pushed" ] || fail "a refused gate still sent $(cat "$D/pushed")"

  # A red check on the forge: back to a fix run.
  ship_fixture 'automatic (chosen)'
  printf '[{"name":"suite","bucket":"fail","link":"https://ci.example/9"}]\n' > "$D/checks"
  ship_in "$W" --body-file "$SCRATCH/body.md"
  stopped_by checks-failed "a failing check"
  is '.stop.message | contains("/po-execute s01-a")' "a failing check does not send the story to a fix run"

  # The base moved under the same line: a conflict for a human.
  ship_fixture 'automatic (chosen)'
  printf 'three\n' > "$R/code.txt"
  git -C "$R" commit -qm other -- code.txt && git -C "$R" push -q origin main
  ship_in "$W" --body-file "$SCRATCH/body.md"
  stopped_by conflict "a conflict with the base"

  # A pull request closed without a merge: a human decides.
  ship_fixture 'automatic (chosen)'
  jq -n '{number: 7, url: "https://github.com/acme/project/pull/7", state: "CLOSED", isDraft: false, headRefName: "story/s01-a", baseRefName: "main"}' \
    > "$D/prs/7.json"
  ship_in "$W" --body-file "$SCRATCH/body.md"
  stopped_by pull-request-closed "a closed pull request"

  # A human confirms: the call stops at the open pull request, then a rerun after the merge cleans up.
  ship_fixture 'human (chosen)'
  ship_in "$W" --body-file "$SCRATCH/body.md"
  [ "$STATUS" -eq 0 ] || fail "an effective human exited $STATUS: $OUT $(cat "$SCRATCH/stderr")"
  one_object "po ship s01-a under human"
  is '.state == "waiting-for-human" and .stop.step == "push" and .stop.state == "waiting-for-human"' \
    "an effective human does not stop at the pull request"
  local url sha
  url="$(jq -r '[.steps[] | select(.step == "push")] | last | .reply.pull_request.url' <<< "$OUT")"
  [[ "$url" == https://github.com/acme/project/pull/* ]] || fail "the stop does not give the pull request: $OUT"
  [ "$(gh_calls '^pr merge')" = 0 ] && [ ! -s "$D/calls/issues" ] && [ -d "$W" ] \
    || fail "an effective human still merged, filed or cleaned"
  sha="$(origin_ref story/s01-a)"
  DOUBLES="$D" "$D/bin/gh" pr merge "$url" --repo github.com/acme/project --rebase --match-head-commit "$sha" >/dev/null \
    || fail "the forge double refused the person's merge"
  ship_in "$W"
  shipped_and_clean "the rerun after a human merge"
  [ "$(wc -l < "$D/calls/issues")" = 1 ] || fail "the rerun after a human merge did not file the finding once"

  # A finding the model holds for the person is never filed, and the ship goes on.
  ship_fixture 'automatic (chosen)'
  local line; line="$(grep -n 'marker-f1' "$W/docs/reviews/s01-a.md" | cut -d: -f1)"
  ship_in "$W" --body-file "$SCRATCH/body.md" --hold "$line"
  shipped_and_clean "a held finding"
  [ ! -s "$D/calls/issues" ] || fail "a held finding was filed: $(cat "$D/calls/issues")"
  is "[.steps[] | select(.step == \"file\")] | last | .reply.held == [$line]" "the held line is not reported"
}

test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.8 ] && [ "$(printf '0.13.8\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.8 ] \
    || fail "po's version $toml is not above 0.13.8"
}
