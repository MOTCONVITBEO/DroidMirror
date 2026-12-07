import SwiftUI

struct DesktopTabView: View {
    @Binding var options: DesktopOptions
    @ObservedObject var scrcpyRunner: ScrcpyRunner
    let selectedTarget: String?
    let onLaunch: (DesktopOptions) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Chế độ Desktop (DeX / PC Mode)", systemImage: "desktopcomputer")
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Cơ chế hoạt động")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.mechanism) {
                                ForEach(DesktopMechanism.allCases) { item in
                                    Text(item.rawValue).tag(item)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                        }

                        if options.mechanism == .virtualDisplay {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Độ phân giải Desktop (--new-display)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $options.resolution) {
                                    ForEach(DesktopResolution.allCases) { res in
                                        Text(res.rawValue).tag(res)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 360)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Hướng xoay ngang (--orientation)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $options.orientation) {
                                    ForEach(DesktopLandscapeOrientation.allCases) { item in
                                        Text(item.rawValue).tag(item)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 220)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Mức DPI giao diện")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.dpi) {
                                ForEach(DesktopDPI.allCases) { dpi in
                                    Text(dpi.label).tag(dpi)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                        }

                        Divider()

                        Toggle("Bàn phím UHID gõ tiếng Việt như bàn phím máy tính (--keyboard=uhid)", isOn: $options.keyboardUHID)
                        Toggle("Tắt màn hình điện thoại khi dùng Desktop (--turn-screen-off)", isOn: $options.turnScreenOff)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Gợi ý bật đa nhiệm cửa sổ trên Android
                GroupBox {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Mẹo bật giao diện đa cửa sổ (Freeform) trên Android", systemImage: "lightbulb")
                            .font(.caption.bold())
                            .foregroundColor(.accentColor)

                        Text("Để mở nhiều ứng dụng Android cùng lúc dạng cửa sổ kéo thả như Windows/macOS, hãy vào trên điện thoại:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("Cài đặt → Tùy chọn nhà phát triển → Bật \"Force desktop mode\" (Buộc chế độ máy tính để bàn) và \"Enable freeform windows\" (Bật cửa sổ dạng tự do).")
                            .font(.caption)
                            .foregroundColor(.primary)

                        if options.mechanism == .forceMainDisplay {
                            Text("Lưu ý Cơ chế 2: Khi đóng cửa sổ scrcpy hoặc bấm \"Thoát Desktop Mode\", DroidMirror sẽ tự động chạy `wm density reset` để trả giao diện điện thoại về kích thước bình thường.")
                                .font(.caption)
                                .foregroundColor(.orange)
                                .padding(.top, 2)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 12) {
                    Button {
                        scrcpyRunner.exportMagicDesktopScriptToDesktop(resolution: options.resolution)
                    } label: {
                        Label("Xuất file MagicDesktop.command ra Desktop", systemImage: "doc.badge.gearshape")
                    }

                    if let target = selectedTarget {
                        Button {
                            scrcpyRunner.exitDesktopMode(target: target)
                        } label: {
                            Label("Thoát Desktop Mode (Reset DPI)", systemImage: "arrow.uturn.backward.circle")
                        }
                        .tint(.orange)
                    }

                    Spacer()

                    Button {
                        onLaunch(options)
                    } label: {
                        Label("Khởi chạy Desktop Mode (DeX)", systemImage: "desktopcomputer")
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selectedTarget == nil)
                }
            }
            .padding(14)
        }
    }
}
