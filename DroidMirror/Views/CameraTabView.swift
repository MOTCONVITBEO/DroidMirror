import SwiftUI

struct CameraTabView: View {
    @Binding var options: CameraOptions
    let selectedTarget: String?
    let onLaunch: (CameraOptions) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Biến điện thoại thành Webcam chất lượng cao (--video-source=camera)", systemImage: "video.fill")
                            .font(.headline)

                        Text("Sử dụng camera trước hoặc sau của Android để hiển thị trực tiếp lên Mac với độ trễ thấp.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Chọn Camera (--camera-facing)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.facing) {
                                ForEach(CameraFacing.allCases) { item in
                                    Text(item.rawValue).tag(item)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 360)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Độ phân giải Camera (--camera-size)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.size) {
                                ForEach(CameraSize.allCases) { item in
                                    Text(item.rawValue).tag(item)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 360)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Khung hình / giây (--camera-fps)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.fps) {
                                ForEach(CameraFPS.allCases) { item in
                                    Text(item.rawValue).tag(item)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 240)
                        }

                        Toggle("Thu âm từ Micro điện thoại (--audio-source=mic)", isOn: $options.includeMic)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack {
                    Spacer()
                    Button {
                        onLaunch(options)
                    } label: {
                        Label("Bật Camera ngay", systemImage: "camera.aperture")
                            .padding(.horizontal, 14)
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
