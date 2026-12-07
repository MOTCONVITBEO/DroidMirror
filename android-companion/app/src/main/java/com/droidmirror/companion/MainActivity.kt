package com.droidmirror.companion

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.widget.Toast
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.LockOpen
import androidx.compose.material.icons.filled.QrCodeScanner
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Divider
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.journeyapps.barcodescanner.ScanContract
import com.journeyapps.barcodescanner.ScanOptions
import rikka.shizuku.Shizuku

class MainActivity : AppCompatActivity() {

    private var wsUrlState by mutableStateOf("")
    private var mirrorStatusState by mutableStateOf("Sẵn sàng")
    private var accessibilityEnabledState by mutableStateOf(false)

    private val shizukuPermissionListener = Shizuku.OnRequestPermissionResultListener { _, grantResult ->
        AdbPortManager.refreshEnvironment(this)
        if (grantResult != PackageManager.PERMISSION_GRANTED) {
            Toast.makeText(this, "Bạn cần cấp quyền Shizuku để mở cổng ADB 5555.", Toast.LENGTH_SHORT).show()
        }
    }

    private val shizukuBinderListener = Shizuku.OnBinderReceivedListener {
        AdbPortManager.refreshEnvironment(this)
    }

    private val shizukuDeadListener = Shizuku.OnBinderDeadListener {
        AdbPortManager.refreshEnvironment(this)
    }

    private val notificationPermissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { _ -> }

    private val qrLauncher = registerForActivityResult(ScanContract()) { result ->
        val contents = result.contents
        if (!contents.isNullOrBlank()) {
            wsUrlState = contents
            mirrorStatusState = "Đã quét QR: $contents"
        }
    }

