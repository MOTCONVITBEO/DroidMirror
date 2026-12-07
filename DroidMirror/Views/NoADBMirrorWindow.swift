import Foundation
import AppKit
import SwiftUI

final class NoADBMirrorWindowController: NSObject, ObservableObject, NSWindowDelegate {
    @Published private(set) var isWindowOpen: Bool = false

    private var window: NSWindow?

    func open(server: NoADBServer) {
        let rootView = NoADBMirrorWindowView(server: server)

        if let existingWindow = window {
            existingWindow.contentView = NSHostingView(rootView: rootView)
            existingWindow.makeKeyAndOrderFront(nil)
            isWindowOpen = true
            return
        }

        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        newWindow.title = "DroidMirror • No-ADB Mirror"
        newWindow.minSize = NSSize(width: 280, height: 480)
        newWindow.isReleasedWhenClosed = false
        newWindow.delegate = self
        newWindow.contentView = NSHostingView(rootView: rootView)
        newWindow.center()
        newWindow.makeKeyAndOrderFront(nil)

        self.window = newWindow
        self.isWindowOpen = true
    }

    func close() {
        window?.close()
        isWindowOpen = false
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async {
            self.isWindowOpen = false
        }
    }
}

struct NoADBMirrorWindowView: View {
    @ObservedObject var server: NoADBServer

    var body: some View {
        VStack(spacing: 0) {
            // Video canvas
            ZStack {
                Color.black

                if let image = server.latestFrame {
                    GeometryReader { geometry in
                        let fittedRect = aspectFitRect(
                            imageSize: image.size,
                            containerSize: geometry.size
                        )

                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                                    .onEnded { value in
                                        handlePointerGesture(value: value, imageRect: fittedRect)
                                    }
                            )
                    }
                } else {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text(server.connectedClientName == nil
                             ? "Đang chờ điện thoại quét QR kết nối tới \(server.websocketURLString)..."
                             : "Đã kết nối! Đang chờ khung hình từ Companion...")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            // Navigation Bar
            HStack(spacing: 16) {
                Button {
                    server.sendKey(code: "BACK")
                } label: {
                    Label("Back", systemImage: "chevron.backward")
                }
                .keyboardShortcut("[", modifiers: .command)

                Button {
                    server.sendKey(code: "HOME")
                } label: {
                    Label("Home", systemImage: "house")
                }
                .keyboardShortcut("h", modifiers: [.command, .shift])

                Button {
                    server.sendKey(code: "RECENTS")
                } label: {
                    Label("Recents", systemImage: "square.on.square")
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Spacer()

                Text("Frames: \(server.framesReceived)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(NSColor.windowBackgroundColor))
            .disabled(server.connectedClientName == nil)
        }
    }

    private func handlePointerGesture(value: DragGesture.Value, imageRect: CGRect) {
        guard imageRect.width > 0, imageRect.height > 0 else { return }

        let startX = (value.startLocation.x - imageRect.minX) / imageRect.width
        let startY = (value.startLocation.y - imageRect.minY) / imageRect.height
        let endX = (value.location.x - imageRect.minX) / imageRect.width
        let endY = (value.location.y - imageRect.minY) / imageRect.height

        let dx = value.location.x - value.startLocation.x
        let dy = value.location.y - value.startLocation.y
        let distance = hypot(dx, dy)

        if distance < 10 {
            server.sendTap(normalizedX: Double(endX), normalizedY: Double(endY))
        } else {
            server.sendSwipe(
                startX: Double(startX),
                startY: Double(startY),
                endX: Double(endX),
                endY: Double(endY),
                durationMs: 280
            )
        }
    }

    private func aspectFitRect(imageSize: CGSize, containerSize: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0,
              containerSize.width > 0, containerSize.height > 0 else {
            return .zero
        }
        let scale = min(containerSize.width / imageSize.width, containerSize.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        let x = (containerSize.width - width) / 2.0
        let y = (containerSize.height - height) / 2.0
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
