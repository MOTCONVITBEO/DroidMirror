package com.droidmirror.companion

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import androidx.core.app.NotificationCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import rikka.shizuku.Shizuku
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.Inet4Address
import java.net.NetworkInterface

data class AdbPortUiState(
    val shizukuRunning: Boolean = false,
    val shizukuPermissionGranted: Boolean = false,
    val isPortOpen: Boolean = false,
    val currentPort: Int = 5555,
    val hotspotOrLanIP: String = "Không xác định",
    val hasAuthorizedRsaKeys: Boolean = true,
    val connectedClientIP: String? = null,
    val isClientConnected: Boolean = false,
    val remainingSeconds: Int = 0,
    val selectedTimeoutMinutes: Int = 3,
    val trustedMacIPs: Set<String> = emptySet(),
    val statusMessage: String = "Cổng ADB 5555 đang đóng an toàn",
    val errorMessage: String? = null
)

object AdbPortManager {

    private const val PREFS_NAME = "droidmirror_adb_security"
    private const val KEY_TRUSTED_IPS = "trusted_mac_ips"
    private const val NOTIF_CHANNEL_ID = "adb_port_guard_channel"
    private const val NOTIF_ID = 2001
    private const val DISCONNECT_GRACE_SECONDS = 60

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val _uiState = MutableStateFlow(AdbPortUiState())
    val uiState: StateFlow<AdbPortUiState> = _uiState.asStateFlow()

    private var monitorJob: Job? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var hotspotReceiver: BroadcastReceiver? = null
    private var wasClientConnectedInSession: Boolean = false

