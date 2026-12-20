"""Validate the repository homepage. Run from the repository root, Python 3.9+."""
import json
import os
import re
import subprocess
import sys
from html import unescape
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
GIF_LIMIT = 800 * 1024
TOTAL_LIMIT = 3 * 1024 * 1024
REVIEW = "已对照合并后的实际功能检查 README 和 GIF。"
READMES = ("README.md", "README.zh-Hans.md", "README.zh-Hant.md")
gifs = {}
ORDER = "logo name idea demo about badges license".split()
MARK = re.compile(r"^<!-- readme:([a-z]+) -->[ \t]*$", re.M)
IMAGE = {".png", ".jpg", ".jpeg", ".gif", ".svg", ".webp"}
errors = []
assets = set()
docs = set()


class Links(HTMLParser):
    def __init__(self, source):
        super().__init__()
        self.items = []
        self.feed(source)
        self.close()
        for m in re.finditer(r'(!?)\[([^\]\n]*)\]\(([^\s)]+)(?: "[^"]*")?\)', source):
            self.items.append((bool(m[1]), m[3], m[2]))

    def handle_starttag(self, tag, attrs):
        if tag in ("img", "a"):
            d = dict(attrs)
            self.items.append((tag == "img", d.get("src" if tag == "img" else "href") or "",
                               d.get("alt") or ""))


def plain(s):
    return " ".join(unescape(re.sub(r"<[^>]*>", "", s)).strip(" \n\t*_#").split())


def local(url):
    p = unquote(urlsplit(url).path)
    if not p:
        return None
    target = (ROOT / p.lstrip("/")).resolve()
    if not target.is_relative_to(ROOT) or not target.exists():
        raise ValueError("broken or out-of-repository link " + url)
    return target


