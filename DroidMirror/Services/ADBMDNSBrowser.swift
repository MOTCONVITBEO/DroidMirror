import Foundation
import Network
import Combine

enum ADBServiceType: String, CaseIterable {
    case pairing = "_adb-tls-pairing._tcp"
    case connect = "_adb-tls-connect._tcp"

    var displayName: String {
        switch self {
        case .pairing:
            return "Ghép đôi QR"
        case .connect:
            return "Wireless Debugging"
        }
    }
}

struct DiscoveredADBDevice: Identifiable, Equatable, Hashable {
    let id: String
    let serviceName: String
    let serviceType: ADBServiceType
    let ipAddress: String
    let port: Int

    var addressString: String {
        "\(ipAddress):\(port)"
    }
}

final class ADBMDNSBrowser: ObservableObject {
    @Published private(set) var pairingDevices: [DiscoveredADBDevice] = []
    @Published private(set) var connectDevices: [DiscoveredADBDevice] = []
    @Published private(set) var isScanning: Bool = false
    @Published private(set) var statusMessage: String = "Đang khởi tạo mDNS..."

    private let queue = DispatchQueue(label: "com.droidmirror.mdns", qos: .userInitiated)
    private var pairingBrowser: NWBrowser?
    private var connectBrowser: NWBrowser?
    private var activeResolvers: [String: NWConnection] = [:]
    private var resolvedDevices: [String: DiscoveredADBDevice] = [:]

    func startScanning() {
        stopScanning()

        DispatchQueue.main.async {
            self.isScanning = true
            self.statusMessage = "Đang quét thiết bị Android trong mạng LAN..."
        }

        pairingBrowser = createBrowser(for: .pairing)
        connectBrowser = createBrowser(for: .connect)

        pairingBrowser?.start(queue: queue)
        connectBrowser?.start(queue: queue)
    }

    func stopScanning() {
        pairingBrowser?.cancel()
        pairingBrowser = nil

        connectBrowser?.cancel()
        connectBrowser = nil

        queue.async {
            for (_, connection) in self.activeResolvers {
                connection.cancel()
            }
            self.activeResolvers.removeAll()
            self.resolvedDevices.removeAll()
            self.publishDevices()
        }

        DispatchQueue.main.async {
            self.isScanning = false
            self.statusMessage = "Đã dừng quét mDNS"
        }
    }

    deinit {
        pairingBrowser?.cancel()
        connectBrowser?.cancel()
        for (_, connection) in activeResolvers {
            connection.cancel()
        }
    }

    private func createBrowser(for serviceType: ADBServiceType) -> NWBrowser {
        let descriptor = NWBrowser.Descriptor.bonjour(type: serviceType.rawValue, domain: "local.")
        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        let browser = NWBrowser(for: descriptor, using: parameters)

        browser.stateUpdateHandler = { [weak self] state in
            guard let self = self else { return }
            DispatchQueue.main.async {
                switch state {
                case .ready:
                    self.isScanning = true
                    self.statusMessage = "Đang lắng nghe mDNS (_adb-tls-pairing & _adb-tls-connect)"
                case .failed(let error):
                    self.statusMessage = "Lỗi mDNS (\(serviceType.displayName)): \(error.localizedDescription)"
                case .waiting(let error):
                    self.statusMessage = "Đang chờ mạng cục bộ: \(error.localizedDescription)"
                default:
                    break
                }
            }
        }

        browser.browseResultsChangedHandler = { [weak self] results, _ in
            self?.handleBrowseResults(results, serviceType: serviceType)
        }

        return browser
    }

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>, serviceType: ADBServiceType) {
        var currentIDs = Set<String>()

        for result in results {
            guard case let .service(name, _, _, _) = result.endpoint else {
                continue
            }
            let deviceID = "\(serviceType.rawValue)|\(name)"
            currentIDs.insert(deviceID)

            if resolvedDevices[deviceID] == nil && activeResolvers[deviceID] == nil {
                resolveEndpoint(result.endpoint, deviceID: deviceID, serviceName: name, serviceType: serviceType)
            }
        }

        let prefix = "\(serviceType.rawValue)|"
        let staleIDs = resolvedDevices.keys.filter { $0.hasPrefix(prefix) && !currentIDs.contains($0) }
        for id in staleIDs {
            resolvedDevices.removeValue(forKey: id)
        }

        let staleResolverIDs = activeResolvers.keys.filter { $0.hasPrefix(prefix) && !currentIDs.contains($0) }
        for id in staleResolverIDs {
            activeResolvers[id]?.cancel()
            activeResolvers.removeValue(forKey: id)
        }

        publishDevices()
    }

    private func resolveEndpoint(
        _ endpoint: NWEndpoint,
        deviceID: String,
        serviceName: String,
        serviceType: ADBServiceType
    ) {
        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.connectionTimeout = 4

        let parameters = NWParameters(tls: nil, tcp: tcpOptions)
        if let ipOptions = parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options {
            ipOptions.version = .v4
        }

        let connection = NWConnection(to: endpoint, using: parameters)
        activeResolvers[deviceID] = connection

        connection.stateUpdateHandler = { [weak self] state in
            guard let self = self else { return }

            switch state {
            case .ready:
                if let remoteEndpoint = connection.currentPath?.remoteEndpoint,
                   let (ip, port) = self.extractIPv4AndPort(from: remoteEndpoint) {
                    let device = DiscoveredADBDevice(
                        id: deviceID,
                        serviceName: serviceName,
                        serviceType: serviceType,
                        ipAddress: ip,
                        port: port
                    )
                    self.resolvedDevices[deviceID] = device
                    self.publishDevices()
                }
                self.activeResolvers.removeValue(forKey: deviceID)
                connection.cancel()

            case .failed, .cancelled:
                self.activeResolvers.removeValue(forKey: deviceID)

            default:
                break
            }
        }

        connection.start(queue: queue)
    }

    private func extractIPv4AndPort(from endpoint: NWEndpoint) -> (String, Int)? {
        guard case let .hostPort(host, port) = endpoint else {
            return nil
        }

        let rawHost: String
        switch host {
        case .ipv4(let ipv4):
            rawHost = ipv4.debugDescription.components(separatedBy: "%").first ?? ipv4.debugDescription
        case .name(let hostname, _):
            rawHost = hostname
        case .ipv6(let ipv6):
            rawHost = ipv6.debugDescription.components(separatedBy: "%").first ?? ipv6.debugDescription
        @unknown default:
            rawHost = host.debugDescription.components(separatedBy: "%").first ?? host.debugDescription
        }

        let portValue = Int(port.rawValue)
        guard !rawHost.isEmpty, portValue > 0 else {
            return nil
        }
        return (rawHost, portValue)
    }

    private func publishDevices() {
        let allDevices = Array(resolvedDevices.values)
        let pairing = allDevices
            .filter { $0.serviceType == .pairing }
            .sorted { $0.serviceName < $1.serviceName }
        let connect = allDevices
            .filter { $0.serviceType == .connect }
            .sorted { $0.serviceName < $1.serviceName }

        DispatchQueue.main.async {
            self.pairingDevices = pairing
            self.connectDevices = connect
        }
    }
}
