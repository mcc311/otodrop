# 隱私權政策

[English](PRIVACY.md) | 繁體中文

最後更新：2027 年 1 月 1 日，適用於 OtoDrop 1.3.3

本政策說明 OtoDrop（以下稱「本 app」）與其網站如何處理您的資料。本 app 不需要帳號，沒有廣告或分析工具，也不會回傳當機報告；開發者不會從本 app 收到任何資料。為了提供功能，本 app 會連線至 YouTube 與 GitHub，這些服務會取得您的 IP 位址，與您瀏覽一般網站時相同。

## 傳送至 YouTube 的資料

- **影片連結：** 面板中出現 YouTube 連結時，本 app 會立即向 YouTube 查詢該影片的資訊與封面，不待您按下「下載」。
- **下載：** 按下「下載」後，本 app 會取得影片或聲音；若您已開啟字幕，也會取得字幕。
- **搜尋：** 您按下 Return 或「搜尋 YouTube」，或從 Spotlight 搜尋時，搜尋文字與本 app 的語言設定會傳送至 YouTube，並載入搜尋結果的封面。輸入過程中不會傳送任何內容。

本 app 不會登入 YouTube，也不會使用您瀏覽器的 cookie。Google 如何處理這些連線，請參閱 [Google 隱私權政策](https://policies.google.com/privacy?hl=zh-TW)。

## 傳送至 GitHub 的資料

本 app 會在下列時機，檢查本 app 與下載工具 yt-dlp 是否有新版本：

- 每次啟動時
- 使用時，若距離上次成功檢查已超過一天
- 您按下「檢查更新」時

新版 yt-dlp 會自動下載；新版 OtoDrop 僅在您按下更新按鈕後才會下載。這些連線不包含您的影片連結或下載內容。與多數 app 相同，本 app 自行發出的連線會附上 app 名稱、版本與 macOS 的版本資訊。

本 app 自行發出的連線不使用 cookie，也不會儲存 GitHub 或 YouTube 的 cookie。1.3.0 及更早版本曾儲存 GitHub 的 cookie 與影片封面的副本，1.3.1 會在啟動時將兩者刪除。詳情請參閱 [GitHub 隱私權聲明](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)（英文）。

## 剪貼簿

您開啟面板或切換回 OtoDrop 的視窗時，本 app 會讀取剪貼簿中的文字。若內容為 YouTube 連結，本 app 會自動填入，並依前述方式查詢影片。其他文字一律忽略，不會儲存或傳送。

## 儲存在您 Mac 上的資料

- **下載的檔案：** 儲存於您選擇的資料夾。檔案中也包含影片的標題、頻道、說明、封面與連結，分享檔案前請留意。
- **設定：** 格式、畫質、音質、語言、資料夾，以及上次檢查更新的時間。
- **yt-dlp 更新：** 儲存於 `~/Library/Application Support/OtoDrop`。
- **1.3.0 及更早版本留下的資料：** `~/Library/HTTPStorages` 中的連線資料，以及 `~/Library/Caches` 中已清空的快取。
- **yt-dlp 快取：** 儲存於 `~/.cache/yt-dlp`，可能包含 YouTube 播放器的技術資料。
- **暫存檔：** 下載期間產生，包含影片資訊。下載結束時會刪除，未刪除者會在 OtoDrop 下次啟動時清除。

面板中的下載清單僅保留至您結束 OtoDrop 為止。

## 刪除資料

如需移除下載檔案以外的所有資料，請結束 OtoDrop，將其移至垃圾桶，再刪除下列項目：

```
~/Library/Application Support/OtoDrop
~/Library/Preferences/io.github.mcc311.otodrop.plist
~/Library/HTTPStorages/io.github.mcc311.otodrop
~/Library/HTTPStorages/io.github.mcc311.otodrop.binarycookies
~/Library/Caches/io.github.mcc311.otodrop
~/.cache/yt-dlp
```

部分項目可能不存在。若您自行使用 yt-dlp，最後一個資料夾為兩者共用。

## 本網站

[otodrop.mcc311.me](https://otodrop.mcc311.me/zh-Hant/) 沒有分析工具或廣告，本身也不設定 cookie。您選擇的語言會儲存在瀏覽器的 local storage 中，不會傳送至其他地方。網站由 GitHub Pages 代管，[GitHub 會基於安全考量記錄訪客的 IP 位址](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages)。

## 政策變更與聯絡方式

如有疑問，請至 [GitHub issues](https://github.com/mcc311/otodrop/issues) 提出。該處內容為公開，請勿張貼私人資料。本政策的變更紀錄可在 GitHub 查閱。
