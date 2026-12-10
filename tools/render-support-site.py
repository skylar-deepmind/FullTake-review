"""Render the FullTake homepage, support, privacy and release notes."""

import argparse
import html
import json
from pathlib import Path
import re
from shutil import copyfile


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/app-store"
SITE = Path(__file__).with_name("site")
STORE_URL = "https://apps.apple.com/us/app/fulltake/id6842411948"
HOME_COPY = json.loads((SITE / "home.json").read_text(encoding="utf-8"))
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language", "Release Notes"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言", "更新日志"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言", "更新日誌"),
}
LANGUAGE_CHOICES = {"zh-Hans": "简", "zh-Hant": "繁", "en": "En"}
PAGE_PATHS = {"home": "", "support": "support/", "privacy": "privacy/", "updates": "updates/"}
PAGE_TITLES = {"support": 1, "privacy": 2, "updates": 5}
DEMO_FILES = ("history.gif", "settings.gif")
VIDEO_FILES = ("promo.mp4", "promo-poster.jpg", "demo.mp4")


def path_for(language, page):
    return f"/{language.lower()}/{PAGE_PATHS[page]}"


def title_for(language, page):
    if page == "home":
        return HOME_COPY[language]["home"]
    return LANGUAGES[language][PAGE_TITLES[page]]


def home_body(language, updates, videos):
    copy = {key: html.escape(value) for key, value in HOME_COPY[language].items() if key != "headline"}
    first, second = map(html.escape, HOME_COPY[language]["headline"])
    tag = language.lower()
    watch = f'<a class="home-watch" href="#demo-{tag}">{copy["watch"]}</a>' if videos else ""
    media = ""
    if videos:
        media = f'''<section class="home-media" id="demo-{tag}">
          <div>
            <h2>{copy["demo"]}</h2>
            <p>{copy["demoDescription"]}</p>
            <p><a href="/media/demo.mp4">{copy["plainDemo"]}</a></p>
          </div>
          <div>
            <video controls playsinline preload="none" width="1920" height="1080"
                   aria-label="{copy["film"]}" poster="/media/promo-poster.jpg" src="/media/promo.mp4"></video>
            <p class="home-credit"><a href="https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1200077">Easy Lemon</a>
              · Kevin MacLeod · <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a></p>
          </div>
        </section>'''
    notes = f'<a class="home-watch" href="{path_for(language, "updates")}">{copy["notes"]}</a>' if updates else ""
    return f'''<div class="home-hero">
      <h1>{first} <span>{second}</span></h1>
      <p class="home-intro">{copy["intro"]}</p>
      <div class="home-actions">
        <a class="home-download" href="{STORE_URL}">{copy["download"]}</a>
        {watch or notes}
      </div>
      <figure class="home-stage">
        <img class="home-today" src="/media/{tag}-today.jpg" width="560" height="1216" alt="{copy["today"]}" loading="lazy">
        <img class="home-history" src="/media/{tag}-history.jpg" width="560" height="1216" alt="{copy["history"]}" loading="lazy">
      </figure>
    </div>
    {media}'''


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


def localized_link_text(page):
    return "".join(
        f'<span data-language-copy="{language}">{title_for(language, page)}</span>'
        for language in LANGUAGES
    )


def navigation_labels(language, index):
    labels = " ".join(f'data-label-{tag.lower()}="{copy[index]}"' for tag, copy in LANGUAGES.items())
    return f'aria-label="{LANGUAGES[language][index]}" {labels}'


