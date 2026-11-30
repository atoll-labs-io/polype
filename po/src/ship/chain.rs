//! `po ship <id>`: the whole ship of a reviewed story in one call (ADR-0147). It runs the sub-steps
//! as children of this very binary — `file` as the landing proof, `forge`, `land`, `push`,
//! `file --file`, `clean` — reads the one object each prints, and stops where a sub-step stops, with
//! that sub-step's reply. It writes nothing itself: every write belongs to a child.

use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

use serde::Serialize;
use serde_json::Value;

use super::{file, land, push};
use crate::output;
use crate::project::Project;

const USAGE: &str = "usage: po ship <id> [--body-file <file>] [--routes yes|no] [--hold <line>]... [--fixed <line>]...";

/// `file --file` refusals after which the cleanup still runs: the findings stay `pending`.
const FILING_UNAVAILABLE: [&str; 3] = ["tracker-unavailable", "listing-failed", "too-many-open"];

struct Request {
    id: String,
    body: Option<PathBuf>,
    routes: Option<&'static str>,
    hold: Vec<usize>,
    fixed: Vec<usize>,
}

#[derive(Serialize)]
struct Step {
    step: &'static str,
    args: Vec<String>,
    exit: i32,
    reply: Value,
}

#[derive(Serialize)]
struct Stop {
    step: &'static str,
    exit: i32,
    error: Option<String>,
    state: Option<String>,
    message: Option<String>,
}

#[derive(Serialize)]
struct Reply {
    id: String,
    state: &'static str,
    steps: Vec<Step>,
    stop: Option<Stop>,
}

enum End {
    Shipped,
    Waiting,
    Stopped,
}

struct Chain {
    exe: PathBuf,
    steps: Vec<Step>,
    stop: Option<Stop>,
}

fn usage(message: impl Into<String>) -> i32 {
    output::error(output::UNREADABLE, "usage", message)
}

fn line_number(value: Option<&String>) -> Option<usize> {
    let value = value?;
    if value.is_empty() || !value.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    value.parse().ok().filter(|n| *n > 0)
}

fn parse(args: &[String]) -> Result<Request, i32> {
    let mut request = Request { id: String::new(), body: None, routes: None, hold: Vec::new(), fixed: Vec::new() };
    let mut id = None;
    let mut rest = args.iter();
    while let Some(arg) = rest.next() {
        match arg.as_str() {
            "--body-file" => match rest.next() {
                Some(value) if request.body.is_none() && !value.is_empty() => {
                    let body = std::fs::canonicalize(value)
                        .ok()
                        .filter(|path| std::fs::metadata(path).is_ok_and(|meta| meta.is_file() && meta.len() > 0))
                        .ok_or_else(|| usage(format!("--body-file must name an existing, non-empty file; {USAGE}")))?;
                    request.body = Some(body);
                }
                _ => return Err(usage(format!("--body-file takes a file, once; {USAGE}"))),
            },
            "--routes" => match rest.next().map(String::as_str) {
                Some("yes") if request.routes.is_none() => request.routes = Some("yes"),
                Some("no") if request.routes.is_none() => request.routes = Some("no"),
                _ => return Err(usage(format!("--routes takes yes or no, once; {USAGE}"))),
            },
            option @ ("--hold" | "--fixed") => {
                let Some(n) = line_number(rest.next()) else {
                    return Err(usage(format!("{option} takes a line number of the review; {USAGE}")));
                };
                if request.hold.contains(&n) || request.fixed.contains(&n) {
                    return Err(usage(format!("line {n} is given twice; {USAGE}")));
                }
                if option == "--hold" {
                    request.hold.push(n);
                } else {
                    request.fixed.push(n);
                }
            }
            other if other.starts_with('-') => {
                return Err(output::error(
                    output::UNREADABLE,
                    "unknown-option",
                    format!("po ship <id> takes no option {other}; {USAGE}"),
                ))
            }
            other if id.is_none() && land::is_id(other) => id = Some(other.to_string()),
            other if id.is_none() => return Err(usage(format!("{other} is not a story id (s<number>-<slug>); {USAGE}"))),
            other => return Err(usage(format!("unexpected argument {other}; {USAGE}"))),
        }
    }
    request.id = id.ok_or_else(|| usage(USAGE))?;
    Ok(request)
}

