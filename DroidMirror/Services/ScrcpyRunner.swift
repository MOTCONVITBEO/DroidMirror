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
    var mouseUHID: Bool = false
    var gamepadUHID: Bool = false
    var showTouches: Bool = false
    var alwaysOnTop: Bool = false
    var windowBorderless: Bool = false

    var enableAudio: Bool = true
    var audioSource: MirrorAudioSource = .output
    var recordToDesktop: Bool = false

    static var gamingProPreset: MirrorOptions {
        MirrorOptions(
            maxSize: .original,
            bitrate: .mbps16,
            maxFPS: .fps60,
            orientation: .auto,
            turnScreenOff: true,
            stayAwake: true,
            keyboardUHID: true,
            mouseUHID: false,
            gamepadUHID: true,
            showTouches: false,
            alwaysOnTop: false,
            windowBorderless: false,
            enableAudio: true,
            audioSource: .output,
            recordToDesktop: false
        )
    }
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
    var displaySize: VirtualDisplaySize = .landscape720
    var packageName: String = ""
}

// MARK: - Desktop (DeX / PC) Mode Options

enum DesktopMechanism: String, CaseIterable, Identifiable {
    case virtualDisplay = "Cơ chế 1: Màn hình ảo Desktop (Android 10+)"
    case forceMainDisplay = "Cơ chế 2: Ép Desktop trên màn hình chính"

    var id: String { rawValue }
}

enum DesktopResolution: String, CaseIterable, Identifiable {
    case hd1600 = "1600x900"
    case fhd1920 = "1920x1080"
    case qhd2560 = "2560x1440"

    var id: String { rawValue }
}

enum DesktopDPI: Int, CaseIterable, Identifiable {
    case dpi140 = 140
    case dpi160 = 160
    case dpi200 = 200

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .dpi140: return "140 DPI - Siêu rộng"
        case .dpi160: return "160 DPI - Chuẩn Desktop"
        case .dpi200: return "200 DPI - Vừa phải"
        }
    }
}

enum DesktopLandscapeOrientation: String, CaseIterable, Identifiable {
    case deg90 = "90°"
    case deg270 = "270°"

    var id: String { rawValue }

    var cliValue: String {
        switch self {
        case .deg90: return "90"
        case .deg270: return "270"
        }
    }
}

struct DesktopOptions: Equatable {
    var mechanism: DesktopMechanism = .virtualDisplay
    var resolution: DesktopResolution = .fhd1920
    var dpi: DesktopDPI = .dpi160
    var orientation: DesktopLandscapeOrientation = .deg90
    var keyboardUHID: Bool = true
    var turnScreenOff: Bool = true
}

// MARK: - Unified Launch Config

