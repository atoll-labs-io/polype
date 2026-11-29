#!/usr/bin/env bash
# s220 — the oracle of the story: po's dependencies go through cargo-deny on every pull request, in a
# workflow of its own, and every cargo build of a release reads the reviewed Cargo.lock (ADR-0142).

DENY_WORKFLOW="$ROOT/.github/workflows/deny.yml"
DENY_CONFIG="$ROOT/deny.toml"

# The lines nested under key $2 of the YAML text $1, the key's own line first.
nested() {
  awk -v k="$2" '
    { match($0, /^ */); ind = RLENGTH }
    on && NF && ind <= base { exit }
    on { print; next }
    $0 ~ ("^ *(- )?" k ":") { on = 1; base = ind; print }
  ' <<< "$1"
}

# The value of key $2 in the YAML text $1, trailing comment and quotes dropped.
yaml_value() {
  sed -nE "s/^[[:space:]]*(- )?$2:[[:space:]]*//p" <<< "$1" | head -n 1 | sed -E 's/[[:space:]]+#.*$//; s/[[:space:]]+$//; s/^["'\'']//; s/["'\'']$//'
}

# The value of key $2 in table [$1] of deny.toml, comment and quotes dropped.
toml_value() {
  awk -v t="[$1]" -v k="$2" '
    /^[[:space:]]*\[/ { h = $0; gsub(/[[:space:]]/, "", h); on = (h == t); next }
    on && $0 ~ ("^[[:space:]]*" k "[[:space:]]*=") {
      sub(/^[^=]*=[[:space:]]*/, ""); sub(/[[:space:]]*#.*$/, ""); sub(/[[:space:]]+$/, ""); gsub(/"/, ""); print; exit
    }
  ' "$DENY_CONFIG"
}

# The strings of array $2 in table [$1] of deny.toml, one per line, over as many lines as the array spans.
toml_strings() {
  awk -v t="[$1]" -v k="$2" '
    /^[[:space:]]*\[[^"]/ && !list { h = $0; gsub(/[[:space:]]/, "", h); on = (h == t); next }
    on && !list && $0 ~ ("^[[:space:]]*" k "[[:space:]]*=") { list = 1; sub(/^[^=]*=/, "") }
    list {
      line = $0; sub(/#.*/, "", line)
      while (match(line, /"[^"]*"/)) { print substr(line, RSTART + 1, RLENGTH - 2); rest = substr(line, RSTART + RLENGTH); line = rest }
      if (line ~ /\]/) { list = 0; on = 0 }
    }
  ' "$DENY_CONFIG"
}

test_ci_runs_cargo_deny() {
  require_file "$DENY_WORKFLOW"
  require_file "$DENY_CONFIG"
  local wf on pr step value line check pinned=0
  wf="$(cat "$DENY_WORKFLOW")"

  on="$(awk '/^on:/ {f=1; print; next} f && /^[^[:space:]#]/ {f=0} f' <<< "$wf")"
  [ -n "$on" ] || fail "deny.yml has no top-level on:"
  grep -qE '(^|[^_[:alnum:]])pull_request([^_[:alnum:]]|$)' <<< "$on" || fail "deny.yml does not run on pull_request"
  pr="$(nested "$on" pull_request)"
  ! grep -qE '^[[:space:]]*(branches|branches-ignore|paths|paths-ignore|types):' <<< "$pr" \
    || fail "the pull_request trigger of deny.yml is filtered, so not every pull request runs it"
  grep -qE '^permissions:' <<< "$wf" || fail "deny.yml sets no top-level permissions, so the token keeps its default rights"
  ! grep -qE ':[[:space:]]*write([[:space:]#]|$)|write-all' <<< "$wf" || fail "deny.yml grants the token a write right"
  ! grep -qE '^[[:space:]]*continue-on-error:[[:space:]]*(true|\$\{\{)' <<< "$wf" \
    || fail "deny.yml lets a step or job fail without turning the check red"
  grep -qE '^[[:space:]]*runs-on:[[:space:]]*ubuntu-' <<< "$wf" || fail "deny.yml runs nowhere a Docker action runs (ubuntu)"

  while IFS= read -r line; do
    grep -qE 'uses:[[:space:]]*[^@[:space:]]+@[0-9a-f]{40}([[:space:]]|$)' <<< "$line" \
      || fail "an action of deny.yml is not pinned on a commit: $line"
  done < <(grep -E '^[[:space:]]*(- )?uses:' <<< "$wf")
  pinned="$(grep -cE '^[[:space:]]*(- )?uses:[[:space:]]*EmbarkStudios/cargo-deny-action@[0-9a-f]{40}([[:space:]]|$)' <<< "$wf")"
  [ "$pinned" -eq 1 ] || fail "deny.yml has $pinned steps using cargo-deny-action, one expected"

  step="$(nested "$(awk '/uses:[[:space:]]*EmbarkStudios\/cargo-deny-action@/ {f=1} f' <<< "$wf")" with)"
  [ -n "$step" ] || fail "the cargo-deny step has no with: block, so it checks ./Cargo.toml, which does not exist"
  value="$(yaml_value "$step" manifest-path)"
  [[ "$value" =~ ^(\./)?po/Cargo\.toml$ ]] || fail "cargo-deny does not check po/Cargo.toml: manifest-path is '$value'"
  value="$(yaml_value "$step" arguments)"
  grep -qE '(^|[[:space:]])(--config|-c)([[:space:]]+|=)(\./)?deny\.toml([[:space:]]|$)' <<< "$value" \
    || fail "cargo-deny is not given the repository's deny.toml: arguments are '$value'"
  value="$(yaml_value "$step" command)"
  [ -z "$value" ] || [ "$value" = check ] || fail "cargo-deny runs '$value', not check"
  value="$(yaml_value "$step" command-arguments)"
  if [ -n "$value" ]; then
    for check in advisories bans licenses sources; do
      grep -qw -- "$check" <<< "$value" || fail "cargo-deny check leaves out $check: command-arguments are '$value'"
    done
    ! grep -qE '(^|[[:space:]])(-A|--allow|-W|--warn)([[:space:]=]|$)' <<< "$value" \
      || fail "cargo-deny check downgrades a lint: command-arguments are '$value'"
  fi

  [ "$(toml_value sources unknown-registry)" = deny ] || fail "deny.toml does not deny a crate from an unknown registry"
  [ "$(toml_value sources unknown-git)" = deny ] || fail "deny.toml does not deny a crate from an unknown git repository"
  [ -z "$(toml_strings sources allow-git)" ] || fail "deny.toml allows crates from git: $(toml_strings sources allow-git)"
  while IFS= read -r value; do
    [ -z "$value" ] || [ "$value" = https://github.com/rust-lang/crates.io-index ] \
      || fail "deny.toml allows a registry other than crates.io: $value"
  done < <(toml_strings sources allow-registry)
  [ "$(toml_value advisories yanked)" = deny ] || fail "deny.toml does not deny a yanked crate"
  value="$(toml_strings licenses allow)"
  [ -n "$value" ] || fail "deny.toml allows no license, so its license check is not the one this story reviewed"
  ! grep -qE 'GPL|SSPL|EUPL|OSL' <<< "$value" || fail "deny.toml allows a copyleft license: $(tr '\n' ' ' <<< "$value")"
}

test_release_builds_locked() {
  local line where builds="" seen=0
  while IFS= read -r line; do
    where="${line%%:*}"
    seen=$((seen + 1))
    builds+="${where#"$ROOT"/}"$'\n'
    grep -qE -- '--locked([^[:alnum:]-]|$)' <<< "${line#*:*:}" || fail "a cargo build without --locked: ${line#"$ROOT"/}"
  done < <(grep -rnE '(^|[^[:alnum:]_-])cargo[[:space:]]+(\+[^[:space:]]+[[:space:]]+)?build([[:space:]]|$)' "$ROOT/bin" "$ROOT/.github" \
    | grep -vE '^[^:]*:[0-9]+:[[:space:]]*#')
  grep -qx 'bin/po-release' <<< "$builds" || fail "no cargo build found in bin/po-release, which builds the released binaries"
  grep -qx 'bin/polype' <<< "$builds" || fail "no cargo build found in bin/polype, which builds po from the sources"
  [ "$seen" -ge 2 ] || fail "found $seen cargo build lines in bin/ and .github/"
}