/// Every `--hold` and `--fixed` line opens a finding of the review `ship land` will commit as it is.
fn check_lines(lane: &Path, request: &Request) -> Result<(), i32> {
    if request.hold.is_empty() && request.fixed.is_empty() {
        return Ok(());
    }
    let path = format!("docs/reviews/{}.md", request.id);
    let text = std::fs::read_to_string(lane.join(&path))
        .map_err(|_| output::error(output::UNREADABLE, "no-review", format!("{path} cannot be read in the worktree")))?;
    let parsed = file::parse_review(&request.id, &text)
        .map_err(|why| output::error(output::UNREADABLE, "no-review", format!("{path}: {why}")))?;
    let openers: HashSet<usize> = parsed.items.iter().map(|item| item.line).collect();
    match request.hold.iter().chain(&request.fixed).find(|n| !openers.contains(n)) {
        Some(n) => Err(output::error(
            output::UNREADABLE,
            "unknown-finding",
            format!("line {n} of {path} opens no finding of the last review: nothing is sent"),
        )),
        None => Ok(()),
    }
}

fn field(reply: &Value, key: &str) -> Option<String> {
    reply.get(key).and_then(Value::as_str).map(str::to_string)
}

impl Chain {
    /// `po ship <step> <args>` in `dir`. `None` once the call has stopped on a child that could not
    /// start or did not print exactly one JSON object.
    fn run(&mut self, dir: &Path, step: &'static str, args: Vec<String>) -> Option<(i32, Value)> {
        let ran = Command::new(&self.exe)
            .arg("ship")
            .arg(step)
            .args(&args)
            .current_dir(dir)
            .stdin(Stdio::null())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .output();
        let (exit, reply, message) = match ran {
            Err(err) => (output::UNREADABLE, None, format!("po ship {step} cannot start: {err}")),
            Ok(out) => {
                let exit = out.status.code().unwrap_or(-1);
                let reply = push::json(&String::from_utf8_lossy(&out.stdout)).filter(Value::is_object);
                (exit, reply, format!("po ship {step} exited {exit} without printing exactly one JSON object"))
            }
        };
        match reply {
            Some(reply) => {
                self.steps.push(Step { step, args, exit, reply: reply.clone() });
                Some((exit, reply))
            }
            None => {
                self.steps.push(Step { step, args, exit, reply: Value::Null });
                self.stop = Some(Stop {
                    step,
                    exit: output::UNREADABLE,
                    error: Some("step-unreadable".to_string()),
                    state: None,
                    message: Some(message),
                });
                None
            }
        }
    }

    /// The last child's reply becomes the stop.
    fn halt(&mut self, end: End) -> End {
        if self.stop.is_none() {
            if let Some(last) = self.steps.last() {
                self.stop = Some(Stop {
                    step: last.step,
                    exit: last.exit,
                    error: field(&last.reply, "error"),
                    state: field(&last.reply, "state"),
                    message: field(&last.reply, "message"),
                });
            }
        }
        end
    }
}

/// (e) and (f): the filing of the findings, then the cleanup from the root.
fn file_and_clean(chain: &mut Chain, request: &Request, lane: &Path, root: &Path) -> End {
    let mut args = vec![request.id.clone(), "--file".to_string()];
    for n in &request.hold {
        args.extend(["--hold".to_string(), n.to_string()]);
    }
    for n in &request.fixed {
        args.extend(["--fixed".to_string(), n.to_string()]);
    }
    let Some((exit, reply)) = chain.run(lane, "file", args) else { return End::Stopped };
    let unavailable = exit == output::REFUSED
        && field(&reply, "error").is_some_and(|error| FILING_UNAVAILABLE.contains(&error.as_str()));
    if exit != output::OK && !unavailable {
        return chain.halt(End::Stopped);
    }
    clean(chain, request, root)
}

fn clean(chain: &mut Chain, request: &Request, root: &Path) -> End {
    let Some((_, reply)) = chain.run(root, "clean", vec![request.id.clone()]) else { return End::Stopped };
    if field(&reply, "state").as_deref() == Some("cleaned") {
        End::Shipped
    } else {
        chain.halt(End::Stopped)
    }
}

/// `push` with the commit given; `None` when it answered `stale-landing`.
fn push_step(chain: &mut Chain, request: &Request, lane: &Path, sha: &str, body: &Path) -> Option<End> {
    let args = vec![
        request.id.clone(),
        "--sha".to_string(),
        sha.to_string(),
        "--body-file".to_string(),
        body.to_string_lossy().into_owned(),
    ];
    let Some((exit, reply)) = chain.run(lane, "push", args) else { return Some(End::Stopped) };
    if exit != output::OK {
        if field(&reply, "error").as_deref() == Some("stale-landing") {
            return None;
        }
        return Some(chain.halt(End::Stopped));
    }
    Some(match field(&reply, "state").as_deref() {
        Some("merged") => End::Shipped,
        Some("waiting-for-human") => chain.halt(End::Waiting),
        _ => chain.halt(End::Stopped),
    })
}

