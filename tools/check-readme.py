"""Check README links, GIF budgets, and the PR's documentation acknowledgment."""

import json
import os
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit


ROOT = Path(__file__).resolve().parents[1]
GIF_LIMIT = 800 * 1024
TOTAL_LIMIT = 3 * 1024 * 1024
REVIEW = "已对照合并后的实际功能检查 README 和 GIF。"
READMES = ("README.md", "README.zh-Hans.md", "README.zh-Hant.md")


class HTMLLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "img" and attrs.get("src"):
            self.links.append(("!", attrs["src"]))
        elif tag == "a" and attrs.get("href"):
            self.links.append(("", attrs["href"]))


def check_readme(filename, errors):
    readme = (ROOT / filename).read_text(encoding="utf-8")
    markup = HTMLLinks()
    markup.feed(readme)
    links = re.findall(r"(!?)\[[^\]\n]+\]\(([^\s)]+)\)", readme)
    links.extend(markup.links)
    gifs = {}

    for image, destination in links:
        target = urlsplit(destination)
        if target.scheme or target.netloc:
            if image and (target.scheme, target.netloc) != ("https", "img.shields.io"):
                errors.append(f"{filename}: Keep demonstration images local: {destination}")
            continue
        if not target.path:
            continue
        path = (ROOT / unquote(target.path)).resolve()
        if not path.is_relative_to(ROOT) or not path.exists():
            errors.append(f"{filename}: Link does not resolve: {destination}")
        elif image and path.suffix.lower() == ".gif":
            if not path.is_file() or not path.is_relative_to(ROOT / "docs/readme"):
                errors.append(f"{filename}: Keep demonstration GIFs under docs/readme: {destination}")
                continue
            gifs[path] = path.stat().st_size
            if gifs[path] > GIF_LIMIT:
                errors.append(f"{filename}: GIF exceeds 800 KiB: {destination} ({gifs[path]:,} bytes)")
    if not gifs:
        errors.append(f"{filename}: Include at least one local demonstration GIF.")
    return gifs


def main():
    errors = []
    gifs = {}
    for filename in READMES:
        gifs.update(check_readme(filename, errors))
    if sum(gifs.values()) > TOTAL_LIMIT:
        errors.append("Demonstration GIFs across the README translations exceed 3 MiB in total.")

    if os.environ.get("GITHUB_EVENT_NAME") == "pull_request":
        event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text(encoding="utf-8"))
        body = event["pull_request"].get("body") or ""
        if not re.search(rf"^- \[[xX]\] {re.escape(REVIEW)}[ \t]*\r?$", body, re.MULTILINE):
            errors.append(f"Check the README review box in the pull request: {REVIEW}")

    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print(f"{len(READMES)} README files: {len(gifs)} GIFs, {sum(gifs.values()):,} bytes. Links and size checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
