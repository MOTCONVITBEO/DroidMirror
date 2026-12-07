import SwiftUI

struct MirrorTabView: View {
    @Binding var options: MirrorOptions
    let selectedTarget: String?
    let onLaunch: (MirrorOptions) -> Void

    @AppStorage("uhid_keyboard_enabled") private var storedKeyboardUHID: Bool = true
    @AppStorage("uhid_mouse_enabled") private var storedMouseUHID: Bool = false
    @AppStorage("uhid_gamepad_enabled") private var storedGamepadUHID: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    // Cột trái: Nguồn & Chất lượng + Thiết bị đầu vào UHID
                    VStack(spacing: 14) {
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Nguồn & Chất lượng hình ảnh", systemImage: "display")
                                    .font(.headline)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Độ phân giải tối đa (--max-size)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker("", selection: $options.maxSize) {
                                        ForEach(MirrorMaxSize.allCases) { item in
                                            Text(item.rawValue).tag(item)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.segmented)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Bitrate video (--video-bit-rate)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker("", selection: $options.bitrate) {
                                        ForEach(MirrorBitrate.allCases) { item in
                                            Text(item.rawValue).tag(item)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.segmented)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Giới hạn FPS (--max-fps)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker("", selection: $options.maxFPS) {
                                        ForEach(MirrorMaxFPS.allCases) { item in
                                            Text(item.rawValue).tag(item)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.segmented)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Xoay / Khóa hướng màn hình (--orientation)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker("", selection: $options.orientation) {
                                        ForEach(MirrorOrientation.allCases) { item in
                                            Text(item.rawValue).tag(item)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.segmented)
                                }
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        // Nhóm Thiết bị đầu vào UHID (@AppStorage)
                        GroupBox {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Thiết bị đầu vào UHID", systemImage: "keyboard.badge.ellipsis")
                                    .font(.headline)

                                VStack(alignment: .leading, spacing: 2) {
                                    Toggle("Bàn phím vật lý UHID (--keyboard=uhid)", isOn: $storedKeyboardUHID)
                                    Text("Giả lập bàn phím vật lý giúp gõ tiếng Việt có dấu chuẩn xác qua bộ gõ Android.")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 20)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Toggle("Chuột vật lý UHID (--mouse=uhid)", isOn: $storedMouseUHID)
                                    Text("Giả lập chuột máy tính thật (bấm phím Option để giải phóng con trỏ chuột ra khỏi cửa sổ chiếu).")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 20)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Toggle("Tay cầm chơi game UHID (--gamepad=uhid)", isOn: $storedGamepadUHID)
                                    Text("Truyền trực tiếp 1–2 tay cầm Xbox/PS/Bluetooth từ Mac sang điện thoại Android.")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .padding(.leading, 20)
                                }
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    // Cột phải: Trải nghiệm điều khiển & Âm thanh / Ghi hình
                    VStack(spacing: 14) {
                        GroupBox {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Trải nghiệm điều khiển", systemImage: "hand.tap")
                                    .font(.headline)

                                Toggle("Tắt màn hình điện thoại (--turn-screen-off)", isOn: $options.turnScreenOff)
                                Toggle("Giữ điện thoại luôn thức (--stay-awake)", isOn: $options.stayAwake)
                                Toggle("Hiển thị điểm chạm ngón tay (--show-touches)", isOn: $options.showTouches)
                                Toggle("Cửa sổ luôn nổi trên cùng (--always-on-top)", isOn: $options.alwaysOnTop)
                                Toggle("Cửa sổ không viền (--window-borderless)", isOn: $options.windowBorderless)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        GroupBox {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Âm thanh & Ghi hình", systemImage: "speaker.wave.2")
                                    .font(.headline)

                                Toggle("Truyền âm thanh sang Mac (tắt = --no-audio)", isOn: $options.enableAudio)

                                if options.enableAudio {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Nguồn âm thanh (--audio-source)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        Picker("", selection: $options.audioSource) {
                                            ForEach(MirrorAudioSource.allCases) { source in
                                                Text(source.rawValue).tag(source)
                                            }
                                        }
                                        .labelsHidden()
                                        .pickerStyle(.segmented)
                                    }
                                }

                                Toggle("Ghi hình lưu ra Desktop (--record=...mp4)", isOn: $options.recordToDesktop)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        let preset = MirrorOptions.gamingProPreset
                        options = preset
                        storedKeyboardUHID = preset.keyboardUHID
                        storedMouseUHID = preset.mouseUHID
                        storedGamepadUHID = preset.gamepadUHID
                        onLaunch(preset)
                    } label: {
                        Label("Chơi Game Pro (1–2 Tay Cầm)", systemImage: "gamecontroller.fill")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                    .disabled(selectedTarget == nil)
                    .help("Khởi chạy ngay với --gamepad=uhid --keyboard=uhid --max-fps=60 --video-bit-rate=16M --turn-screen-off --stay-awake")

                    Spacer()

                    Button {
                        var launchOpt = options
                        launchOpt.keyboardUHID = storedKeyboardUHID
                        launchOpt.mouseUHID = storedMouseUHID
                        launchOpt.gamepadUHID = storedGamepadUHID
                        onLaunch(launchOpt)
                    } label: {
                        Label("Chiếu màn hình ngay", systemImage: "play.fill")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selectedTarget == nil)
                }
            }
            .padding(14)
        }
        .onAppear {
            syncStoredUHIDToOptions()
        }
        .onChange(of: storedKeyboardUHID) { newValue in
            options.keyboardUHID = newValue
        }
        .onChange(of: storedMouseUHID) { newValue in
            options.mouseUHID = newValue
        }
        .onChange(of: storedGamepadUHID) { newValue in
            options.gamepadUHID = newValue
        }
    }

    private func syncStoredUHIDToOptions() {
        options.keyboardUHID = storedKeyboardUHID
        options.mouseUHID = storedMouseUHID
        options.gamepadUHID = storedGamepadUHID
    }
}
