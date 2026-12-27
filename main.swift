import SwiftUI
import AppKit
import ServiceManagement

// MARK: - 工具路徑

enum Tools {
    static let dirs = [NSHomeDirectory() + "/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
    static func find(_ name: String) -> String? {
        dirs.map { $0 + "/" + name }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }
    static var missing: [String] { ["yt-dlp", "ffmpeg", "deno"].filter { find($0) == nil } }
}

extension Tools {
    static var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = dirs.joined(separator: ":")
        env["PYTHONUNBUFFERED"] = "1"
        return env
    }
}

/// 只接受 YouTube 的 http(s) 網址
func youtubeURL(_ text: String) -> String? {
    let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !s.contains(where: { $0.isWhitespace }),
          let c = URLComponents(string: s),
          let scheme = c.scheme?.lowercased(), ["http", "https"].contains(scheme),
          let host = c.host?.lowercased(),
          host == "youtu.be" || host == "youtube.com" || host.hasSuffix(".youtube.com"),
          c.path.count > 1
    else { return nil }
    return s
}

// MARK: - 下載設定

struct Options: Equatable {
    var video = false
    var height = 1080        // 0 = 最高
    var quality = "0"        // yt-dlp --audio-quality

    static let heights = [0, 2160, 1440, 1080, 720, 480]
    static let qualities = ["0", "320K", "192K", "128K"]
    static func heightName(_ h: Int) -> String { h == 0 ? "最高" : h == 2160 ? "4K" : "\(h)p" }
    static func qualityName(_ q: String) -> String { q == "0" ? "最佳" : q.replacingOccurrences(of: "K", with: " kbps") }

    var format: String { video ? "MP4" : "MP3" }
    var summary: String { "\(format) · " + (video ? Self.heightName(height) : Self.qualityName(quality)) }

    var arguments: [String] {
        guard video else {
            return ["-f", "bestaudio/best", "-x", "--audio-format", "mp3", "--audio-quality", quality]
        }
        // 先選不超過上限的最高解析度，再優先挑 QuickTime 能播的 H.264 + AAC
        let res = height == 0 ? "res" : "res:\(height)"
        return ["-f", "bv*+ba/b", "-S", "\(res),fps,vcodec:h264,acodec:aac",
                "--merge-output-format", "mp4", "--remux-video", "mp4"]
    }
}

final class Prefs: ObservableObject {
    static let shared = Prefs()
    @Published var options: Options { didSet { save() } }
    private let d = UserDefaults.standard
    init() {
        var o = Options()
        o.video = d.bool(forKey: "video")
        if let h = d.object(forKey: "height") as? Int, Options.heights.contains(h) { o.height = h }
        if let q = d.string(forKey: "quality"), Options.qualities.contains(q) { o.quality = q }
        options = o
    }
    private func save() {
        d.set(options.video, forKey: "video")
        d.set(options.height, forKey: "height")
        d.set(options.quality, forKey: "quality")
    }
}

// MARK: - 影片預覽

struct Preview {
    let url: String
    let title: String
    let channel: String
    let duration: String
    let info: Data          // yt-dlp 的完整資訊，下載時直接沿用
    var cover: NSImage?
}

struct FetchError: Error { let message: String }

/// 解析 yt-dlp -J 的輸出
func parsePreview(_ data: Data, url: String) -> Result<Preview, FetchError> {
    guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        return .failure(FetchError(message: "讀不到影片資訊"))
    }
    if o["_type"] as? String == "playlist" { return .failure(FetchError(message: "這是播放清單或頻道，請貼單一影片的網址")) }
    if o["is_live"] as? Bool == true { return .failure(FetchError(message: "直播進行中，結束後才能下載")) }
    let total = Int((o["duration"] as? NSNumber)?.doubleValue ?? 0)
    let (h, m, s) = (total / 3600, total / 60 % 60, total % 60)
    let duration = total == 0 ? "" : h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    return .success(Preview(url: url, title: o["title"] as? String ?? url,
                            channel: o["channel"] as? String ?? o["uploader"] as? String ?? "",
                            duration: duration, info: data, cover: nil))
}

func coverURL(_ info: Data) -> URL? {
    guard let o = try? JSONSerialization.jsonObject(with: info) as? [String: Any],
          let id = o["id"] as? String else { return nil }
    return URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg")
}

