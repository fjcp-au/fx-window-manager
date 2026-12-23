import AppKit
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private let log = Log()
    private lazy var snapper = Snapper(log: log)
    private var trustTimer: Timer?
    private var termSource: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unbundled"
        log.write("started, version \(version), pid \(ProcessInfo.processInfo.processIdentifier)")

        NSApp.mainMenu = mainMenu()
        handleTerminate()

        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if AXIsProcessTrustedWithOptions(options) {
            snapper.start()
        } else {
            waitForTrust()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        log.write("stopped")
    }

    /// A click on the Dock icon opens the log.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openLog()
        return false
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: "Open Log", action: #selector(openLog), keyEquivalent: "")
        return menu
    }

    @objc private func openLog() {
        NSWorkspace.shared.open(log.url)
    }

    /// Until Accessibility is granted, no window can be read or moved; check every two seconds and start once it is.
    private func waitForTrust() {
        log.write("waiting for Accessibility access: System Settings > Privacy & Security > Accessibility")

        trustTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard AXIsProcessTrusted(), let self else {
                    return
                }
                timer.invalidate()
                self.trustTimer = nil
                self.log.write("Accessibility access granted")
                self.snapper.start()
            }
        }
    }

    /// `fx-run` stops the running copies with SIGTERM; quit cleanly, so the log says it stopped.
    private func handleTerminate() {
        signal(SIGTERM, SIG_IGN)

        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                self?.log.write("SIGTERM received")
                NSApp.terminate(nil)
            }
        }
        source.resume()
        termSource = source
    }

    private func mainMenu() -> NSMenu {
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Open Log", action: #selector(openLog), keyEquivalent: "l")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide \(AppName.current)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(AppName.current)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let appItem = NSMenuItem()
        appItem.submenu = appMenu

        let menu = NSMenu()
        menu.addItem(appItem)
        return menu
    }
}
