import Foundation
import Combine

enum ScrcpyBitrate: String, CaseIterable, Identifiable {
    case low = "4M"
    case medium = "8M"
    case high = "16M"

    var id: String { rawValue }
}

enum ScrcpyResolution: String, CaseIterable, Identifiable {
    case original = "Nguyên bản"
    case hd1280 = "1280px"

    var id: String { rawValue }

    var maxSizeArgument: String? {
        switch self {
        case .original:
            return nil
        case .hd1280:
            return "1280"
        }
    }
}

struct ScrcpyOptions: Equatable {
    var turnScreenOff: Bool = false
    var stayAwake: Bool = true
    var resolution: ScrcpyResolution = .hd1280
    var enableAudio: Bool = true
    var bitrate: ScrcpyBitrate = .medium

    func buildArguments(for target: String) -> [String] {
        var args = ["-s", target]

        if turnScreenOff {
            args.append("--turn-screen-off")
        }
        if stayAwake {
            args.append("--stay-awake")
        }
        if let maxSize = resolution.maxSizeArgument {
            args.append(contentsOf: ["--max-size", maxSize])
        }
        if !enableAudio {
            args.append("--no-audio")
        }
        args.append(contentsOf: ["--video-bit-rate", bitrate.rawValue])

        return args
    }
}

struct LogEntry: Identifiable, Equatable {
    let id = UUID()
    let timestamp: String
    let source: String
    let message: String
    let isError: Bool
}

final class ScrcpyRunner: ObservableObject {
    @Published private(set) var logs: [LogEntry] = []
    @Published private(set) var isPairing: Bool = false
    @Published private(set) var isConnecting: Bool = false
    @Published private(set) var isRunningScrcpy: Bool = false
    @Published private(set) var activeMirrorTarget: String?
    @Published private(set) var connectedTargets: [String] = []
    @Published private(set) var pairedServiceNames: Set<String> = []

    private var scrcpyProcess: Process?
    private let processQueue = DispatchQueue(label: "com.droidmirror.process", qos: .userInitiated)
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
            if self.logs.count > 500 {
                self.logs.removeFirst(self.logs.count - 500)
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

    func pairDevice(ip: String, port: Int, pin: String, serviceName: String) {
        let target = "\(ip):\(port)"

        guard !pairedServiceNames.contains(serviceName), !isPairing else {
            return
        }

        let adbResolution = BinaryLocator.locateADB()
        guard let adbURL = adbResolution.url else {
            appendLog(source: "ADB", message: "Không tìm thấy binary adb. Vui lòng kiểm tra cài đặt.", isError: true)
            return
        }

        DispatchQueue.main.async {
            self.isPairing = true
            self.pairedServiceNames.insert(serviceName)
        }

        appendLog(source: "ADB", message: "Phát hiện thiết bị ghép đôi \(serviceName) tại \(target). Đang chạy adb pair...")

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

    func connectDevice(ip: String, port: Int, autoStartScrcpyWith options: ScrcpyOptions? = nil) {
        let target = "\(ip):\(port)"
        let adbResolution = BinaryLocator.locateADB()
        guard let adbURL = adbResolution.url else {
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
               let options = options {
                self.startScrcpy(target: target, options: options)
            }
        }
    }

    func refreshADBDevices() {
        let adbResolution = BinaryLocator.locateADB()
        guard let adbURL = adbResolution.url else { return }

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

    func startScrcpy(target: String, options: ScrcpyOptions) {
        if isRunningScrcpy {
            stopScrcpy()
        }

        let scrcpyResolution = BinaryLocator.locateScrcpy()
        guard let scrcpyURL = scrcpyResolution.url else {
            appendLog(source: "scrcpy", message: "Không tìm thấy binary scrcpy.", isError: true)
            return
        }

        let arguments = options.buildArguments(for: target)
        appendLog(source: "scrcpy", message: "Khởi chạy: scrcpy \(arguments.joined(separator: " "))")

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
                    self?.scrcpyProcess = nil
                    self?.isRunningScrcpy = false
                    self?.activeMirrorTarget = nil
                }
                self?.appendLog(source: "scrcpy", message: "Phiên scrcpy đã kết thúc (mã thoát: \(proc.terminationStatus)).")
            }

            do {
                try process.run()
                DispatchQueue.main.async {
                    self.scrcpyProcess = process
                    self.isRunningScrcpy = true
                    self.activeMirrorTarget = target
                }
            } catch {
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                self.appendLog(source: "scrcpy", message: "Không thể khởi chạy scrcpy: \(error.localizedDescription)", isError: true)
            }
        }
    }

    func stopScrcpy() {
        guard let process = scrcpyProcess, process.isRunning else {
            DispatchQueue.main.async {
                self.isRunningScrcpy = false
                self.activeMirrorTarget = nil
            }
            return
        }
        appendLog(source: "scrcpy", message: "Đang dừng phiên scrcpy...")
        process.terminate()
    }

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
                self?.appendLog(source: source, message: "Lỗi thực thi \(executableURL.lastPathComponent): \(error.localizedDescription)", isError: true)
                completion(-1, error.localizedDescription)
            }
        }
    }
}
