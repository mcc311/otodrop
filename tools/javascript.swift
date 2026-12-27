// Runs a JavaScript file with the engine built into macOS. yt-dlp needs this to read YouTube's download links.
// It answers the way yt-dlp expects from QuickJS (`qjs --script <file>`), so no separate JavaScript program is needed.
import Foundation
import JavaScriptCore

let arguments = CommandLine.arguments.dropFirst()
guard arguments.first == "--script", let path = arguments.last, let script = try? String(contentsOfFile: path, encoding: .utf8) else {
    print("QuickJS-ng version 0.19.0")
    exit(1)   // like qjs --help
}

let context = JSContext()!
context.exceptionHandler = { _, error in
    FileHandle.standardError.write(Data("\(error.map(String.init(describing:)) ?? "Unknown error")\n".utf8))
    exit(1)
}
let log: @convention(block) () -> Void = {
    let line = (JSContext.currentArguments() ?? []).map { "\($0)" }.joined(separator: " ")
    FileHandle.standardOutput.write(Data((line + "\n").utf8))
}
context.setObject(["log": log], forKeyedSubscript: "console" as NSString)
context.evaluateScript(script)
