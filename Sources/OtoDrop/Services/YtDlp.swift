import Foundation

/// Runs yt-dlp. Cancelling the surrounding task stops the process.
@MainActor
struct YtDlp {
    struct Output { let status: Int32, output: Data, errors: String }
    let tools: Tools

    /// Waits for yt-dlp to finish and returns everything it printed
    func capture(_ arguments: [String]) async throws -> Output {
        let output = Pipe(), errors = Pipe()
        let process = try launch(arguments, output: output, errors: errors)
        return await withTaskCancellationHandler {
            async let data = inBackground { output.fileHandleForReading.readDataToEndOfFile() }
            async let messages = inBackground { errors.fileHandleForReading.readDataToEndOfFile() }
            let result = await (data, messages)
            return Output(status: await Self.exitStatus(process), output: result.0, errors: String(decoding: result.1, as: UTF8.self))
        } onCancel: { process.terminate() }
    }

    /// Passes on each line as it is printed, then returns the exit status
    func stream(_ arguments: [String], line: (String) -> Void) async throws -> Int32 {
        let output = Pipe()
        let process = try launch(arguments, output: output, errors: output)
        return await withTaskCancellationHandler {
            for await text in Self.lines(of: output.fileHandleForReading) { line(text) }
            return await Self.exitStatus(process)
        } onCancel: { process.terminate() }
    }

    private func launch(_ arguments: [String], output: Pipe, errors: Pipe) throws -> Process {
        guard let ytDlp = tools.ytDlp else { throw UserError(L("OtoDrop is missing a file. Download OtoDrop again.")) }
        let process = tools.process(ytDlp: ytDlp.file, arguments)
        process.standardOutput = output
        process.standardError = errors
        try process.run()
        return process
    }

    private static func exitStatus(_ process: Process) async -> Int32 {
        await inBackground { process.waitUntilExit(); return process.terminationStatus }
    }

    private static func lines(of handle: FileHandle) -> AsyncStream<String> {
        AsyncStream { stream in
            DispatchQueue.global().async {
                var buffer = Data()
                while case let chunk = handle.availableData, !chunk.isEmpty {
                    buffer.append(chunk)
                    while let end = buffer.firstIndex(of: 10) {
                        stream.yield(String(decoding: buffer[buffer.startIndex..<end], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
                        buffer.removeSubrange(buffer.startIndex...end)
                    }
                }
                stream.finish()
            }
        }
    }
}

/// Runs blocking work off the main thread
func inBackground<T>(_ work: @escaping () -> T) async -> T {
    await withCheckedContinuation { done in DispatchQueue.global().async { done.resume(returning: work()) } }
}
