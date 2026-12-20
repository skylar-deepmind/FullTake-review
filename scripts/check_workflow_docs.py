"""Check new workflow details, affected links and probe paths. Python 3.9+."""
import argparse
from collections import defaultdict
from datetime import date
from graphlib import CycleError, TopologicalSorter
import os
from pathlib import Path
import posixpath
import re
import subprocess
import sys
from urllib.parse import unquote

# Only exact, pre-existing files verified before adoption. No directory exclusions.
LEGACY_DETAILS = set()
DOCS = "docs/"
PROGRESS = "docs/progress.md"
DETAIL = re.compile(r"(\d{4}-\d{2}-\d{2})-([A-Z]+-\d{3,})-[a-z0-9]+(?:-[a-z0-9]+)*\.md$")
FIELDS = "id title type status created updated owner related".split()
CATEGORIES = {"T": "progress", "PLAN": "plan", "D": "decisions", "REQ": "requirements",
              "DES": "design", "ADR": "architecture", "ARCH": "architecture", "RES": "research",
              "EXP": "prototypes", "EVD": "evidence"}
PROBE = "docs/prototypes/"
RESERVED = {".agent-prototypes", "agent-prototypes", ".probe-workspace", ".prototype-code"}


# Match workflow placeholders while leaving unrelated template examples alone.
UNFILLED = re.compile(
    r"\{\{(?:record_number|task_number|title|created_date|updated_date|owner|"
    r"users_scenario_outcome_and_links|evidence_constraints_and_costs|"
    r"alternatives_and_reasons_for_rejection|observable_review_triggers|"
    r"[^{}\n]*[\u4e00-\u9fff][^{}\n]*)\}\}"
)


def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args])


def names(root, *args):
    return {os.fsdecode(n) for n in git(root, *args).split(b"\0") if n}


def metadata(text):
    if not text.startswith("---\n"):
        return {}
    raw, sep, _ = text[4:].partition("\n---\n")
    if not sep:
        return {}
    return {k: v.strip().strip("'\"") for k, v in
            re.findall(r"^([a-z_]+):[ \t]*([^\n]*)$", raw, re.M)}


def missing_adr(text):
    sections = re.split(r"^##[ \t]+([^\n]+)\n", text, flags=re.M)
    filled = {title.strip().lower() for title, body in zip(sections[1::2], sections[2::2])
              if re.sub(r"<!--.*?-->", "", body, flags=re.S).strip()}
    return [s for s in ("Why", "Reject", "Revisit When") if s.lower() not in filled]


PLAN_COLUMNS = (
    "Task", "Priority", "Depends on", "Files or contracts", "Change",
    "Done when", "Check", "Parallel safety and owner", "Rollback impact",
)


def markdown_links(name, text):
    prose = re.sub(r"(?ms)^(```|~~~).*?^\1[^\n]*$", "", text)
    prose = re.sub(r"`[^`\n]*`", "", prose)
    for target in re.findall(r"\]\(([^)\n]+)\)", prose):
        dest = unquote(target.split("#")[0].strip("<>"))
        if not dest or dest.startswith("/") or re.match(r"^[a-z]+:", dest):
            continue
        yield posixpath.normpath(posixpath.join(posixpath.dirname(name), dest))


def substantive(value):
    clean = value.strip().strip("-* .").lower()
    return bool(clean and not re.fullmatch(
        r"(?:todo|tbd|none|null|n/a|pending|unknown|not run|not tested|unverified|skipped|\.{3}|<.*?>|\{\{.*?\}\})", clean))


def sections(text):
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"(?ms)^(```|~~~).*?^\1[^\n]*$", "", text)
    parts = re.split(r"^##[ \t]+([^\n]+)\n", text, flags=re.M)
    return {k.strip().lower(): v.strip() for k, v in zip(parts[1::2], parts[2::2])}


