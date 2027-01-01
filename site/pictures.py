"""Draws docs/pictures/ with the app's own words. Needs a Mac. Run: uv run --no-project python site/pictures.py"""
import json
import re
import subprocess
import sys

from build import DOCS, NAMES, SITE, app_strings


def words(code):
    say = app_strings(code)
    title = json.loads((SITE / f"text/{code}.json").read_text())["title"]
    return {"title": re.sub(r"([^|]+)(\||$)", r'<span class="phrase">\1</span>', title) if "|" in title else title,
            "mp3": say["Download %@"].replace("%@", "MP3"), "mp4": say["Download %@"].replace("%@", "MP4"), "open": say["Open in YouTube"],
            "progress": say["Downloading %d%%"].replace("%d%%", "62%"), "done": say["Done · %@"].replace("%@", "MP3"),
            "downloads": say["Downloads"], "audio": say["Audio (MP3)"], "video": say["Video (MP4)"], "best": say["Best"], "subtitles": say["Subtitles"],
            "inside": say["In the video"], "where": say["Save to"], "choose": say["Choose…"],
            "about": say["For videos, in the language spoken. If nobody uploaded subtitles, YouTube’s automatic ones are used."]}


target = sys.argv[1] if len(sys.argv) > 1 else str(DOCS / "pictures")
pictures = [["share", code, words(code)] for code in NAMES] + [[name, code, words(code)] for name in ("readme", "panel", "settings", "failed") for code in ("en", "zh-Hant")]
subprocess.run(["swift", str(SITE / "pictures.swift"), target], input=json.dumps(pictures), text=True, check=True, cwd=SITE.parent)
