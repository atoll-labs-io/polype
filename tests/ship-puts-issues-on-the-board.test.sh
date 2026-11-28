#!/usr/bin/env bash
# s223 — the board step's other branches, on the oracle's project and gh double: several open boards,
# gh's lower-case `nodes`, a board owned by a user.

# The oracle's scaffolding (project, doubles, board, po_file…), without running its tests twice.
source "$(dirname "${BASH_SOURCE[0]}")/ship-puts-issues-on-the-board.oracle.test.sh"
unset -f test_filed_issue_lands_on_board test_no_board_no_error test_version_raised

test_several_boards_add_to_none() {
  need_po
  project
  board "[$OPEN_BOARD, ${OPEN_BOARD//7/8}]"
  po_file --file
  filed_with_reason '"several-boards"'
  is '.board.url == null' "the reply names a board among several"
  is '.filed | all(.on_board == false)' "an issue is marked on a board among several"
  ! grep -q '^project item-add' "$D/calls/gh" || fail "an issue was added with several boards linked"
}

test_lower_case_nodes_are_read() {
  need_po
  project
  jq -n --argjson b "$OPEN_BOARD" '{projectsV2: {nodes: [$b]}}' > "$D/board.json"
  po_file --file
  filed_with_reason null
  [ "$(cut -d' ' -f1,2 "$D/board-items" | sort -u)" = 'acme 7' ] || fail "nodes were not read: $(cat "$D/board-items")"
}

test_user_board_takes_its_login() {
  need_po
  project
  board '[{"id":"PVT_me","title":"Mine","number":2,"resourcePath":"/users/me/projects/2","closed":false,"url":"https://github.com/users/me/projects/2"}]'
  po_file --file
  filed_with_reason null
  [ "$(cut -d' ' -f1,2 "$D/board-items" | sort -u)" = 'me 2' ] || fail "the user's board was not used: $(cat "$D/board-items")"
}
