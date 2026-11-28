#!/usr/bin/env bash
# s223 — the oracle of the story: an issue that `po ship file <id> --file` files on GitHub is added to
# the board linked to the repository, and a board that is missing, unreadable or refusing never fails
# the filing: the reply says why the issues are not on it. origin is a github.com URL rewritten to a
# local bare repository; gh (also named by PO_GH) is a double first on PATH that keeps issues as JSON
# files, answers `repo view --json projectsV2` from $D/board.json the way gh does ("Nodes"), keeps
# what `project item-add` adds in $D/board-items, and logs every argument it receives.

need_po() {
  command -v jq >/dev/null 2>&1 || fail "jq is required by this test"
  [ -x "$PO" ] || fail "po is not built at $PO (tests/run.sh builds it before the suite)"
}

is() { jq -e "$1" <<< "$OUT" >/dev/null || fail "$2: $OUT"; }

review() {
  printf '%s\n' '# Review — s01-a' '' 'Review status: complete' 'Fix loop: 0' '' '## Findings' \
    '- major — a.sh:1 — first finding' '- minor — b.sh:2 — second finding' '' \
    'Max severity: major' 'Ship allowed: yes'
}

# project: story s01-a landed on origin's main under Merge mode: pr and Issue tracker: github.
project() {
  SCRATCH="$(cd "$(mktemp -d)" && pwd -P)"
  trap 'rm -rf "$SCRATCH"' EXIT
  R="$SCRATCH/project" W="$SCRATCH/project/.worktrees/s01-a" D="$SCRATCH/doubles" ORIGIN="$SCRATCH/origin.git"
  mkdir -p "$SCRATCH/home" "$SCRATCH/tmp" "$D/bin" "$D/calls" "$D/issues"
  : > "$D/calls/gh"; : > "$D/board-items"
  git init -q -b main "$R"
  git -C "$R" config user.email test@example.com
  git -C "$R" config user.name test
  git -C "$R" config commit.gpgsign false
  mkdir -p "$R/docs"
  printf 'Target branch: main\nMerge mode: pr\nIssue tracker: github\nShip confirmation: automatic\nWorktree root: .worktrees/\n' \
    > "$R/AGENTS.local.md"
  printf '.worktrees/\n' > "$R/.gitignore"
  printf '# Stories\n\n### s01-a — Un titre\n\n- **Complexité** : 1\n' > "$R/docs/stories.md"
  printf 'one\n' > "$R/code.txt"
  git -C "$R" add -A && git -C "$R" commit -qm base
  git init -q --bare -b main "$ORIGIN"
  git -C "$R" remote add origin https://github.com/acme/widget.git
  git -C "$R" config "url.$ORIGIN.insteadOf" https://github.com/acme/widget.git
  git -C "$R" push -q origin main
  git -C "$R" worktree add -q -b story/s01-a "$W"
  printf 'two\n' > "$W/code.txt"
  mkdir -p "$W/docs/reviews"
  review > "$W/docs/reviews/s01-a.md"
  git -C "$W" add -A && git -C "$W" commit -qm 'code and review'
  local base
  git -C "$R" fetch -q origin
  base="$(git -C "$R" rev-parse origin/main)"
  git -C "$R" push -q origin "$(git -C "$W" commit-tree 'HEAD^{tree}' -p "$base" -m 's01-a: Un titre'):refs/heads/main"
  doubles
}

# board <nodes as JSON>: what gh answers for the projects linked to acme/widget.
board() { jq -n --argjson nodes "$1" '{projectsV2: {Nodes: $nodes}}' > "$D/board.json"; }

OPEN_BOARD='{"id":"PVT_open","title":"Widget","number":7,"resourcePath":"/orgs/acme/projects/7","closed":false,"url":"https://github.com/orgs/acme/projects/7"}'
CLOSED_BOARD='{"id":"PVT_old","title":"Old","number":3,"resourcePath":"/orgs/acme/projects/3","closed":true,"url":"https://github.com/orgs/acme/projects/3"}'

po_file() {
  STATUS=0
  OUT="$(cd "$W" && env PATH="$D/bin:$PATH" HOME="$SCRATCH/home" GH_CONFIG_DIR="$SCRATCH/home/gh" \
    PO_GH="$D/bin/gh" TMPDIR="$SCRATCH/tmp" DOUBLES="$D" \
    "$PO" ship file s01-a "$@" 2>"$SCRATCH/stderr" </dev/null)" || STATUS=$?
}

