#!/usr/bin/env bash
# s228 — the oracle of the story: the reviewer records its own answer through `po record review`,
# which refuses, writing nothing, an answer missing its status lines or a change left outside docs/;
# po-bounds keeps the judge's hands off docs/ and the oracle (ADR-0146, d-0071, #399).

# The po command word as the method writes it, kept literal: po-bounds reads it unexpanded.
PO_WORD='"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/polype/po"'

test_answer_recorded_without_lead() {
  # The reviewer's own call, from its story worktree, passes its bounds.
  (
    # shellcheck source=/dev/null
    source "$ROOT/tests/bounds.test.sh"
    reviewer_lane
    local call="cd $WT && $PO_WORD record review s01-demo <<'END'
Review status: complete
END"
    expect "$(rev_bash "$call")" 0 "the reviewer recording its own answer"
  )

  # shellcheck source=/dev/null
  source "$ROOT/tests/record-writes-reports.oracle.test.sh"
  need_po; fixture
  local answer="$SCRATCH/review.txt" bare="$SCRATCH/bare.txt" file="$W/docs/reviews/$ID.md" label
  review_answer "$answer"
  for label in 'Review status' 'Fix loop' 'Reviewed tree'; do
    grep -v "^$label:" "$answer" > "$bare"
    rec "$W" "$bare" record review "$ID"
    one_object "po record review without $label"
    [ "$STATUS" -eq 1 ] || fail "an answer without $label exited $STATUS, not 1: $OUT"
    jq -e --arg l "$label" '.error == "status-lines" and .written == false and (.refused | tostring | contains($l))' \
      <<< "$OUT" >/dev/null || fail "an answer without $label is not refused as status-lines naming it, written false: $OUT"
    [ ! -e "$file" ] || fail "an answer without $label was written to $file"
  done

  # The template's placeholders are no values: each of the three lines is named.
  sed -e 's/^Review status: .*/Review status: <complete | blocked>/' -e 's/^Fix loop: .*/Fix loop: <n>/' \
    -e 's/^Reviewed tree: .*/Reviewed tree: <40 hex>/' "$answer" > "$bare"
  rec "$W" "$bare" record review "$ID"
  [ "$STATUS" -eq 1 ] || fail "an answer holding the template's placeholders exited $STATUS, not 1: $OUT"
  for label in 'Review status' 'Fix loop' 'Reviewed tree'; do
    jq -e --arg l "$label" '.error == "status-lines" and (.refused | tostring | contains($l))' <<< "$OUT" >/dev/null \
      || fail "the placeholder of $label is not named in the refusal: $OUT"
  done
  [ ! -e "$file" ] || fail "an answer holding placeholders was written to $file"

  rec "$W" "$answer" record review "$ID"
  [ "$STATUS" -eq 0 ] || fail "a whole answer exited $STATUS: $OUT"
  in_order "$file" "$answer" "the recorded review"
}

test_judge_cannot_write_by_hand() {
  # po-bounds: no hand write under docs/ nor on an oracle file the committed plan names, no po record
  # but review of its own story; the bite proof's edit of code stays.
  (
    # shellcheck source=/dev/null
    source "$ROOT/tests/bounds.test.sh"
    reviewer_lane
    local oracle=tests/demo.oracle.test.sh p c
    mkdir -p "$WT/docs/plans" "$WT/tests"
    printf 'test_demo() { :; }\n' > "$WT/$oracle"
    printf -- '---\nvalidated: yes\n---\n# Plan — s01-demo\n\n## Acceptance tests\n\n| Oracle file | cksum |\n| --- | --- |\n| `%s` | `1 1` |\n\n## Tasks\n1. [x] a\n' \
      "$oracle" > "$WT/docs/plans/s01-demo.md"
    git -C "$WT" add -A && git -C "$WT" commit -qm plan
    for p in docs/reviews/s01-demo.md docs/reviews/s03-en.md docs/verif/s01-demo.md docs/plans/s01-demo.md "$oracle"; do
      expect "$(rev_status Edit file_path "$WT/$p")" 2 "Edit of $p by hand"
      expect "$(rev_status Write file_path "$WT/$p")" 2 "Write of $p by hand"
    done
    for c in "cd $WT && $PO_WORD record review s01-demo --composed < /dev/null" \
             "cd $WT && po record review s01-demo --composed < /dev/null" \
             "cd $WT && $PO_WORD record tokens s01-demo review 10" \
             "cd $WT && $PO_WORD record qa s01-demo < /dev/null" \
             "cd $WT && $PO_WORD record review s03-en < /dev/null" \
             "cd $SCRATCH && $PO_WORD record review s01-demo < /dev/null"; do
      expect "$(rev_bash "$c")" 2 "$c"
    done
    expect "$(rev_status Edit file_path "$WT/src/app.sh")" 0 "Edit of code for the bite proof"
    expect "$(rev_status Edit file_path "$WT/tests/other.test.sh")" 0 "Edit of a test that is no oracle file"
    expect "$(rev_bash "git -C $WT commit -m x")" 2 "git commit in the story worktree"
    expect "$(rev_bash "$PO_WORD inbox d-0001")" 0 "po inbox, which reads a security decision"
    expect "$(rev_bash "cd $WT && $PO_WORD record review s01-demo < /dev/null")" 0 "po record review of its own story"
  )

  # po record review: a change left outside docs/, tracked or not, refuses the record, nothing written.
  # shellcheck source=/dev/null
  source "$ROOT/tests/record-writes-reports.oracle.test.sh"
  need_po; fixture
  local answer="$SCRATCH/review.txt" file="$W/docs/reviews/$ID.md" left
  review_answer "$answer"
  mkdir -p "$W/src"
  printf 'echo probe\n' > "$W/src/left.sh"
  printf '# disabled\n' >> "$W/tests/a.oracle.test.sh"
  for left in src/left.sh tests/a.oracle.test.sh; do
    rec "$W" "$answer" record review "$ID"
    one_object "po record review with $left left behind"
    [ "$STATUS" -eq 1 ] || fail "po record review with $left left behind exited $STATUS, not 1: $OUT"
    jq -e --arg l "$left" '.error == "code-left-behind" and .written == false and (.refused | tostring | contains($l))' \
      <<< "$OUT" >/dev/null || fail "$left left behind is not refused as code-left-behind naming it, written false: $OUT"
    [ ! -e "$file" ] || fail "a review was written with $left left behind"
    case "$left" in
      src/left.sh) rm "$W/src/left.sh" ;;
      *) git -C "$W" checkout -q -- "$left" ;;
    esac
  done
  mkdir -p "$W/docs/tokens"
  printf 'row\n' > "$W/docs/tokens/$ID.md"
  rec "$W" "$answer" record review "$ID"
  [ "$STATUS" -eq 0 ] || fail "po record review with only docs/ uncommitted exited $STATUS: $OUT"
  in_order "$file" "$answer" "the recorded review"
}

test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.7 ] && [ "$(printf '0.13.7\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.7 ] \
    || fail "po's version $toml is not above 0.13.7"
}
