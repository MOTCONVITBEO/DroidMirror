import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var mdnsBrowser = ADBMDNSBrowser()
    @StateObject private var scrcpyRunner = ScrcpyRunner()
    @StateObject private var floatingController = FloatingControlPanelController()
    @StateObject private var noADBServer = NoADBServer()
    @StateObject private var noADBWindowController = NoADBMirrorWindowController()

    @State private var selectedTarget: String? = nil
    @State private var serviceName: String = ContentView.generateServiceName()
    @State private var pairingPIN: String = ContentView.generatePIN()

    @State private var mirrorOptions = MirrorOptions()
    @State private var cameraOptions = CameraOptions()
    @State private var virtualDisplayOptions = VirtualDisplayOptions()
    @State private var desktopOptions = DesktopOptions()

    @State private var isLogExpanded: Bool = true
    @State private var isShowingADBConsole: Bool = false
    @State private var adbResolution = BinaryLocator.locateADB()
    @State private var scrcpyResolution = BinaryLocator.locateScrcpy()

    var body: some View {
        VStack(spacing: 0) {
            topStatusBar
            Divider()
            deviceAndSessionBar
            Divider()

            if let quickTarget = connectedQuickTarget {
                QuickControlBar(
                    target: quickTarget,
                    scrcpyRunner: scrcpyRunner,
                    floatingController: floatingController
                )
                Divider()
            }

            TabView {
                MirrorTabView(
                    options: $mirrorOptions,
                    selectedTarget: selectedTarget
                ) { opt in
                    launchScrcpy(mode: .mirror(opt))
                }
                .tabItem {
                    Label("Chiếu màn hình", systemImage: "iphone")
                }

                CameraTabView(
                    options: $cameraOptions,
                    selectedTarget: selectedTarget
                ) { cam in
                    launchScrcpy(mode: .camera(cam))
                }
                .tabItem {
                    Label("Webcam", systemImage: "video")
                }

                VirtualDisplayTabView(
                    options: $virtualDisplayOptions,
                    scrcpyRunner: scrcpyRunner,
                    selectedTarget: selectedTarget
                ) { vd in
                    launchScrcpy(mode: .virtualDisplay(vd))
                }
                .tabItem {
                    Label("Màn hình ảo", systemImage: "macwindow.on.rectangle")
                }

                DesktopTabView(
                    options: $desktopOptions,
                    scrcpyRunner: scrcpyRunner,
                    selectedTarget: selectedTarget
                ) { desktop in
                    launchScrcpy(mode: .desktop(desktop))
                }
                .tabItem {
                    Label("Desktop (DeX)", systemImage: "desktopcomputer")
                }

                PairingAndTransferTabView(
                    serviceName: serviceName,
                    pairingPIN: pairingPIN,
                    pairingDevices: mdnsBrowser.pairingDevices,
                    selectedTarget: selectedTarget,
                    scrcpyRunner: scrcpyRunner,
                    onRegenerateQR: regeneratePairingCredentials
                )
                .tabItem {
                    Label("Ghép đôi & File", systemImage: "qrcode")
                }

                NoADBTabView(
                    server: noADBServer,
                    windowController: noADBWindowController
                )
                .tabItem {
                    Label("Không ADB", systemImage: "wifi.exclamationmark")
                }
            }
            .padding(.top, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()
            collapsibleLogSection
        }
        .onAppear {
            adbResolution = BinaryLocator.locateADB()
            scrcpyResolution = BinaryLocator.locateScrcpy()
            mdnsBrowser.startScanning()
            scrcpyRunner.refreshADBDevices()
            scrcpyRunner.connectHotspotPort5555(silent: true)
            noADBServer.setLogHandler { message, isError in
                scrcpyRunner.appendLog(source: "No-ADB", message: message, isError: isError)
            }
        }
        .onDisappear {
            mdnsBrowser.stopScanning()
            scrcpyRunner.stopAllSessions()
            floatingController.close()
            noADBWindowController.close()
            noADBServer.stop()
        }
        .onChange(of: selectedTarget) { _ in
            if let quickTarget = connectedQuickTarget {
                floatingController.updateTarget(quickTarget, scrcpyRunner: scrcpyRunner)
            }
        }
        .onChange(of: mdnsBrowser.pairingDevices) { devices in
            for device in devices {
                scrcpyRunner.pairDevice(
                    ip: device.ipAddress,
                    port: device.port,
                    pin: pairingPIN,
                    serviceName: device.serviceName
                )
            }
        }
        .onChange(of: mdnsBrowser.connectDevices) { _ in
            ensureValidSelectedTarget()
        }
        .onChange(of: scrcpyRunner.connectedTargets) { _ in
            ensureValidSelectedTarget()
        }
        .sheet(isPresented: $isShowingADBConsole) {
            ADBConsoleSheetView(
                scrcpyRunner: scrcpyRunner,
                selectedTarget: connectedQuickTarget ?? selectedTarget
            )
        }
    }

    // MARK: - Top Status Bar

    private var topStatusBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "iphone.radiowaves.left.and.right")
                .font(.title2)
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text("DroidMirror")
                    .font(.headline)
                Text(mdnsBrowser.statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            binaryBadge(title: "adb", resolution: adbResolution)
            binaryBadge(title: "scrcpy", resolution: scrcpyResolution)

            Button {
                isShowingADBConsole = true
            } label: {
                Label("ADB Terminal", systemImage: "terminal.fill")
            }
            .keyboardShortcut("t", modifiers: .command)
            .help("Mở ADB & scrcpy Terminal + Thư viện 39 lệnh (⌘T)")

            Button {
                adbResolution = BinaryLocator.locateADB()
                scrcpyResolution = BinaryLocator.locateScrcpy()
                mdnsBrowser.startScanning()
                scrcpyRunner.refreshADBDevices()
            } label: {
                Label("Quét lại", systemImage: "arrow.clockwise")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func binaryBadge(title: String, resolution: BinaryResolution) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(resolution.isAvailable ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            Text("\(title): \(resolution.source)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(6)
    }

    // MARK: - Device & Active Sessions Bar

    private var deviceAndSessionBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(selectedTarget != nil ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text("Thiết bị:")
                    .font(.caption.bold())

                if availableTargets.isEmpty {
                    Text("Chưa có thiết bị (hãy bật Wireless Debugging hoặc cắm USB)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Picker("", selection: $selectedTarget) {
                        ForEach(availableTargets, id: \.self) { target in
                            Text(displayLabel(for: target)).tag(Optional(target))
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 320)

                    if let target = selectedTarget,
                       !scrcpyRunner.connectedTargets.contains(target),
                       let mdnsDev = mdnsBrowser.connectDevices.first(where: { $0.addressString == target }) {
                        Button("Kết nối ADB") {
                            scrcpyRunner.connectDevice(ip: mdnsDev.ipAddress, port: mdnsDev.port)
                        }
                        .font(.caption)
                    }
                }
            }

            Spacer()

            Button {
                launchScrcpy(mode: .mirror(.gamingProPreset))
            } label: {
                Label("Chơi Game Pro", systemImage: "gamecontroller.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(selectedTarget == nil)
            .help("Preset Chơi Game Pro (1–2 Tay Cầm UHID, 60 FPS, 16 Mbps, tắt màn hình)")

            if scrcpyRunner.isRunningMagicDesktop {
                Button {
                    scrcpyRunner.cancelMagicDesktop()
                } label: {
                    Label("Dừng Magic Desktop", systemImage: "xmark.circle.fill")
                }
                .tint(.orange)
            } else {
                Button {
                    scrcpyRunner.launchMagicDesktop(resolution: desktopOptions.resolution)
                } label: {
                    Label("Magic Desktop (Hotspot / Wi-Fi)", systemImage: "desktopcomputer")
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }

            if scrcpyRunner.isRunningScrcpy {
                HStack(spacing: 8) {
                    Text("Đang chạy \(scrcpyRunner.activeSessions.count) phiên")
                        .font(.caption)
                        .foregroundColor(.green)

                    Button {
                        scrcpyRunner.stopAllSessions()
                    } label: {
                        Label("Dừng tất cả phiên đang chạy", systemImage: "stop.circle.fill")
                    }
                    .tint(.red)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.6))
    }

    // MARK: - Collapsible Log Section

    private var collapsibleLogSection: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        isLogExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isLogExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption2)
                        Label("Nhật ký trực tiếp (\(scrcpyRunner.logs.count))", systemImage: "terminal")
                            .font(.caption.bold())
                    }
                    .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)

                if !scrcpyRunner.activeSessions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(scrcpyRunner.activeSessions) { session in
                                HStack(spacing: 4) {
                                    Text(session.title)
                                        .font(.caption2)
                                    Button {
                                        scrcpyRunner.stopSession(id: session.id)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.caption2)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.15))
                                .cornerRadius(4)
                            }
                        }
                    }
                }

                Spacer()

                if isLogExpanded {
                    Button("Sao chép") {
                        copyLogsToPasteboard()
                    }
                    .font(.caption)

                    Button("Xóa log") {
                        scrcpyRunner.clearLogs()
                    }
                    .font(.caption)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(NSColor.windowBackgroundColor))

            if isLogExpanded {
                Divider()

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(scrcpyRunner.logs) { entry in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("[\(entry.timestamp)]")
                                        .foregroundColor(.secondary)
                                    Text("[\(entry.source)]")
                                        .foregroundColor(entry.isError ? .orange : .accentColor)
                                    Text(entry.message)
                                        .foregroundColor(entry.isError ? .red : .primary)
                                        .textSelection(.enabled)
                                }
                                .font(.system(size: 11, design: .monospaced))
                                .id(entry.id)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 150)
                    .background(Color(NSColor.textBackgroundColor))
                    .onChange(of: scrcpyRunner.logs.count) { _ in
                        if let lastID = scrcpyRunner.logs.last?.id {
                            proxy.scrollTo(lastID, anchor: .bottom)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private var connectedQuickTarget: String? {
        if let target = selectedTarget, scrcpyRunner.connectedTargets.contains(target) {
            return target
        }
        return scrcpyRunner.connectedTargets.first
    }

    private var availableTargets: [String] {
        var result: [String] = []
        for target in scrcpyRunner.connectedTargets where !result.contains(target) {
            result.append(target)
        }
        for dev in mdnsBrowser.connectDevices where !result.contains(dev.addressString) {
            result.append(dev.addressString)
        }
        return result
    }

    private func displayLabel(for target: String) -> String {
        let isConnected = scrcpyRunner.connectedTargets.contains(target)
        if let mdnsDev = mdnsBrowser.connectDevices.first(where: { $0.addressString == target }) {
            let status = isConnected ? "Đã kết nối" : "Wi-Fi mDNS"
            return "\(mdnsDev.serviceName) — \(target) [\(status)]"
        }
        return "\(target) [Đã kết nối]"
    }

    private func ensureValidSelectedTarget() {
        let targets = availableTargets
        if let current = selectedTarget, targets.contains(current) {
            return
        }
        selectedTarget = targets.first
    }

    private func launchScrcpy(mode: ScrcpyModeConfig) {
        guard let target = selectedTarget else { return }

        if scrcpyRunner.connectedTargets.contains(target) {
            scrcpyRunner.startSession(config: ScrcpyLaunchConfig(target: target, mode: mode))
        } else if let mdnsDev = mdnsBrowser.connectDevices.first(where: { $0.addressString == target }) {
            scrcpyRunner.connectDevice(ip: mdnsDev.ipAddress, port: mdnsDev.port) { connectedTarget in
                ScrcpyLaunchConfig(target: connectedTarget, mode: mode)
            }
        } else {
            scrcpyRunner.startSession(config: ScrcpyLaunchConfig(target: target, mode: mode))
        }
    }

    private func regeneratePairingCredentials() {
        serviceName = ContentView.generateServiceName()
        pairingPIN = ContentView.generatePIN()
        scrcpyRunner.resetPairedHistory()
    }

    private func copyLogsToPasteboard() {
        let text = scrcpyRunner.logs
            .map { "[\($0.timestamp)] [\($0.source)] \($0.message)" }
            .joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private static func generateServiceName() -> String {
        let suffix = String(format: "%04X", Int.random(in: 0...0xFFFF))
        return "DroidMirror-\(suffix)"
    }

    private static func generatePIN() -> String {
        String(format: "%06d", Int.random(in: 0...999999))
    }
}