def validate(file):
    def issue(msg):
        errors.append(f"{file}: {msg}")

    if file.is_symlink() or not file.is_file():
        issue("expected a regular Markdown file")
        return
    raw = file.read_text(encoding="utf-8-sig")
    if MARK.findall(raw) != ORDER:
        issue("expected one marker per section in this order: " + ", ".join(ORDER))
        return
    if re.search(r"\{\{[^{}]*\}\}|(?im:^\s*(?:TODO|TBD|FIXME)\b)", raw):
        issue("replace template placeholders")
    if plain(MARK.split(raw)[0]):
        issue("put the logo first")
    sections = {key: re.sub(r"<!--.*?-->", "", body, flags=re.S)
                for key, body in zip(ORDER, MARK.split(raw)[2::2])}
    if not re.fullmatch(r'\s*(?:<h1\b[^>]*>.+?</h1>|# [^\n]+)\s*', sections["name"], re.I | re.S):
        issue("use one H1 for the project name")
    if len(plain(sections["idea"])) > 180:
        issue("keep the idea to one short line")
    for key in ("name", "idea", "about", "license"):
        body = sections[key]
        if key in ("about", "license"):
            body = re.sub(r"^#{1,6}\s+.*$", "", body, flags=re.M)
        if not re.search(r"\w", plain(body)):
            issue("missing text in " + key)
    has_gif = False
    linked_license = False
    logos = set()
    for key, body in sections.items():
        count = 0
        body = re.sub(r"^(?:```|~~~).*?^(?:```|~~~)[ \t]*$|<!--.*?-->", "", body, flags=re.M | re.S)
        for image, href, alt in Links(body).items:
            try:
                url = urlsplit(href)
                if not href:
                    raise ValueError("empty link or image path")
                if not image and url.scheme == "mailto":
                    continue
                external = bool(url.scheme or url.netloc)
                if external and (url.scheme != "https" or not url.hostname):
                    raise ValueError("use HTTPS for external links")
                path = None if external else local(href)
                if key == "license" and path and path.parent == ROOT and path.is_file():
                    if re.match(r"^(license|licence|copying)([.-]|$)", path.name, re.I):
                        linked_license = True
                if not image:
                    continue
                if not alt.strip():
                    raise ValueError("add descriptive alt text to " + href)
                if external and url.netloc != "img.shields.io":
                    raise ValueError("keep demonstrations local and use Shields.io for badges")
                if key in ("logo", "demo") and external:
                    raise ValueError("store logo and demo images in the repository")
                if not external:
                    if not path or not path.is_file() or path.suffix.lower() not in IMAGE or not path.stat().st_size:
                        raise ValueError("expected a nonempty image at " + href)
                    if path.suffix.lower() == ".gif":
                        if not path.is_relative_to(ROOT / "docs/readme"):
                            raise ValueError("keep demonstration GIFs under docs/readme")
                        has_gif = True
                        gifs[path] = path.stat().st_size
                        if gifs[path] > GIF_LIMIT:
                            raise ValueError(f"GIF exceeds 800 KiB: {href} ({gifs[path]:,} bytes)")
                    if key == "logo":
                        logos.add(path)
                    if key == "demo" and path in logos:
                        raise ValueError("use a demonstration distinct from the logo")
                    if key in ("logo", "demo"):
                        assets.add(path.relative_to(ROOT).as_posix())
                count += 1
            except ValueError as exc:
                issue(f"{key}: {exc}")
        if key in ("logo", "demo", "badges") and not count:
            issue("missing image in " + key)
    if not has_gif:
        issue("include at least one local demonstration GIF")
    if any(p.is_file() and re.fullmatch(r"(license|licence|copying)(\.(md|rst|txt))?", p.name, re.I)
           for p in ROOT.iterdir()) and not linked_license:
        issue("link the existing license file from the license section")


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def review():
    event = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())
    pr = event["pull_request"]
    body = pr.get("body") or ""
    if not re.search(rf"^- \[[xX]\] {re.escape(REVIEW)}[ \t]*\r?$", body, re.MULTILINE):
        errors.append(f"Check the README review box in the pull request: {REVIEW}")
    head = pr["head"]["sha"]
    base = pr["base"]["sha"]
    if not all(re.fullmatch("[0-9a-f]{40,64}", sha) for sha in (head, base)):
        raise ValueError("invalid PR commit")
    if git("rev-parse", "HEAD^1") != base or git("rev-parse", "HEAD^2") != head:
        raise ValueError("expected the current GitHub PR merge commit and both parents")
    changed = set(git("diff", "--no-renames", "--name-only", "-z", base, "HEAD").split("\0"))
    if docs.intersection(changed) or assets.intersection(changed):
        print("README or artwork changed. Verify accuracy and translations in review.")
        return
    prefix = "README-Review: " + head[:8] + " "
    for line in body.splitlines():
        if line.startswith(prefix) and len(re.findall(r"\w", line[len(prefix):])) >= 4:
            return
    errors.append("Review the current diff. Update the README or add this line to the PR "
                  "description with a specific reason: " + prefix + "<reason>")


def main():
    os.chdir(ROOT)
    if Path(".github").is_dir() and any(re.fullmatch(r"readme(?:\.(md|mdx|txt|rst|adoc|markdown))?", p.name, re.I)
                                        and p.is_file() for p in Path(".github").iterdir()):
        errors.append(".github/README takes precedence over the root homepage")
    docs.update(p.name for p in ROOT.iterdir()
                if re.fullmatch(r"README(?:\.[a-z]{2}(?:[-_][a-z0-9]+)*)?\.md", p.name, re.I))
    for name in set(READMES) - docs:
        errors.append(f"missing required homepage: {name}")
    for name in sorted(docs):
        validate(Path(name))
    if sum(gifs.values()) > TOTAL_LIMIT:
        errors.append("Demonstration GIFs across the README translations exceed 3 MiB in total.")
    if not errors and os.getenv("GITHUB_EVENT_NAME") == "pull_request":
        review()
    for problem in errors:
        print("ERROR:", repr(problem), file=sys.stderr)
    if errors:
        return 1
    print(f"{len(docs)} README files: {len(gifs)} GIFs, {sum(gifs.values()):,} bytes. Homepage checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
