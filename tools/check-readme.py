"""Check README links, GIF budgets, and the PR's documentation acknowledgment."""

import json
import os
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit


ROOT = Path(__file__).resolve().parents[1]
GIF_LIMIT = 800 * 1024
TOTAL_LIMIT = 3 * 1024 * 1024
REVIEW = "已对照合并后的实际功能检查 README 和 GIF。"


def main():
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    errors = []
    gifs = {}

    for image, destination in re.findall(r"(!?)\[[^\]\n]+\]\(([^\s)]+)\)", readme):
        target = urlsplit(destination)
        if image and (target.scheme or target.netloc):
            errors.append(f"Keep README images local: {destination}")
        if target.scheme or target.netloc or not target.path:
            continue
        path = (ROOT / unquote(target.path)).resolve()
        if not path.is_relative_to(ROOT) or not path.exists():
            errors.append(f"README link does not resolve: {destination}")
        elif image and path.suffix.lower() == ".gif":
            if not path.is_file() or not path.is_relative_to(ROOT / "docs/readme"):
                errors.append(f"Keep README GIFs under docs/readme: {destination}")
                continue
            gifs[path] = path.stat().st_size
            if gifs[path] > GIF_LIMIT:
                errors.append(f"GIF exceeds 800 KiB: {destination} ({gifs[path]:,} bytes)")
    if not gifs:
        errors.append("README needs at least one local demonstration GIF.")
    if sum(gifs.values()) > TOTAL_LIMIT:
        errors.append("README GIFs exceed 3 MiB in total.")

    if os.environ.get("GITHUB_EVENT_NAME") == "pull_request":
        event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))
        body = event["pull_request"].get("body") or ""
        if not re.search(rf"^- \[[xX]\] {re.escape(REVIEW)}[ \t]*\r?$", body, re.MULTILINE):
            errors.append(f"Check the README review box in the pull request: {REVIEW}")

    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"README: {len(gifs)} GIFs, {sum(gifs.values()):,} bytes. Links and size checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
