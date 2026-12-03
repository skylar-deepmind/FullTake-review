"""Render the support Site pages from the shared privacy policy and support text."""

import argparse
import html
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/app-store"
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言"),
}
LANGUAGE_CHOICES = {"zh-Hans": "简", "zh-Hant": "繁", "en": "En"}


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


def localized_link_text(index):
    return "".join(
        f'<span data-language-copy="{language}">{copy[index]}</span>'
        for language, copy in LANGUAGES.items()
    )


def navigation_labels(language, index):
    labels = " ".join(f'data-label-{tag.lower()}="{copy[index]}"' for tag, copy in LANGUAGES.items())
    return f'aria-label="{LANGUAGES[language][index]}" {labels}'


def render(language, page, language_script, language_style, automatic=False):
    title_index = 2 if page == "privacy" else 1
    title = LANGUAGES[language][title_index]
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
    fallback = "/privacy/" if page == "privacy" else "/"
    alternate.append(f'<link rel="alternate" hreflang="x-default" href="{fallback}">')
    head_links = "\n  ".join(alternate)
    automatic_language = " data-auto-language" if automatic else ""
    current_support = ' aria-current="page"' if page == "support" else ""
    current_privacy = ' aria-current="page"' if page == "privacy" else ""
    switch_links = " ".join(switches)
    content = "\n    ".join(
        f'<section data-language-copy="{option}">\n'
        f'      <h1>{copy[title_index]}</h1>\n'
        f'      {body_for(option, page)}\n    </section>'
        for option, copy in LANGUAGES.items()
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
      <a href="{path_for(language, 'support')}" data-language-destination=""{current_support}>{localized_link_text(1)}</a>
      <a href="{path_for(language, 'privacy')}" data-language-destination="privacy/"{current_privacy}>{localized_link_text(2)}</a>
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
    dist = parser.parse_args().dist
    for asset in ("cat.png", "site.css"):
        if not (dist / asset).is_file():
            parser.error(f"Missing static asset: {dist / asset}")
    language_script = Path(__file__).with_name("support-site-language.js").read_text(encoding="utf-8")
    language_style = Path(__file__).with_name("support-site-language.css").read_text(encoding="utf-8")
    for page in ("support", "privacy"):
        for language in LANGUAGES:
            target = dist / path_for(language, page).strip("/")
            target.mkdir(parents=True, exist_ok=True)
            markup = render(language, page, language_script, language_style)
            (target / "index.html").write_text(markup, encoding="utf-8")
        target = dist / ("privacy" if page == "privacy" else "")
        target.mkdir(parents=True, exist_ok=True)
        markup = render("en", page, language_script, language_style, automatic=True)
        (target / "index.html").write_text(markup, encoding="utf-8")


if __name__ == "__main__":
    main()