struct Cover: View {
    let image: NSImage?
    var body: some View {
        Color.primary.opacity(0.08)
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if let image { Image(nsImage: image).resizable().scaledToFill() }
                else { Image(systemName: "music.note").foregroundStyle(.secondary) }
            }
            .clipped()
            .accessibilityLabel("封面")
    }
}

// MARK: - 下載工作

final class Job: ObservableObject, Identifiable {
    enum State: Equatable { case running, converting, done, failed(String), cancelled }
    let id = UUID()
    let url: String
    let preview: Preview
    let options: Options
    @Published var title: String
    @Published var progress = 0.0
    @Published var state: State = .running
    @Published var file: String?
    let process = Process()

    init(_ preview: Preview, _ options: Options) { self.preview = preview; self.options = options; url = preview.url; title = preview.title }
    var active: Bool { state == .running || state == .converting }
}

final class Store: ObservableObject {
    static let shared = Store()
    @Published var jobs: [Job] = []
    @Published var activeCount = 0
    let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]

    /// reuseInfo：沿用預覽時抓到的資訊；重試時改為重新讀取
    func start(_ preview: Preview, _ options: Options, reuseInfo: Bool = true) {
        let url = preview.url
        guard let tool = Tools.find("yt-dlp") else { return }
        if jobs.contains(where: { $0.url == url && $0.active && $0.options.video == options.video }) { return }
        let job = Job(preview, options)
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("otodrop-" + job.id.uuidString)
        let p = job.process
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = [
            "--ignore-config", "--no-playlist", "--encoding", "utf-8",
            "--force-overwrites", "--embed-metadata", "--embed-thumbnail",
            "--no-simulate", "--progress", "--newline",
            "--progress-template", "download:@P %(progress._percent_str)s %(info.vcodec)s",
            "--print", "before_dl:@T %(title)s",
            "--print", "post_process:@C",
            "--print", "after_move:@F %(filepath)s",
            "-P", folder.path, "-P", "temp:" + temp.path, "-o", "%(title).150B [%(id)s].%(ext)s",
        ]
        p.arguments! += options.arguments
        let infoFile = temp.appendingPathComponent("info.json")
        if reuseInfo,
           (try? FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)) != nil,
           (try? preview.info.write(to: infoFile)) != nil {
            p.arguments! += ["--load-info-json", infoFile.path]
        } else {
            p.arguments! += ["--", url]
        }
        p.environment = Tools.environment
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        p.standardInput = FileHandle.nullDevice

        jobs.insert(job, at: 0)
        do { try p.run() } catch {
            job.state = .failed(error.localizedDescription)
            try? FileManager.default.removeItem(at: temp)
            return
        }
        activeCount += 1

        DispatchQueue.global().async {
            var buffer = Data()
            var lastError: String?
            while true {
                let chunk = pipe.fileHandleForReading.availableData
                if chunk.isEmpty { break }
                buffer.append(chunk)
                while let nl = buffer.firstIndex(of: 10) {
                    let line = String(decoding: buffer[buffer.startIndex..<nl], as: UTF8.self)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    buffer.removeSubrange(buffer.startIndex...nl)
                    if line.hasPrefix("ERROR:") {
                        lastError = String(line.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                    } else {
                        DispatchQueue.main.async { self.handle(line, job) }
                    }
                }
            }
            p.waitUntilExit()
            try? FileManager.default.removeItem(at: temp)
            DispatchQueue.main.async {
                self.activeCount -= 1
                if job.state == .cancelled { return }
                if p.terminationStatus == 0, job.file != nil {
                    job.progress = 1
                    job.state = .done
                } else {
                    job.state = .failed(lastError ?? "下載失敗（代碼 \(p.terminationStatus)）")
                }
            }
        }
    }

    private func handle(_ line: String, _ job: Job) {
        guard job.active else { return }
        let value = String(line.dropFirst(3))
        if line.hasPrefix("@T ") { job.title = value }
        else if line.hasPrefix("@F ") { job.file = value }
        else if line.hasPrefix("@C") { job.state = .converting }
        else if line.hasPrefix("@P ") {
            let parts = value.split(separator: " ")
            guard let first = parts.first, let n = Double(first.replacingOccurrences(of: "%", with: "")) else { return }
            // 影片會分成畫面和聲音兩個檔案下載：畫面佔前 90%，聲音佔後 10%
            if !job.options.video { job.progress = n / 100 }
            else if parts.last == "none" { job.progress = 0.9 + n / 1000 }
            else { job.progress = n / 100 * 0.9 }
        }
    }

    func cancel(_ job: Job) {
        job.state = .cancelled
        if job.process.isRunning { job.process.terminate() }
    }
    func retry(_ job: Job) {
        jobs.removeAll { $0.id == job.id }
        start(job.preview, job.options, reuseInfo: false)
    }
    func clearFinished() { jobs.removeAll { !$0.active } }
    func stopAll() { jobs.filter { $0.active }.forEach(cancel) }
}

