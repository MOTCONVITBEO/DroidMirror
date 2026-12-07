import Foundation
import Network
import AppKit
import Combine
import Darwin

final class NoADBServer: ObservableObject {
    @Published private(set) var isRunning: Bool = false
    @Published private(set) var port: UInt16 = 8765
    @Published private(set) var localIPAddress: String = NoADBServer.getLocalIPv4Address() ?? "127.0.0.1"
    @Published private(set) var connectedClientName: String? = nil
    @Published private(set) var latestFrame: NSImage? = nil
    @Published private(set) var framesReceived: Int = 0
    @Published private(set) var statusMessage: String = "Chưa bật WebSocket Server"

    var websocketURLString: String {
        "ws://\(localIPAddress):\(port)"
    }

    private var listener: NWListener?
    private var activeConnection: NWConnection?
    private let queue = DispatchQueue(label: "com.droidmirror.noadb.ws", qos: .userInitiated)
    private var logHandler: ((String, Bool) -> Void)?

    func setLogHandler(_ handler: @escaping (String, Bool) -> Void) {
        self.logHandler = handler
    }

    func start(port: UInt16 = 8765) {
        stop()

        self.port = port
        self.localIPAddress = NoADBServer.getLocalIPv4Address() ?? "127.0.0.1"

        let parameters = NWParameters.tcp
        let wsOptions = NWProtocolWebSocket.Options()
        wsOptions.autoReplyPing = true
        parameters.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)

