import SwiftUI
import AppKit

struct QuickControlBar: View {
    let target: String
    @ObservedObject var scrcpyRunner: ScrcpyRunner
    @ObservedObject var floatingController: FloatingControlPanelController

    var body: some View {
        HStack(spacing: 6) {
            Text("Điều khiển:")
                .font(.caption.bold())
                .foregroundColor(.secondary)

            // Điều hướng cơ bản
            Group {
                quickButton(
                    icon: "chevron.backward",
                    title: "Quay lại",
                    tooltip: "Quay lại (Back) — ⌘["
                ) {
                    scrcpyRunner.executeQuickAction(.back, target: target)
                }
                .keyboardShortcut("[", modifiers: .command)

                quickButton(
                    icon: "house",
                    title: "Home",
                    tooltip: "Về màn hình chính (Home) — ⌘⇧H"
                ) {
                    scrcpyRunner.executeQuickAction(.home, target: target)
                }
                .keyboardShortcut("h", modifiers: [.command, .shift])

                quickButton(
                    icon: "square.on.square",
                    title: "Đa nhiệm",
                    tooltip: "Danh sách App đang chạy (Recents) — ⌘⇧R"
                ) {
                    scrcpyRunner.executeQuickAction(.recents, target: target)
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            }

            Divider()
                .frame(height: 18)

            // Thanh trạng thái
            Group {
                quickButton(
                    icon: "bell.badge",
                    title: "Thông báo",
                    tooltip: "Mở Thông báo — ⌘⇧N"
                ) {
                    scrcpyRunner.executeQuickAction(.notifications, target: target)
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])

                quickButton(
                    icon: "switch.2",
                    title: "Control",
                    tooltip: "Mở Control Center (Quick Settings) — ⌘⇧C"
                ) {
                    scrcpyRunner.executeQuickAction(.quickSettings, target: target)
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])

                quickButton(
                    icon: "chevron.up.circle",
                    title: "Thu gọn",
                    tooltip: "Thu gọn thanh trạng thái"
                ) {
                    scrcpyRunner.executeQuickAction(.collapseStatusBar, target: target)
                }
            }

            Divider()
                .frame(height: 18)

            // Nguồn, Âm lượng & Chụp màn hình
            Group {
                quickButton(
                    icon: "power",
                    title: nil,
                    tooltip: "Tắt / Bật màn hình điện thoại (Power)"
                ) {
                    scrcpyRunner.executeQuickAction(.power, target: target)
                }

                quickButton(
                    icon: "speaker.minus",
                    title: nil,
                    tooltip: "Giảm âm lượng"
                ) {
                    scrcpyRunner.executeQuickAction(.volumeDown, target: target)
                }

                quickButton(
                    icon: "speaker.plus",
                    title: nil,
                    tooltip: "Tăng âm lượng"
                ) {
                    scrcpyRunner.executeQuickAction(.volumeUp, target: target)
                }

                quickButton(
                    icon: "camera.viewfinder",
                    title: "Chụp",
                    tooltip: "Chụp ảnh màn hình Android lưu ra Desktop"
                ) {
                    scrcpyRunner.captureScreenshotToDesktop(target: target)
                }
            }

            Spacer()

            Button {
                floatingController.toggle(target: target, scrcpyRunner: scrcpyRunner)
            } label: {
                Label(
                    floatingController.isShowing ? "Đóng thanh nổi" : "Tách thanh điều khiển nổi",
                    systemImage: floatingController.isShowing ? "pip.exit" : "pip.enter"
                )
                .font(.caption)
            }
            .help("Mở cửa sổ điều khiển nổi luôn nằm trên cùng để đặt cạnh cửa sổ scrcpy")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private func quickButton(
        icon: String,
        title: String?,
        tooltip: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                if let title = title {
                    Text(title)
                        .font(.caption)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
        }
        .help(tooltip)
    }
}
