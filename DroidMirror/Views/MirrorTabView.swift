import SwiftUI

struct MirrorTabView: View {
    @Binding var options: MirrorOptions
    let selectedTarget: String?
    let onLaunch: (MirrorOptions) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    // Nguồn & Chất lượng hình ảnh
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

                    // Trải nghiệm điều khiển & Âm thanh / Ghi hình
                    VStack(spacing: 14) {
                        GroupBox {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Trải nghiệm điều khiển", systemImage: "hand.tap")
                                    .font(.headline)

                                Toggle("Tắt màn hình điện thoại (--turn-screen-off)", isOn: $options.turnScreenOff)
                                Toggle("Giữ điện thoại luôn thức (--stay-awake)", isOn: $options.stayAwake)
                                Toggle("Bàn phím UHID gõ tiếng Việt (--keyboard=uhid)", isOn: $options.keyboardUHID)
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

                HStack {
                    Spacer()
                    Button {
                        onLaunch(options)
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
    }
}
