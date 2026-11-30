#!/usr/bin/env bash
# s231 — the oracle: the installer writes Session model into the project's untracked
# .claude/settings.local.json, keeps the file's other keys and names a value it replaces (ADR-0149).

SM_POLYPE="$ROOT/bin/polype"

# A committed project holding the settings the installer reads, plus `Session model: $1`.
# XDG_CONFIG_HOME is emptied too: a global excludes file must not hide a missing .gitignore line.
sm_project() {
  scratch_repo
  SM_P="$(cd "$SCRATCH" && pwd -P)"
  export HOME="$SM_P/.home"
  export CLAUDE_CONFIG_DIR="$HOME/.claude" XDG_CONFIG_HOME="$HOME/.config"
  mkdir -p "$CLAUDE_CONFIG_DIR" "$XDG_CONFIG_HOME"
  printf 'Target branch: main\nWorktree root: .worktrees/\nEntry mode: new\nMax attempts: 2\nMerge mode: pr\nShip confirmation: automatic\nSession model: %s\n' \
    "$1" > "$SM_P/AGENTS.local.md"
  printf '.worktrees/\n.home/\n' > "$SM_P/.gitignore"
  git -C "$SM_P" add -A && git -C "$SM_P" commit -qm framing
}

# polype <install|update> on the project; its stdout and stderr land in SM_OUT.
sm_polype() {
  case "${CLAUDE_CONFIG_DIR-}" in "$SM_P"/*) ;; *) fail "refusing to run outside a throwaway home" ;; esac
  SM_OUT="$(bash "$SM_POLYPE" "$1" "$SM_P" 2>&1)" || fail "polype $1 failed: $SM_OUT"
}

test_session_model_written() {
  local file
  sm_project 'claude-oracle-model'
  sm_polype install
  file="$SM_P/.claude/settings.local.json"
  [ -f "$file" ] || fail "install wrote no .claude/settings.local.json: $SM_OUT"
  [ "$(jq -r '.model' "$file")" = claude-oracle-model ] || fail "the model written is not Session model: $(cat "$file")"
  grep -F '.claude/settings.local.json' <<< "$SM_OUT" | grep -qF 'claude-oracle-model' \
    || fail "install did not say what it wrote and where: $SM_OUT"
  grep -qxF '.claude/settings.local.json' "$SM_P/.gitignore" \
    || fail ".gitignore does not list .claude/settings.local.json: $(cat "$SM_P/.gitignore")"
  if git -C "$SM_P" status --porcelain --untracked-files=all | grep -qF 'settings.local.json'; then
    fail "git would commit .claude/settings.local.json"
  fi
  if [ -f "$SM_P/.claude/settings.json" ] && jq -e 'has("model")' "$SM_P/.claude/settings.json" >/dev/null; then
    fail "the committed .claude/settings.json got a model: $(cat "$SM_P/.claude/settings.json")"
  fi

  sm_project '—'
  sm_polype install
  [ ! -e "$SM_P/.claude/settings.local.json" ] \
    || fail "Session model: — wrote .claude/settings.local.json: $(cat "$SM_P/.claude/settings.local.json")"
}

test_other_keys_kept() {
  local file
  sm_project 'claude-new-model'
  file="$SM_P/.claude/settings.local.json"
  mkdir -p "$SM_P/.claude"
  printf '{"permissions":{"allow":["Bash(ls:*)"]},"env":{"A":"1"},"model":"hand-model"}\n' > "$file"
  sm_polype install
  jq -e '.permissions.allow == ["Bash(ls:*)"] and .env == {"A": "1"} and .model == "claude-new-model"' "$file" >/dev/null \
    || fail "the merge lost a key or did not set the model: $(cat "$file")"
  grep -F 'hand-model' <<< "$SM_OUT" | grep -qF 'claude-new-model' \
    || fail "hand-model was replaced without saying so: $SM_OUT"

  sm_polype update
  if grep -qF 'hand-model' <<< "$SM_OUT"; then fail "a second run reports a replacement again: $SM_OUT"; fi
  jq -e '.permissions.allow == ["Bash(ls:*)"] and .env == {"A": "1"} and .model == "claude-new-model"' "$file" >/dev/null \
    || fail "a second run changed the file: $(cat "$file")"
}