    fun refreshEnvironment(context: Context) {
        val shizukuRunning = try {
            Shizuku.pingBinder()
        } catch (_: Throwable) {
            false
        }
        val permissionGranted = if (shizukuRunning) {
            try {
                Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
            } catch (_: Throwable) {
                false
            }
        } else {
            false
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val trusted = prefs.getStringSet(KEY_TRUSTED_IPS, emptySet()) ?: emptySet()
        val lanIp = getDeviceLanOrHotspotIP() ?: "Chưa có mạng LAN/Hotspot"

        _uiState.update {
            it.copy(
                shizukuRunning = shizukuRunning,
                shizukuPermissionGranted = permissionGranted,
                hotspotOrLanIP = lanIp,
                trustedMacIPs = trusted,
                errorMessage = if (!shizukuRunning) "Shizuku chưa chạy. Vui lòng mở app Shizuku và khởi động dịch vụ." else null
            )
        }

        if (shizukuRunning && permissionGranted) {
            scope.launch {
                val hasKeys = checkAuthorizedRsaKeys()
                _uiState.update { it.copy(hasAuthorizedRsaKeys = hasKeys) }
            }
        }
    }

    fun requestShizukuPermission(requestCode: Int = 1001) {
        try {
            if (Shizuku.pingBinder() && Shizuku.checkSelfPermission() != PackageManager.PERMISSION_GRANTED) {
                Shizuku.requestPermission(requestCode)
            }
        } catch (t: Throwable) {
            _uiState.update {
                it.copy(errorMessage = "Không thể xin quyền Shizuku: ${t.message}")
            }
        }
    }

    fun setTimeoutMinutes(minutes: Int) {
        _uiState.update { it.copy(selectedTimeoutMinutes = minutes.coerceIn(1, 30)) }
    }

    fun trustMacIP(context: Context, ip: String) {
        val cleanIp = ip.trim()
        if (cleanIp.isEmpty()) return
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val updated = (_uiState.value.trustedMacIPs + cleanIp).toSet()
        prefs.edit().putStringSet(KEY_TRUSTED_IPS, updated).apply()
        _uiState.update { it.copy(trustedMacIPs = updated) }
    }

    fun removeTrustedMacIP(context: Context, ip: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val updated = (_uiState.value.trustedMacIPs - ip).toSet()
        prefs.edit().putStringSet(KEY_TRUSTED_IPS, updated).apply()
        _uiState.update { it.copy(trustedMacIPs = updated) }
    }

    // MARK: - Open & Close ADB Port

    fun enableFixedTcpipPort(
        context: Context,
        port: Int = 5555,
        timeoutMinutes: Int = _uiState.value.selectedTimeoutMinutes
    ) {
        val appContext = context.applicationContext
        refreshEnvironment(appContext)

        val current = _uiState.value
        if (!current.shizukuRunning) {
            _uiState.update { it.copy(errorMessage = "Shizuku chưa chạy! Không thể mở cổng ADB.") }
            return
        }
        if (!current.shizukuPermissionGranted) {
            requestShizukuPermission()
            _uiState.update { it.copy(errorMessage = "Chưa có quyền Shizuku. Hãy cấp quyền và thử lại.") }
            return
        }

        scope.launch {
            // Lớp bảo mật 1: Kiểm tra khóa RSA trong /data/misc/adb/adb_keys
            val hasKeys = checkAuthorizedRsaKeys()
            _uiState.update { it.copy(hasAuthorizedRsaKeys = hasKeys) }

            val cmd = "setprop service.adb.tcp.port $port && stop adbd && start adbd"
            val result = runShizukuCommand(cmd)
            if (result.exitCode != 0) {
                _uiState.update {
                    it.copy(
                        isPortOpen = false,
                        errorMessage = "Lỗi mở cổng $port: ${result.output}"
                    )
                }
                return@launch
            }

            wasClientConnectedInSession = false
            val initialSeconds = timeoutMinutes.coerceIn(1, 30) * 60
            val lanIp = getDeviceLanOrHotspotIP() ?: "192.168.43.1"

            _uiState.update {
                it.copy(
                    isPortOpen = true,
                    currentPort = port,
                    hotspotOrLanIP = lanIp,
                    connectedClientIP = null,
                    isClientConnected = false,
                    remainingSeconds = initialSeconds,
                    statusMessage = "Cổng $port đang mở ($lanIp:$port). Tự khóa sau ${initialSeconds}s nếu chưa có Mac kết nối.",
                    errorMessage = null
                )
            }

            registerNetworkAndHotspotWatchers(appContext)
            startCountdownAndConnectionMonitor(appContext, port, initialSeconds)
        }
    }

    fun disableTcpipPort(context: Context, reason: String = "Đã khóa cổng ADB 5555 & ngắt kết nối.") {
        val appContext = context.applicationContext
        monitorJob?.cancel()
        monitorJob = null
        unregisterNetworkAndHotspotWatchers(appContext)
        wasClientConnectedInSession = false

        scope.launch {
            if (isShizukuReady()) {
                runShizukuCommand("setprop service.adb.tcp.port -1 && stop adbd && start adbd")
            }
            _uiState.update {
                it.copy(
                    isPortOpen = false,
                    connectedClientIP = null,
                    isClientConnected = false,
                    remainingSeconds = 0,
                    statusMessage = reason,
                    errorMessage = null
                )
            }
            cancelStatusNotification(appContext)
        }
    }

    // MARK: - Layer 1: RSA Keys & Connected Client IP

    fun checkAuthorizedRsaKeys(): Boolean {
        val result = runShizukuCommand("[ -s /data/misc/adb/adb_keys ] && wc -l < /data/misc/adb/adb_keys || echo 0")
        val count = result.output.trim().toIntOrNull() ?: 0
        return count > 0
    }

    fun getConnectedClientIP(): String? {
        val result = runShizukuCommand("ss -tn state established '( sport = :5555 )' || netstat -tn | grep :5555")
        if (result.exitCode != 0 || result.output.isBlank()) return null

        val lines = result.output.lines()
        for (line in lines) {
            val trimmed = line.trim()
            if (trimmed.isEmpty() || trimmed.startsWith("Recv-Q") || trimmed.startsWith("Proto")) continue
            if (!trimmed.contains(":5555")) continue
            if (trimmed.contains("LISTEN")) continue

            // Tìm cột địa chỉ peer (thường là cột cuối hoặc cột chứa IP không phải :5555)
            val tokens = trimmed.split(Regex("\\s+")).filter { it.isNotBlank() }
            for (token in tokens.reversed()) {
                if (token.contains(":") && !token.endsWith(":5555")) {
                    val ip = extractIPFromEndpoint(token)
                    if (!ip.isNullOrEmpty() && ip != "0.0.0.0" && ip != "::" && ip != "127.0.0.1") {
                        return ip
                    }
                }
            }
        }
        return null
    }

    private fun extractIPFromEndpoint(endpoint: String): String? {
        val clean = endpoint.removePrefix("::ffff:")
        val lastColon = clean.lastIndexOf(':')
        if (lastColon <= 0) return null
        return clean.substring(0, lastColon).trim('[', ']')
    }

    // MARK: - Layer 2: Smart Auto-Timeout Coroutine

    private fun startCountdownAndConnectionMonitor(
        context: Context,
        port: Int,
        initialTimeoutSeconds: Int
    ) {
        monitorJob?.cancel()
        monitorJob = scope.launch {
            var secondsLeft = initialTimeoutSeconds
            var tickCounter = 0

            while (isActive && _uiState.value.isPortOpen) {
                if (tickCounter % 2 == 0) {
                    val clientIp = getConnectedClientIP()
                    if (clientIp != null) {
                        wasClientConnectedInSession = true
                        secondsLeft = DISCONNECT_GRACE_SECONDS
                        val isTrusted = _uiState.value.trustedMacIPs.contains(clientIp)
                        val trustTag = if (isTrusted) " (Tin cậy)" else " (Mới)"
                        val msg = "Đang kết nối an toàn với $clientIp$trustTag"
                        _uiState.update {
                            it.copy(
                                isClientConnected = true,
                                connectedClientIP = clientIp,
                                remainingSeconds = secondsLeft,
                                statusMessage = msg
                            )
                        }
                        updateStatusNotification(context, "ADB $port đang mở", msg)
                    } else {
                        if (wasClientConnectedInSession) {
                            _uiState.update {
                                it.copy(
                                    isClientConnected = false,
                                    connectedClientIP = null,
                                    remainingSeconds = secondsLeft,
                                    statusMessage = "Máy Mac đã ngắt kết nối. Tự khóa cổng sau ${secondsLeft}s..."
                                )
                            }
                        } else {
                            _uiState.update {
                                it.copy(
                                    isClientConnected = false,
                                    connectedClientIP = null,
                                    remainingSeconds = secondsLeft,
                                    statusMessage = "Đang chờ máy Mac kết nối... Tự khóa sau ${secondsLeft}s"
                                )
                            }
                        }
                        updateStatusNotification(
                            context,
                            "ADB $port đang mở (Tự khóa sau ${secondsLeft}s)",
                            _uiState.value.statusMessage
                        )
                    }
                }

                if (!_uiState.value.isClientConnected) {
                    if (secondsLeft <= 0) {
                        disableTcpipPort(context, "Hết thời gian chờ — Đã tự động khóa cổng ADB $port.")
                        break
                    }
                    secondsLeft -= 1
                    _uiState.update { it.copy(remainingSeconds = secondsLeft) }
                }

                tickCounter += 1
                delay(1000L)
            }
        }
    }

    // MARK: - Layer 3: Hotspot / Network Auto-Lock

    private fun registerNetworkAndHotspotWatchers(context: Context) {
        unregisterNetworkAndHotspotWatchers(context)

        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        if (cm != null) {
            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .build()
            val callback = object : ConnectivityManager.NetworkCallback() {
                override fun onLost(network: Network) {
                    if (_uiState.value.isPortOpen && getDeviceLanOrHotspotIP() == null) {
                        disableTcpipPort(context, "Mất mạng LAN/Wi-Fi — Đã tự động khóa cổng ADB 5555.")
                    }
                }
            }
            try {
                cm.registerNetworkCallback(request, callback)
                networkCallback = callback
            } catch (_: Throwable) {
            }
        }

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                if (intent?.action == "android.net.wifi.WIFI_AP_STATE_CHANGED") {
                    val state = intent.getIntExtra("wifi_state", -1)
                    // 10 = WIFI_AP_STATE_DISABLING, 11 = WIFI_AP_STATE_DISABLED
                    if ((state == 10 || state == 11) && _uiState.value.isPortOpen) {
                        disableTcpipPort(context, "Đã tắt Hotspot — Tự động khóa cổng ADB 5555 để bảo mật.")
                    }
                }
            }
        }
        try {
            val filter = IntentFilter("android.net.wifi.WIFI_AP_STATE_CHANGED")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("DEPRECATION")
                context.registerReceiver(receiver, filter)
            }
            hotspotReceiver = receiver
        } catch (_: Throwable) {
        }
    }

    private fun unregisterNetworkAndHotspotWatchers(context: Context) {
        networkCallback?.let { cb ->
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            try {
                cm?.unregisterNetworkCallback(cb)
            } catch (_: Throwable) {
            }
        }
        networkCallback = null

        hotspotReceiver?.let { rx ->
            try {
                context.unregisterReceiver(rx)
            } catch (_: Throwable) {
            }
        }
        hotspotReceiver = null
    }

    // MARK: - Shizuku Process Helper

    private data class CommandResult(val exitCode: Int, val output: String)

    private fun isShizukuReady(): Boolean {
        return try {
            Shizuku.pingBinder() && Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
        } catch (_: Throwable) {
            false
        }
    }

    private fun runShizukuCommand(command: String): CommandResult {
        if (!isShizukuReady()) {
            return CommandResult(-1, "Shizuku chưa sẵn sàng hoặc chưa được cấp quyền")
        }
        return try {
            val newProcessMethod = Shizuku::class.java.getDeclaredMethod(
                "newProcess",
                Array<String>::class.java,
                Array<String>::class.java,
                String::class.java
            )
            newProcessMethod.isAccessible = true
            val process = newProcessMethod.invoke(
                null,
                arrayOf("sh", "-c", command),
                null,
                null
            ) as Process
            val stdout = BufferedReader(InputStreamReader(process.inputStream)).readText()
            val stderr = BufferedReader(InputStreamReader(process.errorStream)).readText()
            val exitCode = process.waitFor()
            val combined = listOf(stdout, stderr).filter { it.isNotBlank() }.joinToString("\n")
            CommandResult(exitCode, combined)
        } catch (t: Throwable) {
            CommandResult(-1, t.message ?: "Lỗi thực thi Shizuku")
        }
    }

    // MARK: - Notifications & LAN IP

    private fun updateStatusNotification(context: Context, title: String, content: String) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIF_CHANNEL_ID,
                "Bảo mật Cổng ADB 5555",
                NotificationManager.IMPORTANCE_LOW
            )
            manager.createNotificationChannel(channel)
        }
        val notification = NotificationCompat.Builder(context, NOTIF_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentTitle(title)
            .setContentText(content)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
        try {
            manager.notify(NOTIF_ID, notification)
        } catch (_: SecurityException) {
        }
    }

    private fun cancelStatusNotification(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        manager.cancel(NOTIF_ID)
    }

    private fun getDeviceLanOrHotspotIP(): String? {
        return try {
            val interfaces = NetworkInterface.getNetworkInterfaces() ?: return null
            var fallback: String? = null
            for (iface in interfaces) {
                if (!iface.isUp || iface.isLoopback) continue
                val name = iface.name.lowercase()
                for (addr in iface.inetAddresses) {
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        val ip = addr.hostAddress ?: continue
                        if (name.contains("ap") || name.contains("wlan")) {
                            return ip
                        }
                        if (fallback == null) {
                            fallback = ip
                        }
                    }
                }
            }
            fallback
        } catch (_: Throwable) {
            null
        }
    }
}
