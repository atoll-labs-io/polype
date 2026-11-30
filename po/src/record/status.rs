//! What `po record review` checks before writing a reviewer's own answer (ADR-0146): its three
//! status lines carry a value, and no change is left outside `docs/` of the story worktree.

use std::path::Path;

use crate::project;

const LABELS: [&str; 3] = ["Review status:", "Fix loop:", "Reviewed tree:"];

fn valid(label: &str, value: &str) -> bool {
    match label {
        "Review status:" => value == "complete" || value == "blocked",
        "Fix loop:" => !value.is_empty() && value.bytes().all(|b| b.is_ascii_digit()),
        _ => {
            (value.len() == 40 || value.len() == 64)
                && value.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
        }
    }
}

/// One line per status line of the template that no line of the answer gives a value to.
pub fn missing(answer: &str) -> Vec<String> {
    LABELS
        .iter()
        .filter(|label| {
            !answer.lines().any(|line| {
                let line = line.strip_prefix("- ").unwrap_or(line);
                line.strip_prefix(**label).is_some_and(|value| valid(label, value.trim()))
            })
        })
        .map(|label| match *label {
            "Review status:" => "Review status: lacks complete or blocked".to_string(),
            "Fix loop:" => "Fix loop: lacks a number (0 for the first review)".to_string(),
            _ => "Reviewed tree: lacks the tree's 40 or 64 lowercase hex".to_string(),
        })
        .collect()
}

/// The paths outside `docs/` that differ from the worktree's commit, modified or untracked; `None`
/// when git cannot say. `-z` keeps paths unquoted and gives both sides of a rename.
pub fn left_behind(top: &Path) -> Option<Vec<String>> {
    let out = project::git(top, &["status", "--porcelain=v1", "-z", "--untracked-files=all"])?;
    let mut paths = Vec::new();
    let mut entries = out.split('\0').filter(|entry| !entry.is_empty());
    while let Some(entry) = entries.next() {
        let (xy, path) = (entry.get(..2)?, entry.get(3..)?);
        let mut found = vec![path.to_string()];
        if xy.contains('R') || xy.contains('C') {
            found.extend(entries.next().map(str::to_string));
        }
        paths.extend(found.into_iter().filter(|path| path != "docs" && !path.starts_with("docs/")));
    }
    Some(paths)
}
