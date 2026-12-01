"""Check that changes made during a Codex turn have a FullTake task entry."""

from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys
import tempfile


PROGRESS = "docs/progress.md"
TASK_FILE = re.compile(r"docs/tasks/(T-[0-9]{3,})-[^/]+\.md")
TASK_HEADING = re.compile(r"##\s+(T-[0-9]{3,})(?:\s|$)")
STATE_DIRECTORY = Path("DerivedData/CodexTaskRecordChecks")


def git(directory, *arguments):
    return subprocess.check_output(["git", "-C", str(directory), *arguments])


def task_entry_hashes(relative, text, task):
    for raw_line in text.splitlines():
        line = " ".join(raw_line.split())
        if relative == PROGRESS and line.startswith("## "):
            heading = TASK_HEADING.match(line)
            task = heading.group(1) if heading else None
        elif task and line and not line.startswith(("#", "<!--")):
            yield hashlib.sha256(f"{relative}\0{task}\0{line}".encode()).hexdigest()


def file_hash(path, mode):
    if stat.S_ISLNK(mode):
        return "link:" + hashlib.sha256(os.fsencode(os.readlink(path))).hexdigest()
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return f"{mode & stat.S_IXUSR}:{digest.hexdigest()}"


def snapshot(root):
    files = {}
    entries = Counter()
    candidates = git(root, "ls-files", "--cached", "--others", "--exclude-standard", "-z")
    for name in set(candidates.split(b"\0")) - {b""}:
        relative = os.fsdecode(name)
        path = root / relative
        try:
            mode = path.lstat().st_mode
            if not path.parent.resolve().is_relative_to(root):
                continue
            task_file = TASK_FILE.fullmatch(relative)
            if relative == PROGRESS or task_file:
                if stat.S_ISREG(mode):
                    task = task_file.group(1) if task_file else None
                    entries.update(task_entry_hashes(relative, path.read_text(encoding="utf-8"), task))
            elif stat.S_ISREG(mode) or stat.S_ISLNK(mode):
                files[relative] = file_hash(path, mode)
        except FileNotFoundError:
            # Tracked files can be absent after deletion or a rename.
            continue
    return {"files": files, "entries": dict(entries)}


def save_snapshot(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False, encoding="utf-8") as stream:
        temporary = Path(stream.name)
        json.dump(value, stream)
    try:
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def check(event, root):
    key = hashlib.sha256(f'{event["session_id"]}\0{event["turn_id"]}'.encode()).hexdigest()
    state = root / STATE_DIRECTORY / f"{key}.json"
    if event["hook_event_name"] == "UserPromptSubmit":
        if not state.exists():
            save_snapshot(state, snapshot(root))
        return {}

    if event["hook_event_name"] != "Stop" or not state.is_file():
        return {}

    before = json.loads(state.read_text(encoding="utf-8"))
    after = snapshot(root)
    has_entry = any(count > before["entries"].get(line, 0) for line, count in after["entries"].items())
    if before["files"] == after["files"] or has_entry:
        state.unlink(missing_ok=True)
        return {}

    message = (
        "FullTake 检测到本轮有项目文件改动，任务记录还缺少本轮条目。"
        "请根据需求和 docs/progress.md 找到任务。同一任务的补充沿用原编号。"
        "在对应条目或 docs/tasks/ 的详情中补记实际改动和验证结果，再结束本轮。"
    )
    if event.get("stop_hook_active"):
        return {"systemMessage": message}
    return {"decision": "block", "reason": message}


def main():
    try:
        event = json.load(sys.stdin)
        root = Path(os.fsdecode(git(event["cwd"], "rev-parse", "--show-toplevel")).rstrip("\n")).resolve()
        print(json.dumps(check(event, root), ensure_ascii=False))
    except (KeyError, OSError, ValueError, subprocess.CalledProcessError) as error:
        print(json.dumps({"systemMessage": f"FullTake 任务记录检查失败（{type(error).__name__}）。请在本轮核对任务记录。"}))


if __name__ == "__main__":
    main()