enum ScrcpyModeConfig: Equatable {
    case mirror(MirrorOptions)
    case camera(CameraOptions)
    case virtualDisplay(VirtualDisplayOptions)
    case desktop(DesktopOptions)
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
        case .desktop(let desk):
            return desk.mechanism == .virtualDisplay ? "Desktop DeX (\(target))" : "Force Desktop (\(target))"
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
            if opt.mouseUHID {
                args.append("--mouse=uhid")
            }
            if opt.gamepadUHID {
                args.append("--gamepad=uhid")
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

        case .desktop(let desk):
            switch desk.mechanism {
            case .virtualDisplay:
                args.append("--new-display=\(desk.resolution.rawValue)/\(desk.dpi.rawValue)")
            case .forceMainDisplay:
                args.append("--orientation=\(desk.orientation.cliValue)")
            }
            if desk.keyboardUHID {
                args.append("--keyboard=uhid")
            }
            if desk.turnScreenOff {
                args.append("--turn-screen-off")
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
    @Published private(set) var activeForceDesktopTargets: Set<String> = []
    @Published private(set) var isRunningMagicDesktop: Bool = false
    @Published private(set) var detectedGatewayIP: String? = nil
    @Published private(set) var hotspotStatusMessage: String? = nil

    var isRunningScrcpy: Bool {
        !activeSessions.isEmpty
    }

    private var runningProcesses: [UUID: Process] = [:]
    private var forceDesktopSessionTargets: [UUID: String] = [:]
    private var magicDesktopWaitProcess: Process?
    private var isMagicDesktopCancelled: Bool = false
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

            if case .desktop(let desk) = config.mode, desk.mechanism == .forceMainDisplay {
                self.setDisplayDensitySync(target: config.target, dpi: desk.dpi.rawValue)
                DispatchQueue.main.async {
                    self.forceDesktopSessionTargets[sessionID] = config.target
                    self.activeForceDesktopTargets.insert(config.target)
                }
            }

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
                var resetTarget: String?
                DispatchQueue.main.async {
                    self?.runningProcesses.removeValue(forKey: sessionID)
                    self?.activeSessions.removeAll { $0.id == sessionID }
                    if let target = self?.forceDesktopSessionTargets.removeValue(forKey: sessionID) {
                        self?.activeForceDesktopTargets.remove(target)
                        resetTarget = target
                    }
                    if let target = resetTarget {
                        self?.resetDisplayDensity(target: target)
                    }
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

    // MARK: - Desktop Mode Density Helpers

    private func setDisplayDensitySync(target: String, dpi: Int) {
        guard let adbURL = BinaryLocator.locateADB().url else { return }
        appendLog(source: "Desktop Mode", message: "Đang đặt DPI màn hình chính thành \(dpi) trên \(target)...")

        let process = Process()
        process.executableURL = adbURL
        process.arguments = ["-s", target, "shell", "wm", "density", "\(dpi)"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            appendLog(source: "Desktop Mode", message: "Không thể đặt wm density: \(error.localizedDescription)", isError: true)
        }
    }

    func resetDisplayDensity(target: String) {
        guard let adbURL = BinaryLocator.locateADB().url else { return }
        appendLog(source: "Desktop Mode", message: "Đang khôi phục DPI mặc định (wm density reset) cho \(target)...")

        runOneShotProcess(
            executableURL: adbURL,
            arguments: ["-s", target, "shell", "wm", "density", "reset"],
            source: "Desktop Mode"
        ) { [weak self] exitCode, _ in
            if exitCode == 0 {
                self?.appendLog(source: "Desktop Mode", message: "Đã khôi phục giao diện điện thoại về kích thước gốc.")
            }
        }
    }

    func exitDesktopMode(target: String) {
        let matchingSessionIDs = forceDesktopSessionTargets
            .filter { $0.value == target }
            .map { $0.key }

        if matchingSessionIDs.isEmpty {
            resetDisplayDensity(target: target)
        } else {
            for sessionID in matchingSessionIDs {
                stopSession(id: sessionID)
            }
        }
    }

    // MARK: - Hotspot / Port 5555 Quick Connect

    func connectHotspotPort5555(silent: Bool = false) {
        guard let adbURL = BinaryLocator.locateADB().url else {
            if !silent {
                appendLog(source: "Hotspot", message: "Không tìm thấy binary adb.", isError: true)
            }
            return
        }

        if !silent {
            DispatchQueue.main.async {
                self.isConnecting = true
                self.hotspotStatusMessage = "Đang dò Gateway Hotspot..."
            }
        }

        processQueue.async { [weak self] in
            guard let self = self else { return }

            guard let gatewayIP = self.detectDefaultGatewayIP() else {
                DispatchQueue.main.async {
                    if !silent { self.isConnecting = false }
                    self.detectedGatewayIP = nil
                    if !silent {
                        self.hotspotStatusMessage = "Không tìm thấy Default Gateway."
                        self.appendLog(source: "Hotspot", message: "Không tìm thấy Default Gateway qua /sbin/route.", isError: true)
                    }
                }
                return
            }

            DispatchQueue.main.async {
                self.detectedGatewayIP = gatewayIP
            }

            let target = "\(gatewayIP):5555"
            if !silent {
                self.appendLog(source: "Hotspot", message: "Tìm thấy Gateway \(gatewayIP). Đang kết nối \(target)...")
            }

            let result = self.runSyncCommand(
                executableURL: adbURL,
                arguments: ["connect", target],
                logSource: silent ? nil : "Hotspot"
            )

            let lower = result.output.lowercased()
            let success = result.exitCode == 0 && (lower.contains("connected to") || lower.contains("already connected"))

            DispatchQueue.main.async {
                if !silent { self.isConnecting = false }
                if success {
                    self.hotspotStatusMessage = "Đã kết nối \(target)"
                    if silent {
                        self.appendLog(source: "Hotspot", message: "Tự động nhận diện thiết bị qua Hotspot/5555: \(target)")
                    }
                } else if !silent {
                    self.hotspotStatusMessage = "Không thể kết nối \(target) (hãy bật cổng 5555 trên Droid Companion)"
                }
            }

            self.refreshADBDevices()
        }
    }

    func connectManualAddress(ip: String, portString: String) {
        let cleanIP = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanIP.isEmpty else {
            appendLog(source: "ADB", message: "Vui lòng nhập địa chỉ IP điện thoại.", isError: true)
            return
        }
        let port = Int(portString.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 5555
        connectDevice(ip: cleanIP, port: port)
    }

    // MARK: - Magic Desktop (1-Tap Hotspot / Wi-Fi)

    func cancelMagicDesktop() {
        isMagicDesktopCancelled = true
        if let waitProc = magicDesktopWaitProcess, waitProc.isRunning {
            waitProc.terminate()
        }
        magicDesktopWaitProcess = nil
        DispatchQueue.main.async {
            self.isRunningMagicDesktop = false
        }
        appendLog(source: "Magic Desktop", message: "Đã hủy tiến trình Magic Desktop.")
    }

    func launchMagicDesktop(resolution: DesktopResolution = .fhd1920) {
        guard !isRunningMagicDesktop else { return }

        guard let adbURL = BinaryLocator.locateADB().url else {
            appendLog(source: "Magic Desktop", message: "Không tìm thấy binary adb.", isError: true)
            return
        }
        guard BinaryLocator.locateScrcpy().url != nil else {
            appendLog(source: "Magic Desktop", message: "Không tìm thấy binary scrcpy.", isError: true)
            return
        }

        isMagicDesktopCancelled = false
        DispatchQueue.main.async {
            self.isRunningMagicDesktop = true
        }

        processQueue.async { [weak self] in
            guard let self = self else { return }

            defer {
                DispatchQueue.main.async {
                    self.isRunningMagicDesktop = false
                    self.magicDesktopWaitProcess = nil
                }
            }

            // Bước 1: Tự tìm IP Gateway (IP điện thoại khi phát Wi-Fi Hotspot)
            self.appendLog(source: "Magic Desktop", message: "Bước 1/4: Đang dò IP Gateway mạng Wi-Fi / Hotspot...")
            if let gatewayIP = self.detectDefaultGatewayIP() {
                self.appendLog(source: "Magic Desktop", message: "Tìm thấy Gateway: \(gatewayIP). Đang thử kết nối \(gatewayIP):5555...")
                _ = self.runSyncCommand(executableURL: adbURL, arguments: ["connect", "\(gatewayIP):5555"], logSource: "Magic Desktop")
            } else {
                self.appendLog(source: "Magic Desktop", message: "Không dò được Default Gateway, chuyển sang kiểm tra adb devices...")
            }

            if self.isMagicDesktopCancelled { return }

            // Bước 2: Kiểm tra thiết bị đang kết nối
            self.appendLog(source: "Magic Desktop", message: "Bước 2/4: Đang kiểm tra danh sách thiết bị ADB...")
            var targets = self.parseADBDeviceTargets(from: self.runSyncCommand(executableURL: adbURL, arguments: ["devices"], logSource: nil).output)

            if targets.isEmpty {
                self.appendLog(
                    source: "Magic Desktop",
                    message: "⚠️ Chưa thấy kết nối không dây. Hãy cắm cáp USB trong 3 giây để kích hoạt cổng 5555 lần đầu..."
                )

                let waitProc = Process()
                waitProc.executableURL = adbURL
                waitProc.arguments = ["wait-for-device"]
                waitProc.standardOutput = FileHandle.nullDevice
                waitProc.standardError = FileHandle.nullDevice
                self.magicDesktopWaitProcess = waitProc

                do {
                    try waitProc.run()
                    waitProc.waitUntilExit()
                } catch {
                    self.appendLog(source: "Magic Desktop", message: "Lỗi khi chờ thiết bị USB: \(error.localizedDescription)", isError: true)
                    return
                }
                self.magicDesktopWaitProcess = nil

                if self.isMagicDesktopCancelled { return }

                self.appendLog(source: "Magic Desktop", message: "Đã nhận thiết bị USB! Đang kích hoạt adb tcpip 5555...")
                _ = self.runSyncCommand(executableURL: adbURL, arguments: ["tcpip", "5555"], logSource: "Magic Desktop")
                Thread.sleep(forTimeInterval: 2.0)

                if self.isMagicDesktopCancelled { return }

                if let gatewayIP = self.detectDefaultGatewayIP() {
                    self.appendLog(source: "Magic Desktop", message: "Đang kết nối Wi-Fi tới \(gatewayIP):5555...")
                    _ = self.runSyncCommand(executableURL: adbURL, arguments: ["connect", "\(gatewayIP):5555"], logSource: "Magic Desktop")
                }

                targets = self.parseADBDeviceTargets(from: self.runSyncCommand(executableURL: adbURL, arguments: ["devices"], logSource: nil).output)
            }

            if self.isMagicDesktopCancelled { return }

            guard let targetDevice = targets.first(where: { $0.contains(":5555") }) ?? targets.first else {
                self.appendLog(source: "Magic Desktop", message: "Không tìm thấy thiết bị nào sẵn sàng để khởi chạy.", isError: true)
                return
            }

            DispatchQueue.main.async {
                self.connectedTargets = targets
            }

            // Bước 3: Bật chế độ Desktop & Freeform trên Android (mở khóa cho cả Honor / Android bị ẩn)
            self.appendLog(source: "Magic Desktop", message: "Bước 3/4: Đang mở khóa Desktop Mode & Freeform Windows trên \(targetDevice)...")
            _ = self.runSyncCommand(
                executableURL: adbURL,
                arguments: ["-s", targetDevice, "shell", "settings", "put", "global", "force_desktop_mode_on_external_displays", "1"],
                logSource: "Magic Desktop"
            )
            _ = self.runSyncCommand(
                executableURL: adbURL,
                arguments: ["-s", targetDevice, "shell", "settings", "put", "global", "enable_freeform_support", "1"],
                logSource: "Magic Desktop"
            )

            if self.isMagicDesktopCancelled { return }

            // Bước 4: Khởi chạy màn hình ảo Desktop
            self.appendLog(source: "Magic Desktop", message: "Bước 4/4: Đang mở màn hình ảo Desktop \(resolution.rawValue)...")
            let desktopConfig = DesktopOptions(
                mechanism: .virtualDisplay,
                resolution: resolution,
                dpi: .dpi160,
                orientation: .deg90,
                keyboardUHID: true,
                turnScreenOff: true
            )
            // Magic Desktop yêu cầu --new-display=<width>x<height> --stay-awake --turn-screen-off --keyboard=uhid
            self.launchMagicDesktopScrcpy(target: targetDevice, resolution: resolution, options: desktopConfig)
        }
    }

    private func launchMagicDesktopScrcpy(target: String, resolution: DesktopResolution, options: DesktopOptions) {
        guard let scrcpyURL = BinaryLocator.locateScrcpy().url else { return }

        let sessionID = UUID()
        let arguments = [
            "-s", target,
            "--new-display=\(resolution.rawValue)",
            "--stay-awake",
            "--turn-screen-off",
            "--keyboard=uhid"
        ]
        let session = ActiveScrcpySession(
            id: sessionID,
            target: target,
            title: "Magic Desktop (\(target))",
            startedAt: Date()
        )

        appendLog(source: "scrcpy", message: "Khởi chạy [\(session.title)]: scrcpy \(arguments.joined(separator: " "))")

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
            appendLog(source: "Magic Desktop", message: "Không thể khởi chạy scrcpy: \(error.localizedDescription)", isError: true)
        }
    }

    func exportMagicDesktopScriptToDesktop(resolution: DesktopResolution = .fhd1920) {
        let adbPath = BinaryLocator.locateADB().url?.path ?? "/usr/local/bin/adb"
        let scrcpyPath = BinaryLocator.locateScrcpy().url?.path ?? "/usr/local/bin/scrcpy"
        let scrcpyServerEnv: String
        if let serverPath = BinaryLocator.locateScrcpyServer()?.path {
            scrcpyServerEnv = "export SCRCPY_SERVER_PATH=\"\(serverPath)\"\n"
        } else {
            scrcpyServerEnv = ""
        }

        let scriptContent = """
        #!/bin/zsh
        set -e
        ADB="\(adbPath)"
        SCRCPY="\(scrcpyPath)"
        \(scrcpyServerEnv)
        GATEWAY_IP=$(/sbin/route -n get default 2>/dev/null | awk '/gateway:/ {print $2}' | head -n 1)
        if [ -n "$GATEWAY_IP" ]; then
          "$ADB" connect "$GATEWAY_IP:5555" || true
        fi

        DEVICE_COUNT=$("$ADB" devices | grep -c $'\\tdevice$' || true)
        if [ "$DEVICE_COUNT" -eq 0 ]; then
          echo "Chua thay ket noi khong day. Hay cam cap USB de kich hoat cong 5555..."
          "$ADB" wait-for-device
          "$ADB" tcpip 5555
          sleep 2
          GATEWAY_IP=$(/sbin/route -n get default 2>/dev/null | awk '/gateway:/ {print $2}' | head -n 1)
          if [ -n "$GATEWAY_IP" ]; then
            "$ADB" connect "$GATEWAY_IP:5555" || true
          fi
        fi

        "$ADB" shell settings put global force_desktop_mode_on_external_displays 1
        "$ADB" shell settings put global enable_freeform_support 1
        "$SCRCPY" --new-display=\(resolution.rawValue) --stay-awake --turn-screen-off --keyboard=uhid
        """

        let fileURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent("MagicDesktop.command")

        do {
            try scriptContent.write(to: fileURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fileURL.path)
            appendLog(source: "Magic Desktop", message: "Đã xuất script ra Desktop: \(fileURL.path)")
        } catch {
            appendLog(source: "Magic Desktop", message: "Lỗi xuất MagicDesktop.command: \(error.localizedDescription)", isError: true)
        }
    }

    private func detectDefaultGatewayIP() -> String? {
        let routeURL = URL(fileURLWithPath: "/sbin/route")
        let result = runSyncCommand(executableURL: routeURL, arguments: ["-n", "get", "default"], logSource: nil)
        for line in result.output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("gateway:") {
                let ip = trimmed.replacingOccurrences(of: "gateway:", with: "").trimmingCharacters(in: .whitespaces)
                if !ip.isEmpty {
                    return ip
                }
            }
        }
        return nil
    }

    private func parseADBDeviceTargets(from output: String) -> [String] {
        var targets: [String] = []
        for line in output.components(separatedBy: .newlines) {
            let parts = line.split(whereSeparator: { $0 == "\t" || $0 == " " })
            if parts.count >= 2 && parts[1] == "device" {
                targets.append(String(parts[0]))
            }
        }
        return targets
    }

    private func runSyncCommand(
        executableURL: URL,
        arguments: [String],
        logSource: String?
    ) -> (exitCode: Int32, output: String) {
        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
            let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            let outText = String(data: outData, encoding: .utf8) ?? ""
            let errText = String(data: errData, encoding: .utf8) ?? ""
            let combined = [outText, errText].filter { !$0.isEmpty }.joined(separator: "\n")

            if let source = logSource, !combined.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                appendLog(source: source, message: combined, isError: process.terminationStatus != 0)
            }
            return (process.terminationStatus, combined)
        } catch {
            if let source = logSource {
                appendLog(source: source, message: "Lỗi thực thi: \(error.localizedDescription)", isError: true)
            }
            return (-1, error.localizedDescription)
        }
    }

