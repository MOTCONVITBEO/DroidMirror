import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct PairingAndTransferTabView: View {
    let serviceName: String
    let pairingPIN: String
    let pairingDevices: [DiscoveredADBDevice]
    let selectedTarget: String?
    @ObservedObject var scrcpyRunner: ScrcpyRunner
    let onRegenerateQR: () -> Void

    @State private var isDropTargeted: Bool = false
    @State private var manualIP: String = ""
    @State private var manualPort: String = "5555"

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Cột trái: QR Pairing (mDNS _adb-tls-pairing._tcp)
            GroupBox {
                VStack(spacing: 12) {
                    HStack {
                        Label("Ghép đôi Wi-Fi (QR Pairing)", systemImage: "qrcode")
                            .font(.headline)
                        Spacer()
                        if scrcpyRunner.isPairing {
                            ProgressView()
                                .scaleEffect(0.6)
                        }
                    }

                    Text("Android → Cài đặt → Tùy chọn nhà phát triển → Gỡ lỗi không dây → Ghép đôi bằng mã QR.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    if let qrImage = QRCodeGenerator.generate(serviceName: serviceName, password: pairingPIN, size: 200) {
                        Image(nsImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 170, height: 170)
                            .padding(8)
                            .background(Color.white)
                            .cornerRadius(8)
                    }

                    VStack(spacing: 4) {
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
                            Text("PIN:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(pairingPIN)
                                .font(.system(.body, design: .monospaced).bold())
                                .textSelection(.enabled)
                        }
                    }
                    .padding(8)
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(6)

                    if !pairingDevices.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Đang phát hiện ghép đôi:")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            ForEach(pairingDevices) { dev in
                                Text("• \(dev.serviceName) (\(dev.addressString))")
                                    .font(.caption2)
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        onRegenerateQR()
                    } label: {
                        Label("Tạo mã QR mới", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                    }

                    Spacer(minLength: 0)
                }
                .padding(8)
            }
            .frame(width: 320)

            // Cột phải: Kết nối Hotspot / Port 5555 + Kéo thả file
            VStack(spacing: 12) {
                // Thẻ Kết nối Hotspot / Port 5555 (Dùng với Droid Companion)
                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Kết nối Hotspot / Port 5555 (Dùng với Droid Companion)", systemImage: "personalhotspot")
                                .font(.headline)
                            Spacer()
                            if let gw = scrcpyRunner.detectedGatewayIP {
                                Text("Gateway: \(gw)")
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                        }

                        HStack(spacing: 10) {
                            Button {
                                scrcpyRunner.connectHotspotPort5555(silent: false)
                            } label: {
                                Label("Tự dò Hotspot & Kết nối (Port 5555)", systemImage: "antenna.radiowaves.left.and.right")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)

                            if let status = scrcpyRunner.hotspotStatusMessage {
                                Text(status)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        HStack(spacing: 8) {
                            Text("IP thủ công:")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            TextField("Ví dụ: 192.168.1.15", text: $manualIP)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: 180)

                            Text("Cổng:")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            TextField("5555", text: $manualPort)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(.caption, design: .monospaced))
                                .frame(width: 65)

                            Button("Kết nối") {
                                scrcpyRunner.connectManualAddress(ip: manualIP, portString: manualPort)
                            }
                            .disabled(manualIP.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Kéo & Thả File / Cài đặt APK
                GroupBox {
                    VStack(spacing: 10) {
                        HStack {
                            Label("Kéo & Thả File / Cài đặt APK", systemImage: "tray.and.arrow.down.fill")
                                .font(.headline)
                            Spacer()
                            if scrcpyRunner.isTransferringFile {
                                ProgressView()
                                    .scaleEffect(0.6)
                            }
                        }

                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(
                                    isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.4),
                                    style: StrokeStyle(lineWidth: 2, dash: [8, 5])
                                )
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(isDropTargeted ? Color.accentColor.opacity(0.1) : Color(NSColor.controlBackgroundColor))
                                )

                            VStack(spacing: 8) {
                                Image(systemName: isDropTargeted ? "arrow.down.doc.fill" : "doc.badge.plus")
                                    .font(.system(size: 30))
                                    .foregroundColor(isDropTargeted ? .accentColor : .secondary)

                                Text("Kéo thả file bất kỳ vào đây")
                                    .font(.subheadline.bold())

                                VStack(spacing: 2) {
                                    Text("• File .apk → Tự động cài đặt (adb install -r)")
                                    Text("• Ảnh, Video, PDF... → Gửi vào /sdcard/Download/")
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)

                                if let target = selectedTarget {
                                    Text("Thiết bị đích: \(target)")
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(.accentColor)
                                } else {
                                    Text("Chưa chọn thiết bị kết nối ở thanh trên")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }

                                Button {
                                    pickFilesWithPanel()
                                } label: {
                                    Label("Hoặc chọn file từ Finder...", systemImage: "folder")
                                }
                                .disabled(selectedTarget == nil)
                            }
                            .padding(14)
                        }
                        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                            handleDrop(providers: providers)
                        }
                    }
                    .padding(8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(14)
        .onAppear {
            scrcpyRunner.connectHotspotPort5555(silent: true)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let target = selectedTarget else {
            scrcpyRunner.appendLog(source: "Transfer", message: "Vui lòng chọn hoặc kết nối thiết bị trước khi thả file.", isError: true)
            return false
        }

        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                group.enter()
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    defer { group.leave() }
                    if let data = item as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        lock.lock()
                        urls.append(url)
                        lock.unlock()
                    } else if let url = item as? URL {
                        lock.lock()
                        urls.append(url)
                        lock.unlock()
                    }
                }
            }
        }

        group.notify(queue: .main) {
            if !urls.isEmpty {
                scrcpyRunner.handleDroppedFiles(urls, target: target)
            }
        }
        return true
    }

    private func pickFilesWithPanel() {
        guard let target = selectedTarget else { return }
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        if panel.runModal() == .OK, !panel.urls.isEmpty {
            scrcpyRunner.handleDroppedFiles(panel.urls, target: target)
        }
    }
}
