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

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // QR Pairing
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

            // Drag & Drop File Transfer & APK Installer
            GroupBox {
                VStack(spacing: 14) {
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

                        VStack(spacing: 10) {
                            Image(systemName: isDropTargeted ? "arrow.down.doc.fill" : "doc.badge.plus")
                                .font(.system(size: 38))
                                .foregroundColor(isDropTargeted ? .accentColor : .secondary)

                            Text("Kéo thả file bất kỳ vào đây")
                                .font(.headline)

                            VStack(spacing: 4) {
                                Text("• File .apk → Tự động cài đặt (adb install -r)")
                                Text("• Ảnh, Video, PDF... → Gửi vào /sdcard/Download/")
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)

                            if let target = selectedTarget {
                                Text("Thiết bị đích: \(target)")
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(.accentColor)
                                    .padding(.top, 4)
                            } else {
                                Text("Chưa chọn thiết bị kết nối ở thanh trên")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                                    .padding(.top, 4)
                            }

                            Button {
                                pickFilesWithPanel()
                            } label: {
                                Label("Hoặc chọn file từ Finder...", systemImage: "folder")
                            }
                            .disabled(selectedTarget == nil)
                            .padding(.top, 4)
                        }
                        .padding(20)
                    }
                    .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                        handleDrop(providers: providers)
                    }
                }
                .padding(8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(14)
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
