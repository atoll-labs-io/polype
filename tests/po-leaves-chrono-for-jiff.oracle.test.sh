#!/usr/bin/env bash
# s226 — the oracle of the story: po dates and stamps with jiff instead of chrono, writes its
# timestamps in the same shape as before, offset included, and reads back what an older po wrote.
# `adr_records_the_choice` is judged in review.

# po_at <dir> <TZ> <args...>: po run in <dir> with that TZ; sets OUT (stdout) and STATUS.
po_at() {
  local dir="$1" zone="$2"
  shift 2
  STATUS=0
  OUT="$(cd "$dir" && TZ="$zone" "$PO" "$@" 2>/dev/null)" || STATUS=$?
}

# A Polype project holding one story, its decision inbox ignored by git, at $P under $SCRATCH_TZ.
inbox_project() {
  SCRATCH_TZ="$(mktemp -d)"
  SCRATCH_TZ="$(cd "$SCRATCH_TZ" && pwd -P)"
  P="$SCRATCH_TZ/project"
  mkdir -p "$P/docs"
  git -C "$P" init -q -b main
  git -C "$P" config user.email test@example.com
  git -C "$P" config user.name test
  git -C "$P" config commit.gpgsign false
  printf '# fixture — Polype settings\n\n```\nTarget branch:     main\nWorktree root:     .worktrees/\nDecision inbox:    .polype/inbox/\n```\n' \
    > "$P/AGENTS.local.md"
  printf '# Stories\n\n## M1 — Fixture\n\n### s01-one — One\n' > "$P/docs/stories.md"
  printf '.worktrees/\n.polype/inbox/\n' > "$P/.gitignore"
  git -C "$P" add -A
  git -C "$P" commit -qm init
}

one_decision() {
  cat <<'EOF'
{"motive": "strategic", "sensitive": false, "question": "Which runner runs the suite?",
 "context": "docs/ci.md",
 "options": [{"key": "a", "label": "Hosted", "consequence": "none"}, {"key": "b", "label": "Own", "consequence": "one machine"}],
 "recommended": "a", "why": "neutral", "reversible": true, "blocks": ["s01-one"]}
EOF
}

# stamped <what> <value> <offset> <before> <after>: <value> is `YYYY-MM-DDTHH:MM:SS<offset>`, whole
# seconds and the offset written `+hh:mm` (never `Z`), naming an instant between <before> and <after>.
stamped() {
  local at
  [[ "$2" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}${3//+/\\+}$ ]] \
    || fail "$1 is '$2', not a local date and time to the second ending in $3"
  at="$(date -d "$2" +%s)" || fail "$1 '$2' is not a date date(1) reads"
  [ "$at" -ge "$4" ] && [ "$at" -le "$5" ] || fail "$1 '$2' is not the time po ran ($4..$5)"
}

test_no_chrono_left() {
  local manifest="$ROOT/po/Cargo.toml" lock="$ROOT/po/Cargo.lock" deny="$ROOT/deny.toml" source
  require_file "$manifest"
  require_file "$lock"
  require_file "$deny"
  ! grep -qiw chrono "$manifest" || fail "po/Cargo.toml still names chrono: $(grep -iw chrono "$manifest")"
  ! grep -qiw chrono "$lock" || fail "po/Cargo.lock still names chrono: $(grep -iw chrono "$lock" | head -n 3)"
  ! grep -qF RUSTSEC-2026-0543 "$deny" || fail "deny.toml still holds an entry for RUSTSEC-2026-0543"
  awk '/^\[/ { on = ($0 == "[dependencies]"); next } on && /^jiff[[:space:]]*=/ { found = 1 } END { exit !found }' "$manifest" \
    || fail "po/Cargo.toml does not declare jiff under [dependencies]"
  source="$(awk '$0 == "name = \"jiff\"" { on = 1; next } on && /^source = / { print; exit } /^$/ { on = 0 }' "$lock")"
  [ "$source" = 'source = "registry+https://github.com/rust-lang/crates.io-index"' ] \
    || fail "po/Cargo.lock does not pin jiff from crates.io: '$source'"
}

test_timestamps_unchanged() {
  command -v jq >/dev/null 2>&1 || fail "jq is required by this test"
  [ -x "$PO" ] || fail "po is not built at $PO (tests/run.sh builds it before the suite)"
  local zone offset before after asked at
  # A POSIX rule, an IANA name read from the system's tz database, and UTC, which po writes +00:00.
  for zone in 'XYZ-05:30=+05:30' 'America/St_Johns=-03:30' 'UTC0=+00:00'; do
    offset="${zone#*=}"
    zone="${zone%=*}"
    if [ "$zone" = America/St_Johns ]; then
      # Newfoundland keeps -03:30 in winter and -02:30 in summer: ask the system which one holds now.
      offset="$(TZ="$zone" date +%:z)"
      [ "$offset" = -03:30 ] || [ "$offset" = -02:30 ] || fail "this system has no tz database entry for $zone ($offset)"
    fi
    inbox_project
    before="$(date +%s)"
    po_at "$P" "$zone" inbox add < <(one_decision)
    [ "$STATUS" -eq 0 ] || fail "po inbox add under TZ=$zone exited $STATUS: $OUT"
    asked="$(jq -r .asked "$P/.polype/inbox/d-0001.json")"
    po_at "$P" "$zone" answer d-0001 a
    [ "$STATUS" -eq 0 ] || fail "po answer under TZ=$zone exited $STATUS: $OUT"
    after="$(date +%s)"
    at="$(jq -r .answer.at "$P/.polype/inbox/d-0001.json")"
    stamped "asked under TZ=$zone" "$asked" "$offset" "$before" "$after"
    stamped "answer.at under TZ=$zone" "$at" "$offset" "$before" "$after"
    rm -rf "$SCRATCH_TZ"
  done

  # What an older po or po-run wrote is read back across offsets: the record of s170's fixture, two
  # of its rows rewritten to the same instants under other offsets, still spans 1200 seconds.
  # shellcheck source=/dev/null
  source "$ROOT/tests/trust-signals.oracle.test.sh"
  eval "s226_ship() $(declare -f ship | sed 1d)"
  ship() {
    if [ "$1" = s03-now-full ]; then
      s226_ship "$1" "$2" "$3" "$(sed -e 's/2026-11-14T10:00:30Z/2026-11-14T11:00:30+01:00/' \
        -e 's/2026-11-14T10:20:00Z/2026-11-14T05:20:00-05:00/' <<< "$4")"
    else
      s226_ship "$@"
    fi
  }
  s164_fixtures
  trust_project
  grep -qF '2026-11-14T11:00:30+01:00 (30s)' "$F/docs/verif/s03-now-full.md" \
    && grep -qF '2026-11-14T05:20:00-05:00 (25s)' "$F/docs/verif/s03-now-full.md" \
    || fail "s170's fixture changed: its record of s03-now-full no longer holds the rows rewritten here"
  po_in "$F" state
  [ "$STATUS" -eq 0 ] || fail "po state exited $STATUS: $OUT"
  trust_is s03-now-full .duration_s '1200'
}

# The three places that carry po's version agree, and it is above the 0.13.5 this story found.
test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.5 ] && [ "$(printf '0.13.5\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.5 ] \
    || fail "po's version $toml is not above 0.13.5"
}
