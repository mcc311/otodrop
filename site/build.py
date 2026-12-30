"""Builds docs/ (the website) from template.html and text/<language>.json. Run: uv run --no-project python site/build.py"""
import html
import json
import re
from pathlib import Path

SITE = Path(__file__).resolve().parent
DOCS = SITE.parent / "docs"
ADDRESS = "https://otodrop.mcc311.me/"
NAMES = {"en": "English", "zh-Hant": "繁體中文", "zh-Hans": "简体中文", "ja": "日本語", "ko": "한국어", "es": "Español",
         "fr": "Français", "de": "Deutsch", "it": "Italiano", "pt-BR": "Português (Brasil)", "ru": "Русский"}

# The English page sends visitors to their own language, unless they have chosen one before
DETECT = """<script>
(() => {
  const available = %s
  const match = tag => {
    const [language, ...rest] = tag.toLowerCase().split("-")
    if (language === "zh") return rest.some(part => ["hant", "tw", "hk", "mo"].includes(part)) && !rest.includes("hans") ? "zh-Hant" : "zh-Hans"
    return available.find(code => code.toLowerCase().split("-")[0] === language)
  }
  let chosen
  try { chosen = localStorage.getItem("language") } catch {}
  const code = available.includes(chosen) ? chosen : navigator.languages.map(match).find(Boolean)
  if (code && code !== "en") location.replace(code + "/" + location.search + location.hash)
})()
</script>"""


def app_text(code):
    """What the app itself says in this language, for the drawn panel"""
    strings = dict(re.findall(r'^"(.+)" = "(.+)";$', (SITE.parent / f"lang/{code}.lproj/Localizable.strings").read_text(), re.M))
    return {"appField": strings["Paste a link or search YouTube"], "appReading": strings["Reading video information…"],
            "appButton": strings["Download %@"].replace("%@", "MP3"), "appButtonVideo": strings["Download %@"].replace("%@", "MP4"),
            "appBest": strings["Best"], "appHighest": strings["Highest"],
            "appProgress": strings["Downloading %d%%"].replace("%%", "%"), "appDone": strings["Done · %@"].replace("%@", "MP3")}


def app_data(code, text, screenshot):
    """What search engines should know about the app"""
    data = {"@context": "https://schema.org", "@type": "SoftwareApplication", "name": "OtoDrop", "description": text["description"],
            "url": ADDRESS + path(code), "inLanguage": code, "image": ADDRESS + "icon.png", "screenshot": ADDRESS + screenshot,
            "applicationCategory": "MultimediaApplication", "operatingSystem": "macOS 14 or later",
            "downloadUrl": "https://github.com/mcc311/otodrop/releases/latest/download/OtoDrop.dmg",
            "sameAs": "https://github.com/mcc311/otodrop", "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"}}
    return json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")


# Guides, and the languages each one is written in: guides/<name>.<language>.html, starting with its title and description
GUIDES = {name: ["en", "zh-Hant"] for name in ["youtube-to-mp3", "youtube-subtitles", "download-failed"]}


def guide_path(name, code): return f"{path(code)}guide/{name}/"


def read_guide(name, code):
    about, article = (SITE / f"guides/{name}.{code}.html").read_text().removeprefix("<!--").split("-->\n", 1)
    return json.loads(about), article.strip()


def guide_links(code):
    return "".join(f'<a href="guide/{name}/">{html.escape(read_guide(name, code)[0]["link"])}</a>' for name, codes in GUIDES.items() if code in codes)


def other_guides(name, code, base):
    return "".join(f'<li><a href="{base}{guide_path(other, code)}">{html.escape(read_guide(other, code)[0]["link"])}</a></li>'
                   for other, codes in GUIDES.items() if code in codes and other != name)


def alternates(codes, address):
    return "\n".join(f'<link rel="alternate" hreflang="{c}" href="{address(c)}">' for c in [*codes, "x-default"])


