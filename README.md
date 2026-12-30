<img src="icon/icon.png" width="96" alt="OtoDrop icon">

# OtoDrop

English | [繁體中文](README.zh-Hant.md)

OtoDrop is a free Mac menu bar app that saves YouTube videos as MP3 or MP4. See the [website](https://otodrop.mcc311.me/) for pictures and a short guide.

![OtoDrop showing a video preview, two downloads and the settings window](docs/screenshot.png)

## Install

1. Download [OtoDrop.dmg](https://github.com/mcc311/otodrop/releases/latest/download/OtoDrop.dmg).
2. Open it and drag OtoDrop into Applications.
3. Open OtoDrop and click the note in your menu bar. There's nothing else to install. If you can't find the note, open OtoDrop again, for example from Spotlight, and the panel appears.

Requires macOS 14 or later, on Apple silicon or Intel.

### Homebrew

```bash
brew install --cask mcc311/tap/otodrop
```

## Use

1. Copy a YouTube link, then click the note in your menu bar. Or type a few words there to search YouTube, and pick a video from the list. **More on YouTube**, at the end of the list, opens the same search in your browser.
2. Check the cover and title, then click **Download MP3** or **Download MP4**.
3. The file is saved to your Downloads folder, or another folder you choose in **Settings…**.

The keyboard works too. In the search results, press ↑ or ↓ to pick a video and → or Return to open it. Then press ← or → to choose MP3 or MP4 and Return to download. ← from MP3, or Escape, goes back to the results. To watch the video instead, press ↑ to select **Open in YouTube** and then Return, or press ⌘Return.

In Spotlight, type "OtoDrop" to find two actions, **Download YouTube Video** and **Search YouTube**. The Shortcuts app has them too.

MP3 and MP4 quality, subtitles, language and opening at login are all in **Settings…**, in the menu at the top right of the panel.

Subtitles are off at first. OtoDrop can put them in the MP4 or save them next to it as an SRT file. You get one set, in the language spoken in the video: the uploaded subtitles, or YouTube's automatic ones if there are none.

OtoDrop comes in English, Traditional and Simplified Chinese, Japanese, Korean, Spanish, French, German, Italian, Brazilian Portuguese and Russian. It uses your system language unless you pick another.

### If downloads stop working

YouTube has probably changed something. OtoDrop updates its download tool by itself, at launch and once a day. If you can't wait, click **Check for Updates** in Settings.

### Updating OtoDrop

A dot on the menu bar icon means a new version is out. Open the panel and click **Update to OtoDrop …**. OtoDrop installs it and opens again. This also works if you installed it with Homebrew.

Version 1.2.1 and earlier can't do this: download the new version and drag it into Applications to replace the old one.

## Privacy

- When you open the panel, OtoDrop reads your clipboard. If it finds a YouTube link, it fills it in and asks YouTube for the video's details. Anything else is ignored, never stored or sent.
- At launch and once a day, it checks GitHub for new versions of OtoDrop and yt-dlp.
- There is no data collection, advertising or tracking.

Details are in the [privacy policy](PRIVACY.md).

## Uninstall

Quit OtoDrop, then drag it from Applications to the Trash. To remove its settings and other data too, delete the [files listed in the privacy policy](PRIVACY.md#what-stays-on-your-mac).

With Homebrew:

```bash
brew uninstall --cask --zap otodrop
```

## Build from source

Requires Xcode or the Command Line Tools:

```bash
./build.sh
```

The first build also prepares the tools that ship inside the app: it compiles a small ffmpeg, and downloads Python and yt-dlp from their official releases.

Run the tests with `swift test` (requires Xcode). They don't need the network; add `OTODROP_LIVE=1` to try real downloads too.

To add a language, copy `lang/en.lproj` to `lang/<language>.lproj` and translate the text on the right-hand side. The website's text is in `site/text`; `uv run --no-project python site/build.py` builds the pages.

## Disclaimer

OtoDrop is not affiliated with or endorsed by YouTube or Google. Download only content you own or have permission to use, and follow the site's terms of service and your local laws.

The code is released under the [MIT License](LICENSE). Downloading is done by [yt-dlp](https://github.com/yt-dlp/yt-dlp).

The app includes [yt-dlp](https://github.com/yt-dlp/yt-dlp), a trimmed [Python](https://www.python.org) and unmodified [FFmpeg](https://ffmpeg.org) and [LAME](https://lame.sourceforge.io); see the [notices](THIRD-PARTY-NOTICES.md) and [licenses](tools/licenses). FFmpeg and LAME are licensed under the LGPL: their source code is attached to each release, and [`ffmpeg/build.sh`](ffmpeg/build.sh) shows how they are built.

The screenshot shows [Big Buck Bunny](https://peach.blender.org), © Blender Foundation, licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
