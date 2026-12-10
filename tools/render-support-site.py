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
STORE_ID = "6842411948"
HOME_COPY = json.loads((SITE / "home.json").read_text(encoding="utf-8"))
DOWNLOAD_COPY = json.loads((SITE / "download.json").read_text(encoding="utf-8"))
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language", "Release Notes"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言", "更新日志"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言", "更新日誌"),
}
LANGUAGE_AUTO = {"en": "Browser language", "zh-Hans": "跟随浏览器", "zh-Hant": "跟隨瀏覽器"}
PAGE_PATHS = {"home": "", "support": "support/", "privacy": "privacy/", "updates": "updates/",
              "download": "download/"}
PAGE_TITLES = {"support": 1, "privacy": 2, "updates": 5}
DEMO_FILES = ("history.gif", "settings.gif")
VIDEO_FILES = ("promo.mp4", "demo.mp4")
FEATURE_SCREENS = {"record": "plated", "fullness": "today", "history": "history", "share": "share"}


def path_for(language, page):
    return f"/{language.lower()}/{PAGE_PATHS[page]}"


def title_for(language, page):
    if page == "home":
        return HOME_COPY[language]["home"]
    if page == "download":
        return DOWNLOAD_COPY[language]["title"]
    return LANGUAGES[language][PAGE_TITLES[page]]


def screen(tag, name, class_name, description=""):
    extension = "jpg" if name == "today" else "webp"
    return (f'<img class="phone {class_name}" src="/media/{tag}-{name}.{extension}" '
            f'width="560" height="1216" loading="lazy" alt="{description}">')


def home_body(language):
    content = HOME_COPY[language]
    copy = {key: html.escape(value) for key, value in content.items() if isinstance(value, str)}
    first, second = map(html.escape, content["headline"])
    tag = language.lower()
    download = (f'<a class="home-download" href="{path_for(language, "download")}" '
                f'data-language-destination="download/">{copy["download"]}</a>')
    cats = "".join(f'<img src="/media/cat-{name}.webp" alt="" loading="lazy">'
                   for name in ("hungry", "just-right", "stuffed"))
    details = {
        "record": '<img class="feature-detail plated-detail" src="/media/plated-detail.webp" alt="" loading="lazy">',
        "fullness": f'<div class="feature-detail cat-detail" aria-hidden="true">{cats}</div>',
        "history": screen(tag, "today", "feature-detail secondary-phone"),
        "share": "",
    }
    features = []
    for key, name in FEATURE_SCREENS.items():
        title, summary, description = map(html.escape, content["features"][key])
        features.append(f'''<article class="feature feature-{key}">
        <div class="feature-copy">
          <h2>{title}</h2>
          <p>{summary}</p>
          <button class="feature-toggle" type="button" data-play-label="{copy["playDemo"]}"
                  data-pause-label="{copy["pauseDemo"]}" hidden>{copy["playDemo"]}</button>
        </div>
        <figure class="feature-art" data-scroll-feature data-demo-src="/media/{key}-demo.gif">
          {screen(tag, name, "feature-phone", description)}
          {details[key]}
        </figure>
      </article>''')
    return f'''<section class="home-hero">
      <div class="hero-inner">
        <div class="hero-copy">
          <h1>{first} <span>{second}</span></h1>
          <p class="home-intro">{copy["intro"]}</p>
          {download}
        </div>
        <figure class="hero-art">
          {screen(tag, "plated", "hero-back")}
          {screen(tag, "today", "hero-front", copy["todayAlt"])}
          <img class="hero-cat" src="/media/cat-just-right.webp" alt="" loading="lazy">
        </figure>
        <a class="hero-scroll" href="#features-{tag}">{copy["scroll"]}<span aria-hidden="true">↓</span></a>
      </div>
    </section>
    <div id="features-{tag}" class="home-features">
      {"".join(features)}
      <div class="home-end">{download}</div>
    </div>'''


def body_for(language, page, updates):
    if page == "download":
        content = DOWNLOAD_COPY[language]
        stores = "".join(f'<li><a href="https://apps.apple.com/{region}/app/fulltake/id{STORE_ID}" '
                         f'target="_blank" rel="noopener">{html.escape(label)}</a></li>'
                         for region, label in content["regions"].items())
        copy = {key: html.escape(value) for key, value in content.items() if isinstance(value, str)}
        return f'''<p>{copy["available"]}</p>
      <p class="store-action"><a href="itms-apps://itunes.apple.com/app/id{STORE_ID}">{copy["open"]}</a></p>
      <h2>{copy["storefronts"]}</h2>
      <ul class="storefront-list">{stores}</ul>
      <p>{copy["redirect"]}</p>'''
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