    private val projectionLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK && result.data != null) {
            val wsUrl = wsUrlState.trim()
            val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, result.resultCode)
                putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, result.data)
                putExtra(ScreenCaptureService.EXTRA_WS_URL, wsUrl)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
            mirrorStatusState = "Đang chiếu màn hình tới $wsUrl"
        } else {
            mirrorStatusState = "Người dùng từ chối quyền chia sẻ màn hình"
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        Shizuku.addRequestPermissionResultListener(shizukuPermissionListener)
        Shizuku.addBinderReceivedListenerSticky(shizukuBinderListener)
        Shizuku.addBinderDeadListener(shizukuDeadListener)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                notificationPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
            }
        }

        WebSocketClientManager.statusListener = object : WebSocketClientManager.StatusListener {
            override fun onConnected() {
                runOnUiThread { mirrorStatusState = "Đã kết nối WebSocket tới Mac!" }
            }

            override fun onDisconnected(reason: String) {
                runOnUiThread { mirrorStatusState = "Đã ngắt kết nối: $reason" }
            }

            override fun onError(error: String) {
                runOnUiThread { mirrorStatusState = "Lỗi WebSocket: $error" }
            }
        }

        setContent {
            MaterialTheme {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    CompanionMainScreen()
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        accessibilityEnabledState = RemoteControlAccessibilityService.isEnabled()
        AdbPortManager.refreshEnvironment(this)
    }

    override fun onDestroy() {
        super.onDestroy()
        Shizuku.removeRequestPermissionResultListener(shizukuPermissionListener)
        Shizuku.removeBinderReceivedListener(shizukuBinderListener)
        Shizuku.removeBinderDeadListener(shizukuDeadListener)
    }

    @Composable
    private fun CompanionMainScreen() {
        val adbState by AdbPortManager.uiState.collectAsState()

        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Text(
                text = "DroidMirror Companion",
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold
            )

            SecureAdbPortCard(state = adbState)

            NoAdbMirrorCard()
        }
    }

    @OptIn(ExperimentalLayoutApi::class, ExperimentalMaterial3Api::class)
    @Composable
    private fun SecureAdbPortCard(state: AdbPortUiState) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            colors = CardDefaults.cardColors(
                containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f)
            )
        ) {
            Column(
                modifier = Modifier.padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.Security,
                        contentDescription = null,
                        tint = if (state.isPortOpen) Color(0xFF2E7D32) else MaterialTheme.colorScheme.primary
                    )
                    Text(
                        text = "Cổng ADB Bảo Mật (Port 5555)",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold
                    )
                }

                // Trạng thái Shizuku & IP
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        Text(
                            text = "Shizuku: " + when {
                                !state.shizukuRunning -> "Chưa chạy"
                                !state.shizukuPermissionGranted -> "Chưa cấp quyền"
                                else -> "Sẵn sàng"
                            },
                            style = MaterialTheme.typography.bodySmall,
                            color = if (state.shizukuRunning && state.shizukuPermissionGranted) Color(0xFF2E7D32) else Color(0xFFC62828),
                            fontWeight = FontWeight.SemiBold
                        )
                        Text(
                            text = "IP Hotspot/LAN: ${state.hotspotOrLanIP}:${state.currentPort}",
                            style = MaterialTheme.typography.bodySmall,
                            fontFamily = FontFamily.Monospace
                        )
                    }

                    if (state.shizukuRunning && !state.shizukuPermissionGranted) {
                        OutlinedButton(onClick = { AdbPortManager.requestShizukuPermission() }) {
                            Text("Cấp quyền Shizuku")
                        }
                    } else if (!state.shizukuRunning) {
                        OutlinedButton(onClick = { AdbPortManager.refreshEnvironment(this@MainActivity) }) {
                            Text("Kiểm tra lại")
                        }
                    }
                }

                // Cảnh báo khóa RSA máy Mac
                if (state.shizukuRunning && state.shizukuPermissionGranted && !state.hasAuthorizedRsaKeys) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(Color(0xFFFFEBEE), RoundedCornerShape(8.dp))
                            .padding(10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Default.Warning,
                            contentDescription = null,
                            tint = Color(0xFFC62828)
                        )
                        Text(
                            text = "Chưa có khóa RSA máy Mac tin cậy (/data/misc/adb/adb_keys). Khi Mac kết nối, hãy bấm xác nhận hộp thoại \"Allow USB debugging\" trên màn hình!",
                            style = MaterialTheme.typography.bodySmall,
                            color = Color(0xFFB71C1C)
                        )
                    }
                }

                // Chọn thời gian tự động đóng cổng (Auto-Timeout)
                Text(
                    text = "Thời gian chờ tự khóa khi chưa kết nối:",
                    style = MaterialTheme.typography.labelMedium
                )
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf(1, 3, 5, 10).forEach { mins ->
                        FilterChip(
                            selected = state.selectedTimeoutMinutes == mins,
                            onClick = { AdbPortManager.setTimeoutMinutes(mins) },
                            label = { Text("${mins} phút") },
                            enabled = !state.isPortOpen
                        )
                    }
                }

                // Đồng hồ đếm ngược & IP Mac đang nối
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(8.dp),
                    color = MaterialTheme.colorScheme.surface
                ) {
                    Column(
                        modifier = Modifier.padding(10.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Text(
                            text = state.statusMessage,
                            style = MaterialTheme.typography.bodySmall,
                            fontWeight = FontWeight.Medium,
                            color = if (state.isPortOpen) Color(0xFF1565C0) else MaterialTheme.colorScheme.onSurface
                        )
                        if (state.isPortOpen) {
                            val mm = state.remainingSeconds / 60
                            val ss = state.remainingSeconds % 60
                            Text(
                                text = if (state.isClientConnected) {
                                    "Máy Mac đang kết nối: ${state.connectedClientIP ?: ""}"
                                } else {
                                    String.format("Đếm ngược tự khóa: %02d:%02d", mm, ss)
                                },
                                style = MaterialTheme.typography.titleMedium,
                                fontFamily = FontFamily.Monospace,
                                fontWeight = FontWeight.Bold,
                                color = if (state.isClientConnected) Color(0xFF2E7D32) else Color(0xFFE65100)
                            )

                            val clientIp = state.connectedClientIP
                            if (clientIp != null && !state.trustedMacIPs.contains(clientIp)) {
                                OutlinedButton(
                                    onClick = { AdbPortManager.trustMacIP(this@MainActivity, clientIp) }
                                ) {
                                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                                    Spacer(Modifier.width(6.dp))
                                    Text("Lưu $clientIp vào Mac tin cậy")
                                }
                            }
                        }
                    }
                }

                if (state.errorMessage != null) {
                    Text(
                        text = state.errorMessage,
                        style = MaterialTheme.typography.bodySmall,
                        color = Color(0xFFC62828)
                    )
                }

                // Nút Mở cổng & Khóa cổng
                if (!state.isPortOpen) {
                    Button(
                        onClick = {
                            AdbPortManager.enableFixedTcpipPort(
                                context = this@MainActivity,
                                port = 5555,
                                timeoutMinutes = state.selectedTimeoutMinutes
                            )
                        },
                        modifier = Modifier.fillMaxWidth(),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF2E7D32))
                    ) {
                        Icon(Icons.Default.LockOpen, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text("Mở cổng 5555 (Tự khóa sau ${state.selectedTimeoutMinutes} phút)")
                    }
                } else {
                    Button(
                        onClick = {
                            AdbPortManager.disableTcpipPort(this@MainActivity)
                        },
                        modifier = Modifier.fillMaxWidth(),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFC62828))
                    ) {
                        Icon(Icons.Default.Lock, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text("Khóa cổng & Ngắt kết nối ngay")
                    }
                }
            }
        }
    }

    @Composable
    private fun NoAdbMirrorCard() {
        Card(
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier.padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "Chế độ Không ADB (WebSocket Mirror)",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )

                Text(
                    text = if (accessibilityEnabledState) {
                        "Trạng thái Trợ năng: Đã bật (Sẵn sàng điều khiển từ xa)"
                    } else {
                        "Trạng thái Trợ năng: Chưa bật"
                    },
                    style = MaterialTheme.typography.bodySmall,
                    color = if (accessibilityEnabledState) Color(0xFF2E7D32) else Color(0xFFE65100)
                )

                OutlinedButton(
                    onClick = { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("Mở Cài đặt Trợ năng (Accessibility)")
                }

                Divider()

                OutlinedTextField(
                    value = wsUrlState,
                    onValueChange = { wsUrlState = it },
                    label = { Text("Địa chỉ WebSocket Mac (ws://...)") },
                    placeholder = { Text("ws://192.168.1.x:8765") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )

                OutlinedButton(
                    onClick = {
                        val options = ScanOptions().apply {
                            setDesiredBarcodeFormats(ScanOptions.QR_CODE)
                            setPrompt("Quét mã QR trên cửa sổ DroidMirror (Mac)")
                            setBeepEnabled(false)
                            setOrientationLocked(true)
                        }
                        qrLauncher.launch(options)
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Default.QrCodeScanner, contentDescription = null)
                    Spacer(Modifier.width(8.dp))
                    Text("Quét mã QR từ màn hình Mac")
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Button(
                        onClick = {
                            val url = wsUrlState.trim()
                            if (!url.startsWith("ws://")) {
                                Toast.makeText(
                                    this@MainActivity,
                                    "Vui lòng quét QR hoặc nhập địa chỉ ws://...",
                                    Toast.LENGTH_SHORT
                                ).show()
                                return@Button
                            }
                            val projectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                            projectionLauncher.launch(projectionManager.createScreenCaptureIntent())
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Bắt đầu chiếu")
                    }

                    OutlinedButton(
                        onClick = {
                            val stopIntent = Intent(this@MainActivity, ScreenCaptureService::class.java).apply {
                                action = ScreenCaptureService.ACTION_STOP
                            }
                            startService(stopIntent)
                            mirrorStatusState = "Đã dừng chiếu màn hình"
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Text("Dừng chiếu")
                    }
                }

                Spacer(Modifier.height(2.dp))
                Text(
                    text = "Trạng thái: $mirrorStatusState",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.secondary
                )
            }
        }
    }
}