def completed_task(text, fields):
    body = sections(text)
    work = body.get("dated work and verification", "")
    issues = []
    entries = re.findall(r"(?m)^- (\d{4}-\d\d-\d\d)[ \t]+(.+)$", work)
    try:
        if not entries or not substantive(entries[-1][1]):
            raise ValueError
        date.fromisoformat(entries[-1][0])
    except ValueError:
        issues.append("Completed task needs a dated work entry")
    latest = re.split(r"(?m)^- \d{4}-\d\d-\d\d[ \t]+", work)[-1]
    for label in ("Check", "Result"):
        values = re.findall(rf"(?im)^[ \t]*(?:- )?{label}:[ \t]*(.+)$", latest)
        if not values or not all(substantive(v) for v in values):
            issues.append(f"Completed task needs {label} in the latest entry")
        # An earlier failed reproduction may be retained alongside a passing retest.
        if label == "Result":
            for value in values:
                final = re.sub(r"(?i)^failed before (?:the )?fix[,.: ]+(?=passed\b)", "", value.strip())
                if re.search(r"(?i)^(?:fail(?:ed|ure)?|blocked|not (?:run|tested|verified)|pending|unverified|skipped)\b"
                             r"|\b[1-9]\d*\s+(?:failed|failures?|errors?)\b|\b(?:failed|failures?|errors?):\s*[1-9]", final):
                    issues.append("Unresolved result cannot close a task")
                if re.fullmatch(r"(?i)(?:pass(?:ed)?|ok|success)[.! ]*", final):
                    issues.append("Provide the observed outcome, not only a pass label")

    if fields.get("child_plan", "none") != "none":
        accepted = re.search(r"(?im)^[ \t]*(?:- )?Parent acceptance:[ \t]*(.+)$", latest)
        if not accepted or not substantive(accepted[1]) or not re.match(r"(?i)^passed\b.+", accepted[1]):
            issues.append("Promoted task needs explicit parent acceptance and evidence")
    return issues


def decision_problems(name, text, f, docs, known):
    body = sections(text)
    issues = []
    source = f.get("source_id", "")
    if source == "unavailable":
        if not substantive(body.get("source gap", "")):
            issues.append("Explain the unavailable source under Source gap")
    elif not re.fullmatch(r"(?:PROMPT-\d{4}-\d\d-\d\d-\d{3,}|[A-Z]+-\d{3,}|[a-f0-9]{7,64})", source):
        issues.append("Expected a sanitized source_id")
    elif re.fullmatch(r"[A-Z]+-\d{3,}", source) and (source not in known or source == f.get("id")):
        issues.append("Unknown source record")
    if source.startswith("PROMPT-") and re.fullmatch(r"PROMPT-\d{4}-\d\d-\d\d-\d{3,}", source):
        try:
            date.fromisoformat(source[7:17])
        except ValueError:
            issues.append("Invalid source date")
    title = "source and confirmation" if f.get("id","").startswith("ADR-") else "context and source"
    for key in (title, "why", "current decision and applicable conditions" if title.startswith("source") else "decision"):
        if not substantive(body.get(key, "")):
            issues.append(f"Missing decision section {key}")
    related = f.get("related", "[]")
    refs = [v.strip().strip("'\"") for v in related.strip("[]").split(",") if v.strip()]
    if f.get("task"):
        refs.append(f["task"])
    linked = {v for v in markdown_links(name, text) if v in docs and v != name}
    if not refs and not linked:
        issues.append("Link the related scope, task or evidence")
    if any(v not in known or v == f.get("id") for v in refs):
        issues.append("Unknown or self-referential related record")
    return issues


def assigned_ids(text):
    section = sections(text).get("assigned work", "")
    return set(re.findall(r"(?m)^[ \t]*\|[ \t]*(T-\d{3,})[ \t]*\|", section))