def build_guides():
    template = (SITE / "guide.html").read_text()
    for name, codes in GUIDES.items():
        def address(code): return ADDRESS + guide_path(name, "en" if code == "x-default" else code)
        for code in codes:
            about, article = read_guide(name, code)
            text = json.loads((SITE / f"text/{code}.json").read_text())
            base = "../" * guide_path(name, code).count("/")
            values = {key: html.escape(value) for key, value in (text | about).items()} | {
                "code": code, "base": base, "home": base + path(code), "address": address(code), "alternates": alternates(codes, address),
                "policy": "PRIVACY.zh-Hant.md" if code == "zh-Hant" else "PRIVACY.md", "policyLanguage": "zh-Hant" if code == "zh-Hant" else "en",
                "screenshot": f"screenshot.{code}.png" if (DOCS / f"screenshot.{code}.png").exists() else "screenshot.png",
                "article": article.replace("{{base}}", base), "otherGuides": {"zh-Hant": "其他說明"}.get(code, "More guides"), "others": other_guides(name, code, base),
                "options": "".join(f'<option lang="{c}" value="{base}{guide_path(name, c)}"{" selected" if c == code else ""}>{NAMES[c]}</option>' for c in codes)}
            target = DOCS / guide_path(name, code) / "index.html"
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(re.sub(r"\{\{(\w+)\}\}", lambda m: values[m[1]], template))


def sitemap():
    def pages(codes, path):
        links = "".join(f'<xhtml:link rel="alternate" hreflang="{c}" href="{ADDRESS}{path("en" if c == "x-default" else c)}"/>' for c in [*codes, "x-default"])
        return [f"<url><loc>{ADDRESS}{path(c)}</loc>{links}</url>" for c in codes]
    urls = pages(NAMES, path) + [url for name, codes in GUIDES.items() for url in pages(codes, lambda c: guide_path(name, c))]
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" '
            'xmlns:xhtml="http://www.w3.org/1999/xhtml">\n' + "\n".join(urls) + "\n</urlset>\n")


def path(code): return "" if code == "en" else code + "/"


def build():
    template = (SITE / "template.html").read_text()
    english = json.loads((SITE / "text/en.json").read_text())
    for code in NAMES:
        text = json.loads((SITE / f"text/{code}.json").read_text())
        assert text.keys() == english.keys(), f"{code}: {text.keys() ^ english.keys()}"
        root = "" if code == "en" else "../"
        values = {key: html.escape(value) for key, value in (text | app_text(code)).items()}
        # "|" marks where a title without spaces may break
        if "|" in values["title"]:
            values["title"] = "".join(f'<span class="phrase">{part}</span>' for part in values["title"].split("|"))
        # Chinese and Japanese may break after the comma, not inside a word
        values["private"] = re.sub(r"^(.+?[，、])(.+)$", r'<span class="phrase">\1</span><span class="phrase">\2</span>', values["private"])
        own_screenshot = DOCS / f"screenshot.{code}.png"
        values |= {
            "policy": "PRIVACY.zh-Hant.md" if code == "zh-Hant" else "PRIVACY.md",
            "policyLanguage": "zh-Hant" if code == "zh-Hant" else "en",
            "code": code, "path": path(code), "root": root,
            "screenshot": own_screenshot.name if own_screenshot.exists() else "screenshot.png",
            "data": app_data(code, text, own_screenshot.name if own_screenshot.exists() else "screenshot.png"),
            "alternates": alternates(NAMES, lambda c: ADDRESS + path("en" if c == "x-default" else c)),
            "guides": guide_links(code),
            "detect": DETECT % json.dumps(list(NAMES)) if code == "en" else "",
            # The download button in every language, this one first
            "buttons": "".join(f'<span lang="{c}">{html.escape(app_text(c)["appButton"])}</span>' for c in sorted(NAMES, key=lambda c: c != code)),
            "options": "".join(f'<option lang="{c}" value="{root + path(c) or "./"}"{" selected" if c == code else ""}>{n}</option>' for c, n in NAMES.items()),
        }
        page = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m[1]], template)
        target = DOCS / path(code) / "index.html"
        target.parent.mkdir(exist_ok=True)
        target.write_text(page)
    build_guides()
    (DOCS / "sitemap.xml").write_text(sitemap())
    (DOCS / "robots.txt").write_text(f"User-agent: *\nAllow: /\n\nSitemap: {ADDRESS}sitemap.xml\n")


build()
