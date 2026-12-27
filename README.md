<img src="icon/icon.png" width="96" alt="OtoDrop 圖示">

# OtoDrop

貼上網址，音樂就落到你的 Mac。

OtoDrop 是 macOS 選單列小工具，可以把 YouTube 影片存成 MP3 或 MP4。介面目前只有繁體中文。

*A macOS menu bar app that saves YouTube videos as MP3 or MP4. The interface is in Traditional Chinese only.*

## 安裝

```bash
brew install --cask mcc311/tap/otodrop
```

需要 macOS 14 以上，Apple 晶片和 Intel 都支援。Homebrew 會一併安裝 `yt-dlp`、`ffmpeg` 和 `deno`。

## 使用

1. 複製 YouTube 網址，點選單列上的音符圖示。
2. 確認封面和標題後，按「下載」。
3. 檔案會存到「下載」資料夾。

格式、解析度、音質和開機時自動啟動，都在右上角選單的「設定…」裡。

**突然不能下載？** 通常是 YouTube 改版，更新 yt-dlp 就會好：

```bash
brew upgrade yt-dlp
```

## 隱私

- 打開面板時會讀取剪貼簿。如果是 YouTube 網址，就自動帶入並向 YouTube 讀取影片資訊；其他內容不會使用，也不會儲存或傳送。
- 不收集任何資料，也沒有廣告或追蹤。

## 移除

```bash
brew uninstall --cask --zap otodrop
```

## 自行編譯

需要 Xcode 或 Command Line Tools：

```bash
./build.sh
```

## 聲明

OtoDrop 與 YouTube、Google 無關，也未獲其認可。請只下載你擁有權利或已獲授權的內容，並遵守網站的服務條款及當地法律。

程式碼以 [MIT](LICENSE) 授權。下載與轉檔由 [yt-dlp](https://github.com/yt-dlp/yt-dlp)、[FFmpeg](https://ffmpeg.org) 和 [Deno](https://deno.com) 完成。