def plan_problems(name, text, fields, tasks, progress):
    """Only the opt-in plan schema uses this table. Existing task logs remain authoritative."""
    problems = []
    if not re.fullmatch(r"PLAN-\d{3,}", fields.get("id", "")):
        problems.append("Expected a distinct PLAN ID")
    if fields.get("plan_schema") == "1" and fields.get("task") not in tasks:
        problems.append("Unknown legacy owner task")
    elif fields.get("plan_schema") == "1":
        owner = re.escape(fields["task"])
        entry = re.search(rf"(?ms)^##[ \t]+{owner}(?=\s|$).*?(?=^##[ \t]|\Z)", progress)
        if not entry or name not in markdown_links(PROGRESS, entry[0]):
            problems.append(f"Missing plan link in {PROGRESS} under {fields['task']}")
    if PROGRESS not in markdown_links(name, text):
        problems.append(f"Missing link to {PROGRESS}")
    section = re.search(r"(?ms)^## Assigned work[ \t]*\n(.*?)(?=^## |\Z)", text)
    rows = [line.strip() for line in section[1].splitlines() if line.strip().startswith("|")] if section else []
    def cells(row):
        return tuple(cell.strip() for cell in row.removeprefix("|").removesuffix("|").split("|"))

    if len(rows) < 2 or cells(rows[0]) != PLAN_COLUMNS or len(cells(rows[1])) != len(PLAN_COLUMNS) or not all(
        re.fullmatch(r":?-{3,}:?", c) for c in cells(rows[1])
    ):
        return problems + ["Invalid Assigned work table or header"]
    graph = {}
    for line in rows[2:]:
        row = cells(line)
        if len(row) != len(PLAN_COLUMNS) or not all(row):
            problems.append("Empty task cells or wrong column count")
            continue
        task = row[0]
        if task not in tasks:
            problems.append(f"Unknown task {task}")
        if task in graph:
            problems.append(f"Duplicate assigned task {task}")
        graph[task] = [] if row[2] == "-" else [v.strip() for v in row[2].split(",")]
    if fields.get("plan_schema") == "2":
        links = set(markdown_links(name, text))
        for task in graph:
            if task not in tasks:
                continue
            path, log, meta = tasks[task]
            if path not in links or name not in markdown_links(path, log) or meta.get("plan") != fields.get("id"):
                problems.append(f"{task} needs reciprocal plan links and matching plan ID")
        for task, (_, _, meta) in tasks.items():
            if meta.get("plan") == fields.get("id") and task not in graph:
                problems.append(f"{task} missing from Assigned work")
    for task, deps in graph.items():
        for dep in deps:
            if dep not in graph:
                problems.append(f"{task} missing local dependency {dep}. Record external dependencies separately")
    try:
        tuple(TopologicalSorter(graph).static_order())
    except CycleError as error:
        problems.append("Dependency cycle " + " -> ".join(error.args[1]))
    return problems


