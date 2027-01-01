# Privacy Policy

English | [繁體中文](PRIVACY.zh-Hant.md)

Last updated: January 1, 2027. Applies to OtoDrop 1.3.3

This policy explains how OtoDrop (“the app”) and its website handle your data. The app requires no account and contains no advertising, analytics or crash reporting. The developer receives no data from the app. To provide its features, the app connects to YouTube and GitHub, which receive your IP address, as with any website you visit.

## Data sent to YouTube

- **Video links:** When a YouTube link is in the panel, the app requests that video's details and cover picture from YouTube. This happens as soon as the link appears, before you click Download.
- **Downloads:** When you click Download, the app retrieves the video or its sound, and its subtitles if you have turned them on.
- **Searches:** When you press Return, click Search YouTube or search from Spotlight, your search text and the app's language setting are sent to YouTube, and the covers of the results are loaded. Nothing is sent while you type.

The app does not sign in to YouTube and does not use your browser's cookies. For how Google handles these requests, see [Google's Privacy Policy](https://policies.google.com/privacy).

## Data sent to GitHub

The app checks for new versions of itself and of yt-dlp, its download tool:

- Each time it starts
- When you use it, if the last successful check was more than a day ago
- When you click Check for Updates

A newer yt-dlp is downloaded automatically. A newer OtoDrop is downloaded only when you click the update button. These requests do not include your links or downloads. As with most apps, the app's own requests include its name and version, and details of your macOS version.

The app's own requests do not use cookies, and the app stores no cookies from GitHub or YouTube. Version 1.3.0 and earlier stored GitHub's cookies and copies of video covers; version 1.3.1 deletes both when it starts. See [GitHub's Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

## Clipboard

When you open the panel or return to an OtoDrop window, the app reads the text on your clipboard. If it is a YouTube link, the app fills it in and requests the video's details as described above. Any other text is ignored and is never stored or sent.

## Data stored on your Mac

- **Downloads:** Stored in the folder you choose. Each file also contains the video's title, channel, description, cover and link, which you should consider before sharing it.
- **Settings:** Format, quality, language, folder and the time of the last update check.
- **yt-dlp updates:** Stored in `~/Library/Application Support/OtoDrop`.
- **Data left by version 1.3.0 and earlier:** Connection data in `~/Library/HTTPStorages` and an emptied cache in `~/Library/Caches`.
- **yt-dlp cache:** Stored in `~/.cache/yt-dlp`. It may contain technical data about YouTube's player.
- **Temporary files:** Created during a download and including the video's details. They are deleted when the download ends, or the next time OtoDrop starts.

The list of downloads in the panel is kept only until you quit OtoDrop.

## Deleting your data

To remove all data except your downloads, quit OtoDrop, move it to the Trash and delete the following items:

```
~/Library/Application Support/OtoDrop
~/Library/Preferences/io.github.mcc311.otodrop.plist
~/Library/HTTPStorages/io.github.mcc311.otodrop
~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies
~/Library/Caches/io.github.mcc311.otodrop
~/.cache/yt-dlp
```

Some of these may not exist. If you also use yt-dlp yourself, it shares the last folder.

## This website

[otodrop.mcc311.me](https://otodrop.mcc311.me/) has no analytics or advertising and sets no cookies of its own. Your choice of language is stored in your browser's local storage and is not sent anywhere. The website is hosted on GitHub Pages, and [GitHub logs visitors' IP addresses for security](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages).

## Changes and contact

If you have questions, please raise them in [GitHub issues](https://github.com/mcc311/otodrop/issues). Issues are public, so do not include private information. The history of changes to this policy is available on GitHub.