// MARK: - 畫面

/// 自己畫的進度條；value 為 nil 時來回跑動
struct Bar: View {
    let value: Double?
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.12))
                if let value {
                    Capsule().fill(Color.accentColor)
                        .frame(width: geo.size.width * min(max(value, 0), 1))
                } else {
                    TimelineView(.periodic(from: .now, by: 1.0 / 30)) { context in
                        let t = context.date.timeIntervalSinceReferenceDate
                        Capsule().fill(Color.accentColor)
                            .frame(width: geo.size.width * 0.3)
                            .offset(x: geo.size.width * 0.7 * (0.5 - 0.5 * cos(t * 3)))
                    }
                }
            }
        }
        .frame(height: 5)
        .accessibilityElement()
        .accessibilityLabel("進度")
        .accessibilityValue(value.map { "\(Int($0 * 100))%" } ?? "處理中")
    }
}

struct JobRow: View {
    @ObservedObject var job: Job
    let store = Store.shared

    var body: some View {
        HStack(spacing: 8) {
            Cover(image: job.preview.cover).frame(width: 64, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 4))
            VStack(alignment: .leading, spacing: 3) {
                Text(job.title).lineLimit(1).truncationMode(.middle).help(job.title)
                switch job.state {
                case .running where job.progress == 0:
                    Bar(value: nil)
                    caption("準備下載中…")
                case .running:
                    Bar(value: job.progress)
                    caption("下載中 \(Int(job.progress * 100))%")
                case .converting:
                    Bar(value: nil)
                    caption(job.options.video ? "合併成 MP4 中…" : "轉成 MP3 中…")
                case .done: caption("完成 · \(job.options.format)")
                case .cancelled: caption("已取消")
                case .failed(let message):
                    Text(message).font(.caption).foregroundStyle(.red).lineLimit(3).help(message)
                }
            }
            Spacer(minLength: 0)
            switch job.state {
            case .running, .converting:
                icon("xmark.circle", "取消") { store.cancel(job) }
            case .done:
                icon("folder", "在 Finder 顯示") {
                    if let f = job.file {
                        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: f)])
                    }
                }
            case .failed, .cancelled:
                icon("arrow.clockwise", "重試") { store.retry(job) }
            }
        }
    }
    func caption(_ s: String) -> some View { Text(s).font(.caption).foregroundStyle(.secondary) }
    func icon(_ name: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: name) }
            .buttonStyle(.borderless).help(label).accessibilityLabel(label)
    }
}

final class PanelModel: ObservableObject {
    enum Fetch { case idle, loading, ready(Preview), failed(String) }
    @Published var text = "" { didSet { if text != oldValue { scheduleFetch() } } }
    @Published var fetch: Fetch = .idle
    @Published var missing = Tools.missing
    private var lastClip = ""
    private var process: Process?
    private var token = UUID()

    var preview: Preview? { if case .ready(let p) = fetch { return p }; return nil }

    /// 打開面板時，若剪貼簿是新的 YouTube 網址就自動帶入
    func refresh() {
        let wasMissing = !missing.isEmpty
        missing = Tools.missing
        if wasMissing && missing.isEmpty { scheduleFetch() }
        guard let s = NSPasteboard.general.string(forType: .string),
              let url = youtubeURL(s), url != lastClip else { return }
        lastClip = url
        text = url
    }

