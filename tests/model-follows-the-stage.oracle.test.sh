#!/usr/bin/env bash
# s230 — the oracle of the story: each stage has a model setting of its own, read by the command
# that delegates that stage, and a project that sets nothing keeps the models it had (ADR-0148).

STAGE_TEMPLATE="$METHOD/templates/agents-local.md"

# The value of setting $1 in the template's fenced blocks, trimmed, as bin/polype reads it.
stage_default() {
  awk -v want="$1" '
    /^```/ {fence = !fence; next}
    fence && index($0, ":") {
      n = substr($0, 1, index($0, ":") - 1); sub(/[[:space:]]+$/, "", n)
      if (n != want) next
      v = substr($0, index($0, ":") + 1); sub(/^[[:space:]]+/, "", v); sub(/[[:space:]]+$/, "", v)
      print v; exit
    }
  ' "$STAGE_TEMPLATE"
}

test_stage_model_setting() {
  local pair name cmd bad=""
  for pair in "Model plan:po-drive" "Model design:po-drive" "Model execute:po-execute" \
              "Model qa:po-qa" "Model review:po-review"; do
    name="${pair%%:*}" cmd="${pair#*:}"
    template_settings | grep -qx "$name" || bad+="$name is not a setting of the template; "
    settings_read_by "$METHOD/commands/$cmd.md" | grep -qx "$name" || bad+="/$cmd does not read $name; "
  done
  [ -z "$bad" ] || fail "$bad"
}

test_defaults_unchanged() {
  local name bad=""
  for name in "Model plan" "Model design" "Model execute" "Model qa" "Model review"; do
    [ "$(stage_default "$name")" = auto ] || bad+="$name does not default to auto; "
  done
  [ "$(stage_default 'Model strong')" = opus ] || bad+="Model strong moved off opus; "
  [ "$(stage_default 'Model light')" = sonnet ] || bad+="Model light moved off sonnet; "
  [ "$(stage_default 'Light up to')" = 2 ] || bad+="Light up to moved off 2; "
  [ -z "$bad" ] || fail "$bad"
}