creates() { grep -c '^api ' "$D/calls/gh" || true; }
issue_urls() { jq -r '.number | "https://github.com/acme/widget/issues/\(.)"' "$D"/issues/*.json 2>/dev/null | sort; }

doubles() {
  # Markers: no $D/board.json → `repo view` fails as gh does without the read:project scope;
  # $D/add-fails → `project item-add` fails as gh does without write access to the board.
  cat > "$D/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$DOUBLES/calls/gh"
shopt -s nullglob
opt() { local want="$1"; shift; while [ $# -gt 0 ]; do [ "$1" = "$want" ] && { echo "${2:-}"; return; }; shift; done; }
case "${1:-} ${2:-}" in
  "issue list")
    files=("$DOUBLES"/issues/*.json)
    if [ ${#files[@]} -gt 0 ]; then jq -s 'map(select(.state == "open") | {title})' "${files[@]}"; else echo '[]'; fi ;;
  "api "*)
    input="$(opt --input "$@")"
    [ -n "$input" ] && [ -f "$input" ] || { echo "no input file" >&2; exit 1; }
    files=("$DOUBLES"/issues/*.json); n=$(( ${#files[@]} + 1 ))
    jq --argjson n "$n" '. + {number: $n, state: "open"}' "$input" > "$DOUBLES/issues/$n.json" || exit 1
    printf '{"number":%s,"node_id":"I_%s","html_url":"https://github.com/acme/widget/issues/%s"}\n' "$n" "$n" "$n" ;;
  "repo view")
    [ -f "$DOUBLES/board.json" ] || { echo "error: your token has not been granted the required scopes: read:project" >&2; exit 1; }
    cat "$DOUBLES/board.json" ;;
  "project item-add")
    [ ! -f "$DOUBLES/add-fails" ] || { echo "GraphQL: Resource not accessible by integration" >&2; exit 1; }
    printf '%s %s %s\n' "$(opt --owner "$@")" "${3:-}" "$(opt --url "$@")" >> "$DOUBLES/board-items"
    echo '{"id":"PVTI_x"}' ;;
  *) exit 1 ;;
esac
EOF
  chmod +x "$D/bin/gh"
}

# filed <reason as jq>: the run filed both findings, exit 0, and its board reason is <reason>.
filed_with_reason() {
  [ "$STATUS" -eq 0 ] || fail "po ship file --file exited $STATUS: $OUT $(cat "$SCRATCH/stderr")"
  is '.state == "filed"' "the filing does not end as filed"
  [ "$(creates)" = 2 ] || fail "$(creates) issues were created, not the 2 findings"
  is '(.filed | length) == 2' "the reply does not list the 2 filed issues"
  is ".board.reason == $1" "the board reason is not $1"
}

test_filed_issue_lands_on_board() {
  need_po
  project
  board "[$CLOSED_BOARD, $OPEN_BOARD]"
  po_file --file
  filed_with_reason null
  grep '^repo view' "$D/calls/gh" | grep -qF 'github.com/acme/widget' \
    || fail "the linked boards were not read on github.com/acme/widget: $(cat "$D/calls/gh")"
  [ "$(cut -d' ' -f1,2 "$D/board-items" | sort -u)" = 'acme 7' ] \
    || fail "the issues were not added to the open board 7 of acme alone: $(cat "$D/board-items")"
  [ "$(cut -d' ' -f3 "$D/board-items" | sort)" = "$(issue_urls)" ] \
    || fail "the board does not hold each filed issue once: $(cat "$D/board-items") vs $(issue_urls)"
  is '.filed | all(.on_board == true)' "a filed issue is not marked on the board"
  is '.board.url == "https://github.com/orgs/acme/projects/7"' "the reply does not name the board"
  # A rerun files nothing new, so it adds nothing to the board.
  : > "$D/board-items"
  po_file --file
  [ "$STATUS" -eq 0 ] && jq -e '(.filed | length) == 0' <<< "$OUT" >/dev/null || fail "the rerun filed again: $OUT"
  [ ! -s "$D/board-items" ] || fail "a rerun that filed nothing added to the board: $(cat "$D/board-items")"
}

test_no_board_no_error() {
  need_po
  project
  board '[]'
  po_file --file
  filed_with_reason '"no-board"'
  is '.filed | all(.on_board == false)' "with no board an issue is marked on it"
  ! grep -q '^project item-add' "$D/calls/gh" || fail "an issue was added with no board linked"
  rm -rf "$SCRATCH"; trap - EXIT

  project
  board "[$CLOSED_BOARD]"
  po_file --file
  filed_with_reason '"no-board"'
  ! grep -q '^project item-add' "$D/calls/gh" || fail "an issue was added to a closed board"
  rm -rf "$SCRATCH"; trap - EXIT

  project
  po_file --file
  filed_with_reason '"board-unreadable"'
  is '.filed | all(.on_board == false)' "with an unreadable board an issue is marked on it"
  rm -rf "$SCRATCH"; trap - EXIT

  project
  board "[$OPEN_BOARD]"
  touch "$D/add-fails"
  po_file --file
  filed_with_reason '"add-failed"'
  is '.filed | all(.on_board == false)' "an issue the board refused is marked on it"
  [ -z "$(ls -A "$SCRATCH/tmp")" ] || fail "po left files behind in TMPDIR: $(ls -A "$SCRATCH/tmp")"
}

test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.3 ] && [ "$(printf '0.13.3\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.3 ] \
    || fail "po's version $toml is not above 0.13.3"
}
