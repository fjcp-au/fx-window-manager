import Foundation
import fx_window_manager_core

// Writes the app icon: `fx-window-manager-icon out.icns` for the bundle, or
// `fx-window-manager-icon out.png [size]` to look at it.

let arguments = CommandLine.arguments.dropFirst()

guard let path = arguments.first else {
    FileHandle.standardError.write(Data("usage: fx-window-manager-icon out.icns | out.png [size]\n".utf8))
    exit(2)
}

let url = URL(filePath: path)
let data: Data

if url.pathExtension == "png" {
    let size = arguments.dropFirst().first.flatMap(Double.init) ?? 1024
    data = AppIcon.png(size: CGFloat(size))
} else {
    data = AppIcon.icns()
}

do {
    try data.write(to: url)
} catch {
    FileHandle.standardError.write(Data("ERROR: can't write \(path): \(error.localizedDescription)\n".utf8))
    exit(1)
}
