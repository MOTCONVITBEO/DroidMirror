import Foundation
import Combine

// MARK: - Mirror Mode Options

enum MirrorMaxSize: String, CaseIterable, Identifiable {
    case original = "Nguyên bản"
    case px1920 = "1920px"
    case px1280 = "1280px"
    case px1024 = "1024px"

    var id: String { rawValue }

    var cliValue: String? {
        switch self {
        case .original: return nil
        case .px1920: return "1920"
        case .px1280: return "1280"
        case .px1024: return "1024"
        }
    }
}

enum MirrorBitrate: String, CaseIterable, Identifiable {
    case mbps4 = "4 Mbps"
    case mbps8 = "8 Mbps"
    case mbps16 = "16 Mbps"
    case mbps32 = "32 Mbps"

    var id: String { rawValue }

    var cliValue: String {
        switch self {
        case .mbps4: return "4M"
        case .mbps8: return "8M"
        case .mbps16: return "16M"
        case .mbps32: return "32M"
        }
    }
}

enum MirrorMaxFPS: String, CaseIterable, Identifiable {
    case unlimited = "Không giới hạn"
    case fps30 = "30 FPS"
    case fps60 = "60 FPS"
    case fps120 = "120 FPS"

    var id: String { rawValue }

    var cliValue: String? {
        switch self {
        case .unlimited: return nil
        case .fps30: return "30"
        case .fps60: return "60"
        case .fps120: return "120"
        }
    }
}

enum MirrorOrientation: String, CaseIterable, Identifiable {
    case auto = "Tự động"
    case portrait = "Dọc 0°"
    case landscape = "Ngang 90°"

    var id: String { rawValue }

    var cliValue: String? {
        switch self {
        case .auto: return nil
        case .portrait: return "0"
        case .landscape: return "90"
        }
    }
}

enum MirrorAudioSource: String, CaseIterable, Identifiable {
    case output = "Hệ thống (output)"
    case mic = "Micro (mic)"

    var id: String { rawValue }

    var cliValue: String {
        switch self {
        case .output: return "output"
        case .mic: return "mic"
        }
    }
}

struct MirrorOptions: Equatable {
    var maxSize: MirrorMaxSize = .px1280
    var bitrate: MirrorBitrate = .mbps8
    var maxFPS: MirrorMaxFPS = .fps60
    var orientation: MirrorOrientation = .auto

    var turnScreenOff: Bool = false
    var stayAwake: Bool = true
    var keyboardUHID: Bool = true
    var showTouches: Bool = false
    var alwaysOnTop: Bool = false
    var windowBorderless: Bool = false

    var enableAudio: Bool = true
    var audioSource: MirrorAudioSource = .output
    var recordToDesktop: Bool = false
}

// MARK: - Camera Mode Options

enum CameraFacing: String, CaseIterable, Identifiable {
    case back = "Camera sau (back)"
    case front = "Camera trước (front)"

    var id: String { rawValue }

    var cliValue: String {
        switch self {
        case .back: return "back"
        case .front: return "front"
        }
    }
}

enum CameraSize: String, CaseIterable, Identifiable {
    case hd720 = "1280x720"
    case fhd1080 = "1920x1080"
    case uhd4k = "3840x2160"

    var id: String { rawValue }
}

enum CameraFPS: String, CaseIterable, Identifiable {
    case fps30 = "30 FPS"
    case fps60 = "60 FPS"

    var id: String { rawValue }

    var cliValue: String {
        switch self {
        case .fps30: return "30"
        case .fps60: return "60"
        }
    }
}

struct CameraOptions: Equatable {
    var facing: CameraFacing = .back
    var size: CameraSize = .fhd1080
    var fps: CameraFPS = .fps30
    var includeMic: Bool = false
}

// MARK: - Virtual Display Options

enum VirtualDisplaySize: String, CaseIterable, Identifiable {
    case landscape720 = "1280x720"
    case landscape1080 = "1920x1080"
    case portrait1080 = "1080x2400"

    var id: String { rawValue }
}

struct VirtualDisplayOptions: Equatable {
    var displaySize: VirtualDisplaySize = .landscape1280Fallback
    var packageName: String = ""

    static var landscape1280Fallback: VirtualDisplaySize { .landscape720 }
}

// MARK: - Unified Launch Config

enum ScrcpyModeConfig: Equatable {
    case mirror(MirrorOptions)
    case camera(CameraOptions)
    case virtualDisplay(VirtualDisplayOptions)
}

