<img src="icon/icon.png" width="96" alt="OtoDrop 圖示">

# OtoDrop

[English](README.md) | 繁體中文

OtoDrop 是免費的 Mac 選單列小工具，能把 YouTube 影片存成 MP3 或 MP4。圖文介紹請看[網站](https://otodrop.mcc311.me/zh-Hant/)。

![OtoDrop 的影片預覽、兩個下載項目和設定視窗](docs/screenshot.zh-Hant.png)

## 安裝

1. 下載 [OtoDrop.dmg](https://github.com/mcc311/otodrop/releases/latest/download/OtoDrop.dmg)。
2. 打開後，把 OtoDrop 拖進「應用程式」。
3. 打開 OtoDrop，點一下選單列上的音符就能用，不用再裝其他東西。找不到音符的話，從 Spotlight 等地方再打開一次 OtoDrop，面板就會出現。

需要 macOS 14 以上，Apple 晶片和 Intel 都支援。

### 用 Homebrew 安裝

```bash
brew install --cask mcc311/tap/otodrop
```

## 使用

1. 複製 YouTube 網址，再點一下選單列上的音符。也可以直接在面板裡打字搜尋 YouTube，再從清單挑一支影片。清單最下面的「在 YouTube 看更多」，會用瀏覽器打開同樣的搜尋。
2. 確認封面和標題，再按「下載 MP3」或「下載 MP4」。
3. 檔案會存進「下載」資料夾，想存到別的地方可以在設定裡改。

也可以全程用鍵盤：在搜尋結果裡按 ↑↓ 選影片，按 → 或 Return 打開；再按 ←→ 選 MP3 或 MP4，按 Return 下載。在 MP3 再按一次 ←，或按 Esc，會回到搜尋結果。只想看影片的話，按 ↑ 選「在 YouTube 開啟」再按 Return，或直接按 ⌘Return。

在 Spotlight 輸入「OtoDrop」，會看到「下載 YouTube 影片」和「搜尋 YouTube」兩個動作，「捷徑」app 裡也有。

MP3 音質、MP4 畫質、字幕、語言和開機自動啟動，都在面板右上角選單的「設定…」裡。

字幕預設關閉。打開後可以放進 MP4，或在旁邊另存一個 SRT 檔。字幕只有一份，語言是影片的原文；沒有人上傳字幕時，會用 YouTube 的自動字幕。

介面有英文、繁體中文、簡體中文、日文、韓文、西班牙文、法文、德文、義大利文、巴西葡萄牙文和俄文，預設跟著系統語言。

### 突然不能下載

多半是 YouTube 改版了。OtoDrop 啟動時會更新下載工具，之後每天更新一次。想馬上更新，請到設定裡按「檢查更新」。

### 更新 OtoDrop

選單列圖示出現小圓點，就是有新版了。打開面板，按「更新到 OtoDrop …」，就會自動裝好並重新打開。用 Homebrew 安裝的也一樣。

1.2.1 以前的版本沒有這個功能，請重新下載，拖進「應用程式」取代舊版。

## 隱私

- 打開面板時，OtoDrop 會讀取剪貼簿。如果有 YouTube 網址，就自動填入，並向 YouTube 查詢影片資訊。其他內容會略過，不會儲存或傳送。
- 每次啟動和每天會到 GitHub 檢查 OtoDrop 和 yt-dlp 有沒有新版本。
- 不蒐集資料，也沒有廣告或追蹤。

詳情請看[隱私權政策](PRIVACY.zh-Hant.md)。

## 移除

結束 OtoDrop，再把它從「應用程式」拖到垃圾桶。想連設定和其他資料一起移除，請刪除[隱私權政策裡列出的檔案](PRIVACY.zh-Hant.md#留在你-mac-上的資料)。

用 Homebrew 安裝的話：

```bash
brew uninstall --cask --zap otodrop
```

## 自行編譯

需要 Xcode 或 Command Line Tools：

```bash
./build.sh
```

第一次編譯時，也會準備 app 內附的工具：編譯精簡版 ffmpeg，並從官方來源下載 Python 和 yt-dlp。

用 `swift test` 執行測試（需要 Xcode）。測試不需要網路；加上 `OTODROP_LIVE=1` 會實際下載影片來測試。

想新增語言，把 `lang/en.lproj` 複製成 `lang/<語言>.lproj`，再翻譯右邊的文字就可以了。網站的文字在 `site/text`，執行 `uv run --no-project python site/build.py` 會產生網頁。

## 聲明

OtoDrop 與 YouTube、Google 無關，也未經它們認可。請只下載你擁有或已取得授權的內容，並遵守網站條款和當地法律。

程式碼以 [MIT](LICENSE) 授權。下載由 [yt-dlp](https://github.com/yt-dlp/yt-dlp) 完成。

App 內附 [yt-dlp](https://github.com/yt-dlp/yt-dlp)、精簡過的 [Python](https://www.python.org)，以及未經修改的 [FFmpeg](https://ffmpeg.org) 和 [LAME](https://lame.sourceforge.io)，[聲明](THIRD-PARTY-NOTICES.md)和[授權條款](tools/licenses)都在專案裡。FFmpeg 和 LAME 以 LGPL 授權，原始碼會附在每個版本的下載頁，編譯方式請看 [`ffmpeg/build.sh`](ffmpeg/build.sh)。

截圖中的影片是 [Big Buck Bunny](https://peach.blender.org)，© Blender Foundation，以 [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) 授權。
