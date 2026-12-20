"""Reserve task numbers in a shared Git directory and check committed or staged identities."""
import argparse
from collections import defaultdict
from contextlib import closing
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
import uuid

MAP = "docs/task-identities.json"
PROGRESS = "docs/progress.md"
GUIDE = "docs/AGENTS.md"
LOG = re.compile(r"docs/progress/[^/]+\.md$")
KEY = re.compile(r"T-([0-9]{3,})$")
SCHEMA = """CREATE TABLE IF NOT EXISTS reservations (
    number INTEGER PRIMARY KEY, task_uuid TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL, branch TEXT NOT NULL, created TEXT DEFAULT CURRENT_TIMESTAMP)"""


def git(*args, **options):
    return subprocess.check_output(["git", *args], text=True, **options)


def number(key):
    match = KEY.fullmatch(key)
    if not match or int(match[1]) < 1 or key != f"T-{int(match[1]):03}":
        raise ValueError(f"Invalid task ID {key}")
    return int(match[1])


def valid_uuid(value):
    try:
        return isinstance(value, str) and str(uuid.UUID(value)) == value and uuid.UUID(value).int != 0
    except ValueError:
        return False


def unique_fields(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Duplicate identity field {key}")
        result[key] = value
    return result


def legacy_map(text):
    data = json.loads(text, object_pairs_hook=unique_fields)
    if not isinstance(data, dict):
        raise ValueError(f"Invalid {MAP}")
    for key, value in data.items():
        number(key)
        if not isinstance(value, dict) or not valid_uuid(value.get("task_uuid")) or not value.get("title"):
            raise ValueError(f"{MAP}: invalid entry for {key}")
    return data


def records(ref):
    """Read only Git objects. An empty ref selects the caller's actual index."""
    tree = ref + ":" if ref else ":"
    paths = (git("ls-tree", "-r", "--name-only", ref, "--", "docs") if ref else
             git("ls-files", "--cached", "--", "docs")).splitlines()
    tasks = {}
    if PROGRESS in paths:
        for key, title in re.findall(r"^##[ \t]+(T-\d{3,})[ \t]+(.+)$", git("show", tree + PROGRESS), re.M):
            if key in tasks:
                raise ValueError(f"{ref or 'index'}: duplicate heading {key}")
            tasks[key] = (title.strip(), None, False)
    seen = set()
    for path in filter(LOG.fullmatch, paths):
        text = git("show", tree + path).lstrip("\ufeff")
        if not text.startswith("---\n"):
            continue
        raw = text.split("\n---\n", 1)[0]
        fields = unique_fields((k, v.strip().strip("'\"")) for k, v in
                               re.findall(r"^(id|title|type|task_uuid):[ \t]*(.*)$", raw, re.M))
        if fields.get("type") == "task":
            key = fields.get("id")
            if not key or not fields.get("title"):
                raise ValueError(f"{ref or 'index'}: missing ID or title in {path}")
            if key in seen:
                raise ValueError(f"{ref or 'index'}: duplicate task log {key}")
            seen.add(key)
            tasks[key] = (fields["title"], fields.get("task_uuid"), True)
    old = legacy_map(git("show", tree + MAP)) if MAP in paths else {}
    guide = git("show", tree + GUIDE) if GUIDE in paths else ""
    version = re.search(r'(?m)^workflow_version: [\x22\x27]?(\d+)\.(\d+)', guide)
    strict = bool(version and tuple(map(int, version.groups())) >= (1, 4))
    return tasks, old, strict


def database():
    directory = Path(git("rev-parse", "--git-common-dir").rstrip("\n")).resolve(strict=True)
    path = directory / "task-reservations.sqlite3"
    if path.is_symlink():
        raise ValueError("Refusing a symlinked reservation database")
    return path


def rows(db):
    return {f"T-{n:03}": {"task_uuid": uid, "title": title, "branch": branch, "created": created}
            for n, uid, title, branch, created in db.execute(
                "SELECT number, task_uuid, title, branch, created FROM reservations ORDER BY number")}


def reservations(path):
    if not path.exists():
        return {}
    with closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True, timeout=30)) as db:
        return rows(db)