struct ScrcpyLaunchConfig: Equatable {
    let target: String
    let mode: ScrcpyModeConfig

    var sessionTitle: String {
        switch mode {
        case .mirror:
            return "Mirror (\(target))"
        case .camera(let cam):
            return "Camera \(cam.facing.cliValue) (\(target))"
        case .virtualDisplay(let vd):
            let appLabel = vd.packageName.trimmingCharacters(in: .whitespacesAndNewlines)
            return appLabel.isEmpty ? "Màn hình ảo (\(target))" : "App: \(appLabel)"
        }
    }

    func buildArguments() -> [String] {
        var args = ["-s", target]

        switch mode {
        case .mirror(let opt):
            if let maxSize = opt.maxSize.cliValue {
                args.append(contentsOf: ["--max-size", maxSize])
            }
            args.append(contentsOf: ["--video-bit-rate", opt.bitrate.cliValue])
            if let maxFPS = opt.maxFPS.cliValue {
                args.append(contentsOf: ["--max-fps", maxFPS])
            }
            if let orientation = opt.orientation.cliValue {
                args.append("--orientation=\(orientation)")
            }
            if opt.turnScreenOff {
                args.append("--turn-screen-off")
            }
            if opt.stayAwake {
                args.append("--stay-awake")
            }
            if opt.keyboardUHID {
                args.append("--keyboard=uhid")
            }
            if opt.showTouches {
                args.append("--show-touches")
            }
            if opt.alwaysOnTop {
                args.append("--always-on-top")
            }
            if opt.windowBorderless {
                args.append("--window-borderless")
            }
            if opt.enableAudio {
                args.append("--audio-source=\(opt.audioSource.cliValue)")
            } else {
                args.append("--no-audio")
            }
            if opt.recordToDesktop {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyyMMdd_HHmmss"
                let stamp = formatter.string(from: Date())
                let desktopURL = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Desktop")
                    .appendingPathComponent("DroidMirror_\(stamp).mp4")
                args.append("--record=\(desktopURL.path)")
            }

        case .camera(let cam):
            args.append("--video-source=camera")
            args.append("--camera-facing=\(cam.facing.cliValue)")
            args.append("--camera-size=\(cam.size.rawValue)")
            args.append("--camera-fps=\(cam.fps.cliValue)")
            if cam.includeMic {
                args.append("--audio-source=mic")
            } else {
                args.append("--no-audio")
            }

        case .virtualDisplay(let vd):
            args.append("--new-display=\(vd.displaySize.rawValue)")
            let trimmedPkg = vd.packageName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedPkg.isEmpty {
                args.append("--start-app=\(trimmedPkg)")
            }
        }

        return args
    }
}

// MARK: - Session & Log Models

struct ActiveScrcpySession: Identifiable, Equatable {
    let id: UUID
    let target: String
    let title: String
    let startedAt: Date
}

struct LogEntry: Identifiable, Equatable {
    let id = UUID()
    let timestamp: String
    let source: String
    let message: String
    let isError: Bool
}

// MARK: - Quick Navigation & System Actions

enum ADBQuickAction: String {
    case back = "Quay lại (Back)"
    case home = "Màn hình chính (Home)"
    case recents = "Đa nhiệm (Recents)"
    case notifications = "Mở Thông báo"
    case quickSettings = "Mở Control Center"
    case collapseStatusBar = "Thu gọn thanh trạng thái"
    case power = "Tắt / Bật màn hình"
    case volumeUp = "Tăng âm lượng"
    case volumeDown = "Giảm âm lượng"

    var shellArguments: [String] {
        switch self {
        case .back:
            return ["shell", "input", "keyevent", "4"]
        case .home:
            return ["shell", "input", "keyevent", "3"]
        case .recents:
            return ["shell", "input", "keyevent", "187"]
        case .notifications:
            return ["shell", "cmd", "statusbar", "expand-notifications"]
        case .quickSettings:
            return ["shell", "cmd", "statusbar", "expand-settings"]
        case .collapseStatusBar:
            return ["shell", "cmd", "statusbar", "collapse"]
        case .power:
            return ["shell", "input", "keyevent", "26"]
        case .volumeUp:
            return ["shell", "input", "keyevent", "24"]
        case .volumeDown:
            return ["shell", "input", "keyevent", "25"]
        }
    }
}

// MARK: - Runner

