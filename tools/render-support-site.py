"""Render the support Site pages from the shared privacy policy and support text."""

import argparse
import html
import json
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/app-store"
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language", "Release Notes"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言", "更新日志"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言", "更新日誌"),
}
LANGUAGE_CHOICES = {"zh-Hans": "简", "zh-Hant": "繁", "en": "En"}
PAGE_PATHS = {"support": "", "privacy": "privacy/", "updates": "updates/"}
PAGE_TITLES = {"support": 1, "privacy": 2, "updates": 5}
DEMO_FILES = ("history.gif", "settings.gif")


def path_for(language, page):
    return f"/{language.lower()}/{PAGE_PATHS[page]}"


def body_for(language, page, updates):
    if page == "updates":
        localized = updates["localizations"][language]
        sections = [f"<h2>{html.escape(heading)}</h2><p>{html.escape(body)}</p>"
                    for heading, body in localized["sections"]]
        for filename, caption in zip(DEMO_FILES, localized["demos"], strict=True):
            source = f'/demos/{updates["version"]}/{filename}'
            sections.append(f'<figure><img src="{source}" alt="" loading="lazy">'
                            f'<figcaption>{html.escape(caption)}</figcaption></figure>')
        return "\n      ".join(sections)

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


def localized_link_text(index):
    return "".join(
        f'<span data-language-copy="{language}">{copy[index]}</span>'
        for language, copy in LANGUAGES.items()
    )


def navigation_labels(language, index):
    labels = " ".join(f'data-label-{tag.lower()}="{copy[index]}"' for tag, copy in LANGUAGES.items())
    return f'aria-label="{LANGUAGES[language][index]}" {labels}'


def render(language, page, language_script, language_style, updates, automatic=False):
    def page_title(option):
        label = LANGUAGES[option][PAGE_TITLES[page]]
        return f'{label} · {updates["version"]}' if page == "updates" else label

    title = page_title(language)
    alternate = [
        f'<link rel="alternate" hreflang="{option}" href="{path_for(option, page)}">'
        for option in LANGUAGES
    ]
    switches = []
    for option, short_label in LANGUAGE_CHOICES.items():
        current = ' aria-current="page"' if option == language else ""
        name = LANGUAGES[option][0]
        href = path_for(option, page)
        switches.append(f'<a href="{href}" hreflang="{option}" lang="{option}" aria-label="{name}"'
                        f' data-language-choice{current}>{short_label}</a>')
    alternate.append(f'<link rel="alternate" hreflang="x-default" href="/{PAGE_PATHS[page]}">')
    head_links = "\n  ".join(alternate)
    automatic_language = " data-auto-language" if automatic else ""
    navigation = []
    for destination in PAGE_PATHS:
        if destination == "updates" and updates is None:
            continue
        current = ' aria-current="page"' if page == destination else ""
        navigation.append(f'<a href="{path_for(language, destination)}" '
                          f'data-language-destination="{PAGE_PATHS[destination]}"{current}>'
                          f'{localized_link_text(PAGE_TITLES[destination])}</a>')
    navigation_links = "\n      ".join(navigation)
    switch_links = " ".join(switches)
    content = "\n    ".join(
        f'<section data-language-copy="{option}">\n'
        f'      <h1>{page_title(option)}</h1>\n'
        f'      {body_for(option, page, updates)}\n    </section>'
        for option in LANGUAGES
    )
    return f"""<!doctype html>
<html lang="{language}"{automatic_language}>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title} · FullTake</title>
  <link rel="icon" href="/cat.png" type="image/png">
  <link rel="stylesheet" href="/site.css">
  <style>{language_style}</style>
  {head_links}
  <script>{language_script}</script>
</head>
<body>
  <header class="wrap">
    <a class="brand" href="{path_for(language, 'support')}" data-language-destination=""><img src="/cat.png" alt="" width="42" height="42">FullTake</a>
    <nav {navigation_labels(language, 3)}>
      {navigation_links}
    </nav>
    <nav class="language-switch" {navigation_labels(language, 4)}>{switch_links}</nav>
  </header>
  <main class="wrap">
    {content}
  </main>
</body>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dist", type=Path, help="Existing Sites static directory containing site.css and cat.png")
    parser.add_argument("--updates", type=Path, help="Localized release notes JSON to include in this deployment")
    args = parser.parse_args()
    dist = args.dist
    for asset in ("cat.png", "site.css"):
        if not (dist / asset).is_file():
            parser.error(f"Missing static asset: {dist / asset}")
    language_script = Path(__file__).with_name("support-site-language.js").read_text(encoding="utf-8")
    language_style = Path(__file__).with_name("support-site-language.css").read_text(encoding="utf-8")
    updates = None
    pages = ("support", "privacy")
    if args.updates:
        updates = json.loads(args.updates.read_text(encoding="utf-8"))
        version = updates["version"]
        if not re.fullmatch(r"[0-9]+(?:\.[0-9]+)+", version):
            parser.error(f"Invalid release version: {version}")
        for asset in DEMO_FILES:
            if not (dist / "demos" / version / asset).is_file():
                parser.error(f"Missing release demo: {asset}")
        pages += ("updates",)
    for page in pages:
        for language in LANGUAGES:
            target = dist / path_for(language, page).strip("/")
            target.mkdir(parents=True, exist_ok=True)
            markup = render(language, page, language_script, language_style, updates)
            (target / "index.html").write_text(markup, encoding="utf-8")
        target = dist / PAGE_PATHS[page]
        target.mkdir(parents=True, exist_ok=True)
        markup = render("en", page, language_script, language_style, updates, automatic=True)
        (target / "index.html").write_text(markup, encoding="utf-8")


if __name__ == "__main__":
    main()
