import SwiftUI
import AppKit

struct ConsoleOutputLine: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isError: Bool
}

struct ADBConsoleSheetView: View {
    @ObservedObject var scrcpyRunner: ScrcpyRunner
    let selectedTarget: String?
    @Environment(\.presentationMode) private var presentationMode

    @State private var selectedFilter: CommandFilter = .all
    @State private var searchText: String = ""
    @State private var commandInput: String = ""
    @State private var outputLines: [ConsoleOutputLine] = [
        ConsoleOutputLine(
            text: "DroidMirror Console sẵn sàng (35 lệnh ADB + 54 lệnh Scrcpy). Chọn lệnh bên trái hoặc gõ trực tiếp bên dưới.",
            isError: false
        )
    ]
    @State private var commandHistory: [String] = []
    @State private var activeProcess: Process? = nil
    @State private var isExecuting: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: "terminal.fill")
                    .font(.title3)
                    .foregroundColor(.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text("ADB & Scrcpy Console • Thư viện 89 Lệnh")
                        .font(.headline)
                    Text("Thiết bị mục tiêu: \(selectedTarget ?? "Chưa chọn (chỉ chạy được lệnh chung như devices / --otg)")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Đóng") {
                    activeProcess?.terminate()
                    presentationMode.wrappedValue.dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            HStack(spacing: 0) {
                leftLibraryColumn
                    .frame(width: 360)

                Divider()

                rightTerminalColumn
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 940, height: 620)
        .onDisappear {
            activeProcess?.terminate()
            activeProcess = nil
        }
    }

    // MARK: - Left Column (Command Library + Filter)

    private var leftLibraryColumn: some View {
        VStack(spacing: 8) {
            Picker("", selection: $selectedFilter) {
                ForEach(CommandFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .padding(.horizontal, 10)
            .padding(.top, 10)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Tìm lệnh hoặc mô tả...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(NSColor.textBackgroundColor))
            .cornerRadius(6)
            .padding(.horizontal, 10)

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(filteredGroups) { group in
                        DisclosureGroup {
                            VStack(spacing: 6) {
                                ForEach(group.items) { preset in
                                    presetRow(preset, toolType: group.toolType)
                                }
                            }
                            .padding(.top, 4)
                        } label: {
                            Label(group.title, systemImage: group.icon)
                                .font(.caption.bold())
                                .foregroundColor(group.toolType == .scrcpy ? .purple : .primary)
                        }
                    }
                }
                .padding(10)
            }
        }
        .background(Color(NSColor.controlBackgroundColor).opacity(0.4))
    }

    private func presetRow(_ preset: ConsoleCommandPreset, toolType: CommandToolType) -> some View {
        HStack(alignment: .center, spacing: 6) {
            Button {
                commandInput = preset.command
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.command)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(toolType == .scrcpy ? .purple : .accentColor)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(preset.description)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button {
                commandInput = preset.command
                if !preset.command.contains("<package>") {
                    executeCurrentCommand()
                }
            } label: {
                Image(systemName: "play.fill")
                    .font(.caption2)
            }
            .help(preset.command.contains("<package>") ? "Điền vào ô nhập để thay <package>" : "Chạy ngay")
        }
        .padding(6)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(6)
    }

    // MARK: - Right Column (Mini Terminal)

    private var rightTerminalColumn: some View {
        VStack(spacing: 0) {
            HStack {
                Text(detectedRouterLabel)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(detectedRouterIsScrcpy ? Color.purple.opacity(0.2) : Color.green.opacity(0.2))
                    .foregroundColor(detectedRouterIsScrcpy ? .purple : .green)
                    .cornerRadius(4)

                if isExecuting {
                    ProgressView()
                        .scaleEffect(0.55)
                        .frame(width: 14, height: 14)
                    Text("Đang thực thi...")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Sao chép") {
                    copyTerminalOutput()
                }
                .font(.caption)

                Button("Xóa màn hình (Clear)") {
                    outputLines.removeAll()
                }
                .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 3) {
                        ForEach(outputLines) { line in
                            Text(line.text)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(lineColor(for: line))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(line.id)
                        }
                    }
                    .padding(12)
                }
                .background(Color.black)
                .onChange(of: outputLines.count) { _ in
                    if let lastID = outputLines.last?.id {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }

            if !commandHistory.isEmpty {
                Divider()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Text("Lịch sử:")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ForEach(commandHistory, id: \.self) { item in
                            Button {
                                commandInput = item
                            } label: {
                                Text(item)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(4)
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                }
                .background(Color(NSColor.windowBackgroundColor))
            }

            Divider()

            HStack(spacing: 8) {
                Text(commandPrefixPreview)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                TextField("Nhập lệnh adb hoặc scrcpy (nhấn Enter để chạy)...", text: $commandInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))
                    .onSubmit {
                        executeCurrentCommand()
                    }

                if isExecuting {
                    Button("Dừng") {
                        activeProcess?.terminate()
                    }
                    .tint(.red)
                } else {
                    Button("Chạy") {
                        executeCurrentCommand()
                    }
                    .disabled(commandInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(10)
            .background(Color(NSColor.windowBackgroundColor))
        }
    }

    // MARK: - Helpers

    private var baseGroups: [ConsoleCommandGroup] {
        switch selectedFilter {
        case .all:
            return CommandLibraryData.allGroups
        case .adb:
            return CommandLibraryData.adbGroups
        case .scrcpy:
            return CommandLibraryData.scrcpyGroups
        }
    }

    private var filteredGroups: [ConsoleCommandGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return baseGroups }

        return baseGroups.compactMap { group in
            let matches = group.items.filter {
                $0.command.lowercased().contains(query) ||
                $0.description.lowercased().contains(query)
            }
            guard !matches.isEmpty else { return nil }
            return ConsoleCommandGroup(
                title: group.title,
                icon: group.icon,
                toolType: group.toolType,
                items: matches
            )
        }
    }

    private var detectedRouterIsScrcpy: Bool {
        commandInput.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .hasPrefix("scrcpy")
    }

    private var detectedRouterLabel: String {
        detectedRouterIsScrcpy ? "Router: scrcpy CLI" : "Router: ADB CLI"
    }

    private var commandPrefixPreview: String {
        if detectedRouterIsScrcpy {
            return selectedTarget != nil ? "scrcpy [-s \(selectedTarget!)]" : "scrcpy"
        }
        return selectedTarget != nil ? "adb [-s \(selectedTarget!)]" : "adb"
    }

    private func lineColor(for line: ConsoleOutputLine) -> Color {
        if line.isError {
            return Color.red.opacity(0.9)
        }
        if line.text.hasPrefix("$ ") {
            return Color.cyan
        }
        return Color.green
    }

    private func executeCurrentCommand() {
        let cmd = commandInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cmd.isEmpty else { return }

        if !commandHistory.contains(cmd) {
            commandHistory.insert(cmd, at: 0)
            if commandHistory.count > 20 {
                commandHistory.removeLast()
            }
        }

        isExecuting = true
        activeProcess = scrcpyRunner.runConsoleCommand(
            cmd,
            selectedTarget: selectedTarget,
            onOutput: { text, isError in
                let lines = text.components(separatedBy: .newlines)
                for line in lines where !line.isEmpty {
                    outputLines.append(ConsoleOutputLine(text: line, isError: isError))
                }
                if outputLines.count > 1000 {
                    outputLines.removeFirst(outputLines.count - 1000)
                }
            },
            onComplete: { exitCode in
                isExecuting = false
                activeProcess = nil
                outputLines.append(
                    ConsoleOutputLine(text: "[Hoàn tất • mã thoát: \(exitCode)]", isError: exitCode != 0)
                )
            }
        )
    }

    private func copyTerminalOutput() {
        let text = outputLines.map { $0.text }.joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