def render(language, page, language_script, language_style, pages, updates, has_films, automatic=False):
    def page_title(option):
        label = title_for(option, page)
        return f'{label} · {updates["version"]}' if page == "updates" else label

    title = page_title(language)
    alternate = [
        f'<link rel="alternate" hreflang="{option}" href="{path_for(option, page)}">'
        for option in LANGUAGES
    ]
    switches = []
    for option in LANGUAGES:
        current = ' aria-current="page"' if option == language else ""
        name = LANGUAGES[option][0]
        href = path_for(option, page)
        switches.append(f'<a href="{href}" hreflang="{option}" lang="{option}"'
                        f' data-language-choice{current}>{name}</a>')
    auto_labels = "".join(f'<span data-language-copy="{tag}">{label}</span>'
                          for tag, label in LANGUAGE_AUTO.items())
    switches.append(f'<button type="button" data-language-auto hidden>{auto_labels}</button>')
    alternate.append(f'<link rel="alternate" hreflang="x-default" href="/{PAGE_PATHS[page]}">')
    head_links = "\n  ".join(alternate)
    automatic_language = " data-auto-language" if automatic else ""
    navigation = []
    for destination in pages:
        if destination in {"home", "download"}:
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
            body = home_body(option)
        else:
            body = f'<h1>{page_title(option)}</h1>\n      {body_for(option, page, updates)}'
        sections.append(f'<section data-language-copy="{option}">\n      {body}\n    </section>')
    content = "\n    ".join(sections)
    home_assets = ('<link rel="stylesheet" href="/home.css">\n  <script src="/home.js" defer></script>'
                   if home else "")
    main_class = "home-page" if home else "wrap"
    legacy_demo = ' data-legacy-demo="/media/promo.mp4"' if home and has_films else ""
    footer_class = "wrap site-footer home-footer" if home else "wrap site-footer"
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
<body{' class="home-site"' if home else ''}>
  <header class="{'wrap home-header' if home else 'wrap'}">
    <a class="brand" href="{path_for(language, 'home')}" data-language-destination=""{brand_current}><img src="/cat.png" alt="" width="42" height="42">FullTake</a>
    <details class="language-switch" data-language-picker>
      <summary {navigation_labels(language, 4)}>
        <svg width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor"
             stroke-width="1.6" aria-hidden="true" focusable="false">
          <circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>
        </svg>
      </summary>
      <div class="language-menu">{switch_links}</div>
    </details>
  </header>
  <main class="{main_class}"{legacy_demo}>
    {content}
  </main>
  <footer class="{footer_class}">
    <nav {navigation_labels(language, 3)}>
      {navigation_links}
    </nav>
  </footer>
</body>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dist", type=Path, help="Static output directory for Cloudflare Pages")
    parser.add_argument("--updates", type=Path, help="Localized release notes JSON to include in this deployment")
    parser.add_argument("--media", type=Path, help="Directory containing the standalone promo and walkthrough")
    args = parser.parse_args()
    dist = args.dist
    dist.mkdir(parents=True, exist_ok=True)
    (dist / "media").mkdir(exist_ok=True)
    copyfile(SITE / "base.css", dist / "site.css")
    copyfile(SITE / "home.css", dist / "home.css")
    copyfile(SITE / "home.js", dist / "home.js")
    copyfile(DOCS / "site" / "cat.png", dist / "cat.png")
    for asset in (DOCS / "site").iterdir():
        if asset.suffix in {".jpg", ".webp", ".gif"}:
            copyfile(asset, dist / "media" / asset.name)
    for feature in ("history", "share"):
        copyfile(ROOT / "docs/readme" / f"{feature}.gif", dist / "media" / f"{feature}-demo.gif")
    if args.media:
        for filename in VIDEO_FILES:
            source = args.media / filename
            if not source.is_file():
                parser.error(f"Missing video asset: {source}")
            copyfile(source, dist / "media" / filename)
    language_script = Path(__file__).with_name("support-site-language.js").read_text(encoding="utf-8")
    language_style = Path(__file__).with_name("support-site-language.css").read_text(encoding="utf-8")
    updates = None
    pages = ("home", "support", "privacy", "download")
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
            markup = render(language, page, language_script, language_style, pages, updates, bool(args.media))
            (target / "index.html").write_text(markup, encoding="utf-8")
        target = dist / PAGE_PATHS[page]
        target.mkdir(parents=True, exist_ok=True)
        markup = render("en", page, language_script, language_style, pages, updates, bool(args.media), automatic=True)
        (target / "index.html").write_text(markup, encoding="utf-8")


if __name__ == "__main__":
    main()
