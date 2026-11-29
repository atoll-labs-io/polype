#!/usr/bin/env bash
# s225 — the oracle of the story: the repository carries the Apache-2.0 licence in the name of
# ATOLL LABS, po declares it, and cargo-deny checks po's licence like any other crate's.

# cksum of https://www.apache.org/licenses/LICENSE-2.0.txt as published (202 lines, sha256
# cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30), its appendix placeholder intact.
APACHE_CKSUM="1627374496 11358"
PLACEHOLDER="Copyright [yyyy] [name of copyright owner]"

# The value of key $2 in table [$1] of the TOML file $3, comment and quotes dropped.
toml_value() {
  awk -v t="[$1]" -v k="$2" '
    /^[[:space:]]*\[/ { h = $0; gsub(/[[:space:]]/, "", h); on = (h == t); next }
    on && $0 ~ ("^[[:space:]]*" k "[[:space:]]*=") {
      sub(/^[^=]*=[[:space:]]*/, ""); sub(/[[:space:]]*#.*$/, ""); sub(/[[:space:]]+$/, ""); gsub(/"/, ""); print; exit
    }
  ' "$3"
}

test_license_file_is_apache() {
  local license="$ROOT/LICENSE" n sum
  require_file "$license"
  n="$(grep -c '^[[:space:]]*Copyright 2026 ATOLL LABS$' "$license" || true)"
  [ "$n" -eq 1 ] || fail "LICENSE holds $n lines 'Copyright 2026 ATOLL LABS', one expected"
  ! grep -qF "$PLACEHOLDER" "$license" || fail "LICENSE still holds the placeholder '$PLACEHOLDER'"
  # Put the placeholder back where the copyright line stands: what remains must be the published text.
  sum="$(sed 's/^\([[:space:]]*\)Copyright 2026 ATOLL LABS$/\1'"$(sed 's/[][]/\\&/g' <<< "$PLACEHOLDER")"'/' "$license" | cksum)"
  [ "$sum" = "$APACHE_CKSUM" ] \
    || fail "LICENSE is not the Apache-2.0 text of apache.org with only its copyright line filled (cksum $sum, expected $APACHE_CKSUM)"
}

test_po_declares_its_license() {
  local manifest="$ROOT/po/Cargo.toml" deny="$ROOT/deny.toml" value
  require_file "$manifest"
  require_file "$deny"
  value="$(toml_value package license "$manifest")"
  [ "$value" = Apache-2.0 ] || fail "po/Cargo.toml declares license '$value', Apache-2.0 expected"
  value="$(toml_value licenses.private ignore "$deny")"
  [ "$value" != true ] || fail "deny.toml still exempts po from the license check: [licenses.private] ignore = true"
  grep -qE '^[[:space:]]*allow[[:space:]]*=.*"Apache-2\.0"' "$deny" \
    || fail "deny.toml no longer allows Apache-2.0, so po's own license would turn the check red"
  ! grep -qE '^[[:space:]]*(\{[[:space:]]*)?(name|crate)[[:space:]]*=[[:space:]]*"po"' "$deny" \
    || fail "deny.toml names po in an exception, so po's license is not checked like the others"
}

# The three places that carry po's version agree, and it is above the 0.13.4 this story found.
test_version_raised() {
  local toml lock polype
  toml="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$ROOT/po/Cargo.toml" | head -n 1)"
  lock="$(awk '$0 == "name = \"po\"" {getline; print; exit}' "$ROOT/po/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
  polype="$(sed -n 's/^POLYPE_VERSION="\(.*\)"$/\1/p' "$ROOT/bin/polype")"
  [ -n "$toml" ] && [ "$toml" = "$lock" ] && [ "$toml" = "$polype" ] \
    || fail "po's version differs: po/Cargo.toml $toml, po/Cargo.lock $lock, bin/polype $polype"
  [ "$toml" != 0.13.4 ] && [ "$(printf '0.13.4\n%s\n' "$toml" | sort -V | head -n 1)" = 0.13.4 ] \
    || fail "po's version $toml is not above 0.13.4"
}
