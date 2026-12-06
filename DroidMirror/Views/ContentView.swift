import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var mdnsBrowser = ADBMDNSBrowser()
    @StateObject private var scrcpyRunner = ScrcpyRunner()

    @State private var serviceName: String = ContentView.generateServiceName()
    @State private var pairingPIN: String = ContentView.generatePIN()
    @State private var options = ScrcpyOptions()

    @State private var adbResolution = BinaryLocator.locateADB()
    @State private var scrcpyResolution = BinaryLocator.locateScrcpy()

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()

            HStack(alignment: .top, spacing: 16) {
                qrPairingSection
                    .frame(width: 320)

                Divider()

                devicesAndOptionsSection
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(16)

            Divider()
            liveLogSection
                .frame(height: 190)
        }
        .onAppear {
            adbResolution = BinaryLocator.locateADB()
            scrcpyResolution = BinaryLocator.locateScrcpy()
            mdnsBrowser.startScanning()
            scrcpyRunner.refreshADBDevices()
        }
        .onDisappear {
            mdnsBrowser.stopScanning()
            scrcpyRunner.stopScrcpy()
        }
        .onChange(of: mdnsBrowser.pairingDevices) { devices in
            handleDiscoveredPairingDevices(devices)
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "iphone.radiowaves.left.and.right")
                .font(.title2)
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text("DroidMirror")
                    .font(.headline)
                Text(mdnsBrowser.statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            binaryBadge(title: "adb", resolution: adbResolution)
            binaryBadge(title: "scrcpy", resolution: scrcpyResolution)

            Button {
                adbResolution = BinaryLocator.locateADB()
                scrcpyResolution = BinaryLocator.locateScrcpy()
                mdnsBrowser.startScanning()
                scrcpyRunner.refreshADBDevices()
            } label: {
                Label("Quét lại", systemImage: "arrow.clockwise")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func binaryBadge(title: String, resolution: BinaryResolution) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(resolution.isAvailable ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            Text("\(title): \(resolution.source)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(6)
    }

    // MARK: - QR Pairing Section

    private var qrPairingSection: some View {
        GroupBox {
            VStack(spacing: 14) {
                HStack {
                    Label("Ghép đôi nhanh (QR)", systemImage: "qrcode")
                        .font(.headline)
                    Spacer()
                    if scrcpyRunner.isPairing {
                        ProgressView()
                            .scaleEffect(0.6)
                    }
                }

                Text("Trên Android: Cài đặt → Tùy chọn nhà phát triển → Gỡ lỗi không dây → Ghép đôi thiết bị bằng mã QR.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                if let qrImage = QRCodeGenerator.generate(serviceName: serviceName, password: pairingPIN, size: 220) {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 200, height: 200)
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.gray.opacity(0.15))
                        .frame(width: 200, height: 200)
                        .overlay(Text("Không tạo được QR").font(.caption))
                }

                VStack(spacing: 6) {
                    HStack {
                        Text("Service:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(serviceName)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }

                    HStack {
                        Text("Mã PIN:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(pairingPIN)
                            .font(.system(.body, design: .monospaced).bold())
                            .textSelection(.enabled)
                    }
                }
                .padding(10)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)

                if !mdnsBrowser.pairingDevices.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Đang thấy thiết bị ghép đôi:")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ForEach(mdnsBrowser.pairingDevices) { device in
                            Text("• \(device.serviceName) (\(device.addressString))")
                                .font(.caption2)
                                .foregroundColor(.accentColor)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    regeneratePairingCredentials()
                } label: {
                    Label("Tạo mã QR mới", systemImage: "arrow.triangle.2.circlepath")
                        .frame(maxWidth: .infinity)
                }

                Spacer(minLength: 0)
            }
            .padding(8)
        }
    }

    // MARK: - Devices & Scrcpy Options

    private var devicesAndOptionsSection: some View {
        VStack(spacing: 14) {
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Thiết bị Wi-Fi sẵn sàng", systemImage: "wifi")
                            .font(.headline)
                        Spacer()
                        if scrcpyRunner.isConnecting {
                            ProgressView()
                                .scaleEffect(0.6)
                        }
                        if scrcpyRunner.isRunningScrcpy {
                            Button {
                                scrcpyRunner.stopScrcpy()
                            } label: {
                                Label("Dừng chiếu", systemImage: "stop.circle.fill")
                            }
                            .tint(.red)
                        }
                    }

                    if mdnsBrowser.connectDevices.isEmpty && scrcpyRunner.connectedTargets.isEmpty {
                        VStack(spacing: 6) {
                            Text("Chưa tìm thấy thiết bị nào qua mDNS (_adb-tls-connect._tcp).")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("Hãy bật \"Gỡ lỗi không dây\" (Wireless Debugging) trên điện thoại Android cùng mạng Wi-Fi.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 90)
                    } else {
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(mdnsBrowser.connectDevices) { device in
                                    discoveredDeviceRow(device)
                                }

                                ForEach(scrcpyRunner.connectedTargets, id: \.self) { target in
                                    if !mdnsBrowser.connectDevices.contains(where: { $0.addressString == target }) {
                                        connectedTargetRow(target)
                                    }
                                }
                            }
                        }
                        .frame(minHeight: 90, maxHeight: 150)
                    }
                }
                .padding(8)
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Cấu hình scrcpy", systemImage: "slider.horizontal.3")
                        .font(.headline)

                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("Tắt màn hình điện thoại (--turn-screen-off)", isOn: $options.turnScreenOff)
                            Toggle("Giữ điện thoại luôn thức (--stay-awake)", isOn: $options.stayAwake)
                            Toggle("Truyền âm thanh (tắt để thêm --no-audio)", isOn: $options.enableAudio)
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Độ phân giải tối đa")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $options.resolution) {
                                    ForEach(ScrcpyResolution.allCases) { res in
                                        Text(res.rawValue).tag(res)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 210)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Bitrate video")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $options.bitrate) {
                                    ForEach(ScrcpyBitrate.allCases) { rate in
                                        Text(rate.rawValue).tag(rate)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(width: 210)
                            }
                        }
                    }
                }
                .padding(8)
            }
        }
    }

    private func discoveredDeviceRow(_ device: DiscoveredADBDevice) -> some View {
        let isAlreadyConnected = scrcpyRunner.connectedTargets.contains(device.addressString)
        let isMirroringThis = scrcpyRunner.isRunningScrcpy && scrcpyRunner.activeMirrorTarget == device.addressString

        return HStack(spacing: 10) {
            Image(systemName: "smartphone")
                .foregroundColor(isAlreadyConnected ? .green : .accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(device.serviceName)
                    .font(.subheadline.weight(.medium))
                Text(device.addressString)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isMirroringThis {
                Button("Đang chiếu • Dừng") {
                    scrcpyRunner.stopScrcpy()
                }
                .tint(.red)
            } else {
                Button("Kết nối") {
                    scrcpyRunner.connectDevice(ip: device.ipAddress, port: device.port)
                }

                Button("Kết nối & Chiếu") {
                    scrcpyRunner.connectDevice(
                        ip: device.ipAddress,
                        port: device.port,
                        autoStartScrcpyWith: options
                    )
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }

    private func connectedTargetRow(_ target: String) -> some View {
        let isMirroringThis = scrcpyRunner.isRunningScrcpy && scrcpyRunner.activeMirrorTarget == target

        return HStack(spacing: 10) {
            Image(systemName: "cable.connector")
                .foregroundColor(.green)

            VStack(alignment: .leading, spacing: 2) {
                Text("Thiết bị ADB đã kết nối")
                    .font(.subheadline.weight(.medium))
                Text(target)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isMirroringThis {
                Button("Đang chiếu • Dừng") {
                    scrcpyRunner.stopScrcpy()
                }
                .tint(.red)
            } else {
                Button("Chiếu màn hình") {
                    scrcpyRunner.startScrcpy(target: target, options: options)
                }
            }
        }
        .padding(8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }

    // MARK: - Live Log Section

    private var liveLogSection: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Nhật ký trực tiếp (ADB & scrcpy)", systemImage: "terminal")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)

                Spacer()

                Button("Sao chép") {
                    copyLogsToPasteboard()
                }
                .font(.caption)

                Button("Xóa log") {
                    scrcpyRunner.clearLogs()
                }
                .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(scrcpyRunner.logs) { entry in
                            HStack(alignment: .top, spacing: 6) {
                                Text("[\(entry.timestamp)]")
                                    .foregroundColor(.secondary)
                                Text("[\(entry.source)]")
                                    .foregroundColor(entry.isError ? .orange : .accentColor)
                                Text(entry.message)
                                    .foregroundColor(entry.isError ? .red : .primary)
                                    .textSelection(.enabled)
                            }
                            .font(.system(size: 11, design: .monospaced))
                            .id(entry.id)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color(NSColor.textBackgroundColor))
                .onChange(of: scrcpyRunner.logs.count) { _ in
                    if let lastID = scrcpyRunner.logs.last?.id {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private func handleDiscoveredPairingDevices(_ devices: [DiscoveredADBDevice]) {
        for device in devices {
            scrcpyRunner.pairDevice(
                ip: device.ipAddress,
                port: device.port,
                pin: pairingPIN,
                serviceName: device.serviceName
            )
        }
    }

    private func regeneratePairingCredentials() {
        serviceName = ContentView.generateServiceName()
        pairingPIN = ContentView.generatePIN()
        scrcpyRunner.resetPairedHistory()
    }

    private func copyLogsToPasteboard() {
        let text = scrcpyRunner.logs
            .map { "[\($0.timestamp)] [\($0.source)] \($0.message)" }
            .joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private static func generateServiceName() -> String {
        let suffix = String(format: "%04X", Int.random(in: 0...0xFFFF))
        return "DroidMirror-\(suffix)"
    }

    private static func generatePIN() -> String {
        String(format: "%06d", Int.random(in: 0...999999))
    }
}
