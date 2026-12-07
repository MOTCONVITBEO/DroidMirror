import Foundation

enum CommandFilter: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case adb = "ADB (35)"
    case scrcpy = "Scrcpy (54)"

    var id: String { rawValue }
}

enum CommandToolType {
    case adb
    case scrcpy
}

struct ConsoleCommandPreset: Identifiable, Hashable {
    let id = UUID()
    let command: String
    let description: String
}

struct ConsoleCommandGroup: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let toolType: CommandToolType
    let items: [ConsoleCommandPreset]
}

enum CommandLibraryData {
    static let adbGroups: [ConsoleCommandGroup] = [
        ConsoleCommandGroup(
            title: "ADB — 1. Kết nối & Thiết bị (5)",
            icon: "cable.connector",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "devices -l", description: "Liệt kê thiết bị & thông số"),
                ConsoleCommandPreset(command: "tcpip 5555", description: "Mở cổng ADB Wi-Fi 5555"),
                ConsoleCommandPreset(command: "disconnect", description: "Ngắt toàn bộ kết nối Wi-Fi"),
                ConsoleCommandPreset(command: "reboot", description: "Khởi động lại điện thoại"),
                ConsoleCommandPreset(command: "reboot bootloader", description: "Vào chế độ Fastboot")
            ]
        ),
        ConsoleCommandGroup(
            title: "ADB — 2. Màn hình & Desktop Mode (7)",
            icon: "display",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "shell wm size", description: "Xem độ phân giải hiện tại"),
                ConsoleCommandPreset(command: "shell wm density", description: "Xem mật độ điểm ảnh DPI"),
                ConsoleCommandPreset(command: "shell wm density 160", description: "Chuyển giao diện sang chuẩn Tablet/Desktop"),
                ConsoleCommandPreset(command: "shell wm density reset", description: "Khôi phục DPI gốc"),
                ConsoleCommandPreset(command: "shell settings put global force_desktop_mode_on_external_displays 1", description: "Bật Desktop Mode"),
                ConsoleCommandPreset(command: "shell settings put global enable_freeform_support 1", description: "Bật cửa sổ tự do Freeform"),
                ConsoleCommandPreset(command: "shell settings put system screen_off_timeout 1800000", description: "Giữ sáng màn hình 30 phút khi làm việc")
            ]
        ),
        ConsoleCommandGroup(
            title: "ADB — 3. Quản lý Ứng dụng - PM (8)",
            icon: "shippingbox",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "shell pm list packages -3", description: "Danh sách app người dùng cài"),
                ConsoleCommandPreset(command: "shell pm list packages -s", description: "Danh sách app hệ thống"),
                ConsoleCommandPreset(command: "shell pm disable-user --user 0 <package>", description: "Đóng băng app rác không cần root"),
                ConsoleCommandPreset(command: "shell pm enable <package>", description: "Mở lại app đã đóng băng"),
                ConsoleCommandPreset(command: "shell pm uninstall -k --user 0 <package>", description: "Gỡ hẳn ứng dụng hệ thống rác của hãng"),
                ConsoleCommandPreset(command: "shell pm clear <package>", description: "Xóa dữ liệu & cache của app"),
                ConsoleCommandPreset(command: "shell pm grant <package> android.permission.WRITE_SECURE_SETTINGS", description: "Cấp quyền hệ thống sâu cho Tasker/MacroDroid/Shizuku"),
                ConsoleCommandPreset(command: "shell dumpsys window | grep mCurrentFocus", description: "Xem tên package của app đang mở trên màn hình")
            ]
        ),
        ConsoleCommandGroup(
            title: "ADB — 4. Hệ thống, Pin & Tăng tốc (7)",
            icon: "bolt.batteryblock",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "shell dumpsys battery", description: "Kiểm tra mức pin, nhiệt độ, dòng sạc"),
                ConsoleCommandPreset(command: "shell dumpsys battery set level 100", description: "Giả lập mức pin 100% (dùng dumpsys battery reset để trả lại)"),
                ConsoleCommandPreset(command: "shell dumpsys meminfo", description: "Kiểm tra dung lượng RAM đang dùng"),
                ConsoleCommandPreset(command: "shell settings put global window_animation_scale 0.5", description: "Tăng tốc hiệu ứng cửa sổ 2x"),
                ConsoleCommandPreset(command: "shell settings put global transition_animation_scale 0.5", description: "Tăng tốc hiệu ứng chuyển cảnh 2x"),
                ConsoleCommandPreset(command: "shell settings put global animator_duration_scale 0.5", description: "Tăng tốc hiệu ứng nút bấm 2x"),
                ConsoleCommandPreset(command: "shell getprop ro.product.model; getprop ro.build.version.release", description: "Xem mã máy & phiên bản Android")
            ]
        ),
        ConsoleCommandGroup(
            title: "ADB — 5. Điều hướng & Cài đặt sâu (6)",
            icon: "hand.point.up.left",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "shell input keyevent 3", description: "Phím Home"),
                ConsoleCommandPreset(command: "shell input keyevent 4", description: "Phím Back"),
                ConsoleCommandPreset(command: "shell input keyevent 26", description: "Nút Nguồn (Power)"),
                ConsoleCommandPreset(command: "shell cmd statusbar expand-notifications", description: "Mở Thông báo"),
                ConsoleCommandPreset(command: "shell cmd statusbar expand-settings", description: "Mở Control Center"),
                ConsoleCommandPreset(command: "shell am start -a android.settings.APPLICATION_DEVELOPMENT_SETTINGS", description: "Mở thẳng trang Tùy chọn nhà phát triển")
            ]
        ),
        ConsoleCommandGroup(
            title: "ADB — 6. Mạng & Truyền dữ liệu Dev (2)",
            icon: "arrow.left.arrow.right",
            toolType: .adb,
            items: [
                ConsoleCommandPreset(command: "reverse tcp:8080 tcp:8080", description: "Chuyển tiếp cổng giúp điện thoại truy cập localhost của Mac"),
                ConsoleCommandPreset(command: "pull /sdcard/Download/ ~/Desktop/", description: "Kéo toàn bộ thư mục Download về Desktop Mac")
            ]
        )
    ]

    static let scrcpyGroups: [ConsoleCommandGroup] = [
        ConsoleCommandGroup(
            title: "Scrcpy — 1. Kết nối & Thiết bị (5)",
            icon: "link",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy -d", description: "Chỉ chọn thiết bị cắm cáp USB"),
                ConsoleCommandPreset(command: "scrcpy -e", description: "Chỉ chọn thiết bị kết nối Wi-Fi TCP/IP"),
                ConsoleCommandPreset(command: "scrcpy --tcpip", description: "Tự động bật và kết nối Wi-Fi TCP/IP"),
                ConsoleCommandPreset(command: "scrcpy --force-adb-forward", description: "Ép dùng adb forward thay vì reverse"),
                ConsoleCommandPreset(command: "scrcpy --kill-adb-on-close", description: "Tắt luôn tiến trình ADB khi đóng cửa sổ")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 2. Video, FPS & Codec (8)",
            icon: "film",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy -m 1920", description: "Giới hạn độ phân giải tối đa 1920px"),
                ConsoleCommandPreset(command: "scrcpy -b 16M", description: "Đặt bitrate video cao 16 Mbps"),
                ConsoleCommandPreset(command: "scrcpy --max-fps=60", description: "Giới hạn khung hình 60 FPS"),
                ConsoleCommandPreset(command: "scrcpy --video-codec=h265", description: "Dùng chuẩn nén H.265/HEVC tiết kiệm băng thông"),
                ConsoleCommandPreset(command: "scrcpy --video-codec=av1", description: "Dùng chuẩn nén AV1 mới nhất"),
                ConsoleCommandPreset(command: "scrcpy --video-buffer=50", description: "Thêm bộ đệm 50ms chống giật khi Wi-Fi yếu"),
                ConsoleCommandPreset(command: "scrcpy --no-video", description: "Tắt hình ảnh, chỉ truyền âm thanh hoặc điều khiển"),
                ConsoleCommandPreset(command: "scrcpy --list-encoders", description: "Liệt kê toàn bộ bộ mã hóa video/audio trên máy")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 3. Màn hình, DeX & Xoay/Cắt (8)",
            icon: "desktopcomputer",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy --list-displays", description: "Liệt kê ID các màn hình vật lý & màn hình ảo"),
                ConsoleCommandPreset(command: "scrcpy --display-id=0", description: "Chiếu màn hình theo ID chỉ định"),
                ConsoleCommandPreset(command: "scrcpy --new-display=1920x1080/160", description: "Tạo màn hình ảo Desktop/DeX Full HD"),
                ConsoleCommandPreset(command: "scrcpy --no-vd-destroy-content", description: "Giữ lại app đang chạy khi đóng màn hình ảo"),
                ConsoleCommandPreset(command: "scrcpy --no-vd-system-decorations", description: "Ẩn thanh điều hướng trên màn hình ảo"),
                ConsoleCommandPreset(command: "scrcpy --orientation=90", description: "Xoay ngang màn hình 90 độ"),
                ConsoleCommandPreset(command: "scrcpy --crop=1080:1080:0:0", description: "Cắt vùng khung hình chiếu"),
                ConsoleCommandPreset(command: "scrcpy --display-ime-policy=hide", description: "Ẩn bàn phím ảo trên điện thoại khi gõ từ Mac")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 4. Chế độ Webcam / Camera (5)",
            icon: "camera.aperture",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy --list-cameras", description: "Liệt kê tất cả camera trên điện thoại"),
                ConsoleCommandPreset(command: "scrcpy --list-camera-sizes", description: "Xem độ phân giải và FPS hỗ trợ của camera"),
                ConsoleCommandPreset(command: "scrcpy --video-source=camera --camera-facing=back --camera-size=1920x1080", description: "Dùng camera sau làm Webcam Full HD"),
                ConsoleCommandPreset(command: "scrcpy --video-source=camera --camera-facing=front --camera-fps=60", description: "Dùng camera trước làm Webcam 60fps"),
                ConsoleCommandPreset(command: "scrcpy --video-source=camera --camera-high-speed", description: "Bật quay camera tốc độ cao 120/240fps")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 5. Âm thanh / Audio (6)",
            icon: "speaker.wave.3",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy --no-audio", description: "Tắt truyền âm thanh"),
                ConsoleCommandPreset(command: "scrcpy --audio-source=mic", description: "Thu âm từ micro điện thoại sang Mac"),
                ConsoleCommandPreset(command: "scrcpy --audio-dup", description: "Phát âm thanh đồng thời trên cả điện thoại và Mac (Android 13+)"),
                ConsoleCommandPreset(command: "scrcpy --audio-codec=flac", description: "Truyền âm thanh không nén chất lượng cao FLAC"),
                ConsoleCommandPreset(command: "scrcpy --audio-bit-rate=256K", description: "Đặt bitrate âm thanh 256 Kbps"),
                ConsoleCommandPreset(command: "scrcpy --audio-buffer=50", description: "Đặt bộ đệm âm thanh 50ms chống rè")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 6. Bàn phím, Chuột, Tay cầm & OTG (7)",
            icon: "keyboard",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy -n", description: "Chế độ chỉ xem, khóa điều khiển chuột/phím"),
                ConsoleCommandPreset(command: "scrcpy --keyboard=uhid", description: "Giả lập bàn phím vật lý UHID gõ tiếng Việt chuẩn"),
                ConsoleCommandPreset(command: "scrcpy --mouse=uhid", description: "Giả lập chuột vật lý UHID"),
                ConsoleCommandPreset(command: "scrcpy --gamepad=uhid", description: "Truyền 1–2 tay cầm chơi game từ Mac sang Android"),
                ConsoleCommandPreset(command: "scrcpy --otg", description: "Chế độ OTG thuần không cần bật USB Debugging"),
                ConsoleCommandPreset(command: "scrcpy --no-clipboard-autosync", description: "Tắt tự động đồng bộ clipboard 2 chiều"),
                ConsoleCommandPreset(command: "scrcpy --shortcut-mod=lctrl", description: "Đổi phím tắt MOD sang Left Control")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 7. Quản lý Cửa sổ trên Mac (6)",
            icon: "macwindow",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy --always-on-top", description: "Ghim cửa sổ nổi trên cùng mọi app khác"),
                ConsoleCommandPreset(command: "scrcpy --window-borderless", description: "Mở cửa sổ không viền"),
                ConsoleCommandPreset(command: "scrcpy -f", description: "Mở chế độ toàn màn hình Fullscreen"),
                ConsoleCommandPreset(command: "scrcpy --window-title=\"Honor Magic 4\"", description: "Đặt tiêu đề tùy chỉnh cho cửa sổ"),
                ConsoleCommandPreset(command: "scrcpy --window-x=100 --window-y=100 --window-width=450", description: "Đặt sẵn tọa độ và kích thước cửa sổ"),
                ConsoleCommandPreset(command: "scrcpy --disable-screensaver", description: "Chặn Mac tự bật trình bảo vệ màn hình khi đang chiếu")
            ]
        ),
        ConsoleCommandGroup(
            title: "Scrcpy — 8. Nguồn, Chạy App & Ghi hình (9)",
            icon: "record.circle",
            toolType: .scrcpy,
            items: [
                ConsoleCommandPreset(command: "scrcpy --list-apps", description: "Liệt kê toàn bộ tên ứng dụng & package name trên máy"),
                ConsoleCommandPreset(command: "scrcpy --start-app=<package>", description: "Mở ngay một ứng dụng cụ thể khi kết nối"),
                ConsoleCommandPreset(command: "scrcpy -S -w", description: "Tắt màn hình điện thoại nhưng giữ máy luôn thức"),
                ConsoleCommandPreset(command: "scrcpy --power-off-on-close", description: "Tự khóa màn hình điện thoại khi tắt cửa sổ chiếu"),
                ConsoleCommandPreset(command: "scrcpy -t", description: "Hiển thị điểm chạm ngón tay màu trắng"),
                ConsoleCommandPreset(command: "scrcpy --record=~/Desktop/scrcpy_record.mp4", description: "Quay video + âm thanh lưu thẳng ra Desktop"),
                ConsoleCommandPreset(command: "scrcpy --no-video-playback --record=~/Desktop/audio.m4a", description: "Chỉ thu âm ngầm không hiện cửa sổ"),
                ConsoleCommandPreset(command: "scrcpy --time-limit=600", description: "Tự động ngắt kết nối sau 600 giây"),
                ConsoleCommandPreset(command: "scrcpy --push-target=/sdcard/Movies/", description: "Đổi thư mục mặc định khi kéo thả file vào cửa sổ")
            ]
        )
    ]

    static let allGroups: [ConsoleCommandGroup] = adbGroups + scrcpyGroups
}
