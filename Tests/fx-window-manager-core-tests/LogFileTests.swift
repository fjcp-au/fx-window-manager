import Foundation
import Testing
import fx_window_manager_core

@Suite struct LogFileTests {

    private let home = URL(filePath: "/Users/someone", directoryHint: .isDirectory)

    @Test func defaultsUnderLocalState() {
        #expect(LogFile.url(environment: [:], home: home).path == "/Users/someone/.local/state/fx-window-manager/fx-window-manager.txt")
    }

    @Test func followsXDGStateHome() {
        let url = LogFile.url(environment: ["XDG_STATE_HOME": "/tmp/state"], home: home)
        #expect(url.path == "/tmp/state/fx-window-manager/fx-window-manager.txt")
    }

    @Test func theDevelopmentBuildHasItsOwnFile() {
        let url = LogFile.url(environment: [:], home: home, appName: "fx-window-manager-dev")
        #expect(url.path == "/Users/someone/.local/state/fx-window-manager/fx-window-manager-dev.txt")
    }

    @Test(arguments: ["", "relative/state"])
    func ignoresAnEmptyOrRelativeXDGStateHome(value: String) {
        let url = LogFile.url(environment: ["XDG_STATE_HOME": value], home: home)
        #expect(url.path == "/Users/someone/.local/state/fx-window-manager/fx-window-manager.txt")
    }

    @Test func lineHasLocalTimeWithItsOffset() {
        let date      = Date(timeIntervalSince1970: 1_796_733_645.123)   // 2026-12-08 12:40:45.123 UTC
        let tokyo     = TimeZone(identifier: "Asia/Tokyo")!
        let newYork   = TimeZone(identifier: "America/New_York")!

        #expect(LogFile.line("started", at: date, timeZone: tokyo)   == "[2026-12-08 21:40:45.123+09:00] started\n")
        #expect(LogFile.line("started", at: date, timeZone: newYork) == "[2026-12-08 07:40:45.123-05:00] started\n")
    }
}
