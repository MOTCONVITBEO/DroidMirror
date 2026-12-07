import SwiftUI
import AppKit

struct NoADBTabView: View {
    @ObservedObject var server: NoADBServer
    @ObservedObject var windowController: NoADBMirrorWindowController

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // QR & Server Control
            GroupBox {
                VStack(spacing: 12) {
                    HStack {
                        Label("Chế độ Không ADB (Companion)", systemImage: "qrcode.viewfinder")
                            .font(.headline)
                        Spacer()
                        Circle()
                            .fill(server.isRunning ? Color.green : Color.gray)
                            .frame(width: 8, height: 8)
                    }

                    Text("Không cần bật Developer Options hay USB/Wireless Debugging. Mở app DroidMirror Companion trên Android và quét mã QR này.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    if let qrImage = QRCodeGenerator.generateImage(from: server.websocketURLString, size: 200) {
                        Image(nsImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 180, height: 180)
                            .padding(8)
                            .background(Color.white)
                            .cornerRadius(8)
                    }

                    HStack {
                        Text("WebSocket:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(server.websocketURLString)
                            .font(.system(.caption, design: .monospaced).bold())
                            .textSelection(.enabled)
                    }
                    .padding(8)
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(6)

                    HStack(spacing: 8) {
                        Button {
                            if server.isRunning {
                                server.stop()
                            } else {
                                server.start(port: 8765)
                            }
                        } label: {
                            Label(
                                server.isRunning ? "Dừng Server" : "Bật Server (8765)",
                                systemImage: server.isRunning ? "stop.fill" : "play.fill"
                            )
                            .frame(maxWidth: .infinity)
                        }

                        Button {
                            server.refreshLocalIP()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .help("Làm mới địa chỉ IP LAN của máy Mac")
                    }

                    Spacer(minLength: 0)
                }
                .padding(8)
            }
            .frame(width: 330)

            // Status & Mirror Window Launch
            GroupBox {
                VStack(alignment: .leading, spacing: 14) {
                    Label("Trạng thái kết nối & Điều khiển từ xa", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.headline)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Trạng thái Server:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(server.statusMessage)
                                .font(.caption.bold())
                                .foregroundColor(server.isRunning ? .green : .secondary)
                        }

                        HStack {
                            Text("Thiết bị Companion:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(server.connectedClientName ?? "Chưa kết nối")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(server.connectedClientName != nil ? .accentColor : .secondary)
                        }

                        HStack {
                            Text("Khung hình đã nhận:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("\(server.framesReceived)")
                                .font(.system(.caption, design: .monospaced))
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hướng dẫn nhanh:")
                            .font(.caption.bold())
                        Text("1. Cài và mở app DroidMirror Companion trên Android (cùng mạng Wi-Fi).")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("2. Cấp quyền Trợ năng (Accessibility) để Mac có thể bấm/vuốt từ xa.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("3. Quét mã QR bên trái và cấp quyền chia sẻ màn hình.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    HStack {
                        Spacer()
                        Button {
                            if !server.isRunning {
                                server.start(port: 8765)
                            }
                            windowController.open(server: server)
                        } label: {
                            Label("Mở cửa sổ xem màn hình (No-ADB)", systemImage: "macwindow")
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                }
                .padding(8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(14)
    }
}