        do {
            guard let nwPort = NWEndpoint.Port(rawValue: port) else {
                updateStatus("Cổng \(port) không hợp lệ", isError: true)
                return
            }

            let listener = try NWListener(using: parameters, on: nwPort)

            listener.stateUpdateHandler = { [weak self] state in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self.isRunning = true
                        self.statusMessage = "Đang lắng nghe tại \(self.websocketURLString)"
                        self.logHandler?("No-ADB WebSocket Server đang chạy tại \(self.websocketURLString)", false)
                    case .failed(let error):
                        self.isRunning = false
                        self.statusMessage = "Lỗi server: \(error.localizedDescription)"
                        self.logHandler?("Lỗi No-ADB Server: \(error.localizedDescription)", true)
                    case .cancelled:
                        self.isRunning = false
                        self.statusMessage = "Đã dừng WebSocket Server"
                    default:
                        break
                    }
                }
            }

            listener.newConnectionHandler = { [weak self] connection in
                self?.handleNewConnection(connection)
            }

            listener.start(queue: queue)
            self.listener = listener
        } catch {
            updateStatus("Không thể khởi tạo server: \(error.localizedDescription)", isError: true)
        }
    }

    func stop() {
        activeConnection?.cancel()
        activeConnection = nil

        listener?.cancel()
        listener = nil

        DispatchQueue.main.async {
            self.isRunning = false
            self.connectedClientName = nil
            self.latestFrame = nil
            self.framesReceived = 0
            self.statusMessage = "Đã dừng WebSocket Server"
        }
    }

    func refreshLocalIP() {
        DispatchQueue.main.async {
            self.localIPAddress = NoADBServer.getLocalIPv4Address() ?? "127.0.0.1"
            if self.isRunning {
                self.statusMessage = "Đang lắng nghe tại \(self.websocketURLString)"
            }
        }
    }

    // MARK: - Control Commands (Mac -> Android)

    func sendTap(normalizedX: Double, normalizedY: Double) {
        let payload: [String: Any] = [
            "type": "tap",
            "x": clamp01(normalizedX),
            "y": clamp01(normalizedY)
        ]
        sendJSON(payload)
    }

    func sendSwipe(
        startX: Double,
        startY: Double,
        endX: Double,
        endY: Double,
        durationMs: Int = 280
    ) {
        let payload: [String: Any] = [
            "type": "swipe",
            "x1": clamp01(startX),
            "y1": clamp01(startY),
            "x2": clamp01(endX),
            "y2": clamp01(endY),
            "duration": durationMs
        ]
        sendJSON(payload)
    }

    func sendKey(code: String) {
        let payload: [String: Any] = [
            "type": "key",
            "code": code
        ]
        sendJSON(payload)
    }

    private func sendJSON(_ object: [String: Any]) {
        guard let connection = activeConnection else { return }
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: []) else { return }

        let metadata = NWProtocolWebSocket.Metadata(opcode: .text)
        let context = NWConnection.ContentContext(identifier: "controlCommand", metadata: [metadata])

        connection.send(content: data, contentContext: context, isComplete: true, completion: .contentProcessed { [weak self] error in
            if let error = error {
                self?.logHandler?("Lỗi gửi lệnh WebSocket: \(error.localizedDescription)", true)
            }
        })
    }

    // MARK: - Connection Handling

    private func handleNewConnection(_ connection: NWConnection) {
        activeConnection?.cancel()
        activeConnection = connection

        let clientDescription = connection.endpoint.debugDescription

        connection.stateUpdateHandler = { [weak self] state in
            guard let self = self else { return }
            switch state {
            case .ready:
                DispatchQueue.main.async {
                    self.connectedClientName = clientDescription
                    self.framesReceived = 0
                    self.statusMessage = "Đã kết nối Companion: \(clientDescription)"
                }
                self.logHandler?("Companion đã kết nối từ \(clientDescription)", false)
                self.receiveNextMessage(on: connection)

            case .failed(let error):
                self.logHandler?("Kết nối Companion lỗi: \(error.localizedDescription)", true)
                DispatchQueue.main.async {
                    if self.activeConnection === connection {
                        self.connectedClientName = nil
                        self.statusMessage = "Đang lắng nghe tại \(self.websocketURLString)"
                    }
                }

            case .cancelled:
                DispatchQueue.main.async {
                    if self.activeConnection === connection {
                        self.connectedClientName = nil
                        self.statusMessage = self.isRunning
                            ? "Đang lắng nghe tại \(self.websocketURLString)"
                            : "Đã dừng WebSocket Server"
                    }
                }

            default:
                break
            }
        }

        connection.start(queue: queue)
    }

    private func receiveNextMessage(on connection: NWConnection) {
        connection.receiveMessage { [weak self] data, context, _, error in
            guard let self = self else { return }

            if let data = data, !data.isEmpty {
                if let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata {
                    switch metadata.opcode {
                    case .binary:
                        self.handleBinaryFrame(data)
                    case .text:
                        if let text = String(data: data, encoding: .utf8) {
                            self.logHandler?("Companion: \(text)", false)
                        }
                    case .close:
                        connection.cancel()
                        return
                    default:
                        break
                    }
                } else {
                    self.handleBinaryFrame(data)
                }
            }

            if error == nil {
                self.receiveNextMessage(on: connection)
            }
        }
    }

    private func handleBinaryFrame(_ data: Data) {
        guard let image = NSImage(data: data) else { return }
        DispatchQueue.main.async {
            self.latestFrame = image
            self.framesReceived += 1
        }
    }

    private func updateStatus(_ message: String, isError: Bool) {
        DispatchQueue.main.async {
            self.statusMessage = message
        }
        logHandler?(message, isError)
    }

    private func clamp01(_ value: Double) -> Double {
        min(1.0, max(0.0, value))
    }

    // MARK: - Local IPv4 Discovery

    static func getLocalIPv4Address() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return nil
        }
        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family
            guard addrFamily == UInt8(AF_INET) else { continue }

            let flags = Int32(interface.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0
            guard isUp, !isLoopback else { continue }

            let name = String(cString: interface.ifa_name)
            if name == "en0" || name == "en1" || address == nil {
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(
                    interface.ifa_addr,
                    socklen_t(interface.ifa_addr.pointee.sa_len),
                    &hostname,
                    socklen_t(hostname.count),
                    nil,
                    socklen_t(0),
                    NI_NUMERICHOST
                )
                let candidate = String(cString: hostname)
                if !candidate.isEmpty {
                    address = candidate
                    if name == "en0" {
                        break
                    }
                }
            }
        }
        return address
    }
}
