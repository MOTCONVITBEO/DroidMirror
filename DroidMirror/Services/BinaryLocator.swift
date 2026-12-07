import Foundation

struct BinaryResolution {
    let url: URL?
    let source: String

    var isAvailable: Bool {
        url != nil
    }
}

enum BinaryLocator {
    static var adbPath: String? {
        locateADB().url?.path
    }

    static var scrcpyPath: String? {
        locateScrcpy().url?.path
    }

    static func locateADB() -> BinaryResolution {
        locateExecutable(named: "adb")
    }

    static func locateScrcpy() -> BinaryResolution {
        locateExecutable(named: "scrcpy")
    }

    static func locateScrcpyServer() -> URL? {
        let fileManager = FileManager.default
        if let bundledBin = Bundle.main.resourceURL?.appendingPathComponent("bin").appendingPathComponent("scrcpy-server"),
           fileManager.fileExists(atPath: bundledBin.path) {
            return bundledBin
        }

        let candidates = [
            "/usr/local/share/scrcpy/scrcpy-server",
            "/opt/homebrew/share/scrcpy/scrcpy-server"
        ]
        for path in candidates where fileManager.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    static func locateExecutable(named name: String) -> BinaryResolution {
        let fileManager = FileManager.default

        // 1. Bundled inside DroidMirror.app/Contents/Resources/bin/
        if let bundledURL = Bundle.main.resourceURL?
            .appendingPathComponent("bin")
            .appendingPathComponent(name),
           fileManager.isExecutableFile(atPath: bundledURL.path) {
            return BinaryResolution(url: bundledURL, source: "App Bundle")
        }

        // 2. Homebrew on Intel Mac (/usr/local/bin/)
        let intelPath = "/usr/local/bin/\(name)"
        if fileManager.isExecutableFile(atPath: intelPath) {
            return BinaryResolution(url: URL(fileURLWithPath: intelPath), source: "Homebrew (Intel)")
        }

        // 3. Homebrew on Apple Silicon (/opt/homebrew/bin/)
        let appleSiliconPath = "/opt/homebrew/bin/\(name)"
        if fileManager.isExecutableFile(atPath: appleSiliconPath) {
            return BinaryResolution(url: URL(fileURLWithPath: appleSiliconPath), source: "Homebrew (Apple Silicon)")
        }

        return BinaryResolution(url: nil, source: "Không tìm thấy")
    }
}