    // MARK: - Smart ADB & scrcpy Console Router

    func runConsoleCommand(
        _ rawCommand: String,
        selectedTarget: String?,
        onOutput: @escaping (String, Bool) -> Void,
        onComplete: @escaping (Int32) -> Void
    ) -> Process? {
        let trimmed = rawCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            onComplete(0)
            return nil
        }

        let tokens = tokenizeConsoleCommand(trimmed)
        guard !tokens.isEmpty else {
            onComplete(0)
            return nil
        }

        let isScrcpy = tokens[0].lowercased() == "scrcpy"
        let executableURL: URL
        var arguments: [String]
        var environment = ProcessInfo.processInfo.environment

        if isScrcpy {
            guard let scrcpyURL = BinaryLocator.locateScrcpy().url else {
                onOutput("Lỗi: Không tìm thấy binary scrcpy.", true)
                onComplete(-1)
                return nil
            }
            executableURL = scrcpyURL
            arguments = Array(tokens.dropFirst())

            if let adbPath = BinaryLocator.adbPath {
                environment["ADB"] = adbPath
            }
            if let serverURL = BinaryLocator.locateScrcpyServer() {
                environment["SCRCPY_SERVER_PATH"] = serverURL.path
            }

            let hasSerialFlag = arguments.contains("-s") ||
                arguments.contains("--serial") ||
                arguments.contains("-d") ||
                arguments.contains("--select-usb") ||
                arguments.contains("-e") ||
                arguments.contains("--select-tcpip") ||
                arguments.contains("--otg")
            if !hasSerialFlag, let target = selectedTarget, !target.isEmpty {
                arguments.insert(contentsOf: ["-s", target], at: 0)
            }
        } else {
            guard let adbURL = BinaryLocator.locateADB().url else {
                onOutput("Lỗi: Không tìm thấy binary adb.", true)
                onComplete(-1)
                return nil
            }
            executableURL = adbURL
            arguments = tokens[0].lowercased() == "adb" ? Array(tokens.dropFirst()) : tokens

            // Nếu lệnh shell có pipe '|' hoặc ';' thì gộp phần sau "shell" thành 1 chuỗi để Android sh xử lý
            if let shellIndex = arguments.firstIndex(of: "shell"),
               shellIndex + 1 < arguments.count {
                let tailArgs = arguments[(shellIndex + 1)...]
                let needsShellWrap = tailArgs.contains { $0.contains("|") || $0.contains(";") }
                if needsShellWrap {
                    let joinedShellCmd = tailArgs.joined(separator: " ")
                    arguments = Array(arguments[0...shellIndex]) + [joinedShellCmd]
                }
            }

            let globalADBCommands: Set<String> = [
                "devices", "disconnect", "connect", "pair",
                "kill-server", "start-server", "version", "help", "wait-for-device"
            ]
            let firstArg = arguments.first?.lowercased() ?? ""
            let hasSerialFlag = arguments.contains("-s") || arguments.contains("-d") || arguments.contains("-e")
            if !hasSerialFlag,
               !globalADBCommands.contains(firstArg),
               let target = selectedTarget,
               !target.isEmpty {
                arguments.insert(contentsOf: ["-s", target], at: 0)
            }
        }

