import Foundation

/// The bundle's name: `fx-window-manager`, or `fx-window-manager-dev` for the development build `fx-run` makes.
enum AppName {
    static let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "fx-window-manager"
}