final class ScrcpyRunner: ObservableObject {
    @Published private(set) var logs: [LogEntry] = []
    @Published private(set) var isPairing: Bool = false
    @Published private(set) var isConnecting: Bool = false
    @Published private(set) var isFetchingPackages: Bool = false
    @Published private(set) var isTransferringFile: Bool = false

    @Published private(set) var activeSessions: [ActiveScrcpySession] = []
    @Published private(set) var connectedTargets: [String] = []
    @Published private(set) var pairedServiceNames: Set<String> = []
    @Published private(set) var installedPackages: [String] = []

    var isRunningScrcpy: Bool {
        !activeSessions.isEmpty
    }

    private var runningProcesses: [UUID: Process] = [:]
    private let processQueue = DispatchQueue(label: "com.droidmirror.process", qos: .userInitiated)
    private let quickActionQueue = DispatchQueue(label: "com.droidmirror.quickaction", qos: .userInitiated, attributes: .concurrent)
    private lazy var timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    func appendLog(source: String, message: String, isError: Bool = false) {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let lines = trimmed.components(separatedBy: .newlines)
        DispatchQueue.main.async {
            let timestamp = self.timeFormatter.string(from: Date())
            for line in lines where !line.trimmingCharacters(in: .whitespaces).isEmpty {
                self.logs.append(LogEntry(timestamp: timestamp, source: source, message: line, isError: isError))
            }
            if self.logs.count > 600 {
                self.logs.removeFirst(self.logs.count - 600)
            }
        }
    }

    func clearLogs() {
        DispatchQueue.main.async {
            self.logs.removeAll()
        }
    }

    func resetPairedHistory() {
        DispatchQueue.main.async {
            self.pairedServiceNames.removeAll()
        }
    }

    // MARK: - ADB Pairing & Connecting