        let displayCmd = ([executableURL.lastPathComponent] + arguments).joined(separator: " ")
        onOutput("$ \(displayCmd)", false)

        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments
        process.environment = environment

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                onOutput(text, false)
            }
        }

        stderrPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                onOutput(text, true)
            }
        }

        process.terminationHandler = { proc in
            stdoutPipe.fileHandleForReading.readabilityHandler = nil
            stderrPipe.fileHandleForReading.readabilityHandler = nil

            let remOut = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let remErr = stderrPipe.fileHandleForReading.readDataToEndOfFile()

            DispatchQueue.main.async {
                if let text = String(data: remOut, encoding: .utf8), !text.isEmpty {
                    onOutput(text, false)
                }
                if let text = String(data: remErr, encoding: .utf8), !text.isEmpty {
                    onOutput(text, true)
                }
                onComplete(proc.terminationStatus)
            }
        }

        processQueue.async {
            do {
                try process.run()
            } catch {
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                DispatchQueue.main.async {
                    onOutput("Không thể chạy lệnh: \(error.localizedDescription)", true)
                    onComplete(-1)
                }
            }
        }

        return process
    }

    private func tokenizeConsoleCommand(_ command: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var inSingleQuote = false
        var inDoubleQuote = false

        for char in command {
            if char == "'" && !inDoubleQuote {
                inSingleQuote.toggle()
            } else if char == "\"" && !inSingleQuote {
                inDoubleQuote.toggle()
            } else if char.isWhitespace && !inSingleQuote && !inDoubleQuote {
                if !current.isEmpty {
                    tokens.append(expandHomeTilde(current))
                    current = ""
                }
            } else {
                current.append(char)
            }
        }

        if !current.isEmpty {
            tokens.append(expandHomeTilde(current))
        }

        return tokens
    }

    private func expandHomeTilde(_ token: String) -> String {
        if token == "~" {
            return FileManager.default.homeDirectoryForCurrentUser.path
        }
        if token.hasPrefix("~/") {
            let suffix = String(token.dropFirst(2))
            return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(suffix).path
        }
        if let eqRange = token.range(of: "=~/") {
            let prefix = String(token[..<eqRange.lowerBound])
            let suffix = String(token[eqRange.upperBound...])
            let expanded = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(suffix).path
            return "\(prefix)=\(expanded)"
        }
        return token
    }
}
