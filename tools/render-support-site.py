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
STORE_URL = f"https://apps.apple.com/us/app/fulltake/id{STORE_ID}"
NATIVE_STORE_URL = f"itms-apps://itunes.apple.com/app/id{STORE_ID}"
HOME_COPY = json.loads((SITE / "home.json").read_text(encoding="utf-8"))
EMAIL = "forlibertyever@163.com"
LANGUAGES = {
    "en": ("English", "Support", "Privacy Policy", "Site navigation", "Language", "Release Notes"),
    "zh-Hans": ("简体中文", "使用支持", "隐私政策", "页面导航", "语言", "更新日志"),
    "zh-Hant": ("繁體中文", "使用支援", "隱私權政策", "頁面導覽", "語言", "更新日誌"),
}
LANGUAGE_AUTO = {"en": "Browser language", "zh-Hans": "跟随浏览器", "zh-Hant": "跟隨瀏覽器"}
PAGE_PATHS = {"home": "", "support": "support/", "privacy": "privacy/", "updates": "updates/"}
PAGE_TITLES = {"support": 1, "privacy": 2, "updates": 5}
DEMO_FILES = {
    "1.1": ("history.gif", "settings.gif"),
    "1.2": ("paper.gif", "island.gif"),
}
VIDEO_FILES = ("promo.mp4", "demo.mp4")
FEATURES = ("record", "fullness", "history", "share")
STORE_BADGES = {"en": "en-us", "zh-Hans": "zh-cn", "zh-Hant": "zh-tw"}


def path_for(language, page):
    return f"/{language.lower()}/{PAGE_PATHS[page]}"


def title_for(language, page):
    if page == "home":
        return HOME_COPY[language]["home"]
    return LANGUAGES[language][PAGE_TITLES[page]]


def demo_stem(tag, feature):
    return feature if tag == "zh-hans" else f"{tag}-{feature}"


def screen(tag, name, class_name, description=""):
    if name == "today":
        filename = f"{tag}-today.jpg"
    elif name == "plated":
        filename = f"{tag}-plated.webp"
    else:
        filename = f"{demo_stem(tag, name)}-preview.webp"
    return (f'<img class="phone {class_name}" src="/media/{filename}" '
            f'width="560" height="1216" loading="lazy" alt="{description}">')


def home_body(language):
    content = HOME_COPY[language]
    copy = {key: html.escape(value) for key, value in content.items() if isinstance(value, str)}
    tag = language.lower()
    store_link = f'href="{STORE_URL}" data-ios-store="{NATIVE_STORE_URL}" aria-label="{copy["download"]}"'
    features = []
    for key in FEATURES:
        title, summary, description = map(html.escape, content["features"][key])
        features.append(f'''<article class="feature feature-{key}">
        <div class="feature-inner">
          <div class="feature-copy">
            <h2>{title}</h2>
            <p>{summary}</p>
          </div>
          <figure class="feature-art" data-scroll-feature data-demo-src="/media/{demo_stem(tag, key)}-demo.mp4">
            <div class="feature-phone">
              {screen(tag, key, "feature-poster", description)}
            </div>
          </figure>
        </div>
      </article>''')
    return f'''<section class="home-hero">
      <div class="hero-inner">
        <div class="hero-copy">
          <h1>{copy["headline"]}</h1>
          <a class="home-download home-badge" {store_link}>
            <img src="/media/app-store-{STORE_BADGES[language]}.svg" height="44" alt="">
          </a>
        </div>
        <figure class="hero-art">
          {screen(tag, "plated", "hero-back")}
          {screen(tag, "today", "hero-front", copy["todayAlt"])}
          <img class="hero-cat" src="/media/cat-just-right.webp" alt="" loading="lazy">
        </figure>
      </div>
    </section>
    <div id="features-{tag}" class="home-features">
      {"".join(features)}
    </div>'''


def body_for(language, page, updates):
    if page == "updates":
        sections = []
        for release in (updates, *updates.get("previous", [])):
            version = release["version"]
            if release is not updates:
                sections.append(f'<h2 id="v{version}">{LANGUAGES[language][5]} · {version}</h2>')
            localized = release["localizations"][language]
            for heading, body in localized["sections"]:
                sections.append(f"<h2>{html.escape(heading)}</h2><p>{html.escape(body)}</p>")
            for filename, caption in zip(DEMO_FILES[version], localized["demos"], strict=True):
                source = f"/demos/{version}/{filename}"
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
    description = (f'<meta name="description" content="{html.escape(HOME_COPY[language]["description"])}">'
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
    <div class="language-switch" data-language-picker>
      <button type="button" data-language-toggle aria-expanded="false" aria-controls="language-menu" {navigation_labels(language, 4)}>
        <svg width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor"
             stroke-width="1.6" aria-hidden="true" focusable="false">
          <circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>
        </svg>
      </button>
      <div class="language-menu" id="language-menu" hidden>{switch_links}</div>
    </div>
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
        if asset.suffix in {".jpg", ".webp", ".svg", ".mp4", ".woff2"}:
            copyfile(asset, dist / "media" / asset.name)
    copyfile(DOCS / "site" / "noto-sans-OFL.txt", dist / "media" / "noto-sans-OFL.txt")
    old_download_paths = ["/download", "/download/"]
    for language in LANGUAGES:
        old_download_paths.extend((f"/{language.lower()}/download", f"/{language.lower()}/download/"))
    redirects = [f"{path} {STORE_URL} 302" for path in old_download_paths]
    redirects.extend(f"/media/{key}-demo.gif /media/{key}-demo.mp4 302" for key in FEATURES)
    (dist / "_redirects").write_text("\n".join(redirects) + "\n", encoding="utf-8")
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
        if version not in DEMO_FILES:
            parser.error(f"Missing demo list for {version}")
        previous = []
        for number, filenames in DEMO_FILES.items():
            if number != version:
                previous.insert(0, json.loads((DOCS / f"Updates-{number}.json").read_text(encoding="utf-8")))
            source = ROOT / "docs/readme" if number == "1.1" else DOCS / "demos" / number
            destination = dist / "demos" / number
            destination.mkdir(parents=True, exist_ok=True)
            for asset in filenames:
                copyfile(source / asset, destination / asset)
            if number == version:
                break
        updates["previous"] = previous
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