def check_docs(root, changed, added, staged=False):
    problems = []
    reserved = {name for name in changed if set(Path(name).parts) & RESERVED}
    tracked = names(root, "ls-files", "--cached", "-z") if reserved and staged else set()
    for name in reserved:
        if (name in tracked if staged else (root / name).exists()):
            problems.append(f"{name} probe workspace inside repository")
    # Any Markdown deletion can break a guide outside the documentation tree.
    if not any(n.startswith(DOCS) or n.endswith(".md") for n in changed):
        return problems
    paths = names(root, "ls-files", "-z", "--cached", *(["--others", "--exclude-standard"] if not staged else []))
    if not staged:
        paths = {n for n in paths if (root / n).exists() or (root / n).is_symlink()}
    symlinks = set()
    if staged:
        symlinks = {os.fsdecode(row.partition(b"\t")[2]) for row in
                    git(root, "ls-files", "-s", "-z", "--", DOCS, ":(glob)**/AGENTS.md").split(b"\0") if row.startswith(b"120000 ")}
    ids = defaultdict(list)
    docs = {}
    for name in sorted(paths):
        if not name.startswith(DOCS) and Path(name).name != "AGENTS.md":
            continue
        path = root / name
        if name in symlinks or (not staged and (path.is_symlink() or not path.resolve().is_relative_to(root))):
            if name in changed and name.startswith(PROBE):
                problems.append(f"{name} symlink in probe reports")
            continue
        if not name.endswith(".md"):
            if name in changed and name.startswith(PROBE):
                problems.append(f"{name} only Markdown findings allowed")
            continue
        if not staged and not path.is_file():
            continue
        text = (git(root, "show", ":" + name) if staged else path.read_bytes()).decode("utf-8-sig", "replace").replace("\r\n", "\n")
        fields = {} if path.name == "AGENTS.md" else metadata(text)
        docs[name] = (text, fields)
        if fields.get("id"):
            ids[fields["id"]].append(name)
    for key, files in ids.items():
        if len(files) > 1 and (set(files) & changed):
            problems.append(f"Duplicate record ID {key} " + ", ".join(files))
    progress = docs.get(PROGRESS, ("", {}))[0]
    tasks = re.findall(r"^##[ \t]+(T-\d{3,})(?=\s|$)", progress, re.M)
    if PROGRESS in changed and len(tasks) != len(set(tasks)):
        problems.append(f"{PROGRESS} duplicate task IDs")
    active = {f["id"]: (n, t, f) for n, (t, f) in docs.items()
              if n.startswith("docs/progress/") and f.get("type") == "task" and f.get("id") and n not in LEGACY_DETAILS}
    plans = {f["id"]: (n, t, f) for n, (t, f) in docs.items()
             if f.get("plan_schema") == "2" and f.get("id") and n not in LEGACY_DETAILS}
    legacy = {f["id"]: (n, t, f) for n, (t, f) in docs.items()
              if f.get("plan_schema") == "1" and f.get("type") == "implementation-plan"
              and re.fullmatch(r"PLAN-\d{3,}", f.get("id", ""))}
    affected = any(n.startswith(("docs/plan/", "docs/plans/", "docs/progress/")) or n == PROGRESS for n in changed)
    if affected:
        index_links = set(markdown_links(PROGRESS, progress))
        parents = {}
        for key, (path, body, f) in active.items():
            if path not in index_links:
                problems.append(f"{key} missing link in {PROGRESS}")
            plan = f.get("plan")
            child = f.get("child_plan", "none")
            if plan != "none" and len(ids.get(plan, ())) > 1:
                problems.append(f"{key} ambiguous plan {plan}")
            elif plan in legacy:
                lp, original, lf = legacy[plan]
                if lp not in markdown_links(path, body) or (
                        key != lf.get("task") and key not in assigned_ids(original)):
                    problems.append(f"{key} needs a verified legacy plan link and assignment")
            elif plan != "none" and plan not in plans:
                problems.append(f"{key} missing plan {plan}")
            if child != "none" and (child not in plans or plans[child][2].get("parent_task") != key):
                problems.append(f"{key} invalid child plan {child}")
            elif child != "none" and f.get("status") == "Completed":
                if plans[child][2].get("status", "").lower() != "completed":
                    problems.append(f"{key} cannot close before {child}")
                elif plans[child][0] in changed and path not in changed:
                    problems.extend(f"{path} {issue}" for issue in completed_task(body, f))
        for key, (path, body, f) in plans.items():
            if f.get("status", "").lower() == "completed":
                if f.get("parent_task", "none") != "none" and not assigned_ids(body):
                    problems.append(f"{key} completed child plan needs actual assignments")
                for task in assigned_ids(body):
                    if task in active and active[task][2].get("status") != "Completed":
                        problems.append(f"{key} cannot close before {task}")
            problems.extend(f"{path} {issue}" for issue in plan_problems(path, body, f, active, progress))
            parent, task = f.get("parent_plan", "none"), f.get("parent_task", "none")
            if parent == task == "none":
                continue
            parents[key] = [parent]
            if parent == "none" and task in active:
                tp, log, meta = active[task]
                if (meta.get("plan") != "none" or meta.get("child_plan") != key or
                        path not in markdown_links(tp, log) or tp not in markdown_links(path, body)):
                    problems.append(f"{key} inconsistent standalone promotion")
                continue
            if parent in legacy and task in active:
                tp, log, meta = active[task]
                if (meta.get("plan") != parent or meta.get("child_plan") != key or
                        path not in markdown_links(tp, log) or
                        not {tp, legacy[parent][0]}.issubset(markdown_links(path, body))):
                    problems.append(f"{key} inconsistent legacy promotion")
                continue
            if parent not in plans or task not in active:
                problems.append(f"{key} missing parent plan or task")
                continue
            tp, log, meta = active[task]
            pp, parent_body, _ = plans[parent]
            if (meta.get("plan") != parent or meta.get("child_plan") != key or
                    path not in markdown_links(tp, log) or path not in markdown_links(pp, parent_body)
                    or not {tp, pp}.issubset(markdown_links(path, body))):
                problems.append(f"{key} inconsistent promotion links")
        try:
            tuple(TopologicalSorter(parents).static_order())
        except CycleError:
            problems.append("Circular plan promotion")
    for name, (text, fields) in docs.items():
        path = Path(name)
        new = name in added and name not in LEGACY_DETAILS and len(path.parts) >= 3 and path.name not in ("AGENTS.md", "README.md")
        managed = name in changed and name not in LEGACY_DETAILS and (
            fields.get("plan_schema") == "2" or
            (len(path.parts) >= 3 and path.parts[1] in ("plan", "progress")
             and path.name not in ("AGENTS.md", "README.md")))
        standard = fields.get("id", "").partition("-")[0]
        filename = DETAIL.fullmatch(path.name)
        if (name in changed and name not in LEGACY_DETAILS and standard in CATEGORIES
                and path.parent.as_posix() == DOCS + CATEGORIES[standard]
                and filename and filename[2] == fields.get("id")):
            managed = True
        if name in changed and name not in LEGACY_DETAILS and filename and filename[2].startswith(("D-", "ADR-")):
            managed = True
        if new or managed:
            raw = text[4:].partition("\n---\n")[0] if text.startswith("---\n") else ""
            keys = re.findall(r"^([a-z_]+):", raw, re.M)
            if len(keys) != len(set(keys)):
                problems.append(f"{name} duplicate front matter keys")
            match = DETAIL.fullmatch(path.name)
            if not match:
                problems.append(f"{name} use YYYY-MM-DD-ID-english-slug.md")
            missing = [k for k in FIELDS if not fields.get(k)]
            if missing:
                problems.append(f"{name} missing fields " + ", ".join(missing))
            if UNFILLED.search(text):
                problems.append(f"{name} unfilled template variable")
            # Match the record ID, independent of its originating task.
            record = fields.get("id", "")
            if match and (match[1] != fields.get("created") or match[2] != record):
                problems.append(f"{name} filename disagrees with created or id")
            category = CATEGORIES.get(record.partition("-")[0])
            expected = CATEGORIES.values()
            if (len(path.parts) >= 3 and path.parts[1] in expected and not category):
                problems.append(f"{name} unknown record prefix")
            if category and (len(path.parts) != 3 or path.parts[1] != category):
                problems.append(f"{name} expected docs/{category}/")
            if (name.startswith("docs/progress/") or fields.get("type") == "task") and (
                    category != "progress" or fields.get("type") != "task" or not fields.get("plan")):
                problems.append(f"{name} expected task ID, type and plan")
            if (name.startswith("docs/plan/") or fields.get("type") == "implementation-plan") and (
                    category != "plan" or fields.get("type") != "implementation-plan" or fields.get("plan_schema") != "2"):
                problems.append(f"{name} expected PLAN ID and schema 2")
            if category == "progress" and fields.get("status") not in {
                    "Pending", "In progress", "Awaiting input", "Blocked", "Paused",
                    "Pending closeout", "Completed", "Cancelled"}:
                problems.append(f"{name} invalid task status")
            if category == "progress" and fields.get("status") == "Completed":
                problems.extend(f"{name} {issue}" for issue in completed_task(text, fields))
            if record.startswith(("D-", "ADR-")):
                problems.extend(f"{name} {issue}" for issue in decision_problems(
                    name, text, fields, docs, set(ids) | set(tasks)))
            if (fields.get("plan_schema") == "2" and name in changed
                    and fields.get("status", "").lower() not in {
                        "proposed", "pending", "in progress", "awaiting input", "blocked", "paused",
                        "pending closeout", "completed", "cancelled"}):
                problems.append(f"{name} invalid plan status")
            if fields.get("task") and fields["task"] not in active and fields["task"] not in tasks:
                problems.append(f"{name} unknown task reference")

            try:
                if date.fromisoformat(fields.get("updated", "")) < date.fromisoformat(fields.get("created", "")):
                    raise ValueError
            except ValueError:
                problems.append(f"{name} invalid date or chronological order")
        # Older records and project-native plan formats have no plan_schema.
        if (fields.get("plan_schema") == "1" and fields.get("type") == "implementation-plan"
                and name not in LEGACY_DETAILS and name in changed):
            problems.extend(f"{name} {issue}" for issue in plan_problems(name, text, fields, set(tasks) | set(active), progress))
        if name in changed:
            if name.startswith(PROBE) and re.search(r"(?m)^\s*(?:```|~~~)", text):
                problems.append(f"{name} remove code blocks from probe findings")
            if (new or (name not in LEGACY_DETAILS and DETAIL.fullmatch(path.name) and fields.get("created"))) and (
                    fields.get("type") == "architecture-decision" or fields.get("id", "").startswith("ADR-")):
                missing = missing_adr(text)
                if missing:
                    problems.append(f"{name} missing ADR sections " + ", ".join(missing))
        for ref in markdown_links(name, text):
            # FullTake keeps local test artifacts outside the tracked checkout.
            if ref.startswith("DerivedData/Verification/") and ref not in changed:
                continue
            if ref.endswith(".md") and ref not in paths and (name in changed or ref in changed):
                problems.append(f"{name} broken link to {ref}")
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged", required=True, action="store_true")
    parser.parse_args()
    root = Path(os.fsdecode(git(".", "rev-parse", "--show-toplevel")).rstrip("\n")).resolve()
    diff = ("diff", "--cached", "--name-only", "--no-renames", "-z")
    changed = names(root, *diff)
    added = names(root, *diff, "--diff-filter=A")
    problems = check_docs(root, changed, added, staged=True)
    if problems:
        print("\n".join(problems))
        raise SystemExit(1)
    checker = Path(__file__).resolve().with_name("check_task_ids.py")
    result = subprocess.run([sys.executable, "-B", str(checker), "--staged"], cwd=root)
    if result.returncode:
        raise SystemExit(result.returncode)


if __name__ == "__main__":
    main()