fn land_args(request: &Request, land: bool) -> Vec<String> {
    let mut args = vec![request.id.clone()];
    if land {
        args.push("--land".to_string());
    }
    if let Some(routes) = request.routes {
        args.extend(["--routes".to_string(), routes.to_string()]);
    }
    args
}

fn drive(chain: &mut Chain, request: &Request, mode: &str, lane: &Path, root: &Path) -> Result<End, i32> {
    let id = request.id.clone();
    if !lane.is_dir() {
        return Ok(clean(chain, request, root));
    }

    let Some((exit, reply)) = chain.run(lane, "file", vec![id.clone()]) else { return Ok(End::Stopped) };
    if exit == output::OK {
        return Ok(file_and_clean(chain, request, lane, root));
    }
    if exit != output::REFUSED || field(&reply, "error").as_deref() != Some("not-landed") {
        return Ok(chain.halt(End::Stopped));
    }

    let body = match (&request.body, mode) {
        (Some(body), _) => Some(body.clone()),
        (None, "pr") => {
            return Err(usage(format!(
                "{id} has not landed: under Merge mode: pr the pull request description is needed, pass --body-file; {USAGE}"
            )))
        }
        (None, _) => None,
    };
    let Some((exit, reply)) = chain.run(lane, "forge", Vec::new()) else { return Ok(End::Stopped) };
    if exit != output::OK {
        return Ok(chain.halt(End::Stopped));
    }
    let automatic = field(&reply, "effective").as_deref() == Some("automatic");

    if mode == "pr" {
        let body = body.unwrap_or_default();
        // A rerun resumes from the commit origin already holds, so the checks are not run again.
        if let Ok(Some(head)) = push::ls_remote(lane, &format!("refs/heads/story/{id}")) {
            if let Some(end) = push_step(chain, request, lane, &head, &body) {
                return Ok(match end {
                    End::Shipped => file_and_clean(chain, request, lane, root),
                    other => other,
                });
            }
        }
        let Some((exit, reply)) = chain.run(lane, "land", land_args(request, false)) else { return Ok(End::Stopped) };
        if exit != output::OK {
            return Ok(chain.halt(End::Stopped));
        }
        if reply.get("already_landed").and_then(Value::as_bool) == Some(true) {
            return Ok(file_and_clean(chain, request, lane, root));
        }
        let sha = field(&reply, "sha").unwrap_or_default();
        return Ok(match push_step(chain, request, lane, &sha, &body) {
            Some(End::Shipped) => file_and_clean(chain, request, lane, root),
            Some(other) => other,
            None => chain.halt(End::Stopped),
        });
    }

    let Some((exit, reply)) = chain.run(lane, "land", land_args(request, automatic)) else { return Ok(End::Stopped) };
    if exit != output::OK {
        return Ok(chain.halt(End::Stopped));
    }
    let landed = |key: &str| reply.get(key).and_then(Value::as_bool) == Some(true);
    if landed("landed") || landed("already_landed") {
        return Ok(file_and_clean(chain, request, lane, root));
    }
    Ok(chain.halt(End::Waiting))
}

fn run(args: &[String]) -> Result<i32, i32> {
    let request = parse(args)?;
    let Some(project) = std::env::current_dir().ok().as_deref().and_then(Project::find) else {
        return Err(output::error(
            output::UNREADABLE,
            "not-a-project",
            "not inside a Polype project: no AGENTS.local.md nor .polype/version at the repository root",
        ));
    };
    let mode = land::setting(&project, "Merge mode", &["pr", "local"])?;
    let worktree_root = land::setting(&project, "Worktree root", &[])?;
    let root = project.root.clone();
    let lane = root.join(&worktree_root).join(&request.id);
    if lane.is_dir() {
        check_lines(&lane, &request)?;
    }
    let exe = std::env::current_exe()
        .map_err(|err| output::error(output::UNREADABLE, "step-unreadable", format!("po cannot find its own binary: {err}")))?;

    let mut chain = Chain { exe, steps: Vec::new(), stop: None };
    let end = drive(&mut chain, &request, &mode, &lane, &root)?;
    let (state, code) = match end {
        End::Shipped => {
            chain.stop = None;
            ("shipped", output::OK)
        }
        End::Waiting => ("waiting-for-human", output::OK),
        End::Stopped => {
            let exit = chain.stop.as_ref().map_or(output::REFUSED, |stop| stop.exit);
            ("stopped", if exit != 0 { exit } else { output::REFUSED })
        }
    };
    Ok(output::reply(Reply { id: request.id, state, steps: chain.steps, stop: chain.stop }, code))
}

pub fn main(args: &[String]) -> i32 {
    match run(args) {
        Ok(code) | Err(code) => code,
    }
}
