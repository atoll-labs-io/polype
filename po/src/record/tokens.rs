//! `po record tokens <id> <stage> <count>`: the lead gives the total tokens the harness reported for
//! one subagent call, and `po` appends it as one row of `docs/tokens/<id>.md` in the story worktree.
//! The file stays uncommitted like the research and the plan: no git command runs here (ADR-0145).

use serde::Serialize;

use super::{refuse, worktree, write_atomic, USAGE};
use crate::output;

pub(crate) const STAGES: [&str; 5] = ["plan", "design", "execute", "qa", "review"];

#[derive(Serialize)]
struct Recorded {
    path: String,
    stage: String,
    tokens: u64,
}

fn usage(message: String) -> i32 {
    refuse(output::UNREADABLE, "usage", message, false)
}

pub fn main(args: &[String]) -> i32 {
    let [id, stage, count] = args else {
        return usage(USAGE.to_string());
    };
    if id.is_empty() || id.contains('/') || id.starts_with('.') || id.starts_with('-') {
        return usage(format!("{id:?} is not a story id; {USAGE}"));
    }
    if !STAGES.contains(&stage.as_str()) {
        return usage(format!("{stage:?} is not a stage, one of {}; {USAGE}", STAGES.join(", ")));
    }
    let tokens = count
        .bytes()
        .all(|byte| byte.is_ascii_digit())
        .then(|| count.parse::<u64>().ok())
        .flatten()
        .filter(|&tokens| tokens > 0);
    let Some(tokens) = tokens else {
        return usage(format!("{count:?} is not a token count above 0; {USAGE}"));
    };
    let top = match worktree(id) {
        Ok(top) => top,
        Err(code) => return code,
    };
    let rel = format!("docs/tokens/{id}.md");
    let path = top.join(&rel);
    let existing = match std::fs::read_to_string(&path) {
        Ok(text) => text,
        Err(err) if err.kind() == std::io::ErrorKind::NotFound => format!(
            "# Tokens — {id}\n\n`po record tokens` appends one row per subagent call; never edited by hand.\n\n\
             | Stage | Tokens | Recorded |\n| --- | --- | --- |\n"
        ),
        Err(err) => {
            return refuse(output::UNREADABLE, "unwritable", format!("{rel} cannot be read: {err}"), false);
        }
    };
    let mut text = existing;
    if !text.is_empty() && !text.ends_with('\n') {
        text.push('\n');
    }
    text.push_str(&format!("| {stage} | {tokens} | {} |\n", crate::clock::local_now()));
    if let Err(err) = write_atomic(&path, &text) {
        return refuse(output::UNREADABLE, "unwritable", format!("{rel} cannot be written: {err}"), false);
    }
    output::reply(Recorded { path: rel, stage: stage.clone(), tokens }, output::OK)
}
