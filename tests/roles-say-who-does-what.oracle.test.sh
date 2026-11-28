#!/usr/bin/env bash
# s224 — the oracle of the story: `/po-review` loses `Write`, the `## By hand` section of `/po-plan`
# and `/po-design` holds only the paragraph a subagent skips, and `/po-design` stops on a plan already
# on disk. `implementer_probe_rule` speaks to a model and is judged in review.

# section <file> <heading>: the lines under `## <heading>`, up to the next `## ` heading.
section() { awk -v h="## $2" '$0 == h {on=1; next} /^## / {on=0} on' "$1"; }
# outside <file> <heading>: every line of the file except that section.
outside() { awk -v h="## $2" '$0 == h {on=1; next} /^## / {on=0} !on' "$1"; }

test_review_has_no_write() {
  require_file "$METHOD/commands/po-review.md"
  lacks_tool "$METHOD/commands/po-review.md" Write
}

test_subagent_reads_its_lines() {
  local f body
  for f in po-plan po-design; do
    require_file "$METHOD/commands/$f.md"
    body="$(section "$METHOD/commands/$f.md" 'By hand' | grep -v '^[[:space:]]*$' || true)"
    [ "$(wc -l <<< "$body")" -eq 1 ] && [[ $body == 'A subagent skips this paragraph.'* ]] \
      || fail "$f.md: ## By hand holds more than the paragraph a subagent skips"
    outside "$METHOD/commands/$f.md" 'By hand' | grep -qF 'Everything below reads and writes inside `<Worktree root><id>`.' \
      || fail "$f.md lost, outside ## By hand, where everything below reads and writes"
  done
  outside "$METHOD/commands/po-plan.md" 'By hand' | grep -qF '**A plan file already present?**' \
    || fail "po-plan.md lost, outside ## By hand, what to do with a plan already on disk"
}

test_design_after_plan_redoes_the_plan() {
  local f="$METHOD/commands/po-design.md"
  require_file "$f"
  ! grep -qF 'plan-validated refuses' "$f" || fail "po-design.md still goes on after a plan the gate refuses"
  outside "$f" 'By hand' | grep -qE '`docs/plans/<id>\.md`[^→]*→ stop' \
    || fail "po-design.md has no stop, outside ## By hand, on a plan already on disk"
}