def render(language, page, language_script, language_style, pages, updates, videos, automatic=False):
    def page_title(option):
        label = title_for(option, page)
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
    for destination in pages:
        if destination == "home":
            continue
        current = ' aria-current="page"' if page == destination else ""
        navigation.append(f'<a href="{path_for(language, destination)}" '
                          f'data-language-destination="{PAGE_PATHS[destination]}"{current}>'
                          f'{localized_link_text(destination)}</a>')
    navigation_links = "\n      ".join(navigation)
    switch_links = " ".join(switches)
    home = page == "home"
    sections = []
    for option in LANGUAGES:
        if home:
            body = home_body(option, updates, videos)
        else:
            body = f'<h1>{page_title(option)}</h1>\n      {body_for(option, page, updates)}'
        sections.append(f'<section data-language-copy="{option}">\n      {body}\n    </section>')
    content = "\n    ".join(sections)
    home_assets = '<link rel="stylesheet" href="/home.css">' if home else ""
    main_class = "home-page" if home else "wrap"
    brand_current = ' aria-current="page"' if home else ""
    description = (f'<meta name="description" content="{html.escape(HOME_COPY[language]["intro"])}">'
                   if home else "")
    return f"""<!doctype html>
<html lang="{language}"{automatic_language}>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{title} · FullTake</title>
  {description}
  <link rel="icon" href="/cat.png" type="image/png">
  <link rel="stylesheet" href="/site.css">
  {home_assets}
  <style>{language_style}</style>
  {head_links}
  <script>{language_script}</script>
</head>
<body>
  <header class="{'wrap home-header' if home else 'wrap'}">
    <a class="brand" href="{path_for(language, 'home')}" data-language-destination=""{brand_current}><img src="/cat.png" alt="" width="42" height="42">FullTake</a>
    <nav {navigation_labels(language, 3)}>
      {navigation_links}
    </nav>
    <nav class="language-switch" {navigation_labels(language, 4)}>{switch_links}</nav>
  </header>
  <main class="{main_class}">
    {content}
  </main>
</body>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dist", type=Path, help="Static output directory for Cloudflare Pages")
    parser.add_argument("--updates", type=Path, help="Localized release notes JSON to include in this deployment")
    parser.add_argument("--media", type=Path, help="Directory containing the finished promo, poster and walkthrough")
    args = parser.parse_args()
    dist = args.dist
    dist.mkdir(parents=True, exist_ok=True)
    (dist / "media").mkdir(exist_ok=True)
    copyfile(SITE / "base.css", dist / "site.css")
    copyfile(SITE / "home.css", dist / "home.css")
    copyfile(DOCS / "site" / "cat.png", dist / "cat.png")
    for asset in (DOCS / "site").glob("*.jpg"):
        copyfile(asset, dist / "media" / asset.name)
    if args.media:
        for filename in VIDEO_FILES:
            source = args.media / filename
            if not source.is_file():
                parser.error(f"Missing video asset: {source}")
            copyfile(source, dist / "media" / filename)
    language_script = Path(__file__).with_name("support-site-language.js").read_text(encoding="utf-8")
    language_style = Path(__file__).with_name("support-site-language.css").read_text(encoding="utf-8")
    updates = None
    pages = ("home", "support", "privacy")
    if args.updates:
        updates = json.loads(args.updates.read_text(encoding="utf-8"))
        version = updates["version"]
        if not re.fullmatch(r"[0-9]+(?:\.[0-9]+)+", version):
            parser.error(f"Invalid release version: {version}")
        demo_directory = dist / "demos" / version
        demo_directory.mkdir(parents=True, exist_ok=True)
        for asset in DEMO_FILES:
            destination = demo_directory / asset
            if version == "1.1" and not destination.is_file():
                copyfile(ROOT / "docs/readme" / asset, destination)
            if not destination.is_file():
                parser.error(f"Missing release demo: {asset}")
        pages += ("updates",)
    for page in pages:
        for language in LANGUAGES:
            target = dist / path_for(language, page).strip("/")
            target.mkdir(parents=True, exist_ok=True)
            markup = render(language, page, language_script, language_style, pages, updates, args.media)
            (target / "index.html").write_text(markup, encoding="utf-8")
        target = dist / PAGE_PATHS[page]
        target.mkdir(parents=True, exist_ok=True)
        markup = render("en", page, language_script, language_style, pages, updates, args.media, automatic=True)
        (target / "index.html").write_text(markup, encoding="utf-8")


if __name__ == "__main__":
    main()
