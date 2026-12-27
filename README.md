<img src="icon/icon.png" width="96" alt="OtoDrop icon">

# OtoDrop

English | [繁體中文](README.zh-Hant.md)

Paste a link, and the music drops onto your Mac.

OtoDrop is a macOS menu bar app that saves YouTube videos as MP3 or MP4. See the [website](https://otodrop.mcc311.me/) for a quick tour.

![OtoDrop showing a video preview, two downloads and the settings window](docs/screenshot.png)

## Install

1. Download [OtoDrop.dmg](https://github.com/mcc311/otodrop/releases/latest/download/OtoDrop.dmg).
2. Open it and drag OtoDrop into Applications.
3. Open OtoDrop. A note icon appears in the menu bar. Click it, then click **Set Up** and wait for it to finish.

Setup downloads [yt-dlp](https://github.com/yt-dlp/yt-dlp) and [Deno](https://deno.com) from their official releases (about 90 MB). It happens only once.

Requires macOS 14 or later, on Apple silicon or Intel.

**Prefer Homebrew?** This also installs `yt-dlp` and `deno`, so there is nothing to set up:

```bash
brew install --cask mcc311/tap/otodrop
```

## Use

1. Copy a YouTube link, then click the note icon in the menu bar.
2. Check the cover and title, then click **Download**.
3. The file is saved to your Downloads folder.

To change the format, resolution or quality, or to open OtoDrop at login, choose **Settings…** from the menu at the top right of the panel.

OtoDrop is available in English, Traditional and Simplified Chinese, Japanese, Korean, Spanish, French, German, Italian, Brazilian Portuguese and Russian. It follows your system language, or you can choose one in **Settings…**.

**Downloads suddenly failing?** YouTube has probably changed something, and a newer yt-dlp usually fixes it. OtoDrop checks for one every day; to check now, click **Check for Updates** in Settings. If you installed yt-dlp with Homebrew, run `brew upgrade yt-dlp` instead.

## Privacy

- Opening the panel reads your clipboard. If it holds a YouTube link, OtoDrop fills it in and asks YouTube for the video's details. Anything else is ignored, and never stored or sent.
- If OtoDrop set up yt-dlp itself, it checks GitHub once a day for a new version.
- No data collection, ads or tracking.

## Uninstall

Quit OtoDrop, then drag it from Applications to the Trash. To remove the tools it downloaded too, delete `~/Library/Application Support/OtoDrop`.

With Homebrew:

```bash
brew uninstall --cask --zap otodrop
```

## Build from source

Requires Xcode or the Command Line Tools:

```bash
./build.sh
```

The first build also compiles the small ffmpeg that ships inside the app.

Run the tests with `swift test` (requires Xcode). They don't need the network; add `OTODROP_LIVE=1` to try real downloads too.

To add a language, copy `lang/en.lproj` to `lang/<language>.lproj` and translate the text on the right-hand side.

## Disclaimer

OtoDrop is not affiliated with or endorsed by YouTube or Google. Download only content you own or have permission to use, and follow the site's terms of service and your local laws.

The code is released under the [MIT License](LICENSE). Downloading is done by [yt-dlp](https://github.com/yt-dlp/yt-dlp) and [Deno](https://deno.com).

The app includes unmodified [FFmpeg](https://ffmpeg.org) and [LAME](https://lame.sourceforge.io), licensed under the [LGPL](ffmpeg/licenses). Their source code is attached to each release, and [`ffmpeg/build.sh`](ffmpeg/build.sh) shows how they are built.

The screenshot shows [Big Buck Bunny](https://peach.blender.org), © Blender Foundation, licensed under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
