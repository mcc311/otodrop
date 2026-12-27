<img src="icon/icon.png" width="96" alt="OtoDrop 圖示">

# OtoDrop

[English](README.md) | 繁體中文

貼上網址，音樂就落到你的 Mac。

OtoDrop 是 macOS 選單列小工具，可以把 YouTube 影片存成 MP3 或 MP4。

![OtoDrop 的影片預覽、兩個下載項目和設定視窗](docs/screenshot.zh-Hant.png)

## 安裝

1. 下載 [OtoDrop.dmg](https://github.com/mcc311/otodrop/releases/latest/download/OtoDrop.dmg)。
2. 打開後，把 OtoDrop 拖進「應用程式」。
3. 打開 OtoDrop，選單列會出現音符圖示。點它，再按「開始準備」，等它完成就可以用了。

準備時會從官方網站下載 [yt-dlp](https://github.com/yt-dlp/yt-dlp) 和 [Deno](https://deno.com)，大約 90 MB，只需要做一次。

需要 macOS 14 以上，Apple 晶片和 Intel 都支援。

**習慣用 Homebrew？** 這樣會一併裝好 `yt-dlp` 和 `deno`，不用另外準備：

```bash
brew install --cask mcc311/tap/otodrop
```

## 使用

1. 複製 YouTube 網址，點選單列上的音符圖示。
2. 確認封面和標題後，按「下載」。
3. 檔案會存到「下載」資料夾。

格式、解析度、音質和開機時自動啟動，都在面板右上角選單的「設定…」裡。

介面支援英文、繁體中文、簡體中文、日文、韓文、西班牙文、法文、德文、義大利文、巴西葡萄牙文和俄文，預設跟隨系統語言，也可以在「設定…」裡自己選。

**突然不能下載？** 通常是 YouTube 改版，更新 yt-dlp 多半就會好。OtoDrop 每天會自動檢查一次，也可以在設定裡按「檢查更新」。如果 yt-dlp 是用 Homebrew 裝的，請改用 `brew upgrade yt-dlp`。

## 隱私

- 打開面板時會讀取剪貼簿。如果是 YouTube 網址，就自動帶入並向 YouTube 讀取影片資訊；其他內容不會使用，也不會儲存或傳送。
- 如果 yt-dlp 是由 OtoDrop 準備的，每天會到 GitHub 檢查一次新版本。
- 不收集任何資料，也沒有廣告或追蹤。

## 移除

結束 OtoDrop，再把它從「應用程式」拖到垃圾桶。想連它下載的工具一起移除，請刪除 `~/Library/Application Support/OtoDrop`。

用 Homebrew 安裝的話：

```bash
brew uninstall --cask --zap otodrop
```

## 自行編譯

需要 Xcode 或 Command Line Tools：

```bash
./build.sh
```

第一次編譯時，也會一併編譯 app 內附的精簡版 ffmpeg。

用 `swift test` 執行測試（需要 Xcode）。測試不需要網路；加上 `OTODROP_LIVE=1` 會實際下載影片來測試。

想新增語言，把 `lang/en.lproj` 複製成 `lang/<語言>.lproj`，再翻譯右邊的文字就可以了。

## 聲明

OtoDrop 與 YouTube、Google 無關，也未獲其認可。請只下載你擁有權利或已獲授權的內容，並遵守網站的服務條款及當地法律。

程式碼以 [MIT](LICENSE) 授權。下載由 [yt-dlp](https://github.com/yt-dlp/yt-dlp) 和 [Deno](https://deno.com) 完成。

App 內附未經修改的 [FFmpeg](https://ffmpeg.org) 和 [LAME](https://lame.sourceforge.io)，以 [LGPL](ffmpeg/licenses) 授權。原始碼會附在每個版本的下載頁，編譯方式請看 [`ffmpeg/build.sh`](ffmpeg/build.sh)。

截圖中的影片是 [Big Buck Bunny](https://peach.blender.org)，© Blender Foundation，以 [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) 授權。
