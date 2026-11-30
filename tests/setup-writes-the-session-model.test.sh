#!/usr/bin/env bash
# s231 — the installer's edge cases around Session model, beside the oracle.

SMI_POLYPE="$ROOT/bin/polype"

# A committed project holding the settings the installer reads; $1 is an extra AGENTS.local.md line.
smi_project() {
  scratch_repo
  SMI_P="$(cd "$SCRATCH" && pwd -P)"
  export HOME="$SMI_P/.home"
  export CLAUDE_CONFIG_DIR="$HOME/.claude" XDG_CONFIG_HOME="$HOME/.config"
  mkdir -p "$CLAUDE_CONFIG_DIR" "$XDG_CONFIG_HOME"
  printf 'Target branch: main\nWorktree root: .worktrees/\nEntry mode: new\nMax attempts: 2\nMerge mode: pr\nShip confirmation: automatic\n%s' \
    "$1" > "$SMI_P/AGENTS.local.md"
  printf '.worktrees/\n.home/\n' > "$SMI_P/.gitignore"
  git -C "$SMI_P" add -A && git -C "$SMI_P" commit -qm framing
}

smi_install() {
  case "${CLAUDE_CONFIG_DIR-}" in "$SMI_P"/*) ;; *) fail "refusing to run outside a throwaway home" ;; esac
  SMI_OUT="$(bash "$SMI_POLYPE" install "$SMI_P" 2>&1)" || fail "polype install failed: $SMI_OUT"
}

test_unusable_local_settings_left_untouched() {
  local file before
  smi_project $'Session model: claude-edge-model\n'
  file="$SMI_P/.claude/settings.local.json"
  mkdir -p "$SMI_P/.claude"
  printf '[]\n' > "$file"
  before="$(cksum < "$file")"
  smi_install
  [ "$(cksum < "$file")" = "$before" ] || fail "a non-object settings.local.json was rewritten: $(cat "$file")"
  grep -F 'not a valid JSON object' <<< "$SMI_OUT" | grep -qF '.claude/settings.local.json' \
    || fail "install did not name the unusable file: $SMI_OUT"

  smi_project ''
  smi_install
  [ ! -e "$SMI_P/.claude/settings.local.json" ] \
    || fail "a missing Session model line wrote a file: $(cat "$SMI_P/.claude/settings.local.json")"
  grep -qF 'missing setting: Session model: —' <<< "$SMI_OUT" \
    || fail "install did not name the missing Session model line: $SMI_OUT"
}