    /// 網址一變就取消上一次的讀取；稍等一下再抓，避免打字時一直重抓
    func scheduleFetch() {
        token = UUID()
        if let p = process, p.isRunning { p.terminate() }
        process = nil
        guard missing.isEmpty, let url = youtubeURL(text) else { fetch = .idle; return }
        fetch = .loading
        let mine = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if self.token == mine { self.load(url, mine) }
        }
    }

    private func load(_ url: String, _ mine: UUID) {
        guard let tool = Tools.find("yt-dlp") else { fetch = .failed("找不到 yt-dlp"); return }
        let p = Process(), out = Pipe(), err = Pipe()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = ["--ignore-config", "--no-playlist", "--playlist-items", "1", "--no-warnings",
                       "--socket-timeout", "15", "--encoding", "utf-8", "-J", "--", url]
        p.environment = Tools.environment
        p.standardOutput = out
        p.standardError = err
        p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { fetch = .failed(error.localizedDescription); return }
        process = p
        DispatchQueue.global().async {
            let data = out.fileHandleForReading.readDataToEndOfFile()
            let errors = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            p.waitUntilExit()
            var result: Result<Preview, FetchError>
            if p.terminationStatus == 0 {
                result = parsePreview(data, url: url)
            } else {
                let line = errors.split(separator: "\n").last { $0.hasPrefix("ERROR:") }
                result = .failure(FetchError(message: line.map { $0.dropFirst(6).trimmingCharacters(in: .whitespaces) } ?? "讀不到影片資訊"))
            }
            if case .success(var v) = result, let u = coverURL(v.info) {
                v.cover = (try? Data(contentsOf: u)).flatMap { NSImage(data: $0) }
                result = .success(v)
            }
            DispatchQueue.main.async {
                guard self.token == mine else { return }
                switch result {
                case .success(let v): self.fetch = .ready(v)
                case .failure(let e): self.fetch = .failed(e.message)
                }
            }
        }
    }
}

/// 開機（登入）時自動啟動
final class LoginItem: ObservableObject {
    @Published var enabled = false
    @Published var note: String?
    init() { refresh() }
    func refresh() {
        let status = SMAppService.mainApp.status
        enabled = status == .enabled || status == .requiresApproval
        note = status == .requiresApproval ? "請到「系統設定 → 一般 → 登入項目」允許 OtoDrop" : nil
    }
    func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refresh()
        } catch {
            refresh()
            note = "設定失敗：\(error.localizedDescription)"
        }
    }
}

struct SettingsView: View {
    @ObservedObject var prefs = Prefs.shared
    @StateObject private var login = LoginItem()