def pending_numbers():
    """Include local files and indexes only when allocating, never during a commit."""
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    for item in git("worktree", "list", "--porcelain", "-z").split("\0"):
        if not item.startswith("worktree "):
            continue
        root = Path(item[9:])
        if not root.is_dir():
            raise ValueError("Unavailable linked worktree. Review its reservations first.")
        def local(*args):
            return git("-C", str(root), *args, env=env)
        tracked = set(local("ls-files", "--cached", "-z", "--", "docs").split("\0"))
        pending = set(local("ls-files", "--others", "--exclude-standard", "-z", "--", "docs").split("\0"))
        for name in tracked | pending:
            if not (name == PROGRESS or name.startswith(("docs/progress/", "docs/tasks/", "docs/plan/", "docs/plans/"))):
                continue
            if not name.endswith(".md"):
                continue
            path = root / name
            if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
                raise ValueError(f"Check symlinked task record {name}")
            yield from map(int, re.findall(r"\bT-(\d{3,})\b", path.name))
            pattern = r"(?m)^(?:##[ \t]+|(?:id|task):[ \t]*['\x22]?|\|[ \t]*)(?:T-)(\d{3,})\b"
            if name in tracked:
                yield from map(int, re.findall(pattern, local("show", ":" + name)))
            if path.is_file():
                yield from map(int, re.findall(pattern, path.read_text(encoding="utf-8-sig")))


def inventory(staged=False, db=None):
    refs = git("for-each-ref", "--format=%(refname)", "refs/heads").splitlines()
    current = "refs/heads/" + git("branch", "--show-current").strip()
    snapshots = {ref: records(ref) for ref in refs}
    if current not in snapshots and not subprocess.run(
            ["git", "rev-parse", "--verify", "--quiet", "HEAD"], stdout=subprocess.DEVNULL).returncode:
        snapshots[current] = records("HEAD")
    previous, baseline, strict = snapshots.get(current, ({}, {}, False))
    known = {key for tasks, _, _ in snapshots.values() for key in tasks}
    if staged:
        snapshots.pop(current, None)
        snapshots[""] = records("")
    labels = defaultdict(lambda: defaultdict(list))
    ids, reverse, legacy, errors = {}, {}, {}, []

    def bind(key, value, owner):
        number(key)
        if not valid_uuid(value):
            errors.append(f"{key}: invalid task_uuid in {owner}")
        elif key in ids and ids[key] != value:
            errors.append(f"{key}: conflicting UUIDs ({ids[key]} vs {value} in {owner})")
        elif value in reverse and reverse[value] != key:
            errors.append(f"{key}: UUID already assigned to {reverse[value]} ({owner})")
        else:
            ids[key] = value
            reverse[value] = key

    for key, (_, value, _) in previous.items():
        if value is not None:
            bind(key, value, "HEAD")
    for ref, (_, aliases, _) in snapshots.items():
        for key, entry in aliases.items():
            bind(key, entry["task_uuid"], ref or "index")
            if key in legacy and legacy[key] != entry:
                errors.append(f"{key}: inconsistent legacy mapping")
            legacy[key] = entry
    if staged:
        index, aliases, upgraded = snapshots[""]
        if (strict and not upgraded) or (baseline and baseline != aliases):
            errors.append("Cannot discard the task identity contract or change its legacy map")
        if set(aliases) - known - set(baseline):
            errors.append("Legacy adoption cannot allocate new IDs")
        for key, (_, uid, _) in previous.items():
            if uid and (key not in index or index[key][1] != uid):
                errors.append(f"{key}: retain the original task_uuid and record")
    booked = rows(db) if db is not None else reservations(database())
    for key, entry in booked.items():
        bind(key, entry["task_uuid"], "reservation")
    authorized = set(ids)
    for ref, (tasks, _, _) in snapshots.items():
        owner = ref.removeprefix("refs/heads/") or "index"
        for key, (title, value, log) in tasks.items():
            number(key)
            labels[key][title].append(owner)
            if value is not None:
                bind(key, value, owner)
                if ref:
                    authorized.add(key)
    enforcing = any(s[2] for s in snapshots.values()) or bool(legacy)
    for ref, (tasks, _, upgraded) in snapshots.items():
        for key, (title, value, log) in tasks.items():
            owner = ref.removeprefix("refs/heads/") or "index"
            if value is None:
                inherited = key in legacy and legacy[key]["title"] == title
                if (upgraded and (log or not inherited)) or (key in ids and not inherited):
                    errors.append(f"{key}: missing task_uuid in {owner}")
                if not ref and enforcing and key not in previous:
                    errors.append(f"{key}: reserve a new task and record its task_uuid")
            elif not ref and key not in authorized:
                errors.append(f"{key}: unreserved task. Use --reserve before writing the log")
            if not ref and key in booked and key not in known and booked[key]["title"] != title:
                errors.append(f"{key}: initial title differs from its reservation")
    for key, titles in labels.items():
        if len(titles) > 1:
            errors.extend(f"{key} {title} ({', '.join(owners)})" for title, owners in sorted(titles.items()))
    if errors:
        raise ValueError("\n".join(errors))
    return labels, ids, legacy, booked, len(snapshots)


