import Foundation

public enum LogFile {

    /// `$XDG_STATE_HOME/fx-window-manager/<app name>.txt`, or under `~/.local/state` when it is unset, empty or
    /// relative (the XDG spec says to ignore a relative one). The development build, `fx-window-manager-dev`, so
    /// writes a file of its own beside the installed app's.
    public static func url(environment: [String: String], home: URL, appName: String = "fx-window-manager") -> URL {
        let state = switch environment["XDG_STATE_HOME"] {
        case let xdg? where xdg.hasPrefix("/"): URL(filePath: xdg, directoryHint: .isDirectory)
        default:                                 home.appending(path: ".local/state", directoryHint: .isDirectory)
        }

        return state.appending(path: "fx-window-manager/\(appName).txt", directoryHint: .notDirectory)
    }

    /// `[2026-12-08 21:40:45.123+09:00] message`: local time, to the millisecond, with its offset.
    public static func line(_ message: String, at date: Date, timeZone: TimeZone = .current) -> String {
        "[\(timestamp(date, timeZone: timeZone))] \(message)\n"
    }

    private static func timestamp(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale     = Locale(identifier: "en_US_POSIX")
        formatter.calendar   = Calendar(identifier: .gregorian)
        formatter.timeZone   = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSSxxx"
        return formatter.string(from: date)
    }
}