    var body: some View {
        Form {
            Section("下載") {
                Picker("類型", selection: $prefs.options.video) {
                    Text("音訊（MP3）").tag(false)
                    Text("影片（MP4）").tag(true)
                }
                .pickerStyle(.segmented)
                if prefs.options.video {
                    Picker("解析度", selection: $prefs.options.height) {
                        ForEach(Options.heights, id: \.self) { Text(Options.heightName($0)).tag($0) }
                    }
                    hint("影片沒有這個解析度時，會選最接近的。超過 1080p 的影片，QuickTime 可能無法播放。")
                } else {
                    Picker("音質", selection: $prefs.options.quality) {
                        ForEach(Options.qualities, id: \.self) { Text(Options.qualityName($0)).tag($0) }
                    }
                    hint("YouTube 原始音訊通常只有 128–160 kbps，選 320 kbps 只會讓檔案變大。")
                }
            }
            Section("一般") {
                Toggle("開機時自動啟動", isOn: Binding(get: { login.enabled }, set: { login.set($0) }))
                if let note = login.note { Text(note).font(.caption).foregroundStyle(.orange) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 290)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in login.refresh() }
    }
    func hint(_ s: String) -> some View { Text(s).font(.caption).foregroundStyle(.secondary) }
}

enum SettingsWindow {
    private static var window: NSWindow?
    static func show() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            w.title = "OtoDrop 設定"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct Panel: View {
    @ObservedObject var store = Store.shared
    @ObservedObject var model: PanelModel
    @ObservedObject var prefs = Prefs.shared
    /// 有 uv 就用 uv 裝 yt-dlp，其餘用 Homebrew
    var installCommand: String {
        var brew = model.missing, parts: [String] = []
        if brew.contains("yt-dlp"), Tools.find("uv") != nil {
            brew.removeAll { $0 == "yt-dlp" }
            parts.append("uv tool install 'yt-dlp[default]'")
        }
        if !brew.isEmpty { parts.append("brew install " + brew.joined(separator: " ")) }
        return parts.joined(separator: " && ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("OtoDrop").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Button("設定…") { SettingsWindow.show() }
                    Button("打開下載資料夾") { NSWorkspace.shared.open(store.folder) }
                    if store.jobs.count > store.activeCount { Button("清除下載紀錄") { store.clearFinished() } }
                    Divider()
                    Button("結束 OtoDrop") { NSApp.terminate(nil) }
                } label: { Image(systemName: "list.bullet") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .help("選單").accessibilityLabel("選單")
            }
            if !model.missing.isEmpty { installHint }
            HStack(spacing: 6) {
                TextField("貼上 YouTube 網址", text: $model.text)
                    .textFieldStyle(.roundedBorder).onSubmit(submit)
                if !model.text.isEmpty {
                    Button { model.text = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.borderless).foregroundStyle(.secondary)
                        .help("清除").accessibilityLabel("清除")
                }
            }
            if !model.text.isEmpty && youtubeURL(model.text) == nil {
                Text("這不是 YouTube 網址").font(.caption).foregroundStyle(.red)
            }
            previewArea
            if !store.jobs.isEmpty {
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.jobs) { JobRow(job: $0) }
                    }
                }
                .frame(height: min(CGFloat(store.jobs.count) * 60, 200))
            }
        }
        .padding(14)
        .frame(width: 340)
        .onAppear { model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            model.refresh()
        }
    }

    @ViewBuilder var previewArea: some View {
        switch model.fetch {
        case .idle: EmptyView()
        case .loading:
            VStack(alignment: .leading, spacing: 6) {
                Bar(value: nil)
                Text("讀取影片資訊中…").font(.caption).foregroundStyle(.secondary)
            }
        case .failed(let message):
            HStack {
                Text(message).font(.caption).foregroundStyle(.red).lineLimit(3).help(message)
                Spacer(minLength: 0)
                Button("重試") { model.scheduleFetch() }.controlSize(.small)
            }
        case .ready(let p):
            VStack(alignment: .leading, spacing: 8) {
                Cover(image: p.cover)
                    .frame(width: 312, height: 175.5)   // 固定尺寸：選單列面板會把可伸縮的高度壓成 0
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(alignment: .bottomTrailing) {
                        if !p.duration.isEmpty {
                            Text(p.duration).font(.caption2.monospacedDigit()).foregroundStyle(.white)
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 4)).padding(6)
                        }
                    }
                Text(p.title).font(.headline).lineLimit(2).fixedSize(horizontal: false, vertical: true).help(p.title)
                if !p.channel.isEmpty { Text(p.channel).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                Button(action: submit) { Text("下載 \(prefs.options.summary)").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }
        }
    }

    var installHint: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("缺少 \(model.missing.joined(separator: "、"))，請先在終端機安裝：").font(.callout)
            HStack {
                Text(installCommand).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                Spacer()
                Button("複製") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(installCommand, forType: .string)
                }.controlSize(.small)
            }
        }
    }

    /// 只有預覽出來之後才會下載
    func submit() {
        guard model.missing.isEmpty, let p = model.preview else { return }
        store.start(p, prefs.options)
        model.text = ""
    }
}

/// 上次下載到一半就結束 app 時，會留下暫存資料夾
func removeLeftovers() {
    let fm = FileManager.default
    let items = (try? fm.contentsOfDirectory(at: fm.temporaryDirectory, includingPropertiesForKeys: nil)) ?? []
    for item in items where item.lastPathComponent.hasPrefix("otodrop-") { try? fm.removeItem(at: item) }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) { removeLeftovers() }
    func applicationWillTerminate(_ notification: Notification) { Store.shared.stopAll() }
}

struct OtoDropApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @ObservedObject var store = Store.shared
    @StateObject var model = PanelModel()

    var body: some Scene {
        MenuBarExtra {
            Panel(model: model)
        } label: {
            Group {
                if store.activeCount > 0 { Image(systemName: "arrow.down.circle.fill") }
                else { Image(nsImage: menuBarIcon()) }
            }
                .accessibilityLabel("OtoDrop")
        }
        .menuBarExtraStyle(.window)
    }
}

OtoDropApp.main()
