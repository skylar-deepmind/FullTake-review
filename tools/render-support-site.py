"""Render the support Site pages from the shared privacy policy and support text."""

import argparse
import html
from pathlib import Path
import re
import shutil


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/app-store"
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言"),
}


def path_for(language, page):
    return f"/{language.lower()}/" + ("privacy/" if page == "privacy" else "")


def body_for(language, page):
    if page == "privacy":
        source = DOCS / f"{language}.lproj/PrivacyPolicy.md"
    else:
        filename = "Support.md" if language == "zh-Hans" else f"Support.{language}.md"
        source = DOCS / filename

    blocks = []
    for block in source.read_text(encoding="utf-8").strip().split("\n\n"):
        heading = re.fullmatch(r"\*\*(.+)\*\*", block)
        if heading:
            blocks.append(f"<h2>{html.escape(heading[1])}</h2>")
        else:
            content = html.escape(block).replace(f"[{EMAIL}](mailto:{EMAIL})", f'<a href="mailto:{EMAIL}">{EMAIL}</a>')
            blocks.append(f"<p>{content}</p>")
    return "\n    ".join(blocks)


def render(language, page, automatic=False):
    _, support, privacy, navigation, switch = LANGUAGES[language]
    title = privacy if page == "privacy" else support
    alternate = []
    switches = []
    for option, (name, *_) in LANGUAGES.items():
        href = path_for(option, page)
        alternate.append(f'<link rel="alternate" hreflang="{option}" href="{href}">')
        current = ' aria-current="page"' if option == language and not automatic else ""
        switches.append(f'<a href="{href}" hreflang="{option}" lang="{option}"{current}>{name}</a>')
    fallback = "/privacy/" if page == "privacy" else "/"
    alternate.append(f'<link rel="alternate" hreflang="x-default" href="{fallback}">')
    head_links = "\n  ".join(alternate)
    script = '<script src="/language.js"></script>' if automatic else ""
    current_support = ' aria-current="page"' if page == "support" else ""
    current_privacy = ' aria-current="page"' if page == "privacy" else ""
    switch_links = " ".join(switches)
    return f"""<!doctype html>
<html lang="{language}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title} · FullTake</title>
  <link rel="icon" href="/cat.png" type="image/png">
  <link rel="stylesheet" href="/site.css">
  {head_links}
  {script}
</head>
<body>
  <header class="wrap">
    <a class="brand" href="{path_for(language, 'support')}"><img src="/cat.png" alt="" width="42" height="42">FullTake</a>
    <nav aria-label="{navigation}">
      <a href="{path_for(language, 'support')}"{current_support}>{support}</a>
      <a href="{path_for(language, 'privacy')}"{current_privacy}>{privacy}</a>
    </nav>
    <nav aria-label="{switch}">{switch_links}</nav>
  </header>
  <main class="wrap">
    <h1>{title}</h1>
    {body_for(language, page)}
  </main>
</body>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dist", type=Path, help="Existing Sites static directory containing site.css and cat.png")
    dist = parser.parse_args().dist
    for asset in ("cat.png", "site.css"):
        if not (dist / asset).is_file():
            parser.error(f"Missing static asset: {dist / asset}")
    shutil.copyfile(Path(__file__).with_name("support-site-language.js"), dist / "language.js")
    for page in ("support", "privacy"):
        for language in LANGUAGES:
            target = dist / path_for(language, page).strip("/")
            target.mkdir(parents=True, exist_ok=True)
            (target / "index.html").write_text(render(language, page), encoding="utf-8")
        target = dist / ("privacy" if page == "privacy" else "")
        target.mkdir(parents=True, exist_ok=True)
        (target / "index.html").write_text(render("en", page, automatic=True), encoding="utf-8")


if __name__ == "__main__":
    main()
