# 隱私權政策

[English](PRIVACY.md) | 繁體中文

最後更新：2026 年 12 月 31 日，適用於 OtoDrop 1.3.2。

OtoDrop 不用註冊帳號，沒有廣告和使用分析，也不會回傳當機報告。開發者不會從 app 收到任何資料。不過，OtoDrop 需要連到 YouTube 和 GitHub 才能運作，這些服務會看到你的 IP 位址，就跟平常瀏覽網站一樣。

## App 會傳送什麼

**YouTube（Google）**：面板裡一出現 YouTube 網址，OtoDrop 就會向 YouTube 查詢影片資訊和封面，不會等你按「下載」。按下「下載」後，才會抓取影片或聲音；有打開字幕的話，也會抓字幕。搜尋時，要等你按下 Return、「搜尋 YouTube」，或從 Spotlight 搜尋，關鍵字和 OtoDrop 的語言設定才會送到 YouTube，並載入結果的封面；打字途中不會送出任何內容。OtoDrop 不會登入 YouTube，也不會使用瀏覽器的 cookie。Google 如何處理這些連線，請見 [Google 隱私權政策](https://policies.google.com/privacy?hl=zh-TW)。

**GitHub**：OtoDrop 會在這些時候檢查自己和下載工具 yt-dlp 有沒有新版：

- 每次啟動時
- 使用時，如果距離上次成功檢查超過一天
- 你按下「檢查更新」時

有新版 yt-dlp 會自動下載；新版 OtoDrop 則要等你按下更新按鈕才會下載。這些連線不會包含你的影片網址或下載紀錄。和多數 app 一樣，OtoDrop 自己送出的連線會附上 app 名稱、版本，以及 macOS 的版本資訊。

OtoDrop 自己送出的連線不使用 cookie，也不會存下 GitHub 或 YouTube 的 cookie。1.3.0 和更早的版本會存下 GitHub 的 cookie 和影片封面，1.3.1 啟動時會把這些都刪掉。詳情請見 [GitHub 隱私權聲明](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)（英文）。

## 剪貼簿

打開面板或切回 OtoDrop 的視窗時，OtoDrop 會讀取剪貼簿裡的文字。如果是 YouTube 網址，就會自動填入，並照上面說的方式查詢影片。其他文字一律略過，不會儲存或傳送。

## 留在你 Mac 上的資料

- **下載的檔案**：存在你選的資料夾。檔案裡也會寫入影片的標題、頻道、說明、封面和網址，分享檔案前請留意。
- **設定**：格式、畫質、音質、語言、資料夾，以及上次檢查更新的時間。
- **yt-dlp 更新**：存在 `~/Library/Application Support/OtoDrop`。
- **1.3.0 和更早版本留下的資料**：`~/Library/HTTPStorages` 裡的連線資料，以及 `~/Library/Caches` 裡已清空的快取。
- **yt-dlp 快取**：存在 `~/.cache/yt-dlp`，可能有 YouTube 播放器的技術資料。
- **暫存檔**：下載時產生，包含影片資訊。下載結束就會刪除，沒刪完的會在下次啟動時清掉。

面板上的下載清單只會保留到你結束 OtoDrop 為止。

想清除下載檔案以外的所有資料，請先結束 OtoDrop，把它丟到垃圾桶，再刪除：

```
~/Library/Application Support/OtoDrop
~/Library/Preferences/io.github.mcc311.otodrop.plist
~/Library/HTTPStorages/io.github.mcc311.otodrop
~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies
~/Library/Caches/io.github.mcc311.otodrop
~/.cache/yt-dlp
```

有些項目可能不存在。如果你自己也有在用 yt-dlp，最後一個資料夾是共用的。

## 網站

[otodrop.mcc311.me](https://otodrop.mcc311.me/zh-Hant/) 沒有使用分析和廣告，本身也不設定 cookie。如果你選了語言，瀏覽器會把選擇記在 local storage，不會傳到別的地方。網站放在 GitHub Pages 上，[GitHub 會基於安全考量記錄訪客的 IP 位址](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages)。

## 問題與修改

有問題請到 [GitHub issues](https://github.com/mcc311/otodrop/issues) 提出。那裡的內容是公開的，請不要貼上私人資料。這份政策如有修改，GitHub 上會有完整紀錄。
