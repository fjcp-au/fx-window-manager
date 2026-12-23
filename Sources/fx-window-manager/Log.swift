import Foundation
import fx_window_manager_core

/// The app's text log, appended to by line. Used from the main thread only.
@MainActor
final class Log {

    let url: URL
    private var handle: FileHandle?

    init() {
        url = LogFile.url(
            environment: ProcessInfo.processInfo.environment,
            home:        FileManager.default.homeDirectoryForCurrentUser,
            appName:     AppName.current
        )

        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !fileManager.fileExists(atPath: url.path) {
            fileManager.createFile(atPath: url.path, contents: nil)
        }

        handle = try? FileHandle(forWritingTo: url)
        _ = try? handle?.seekToEnd()
    }

    /// A line that can't be written is lost: there is nowhere else to say so.
    func write(_ message: String) {
        try? handle?.write(contentsOf: Data(LogFile.line(message, at: Date()).utf8))
    }
}