def reserve(title):
    if not title.strip() or "\n" in title or "\r" in title:
        raise ValueError("Supply one non-empty task title")
    path = database()
    with closing(sqlite3.connect(path, timeout=60)) as db, db:
        # SQLite serializes all claimants, including processes in different worktrees.
        db.execute(SCHEMA)
        db.execute("BEGIN IMMEDIATE")
        labels, ids, _, _, _ = inventory(db=db)
        highest = max([0, *map(number, labels), *map(number, ids), *pending_numbers()])
        uid = str(uuid.uuid4())
        key = f"T-{highest + 1:03}"
        branch = git("branch", "--show-current").strip() or "HEAD"
        db.execute("INSERT INTO reservations(number,task_uuid,title,branch) VALUES(?,?,?,?)",
                   (highest + 1, uid, title.strip(), branch))
    return {"id": key, "task_uuid": uid, "title": title.strip()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--staged", action="store_true", help="substitute the committing index")
    mode.add_argument("--reserve", metavar="TITLE", help="atomically claim a fresh ID and UUID")
    mode.add_argument("--lookup", metavar="ID", help="recover a task without consuming a number")
    mode.add_argument("--pending", action="store_true", help="list reservations absent from local tips")
    mode.add_argument("--adopt-legacy", action="store_true", help="write the reviewed legacy map once")
    args = parser.parse_args()
    if Path(git("rev-parse", "--show-toplevel").rstrip("\n")).resolve() != Path.cwd():
        parser.error("Run from the Git worktree root")
    if args.reserve is not None:
        print(json.dumps(reserve(args.reserve), ensure_ascii=False))
        return
    labels, ids, legacy, booked, count = inventory(args.staged)
    if args.lookup:
        key = args.lookup
        if key not in ids:
            raise ValueError(f"Unknown or unmapped task {key}")
        entry = booked.get(key) or legacy.get(key) or {"title": next(iter(labels[key]))}
        print(json.dumps(dict(entry, id=key, task_uuid=ids[key]), ensure_ascii=False))
    elif args.pending:
        print(json.dumps([dict(item, id=k) for k, item in booked.items() if k not in labels], ensure_ascii=False))
    elif args.adopt_legacy:
        if Path("docs").is_symlink() or Path(MAP).is_symlink():
            raise ValueError("Refusing a symlinked legacy map")
        path = Path(MAP)
        if path.exists():
            existing = legacy_map(path.read_text(encoding="utf-8"))
            if (any(existing.get(k) != v for k, v in legacy.items())
                    or set(labels) - set(ids) - set(existing)
                    or len({v["task_uuid"] for v in existing.values()}) != len(existing)
                    or any(k in ids and ids[k] != v["task_uuid"] for k, v in existing.items())
                    or any(k in labels and v["title"] not in labels[k] for k, v in existing.items())):
                raise ValueError("Existing legacy map requires review")
            print("Existing legacy map retained")
            return
        for key in sorted(labels, key=number):
            if key not in ids:
                legacy[key] = {"title": next(iter(labels[key])), "task_uuid": str(uuid.uuid4())}
        if legacy:
            with path.open("x", encoding="utf-8") as file:
                json.dump(legacy, file, ensure_ascii=False, indent=2)
                file.write("\n")
        print(f"{len(legacy)} legacy identities")
    else:
        print(f"{count} snapshots, {len(labels)} distinct IDs, 0 conflicting IDs")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, sqlite3.Error, subprocess.CalledProcessError) as error:
        print(f"Task ID check failed: {error}")
        sys.exit(1)
