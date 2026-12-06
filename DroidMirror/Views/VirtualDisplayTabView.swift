import SwiftUI

struct VirtualDisplayTabView: View {
    @Binding var options: VirtualDisplayOptions
    @ObservedObject var scrcpyRunner: ScrcpyRunner
    let selectedTarget: String?
    let onLaunch: (VirtualDisplayOptions) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Màn hình ảo độc lập cho 1 ứng dụng (--new-display)", systemImage: "macwindow.on.rectangle")
                            .font(.headline)

                        Text("Mở riêng một ứng dụng Android thành cửa sổ độc lập trên Mac mà không ảnh hưởng đến màn hình chính trên điện thoại.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tên gói ứng dụng (Package Name — --start-app)")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            HStack(spacing: 8) {
                                TextField("Ví dụ: com.zing.zalo hoặc com.ss.android.ugc.trill", text: $options.packageName)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(.body, design: .monospaced))

                                Button {
                                    if let target = selectedTarget {
                                        scrcpyRunner.fetchInstalledPackages(target: target)
                                    }
                                } label: {
                                    if scrcpyRunner.isFetchingPackages {
                                        ProgressView()
                                            .scaleEffect(0.6)
                                            .frame(width: 16, height: 16)
                                    } else {
                                        Label("Lấy danh sách App trên máy", systemImage: "arrow.down.app")
                                    }
                                }
                                .disabled(selectedTarget == nil || scrcpyRunner.isFetchingPackages)
                            }
                        }

                        if !scrcpyRunner.installedPackages.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Chọn nhanh từ \(scrcpyRunner.installedPackages.count) ứng dụng đã cài:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Picker("Ứng dụng đã cài", selection: $options.packageName) {
                                    Text("-- Chọn ứng dụng --").tag("")
                                    ForEach(scrcpyRunner.installedPackages, id: \.self) { pkg in
                                        Text(pkg).tag(pkg)
                                    }
                                }
                                .labelsHidden()
                                .frame(maxWidth: 460)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Kích thước cửa sổ ảo (--new-display)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $options.displaySize) {
                                ForEach(VirtualDisplaySize.allCases) { size in
                                    Text(size.rawValue).tag(size)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 360)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack {
                    Spacer()
                    Button {
                        onLaunch(options)
                    } label: {
                        Label("Mở App ở Cửa sổ riêng", systemImage: "rectangle.badge.plus")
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
