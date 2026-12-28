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


def path(code): return "" if code == "en" else code + "/"


def build():
    template = (SITE / "template.html").read_text()
    english = json.loads((SITE / "text/en.json").read_text())
    for code in NAMES:
        text = json.loads((SITE / f"text/{code}.json").read_text())
        assert text.keys() == english.keys(), f"{code}: {text.keys() ^ english.keys()}"
        root = "" if code == "en" else "../"
        values = {key: html.escape(value) for key, value in text.items()}
        # "|" marks where a title without spaces may break
        first, *rest = values["title"].split("|")
        values["title"] = first + "".join(f'<span class="phrase">{part}</span>' for part in rest)
        own_screenshot = DOCS / f"screenshot.{code}.png"
        values |= {
            "code": code, "path": path(code), "root": root,
            "screenshot": own_screenshot.name if own_screenshot.exists() else "screenshot.png",
            "alternates": "\n".join(f'<link rel="alternate" hreflang="{c}" href="{ADDRESS}{path(c)}">' for c in NAMES)
                          + f'\n<link rel="alternate" hreflang="x-default" href="{ADDRESS}">',
            "detect": DETECT % json.dumps(list(NAMES)) if code == "en" else "",
            "options": "".join(f'<option lang="{c}" value="{root + path(c) or "./"}"{" selected" if c == code else ""}>{n}</option>' for c, n in NAMES.items()),
            "links": "".join(f'<a href="{root + path(c) or "./"}" lang="{c}" hreflang="{c}">{n}</a>' for c, n in NAMES.items()),
        }
        page = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m[1]], template)
        target = DOCS / path(code) / "index.html"
        target.parent.mkdir(exist_ok=True)
        target.write_text(page)


build()
