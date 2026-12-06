import Foundation
import AppKit
import SwiftUI

final class FloatingControlPanelController: NSObject, ObservableObject, NSWindowDelegate {
    @Published private(set) var isShowing: Bool = false

    private var panel: NSPanel?

    func toggle(target: String, scrcpyRunner: ScrcpyRunner) {
        if isShowing {
            close()
        } else {
            show(target: target, scrcpyRunner: scrcpyRunner)
        }
    }

    func show(target: String, scrcpyRunner: ScrcpyRunner) {
        let rootView = FloatingControlBarView(target: target, scrcpyRunner: scrcpyRunner)

        if let existingPanel = panel {
            existingPanel.contentView = NSHostingView(rootView: rootView)
            existingPanel.makeKeyAndOrderFront(nil)
            isShowing = true
            return
        }

        let newPanel = NSPanel(
            contentRect: NSRect(x: 120, y: 120, width: 390, height: 64),
            styleMask: [.titled, .closable, .utilityWindow, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.title = "DroidMirror • \(target)"
        newPanel.level = .floating
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        newPanel.isFloatingPanel = true
        newPanel.hidesOnDeactivate = false
        newPanel.isReleasedWhenClosed = false
        newPanel.delegate = self
        newPanel.contentView = NSHostingView(rootView: rootView)
        newPanel.center()
        newPanel.orderFrontRegardless()

        self.panel = newPanel
        self.isShowing = true
    }

    func updateTarget(_ target: String, scrcpyRunner: ScrcpyRunner) {
        guard isShowing, let panel = panel else { return }
        panel.title = "DroidMirror • \(target)"
        panel.contentView = NSHostingView(
            rootView: FloatingControlBarView(target: target, scrcpyRunner: scrcpyRunner)
        )
    }

    func close() {
        panel?.close()
        isShowing = false
    }

    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async {
            self.isShowing = false
        }
    }
}

struct FloatingControlBarView: View {
    let target: String
    @ObservedObject var scrcpyRunner: ScrcpyRunner

    var body: some View {
        HStack(spacing: 8) {
            miniButton(icon: "chevron.backward", label: "Back") {
                scrcpyRunner.executeQuickAction(.back, target: target)
            }
            miniButton(icon: "house", label: "Home") {
                scrcpyRunner.executeQuickAction(.home, target: target)
            }
            miniButton(icon: "square.on.square", label: "Recents") {
                scrcpyRunner.executeQuickAction(.recents, target: target)
            }

            Divider()
                .frame(height: 26)

            miniButton(icon: "bell.badge", label: "Thông báo") {
                scrcpyRunner.executeQuickAction(.notifications, target: target)
            }
            miniButton(icon: "switch.2", label: "Control") {
                scrcpyRunner.executeQuickAction(.quickSettings, target: target)
            }
            miniButton(icon: "camera.viewfinder", label: "Chụp") {
                scrcpyRunner.captureScreenshotToDesktop(target: target)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func miniButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(label)
                    .font(.system(size: 10))
            }
            .frame(minWidth: 46, minHeight: 38)
        }
        .buttonStyle(.bordered)
    }
}
