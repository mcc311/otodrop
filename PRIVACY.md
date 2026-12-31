# Privacy

English | [繁體中文](PRIVACY.zh-Hant.md)

Last updated: 31 December 2026. Describes OtoDrop 1.3.2.

OtoDrop has no accounts, ads, analytics or crash reports. The developer receives nothing from the app. To do its job, it does contact YouTube and GitHub, and those services see your IP address, as with any website you visit.

## What the app sends

**To YouTube (Google).** When a YouTube link is in the panel, OtoDrop asks YouTube for that video's details and cover picture. This happens as soon as the link appears, before you click **Download**. Clicking **Download** fetches the video or its sound, and its subtitles if you turned them on. If you search, the words go to YouTube, with the language OtoDrop is set to, when you press Return or click **Search YouTube**, or search from Spotlight, never while you type. The covers of the results are loaded too. OtoDrop doesn't sign in and doesn't use your browser's cookies. What Google does with these requests is covered by [Google's privacy policy](https://policies.google.com/privacy).

**To GitHub.** OtoDrop checks for new versions of itself and of yt-dlp, its download tool:

- each time it starts
- when you use it and the last successful check was more than a day ago
- when you click **Check for Updates**

A newer yt-dlp is downloaded automatically. A newer OtoDrop is downloaded only when you click the update button. These requests don't include your links or downloads. Like most apps, OtoDrop's own requests include its name and version, and details of your macOS version.

OtoDrop's own requests don't use cookies, and it stores none from GitHub or YouTube. Version 1.3.0 and earlier did store GitHub's cookies, and copies of video covers; 1.3.1 deletes both when it starts. See [GitHub's privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

## Your clipboard

When you open the panel or return to an OtoDrop window, OtoDrop reads the text on your clipboard. If it is a YouTube link, OtoDrop fills it in and looks up the video as described above. Any other text is ignored and never saved or sent.

## What stays on your Mac

- **Your downloads**, in the folder you choose. Each file also contains the video's title, channel, description, cover and link. Keep that in mind if you share the file.
- **Your settings**: format, quality, language, folder and the time of the last update check.
- **yt-dlp updates**, in `~/Library/Application Support/OtoDrop`.
- **Leftovers from version 1.3.0 and earlier**: connection data in `~/Library/HTTPStorages` and an emptied cache in `~/Library/Caches`.
- **yt-dlp's cache**, in `~/.cache/yt-dlp`. It can hold technical data about YouTube's player.
- **Temporary files** during a download, including the video's details. They are deleted when it ends, or the next time OtoDrop starts.

The list of downloads in the panel is kept only until you quit.

To remove everything except your downloads, quit OtoDrop, move it to the Trash and delete these:

```
~/Library/Application Support/OtoDrop
~/Library/Preferences/io.github.mcc311.otodrop.plist
~/Library/HTTPStorages/io.github.mcc311.otodrop
~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies
~/Library/Caches/io.github.mcc311.otodrop
~/.cache/yt-dlp
```

Some may not exist. If you also use yt-dlp yourself, it shares the last folder.

## The website

[otodrop.mcc311.me](https://otodrop.mcc311.me/) has no analytics, ads or cookies of its own. If you pick a language, your browser remembers it in local storage; it isn't sent anywhere. The site is hosted on GitHub Pages, and [GitHub logs visitors' IP addresses for security](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages).

## Questions and changes

Ask in [GitHub issues](https://github.com/mcc311/otodrop/issues). Issues are public, so leave out anything private. If this page changes, its history is on GitHub.