    func pairDevice(ip: String, port: Int, pin: String, serviceName: String) {
        let target = "\(ip):\(port)"

        guard !pairedServiceNames.contains(serviceName), !isPairing else {
            return
        }

        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        DispatchQueue.main.async {
            self.isPairing = true
            self.pairedServiceNames.insert(serviceName)
        }

        appendLog(source: "ADB", message: "Phát hiện \(serviceName) tại \(target). Đang ghép đôi...")

        runOneShotProcess(
            executableURL: adbURL,
            arguments: ["pair", target, pin],
            source: "ADB Pair"
        ) { [weak self] exitCode, output in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isPairing = false
                if exitCode != 0 || !output.lowercased().contains("successfully paired") {
                    self.pairedServiceNames.remove(serviceName)
                }
            }
            if exitCode == 0 {
                self.refreshADBDevices()
            }
        }
    }

    func connectDevice(ip: String, port: Int, thenLaunch configBuilder: ((String) -> ScrcpyLaunchConfig)? = nil) {
        let target = "\(ip):\(port)"
        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        DispatchQueue.main.async {
            self.isConnecting = true
        }

        appendLog(source: "ADB", message: "Đang kết nối tới \(target)...")

        runOneShotProcess(
            executableURL: adbURL,
            arguments: ["connect", target],
            source: "ADB Connect"
        ) { [weak self] exitCode, output in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isConnecting = false
            }
            self.refreshADBDevices()
            let lower = output.lowercased()
            if exitCode == 0 && (lower.contains("connected to") || lower.contains("already connected")),
               let builder = configBuilder {
                self.startSession(config: builder(target))
            }
        }
    }

    func refreshADBDevices() {
        guard let adbURL = BinaryLocator.locateADB().url else { return }

        runOneShotProcess(
            executableURL: adbURL,
            arguments: ["devices"],
            source: "ADB",
            logOutput: false
        ) { [weak self] _, output in
            guard let self = self else { return }
            let lines = output.components(separatedBy: .newlines)
            var targets: [String] = []
            for line in lines {
                let parts = line.split(whereSeparator: { $0 == "\t" || $0 == " " })
                if parts.count >= 2 && parts[1] == "device" {
                    targets.append(String(parts[0]))
                }
            }
            DispatchQueue.main.async {
                self.connectedTargets = targets
            }
        }
    }

    // MARK: - Installed Packages (pm list packages -3)

    func fetchInstalledPackages(target: String) {
        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        DispatchQueue.main.async {
            self.isFetchingPackages = true
        }
        appendLog(source: "ADB", message: "Đang lấy danh sách ứng dụng bên thứ 3 trên \(target)...")

        runOneShotProcess(
            executableURL: adbURL,
            arguments: ["-s", target, "shell", "pm", "list", "packages", "-3"],
            source: "ADB Packages",
            logOutput: false
        ) { [weak self] exitCode, output in
            guard let self = self else { return }
            let packages = output
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { $0.hasPrefix("package:") }
                .map { String($0.dropFirst("package:".count)) }
                .sorted()

            DispatchQueue.main.async {
                self.isFetchingPackages = false
                if exitCode == 0 {
                    self.installedPackages = packages
                }
            }

            if exitCode == 0 {
                self.appendLog(source: "ADB", message: "Đã tải \(packages.count) ứng dụng từ \(target).")
            } else {
                self.appendLog(source: "ADB", message: "Không thể lấy danh sách app: \(output)", isError: true)
            }
        }
    }

    // MARK: - Drag & Drop APK Install / File Push

    func handleDroppedFiles(_ urls: [URL], target: String) {
        guard !urls.isEmpty else { return }
        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        DispatchQueue.main.async {
            self.isTransferringFile = true
        }

        let group = DispatchGroup()
        for url in urls {
            group.enter()
            let ext = url.pathExtension.lowercased()
            if ext == "apk" {
                appendLog(source: "APK Install", message: "Đang cài đặt \(url.lastPathComponent) lên \(target)...")
                runOneShotProcess(
                    executableURL: adbURL,
                    arguments: ["-s", target, "install", "-r", url.path],
                    source: "ADB Install"
                ) { _, _ in
                    group.leave()
                }
            } else {
                appendLog(source: "File Push", message: "Đang gửi \(url.lastPathComponent) vào /sdcard/Download/...")
                runOneShotProcess(
                    executableURL: adbURL,
                    arguments: ["-s", target, "push", url.path, "/sdcard/Download/"],
                    source: "ADB Push"
                ) { _, _ in
                    group.leave()
                }
            }
        }

        group.notify(queue: .main) { [weak self] in
            self?.isTransferringFile = false
        }
    }

    // MARK: - Scrcpy Multi-Session Management

    func startSession(config: ScrcpyLaunchConfig) {
        guard let scrcpyURL = BinaryLocator.locateScrcpy().url else {
            appendLog(source: "scrcpy", message: "Không tìm thấy binary scrcpy.", isError: true)
            return
        }

        let sessionID = UUID()
        let arguments = config.buildArguments()
        let session = ActiveScrcpySession(
            id: sessionID,
            target: config.target,
            title: config.sessionTitle,
            startedAt: Date()
        )

        appendLog(source: "scrcpy", message: "Khởi chạy [\(session.title)]: scrcpy \(arguments.joined(separator: " "))")

        processQueue.async { [weak self] in
            guard let self = self else { return }

            let process = Process()
            process.executableURL = scrcpyURL
            process.arguments = arguments

            var env = ProcessInfo.processInfo.environment
            if let adbURL = BinaryLocator.locateADB().url {
                env["ADB"] = adbURL.path
            }
            if let serverURL = BinaryLocator.locateScrcpyServer() {
                env["SCRCPY_SERVER_PATH"] = serverURL.path
            }
            process.environment = env

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                self?.appendLog(source: "scrcpy", message: text, isError: false)
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                self?.appendLog(source: "scrcpy", message: text, isError: true)
            }

            process.terminationHandler = { [weak self] proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                DispatchQueue.main.async {
                    self?.runningProcesses.removeValue(forKey: sessionID)
                    self?.activeSessions.removeAll { $0.id == sessionID }
                }
                self?.appendLog(
                    source: "scrcpy",
                    message: "Phiên [\(session.title)] đã kết thúc (mã thoát: \(proc.terminationStatus))."
                )
            }

            do {
                try process.run()
                DispatchQueue.main.async {
                    self.runningProcesses[sessionID] = process
                    self.activeSessions.append(session)
                }
            } catch {
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                self.appendLog(
                    source: "scrcpy",
                    message: "Không thể khởi chạy scrcpy: \(error.localizedDescription)",
                    isError: true
                )
            }
        }
    }

    func stopSession(id: UUID) {
        guard let process = runningProcesses[id], process.isRunning else {
            DispatchQueue.main.async {
                self.runningProcesses.removeValue(forKey: id)
                self.activeSessions.removeAll { $0.id == id }
            }
            return
        }
        appendLog(source: "scrcpy", message: "Đang dừng phiên scrcpy...")
        process.terminate()
    }

    func stopAllSessions() {
        let processes = Array(runningProcesses.values)
        guard !processes.isEmpty else {
            DispatchQueue.main.async {
                self.activeSessions.removeAll()
            }
            return
        }
        appendLog(source: "scrcpy", message: "Đang dừng tất cả \(processes.count) phiên scrcpy...")
        for process in processes where process.isRunning {
            process.terminate()
        }
    }

    // MARK: - One-Shot Process Helper

    private func runOneShotProcess(
        executableURL: URL,
        arguments: [String],
        source: String,
        logOutput: Bool = true,
        completion: @escaping (Int32, String) -> Void
    ) {
        processQueue.async { [weak self] in
            let process = Process()
            process.executableURL = executableURL
            process.arguments = arguments

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            var collectedOutput = ""
            let outputLock = NSLock()

            stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                outputLock.lock()
                collectedOutput += text
                outputLock.unlock()
                if logOutput {
                    self?.appendLog(source: source, message: text, isError: false)
                }
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                outputLock.lock()
                collectedOutput += text
                outputLock.unlock()
                if logOutput {
                    self?.appendLog(source: source, message: text, isError: true)
                }
            }

            do {
                try process.run()
                process.waitUntilExit()
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil

                let remainingOut = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                if let text = String(data: remainingOut, encoding: .utf8), !text.isEmpty {
                    outputLock.lock()
                    collectedOutput += text
                    outputLock.unlock()
                    if logOutput {
                        self?.appendLog(source: source, message: text, isError: false)
                    }
                }

                let remainingErr = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                if let text = String(data: remainingErr, encoding: .utf8), !text.isEmpty {
                    outputLock.lock()
                    collectedOutput += text
                    outputLock.unlock()
                    if logOutput {
                        self?.appendLog(source: source, message: text, isError: true)
                    }
                }

                completion(process.terminationStatus, collectedOutput)
            } catch {
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                self?.appendLog(
                    source: source,
                    message: "Lỗi thực thi \(executableURL.lastPathComponent): \(error.localizedDescription)",
                    isError: true
                )
                completion(-1, error.localizedDescription)
            }
        }
    }

    // MARK: - Quick Navigation & Screenshot

    func executeQuickAction(_ action: ADBQuickAction, target: String) {
        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        quickActionQueue.async { [weak self] in
            let process = Process()
            process.executableURL = adbURL
            process.arguments = ["-s", target] + action.shellArguments

            let stderrPipe = Pipe()
            process.standardOutput = FileHandle.nullDevice
            process.standardError = stderrPipe

            do {
                try process.run()
                process.waitUntilExit()
                if process.terminationStatus != 0 {
                    let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                    let errMsg = String(data: errData, encoding: .utf8) ?? "Mã lỗi \(process.terminationStatus)"
                    self?.appendLog(source: "Quick Nav", message: "[\(action.rawValue)] thất bại: \(errMsg)", isError: true)
                }
            } catch {
                self?.appendLog(source: "Quick Nav", message: "[\(action.rawValue)] lỗi: \(error.localizedDescription)", isError: true)
            }
        }
    }

    func captureScreenshotToDesktop(target: String) {
        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb.", isError: true)
            return
        }

        appendLog(source: "Screenshot", message: "Đang chụp ảnh màn hình từ \(target)...")

        quickActionQueue.async { [weak self] in
            let process = Process()
            process.executableURL = adbURL
            process.arguments = ["-s", target, "exec-out", "screencap", "-p"]

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            do {
                try process.run()

                let imageData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                guard process.terminationStatus == 0, !imageData.isEmpty else {
                    let errMsg = String(data: errData, encoding: .utf8) ?? "Không có dữ liệu ảnh"
                    self?.appendLog(source: "Screenshot", message: "Chụp màn hình thất bại: \(errMsg)", isError: true)
                    return
                }

                let formatter = DateFormatter()
                formatter.dateFormat = "yyyyMMdd_HHmmss"
                let stamp = formatter.string(from: Date())
                let fileURL = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Desktop")
                    .appendingPathComponent("Android_Screen_\(stamp).png")

                try imageData.write(to: fileURL)
                self?.appendLog(source: "Screenshot", message: "Đã lưu ảnh màn hình ra Desktop: \(fileURL.lastPathComponent)")
            } catch {
                self?.appendLog(source: "Screenshot", message: "Lỗi chụp màn hình: \(error.localizedDescription)", isError: true)
            }
        }
    }
}
