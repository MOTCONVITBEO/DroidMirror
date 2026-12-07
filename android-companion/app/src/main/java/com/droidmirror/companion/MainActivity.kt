package com.droidmirror.companion

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.widget.Button
import android.widget.EditText
import android.widget.TextView
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import com.journeyapps.barcodescanner.ScanContract
import com.journeyapps.barcodescanner.ScanOptions

class MainActivity : AppCompatActivity() {

    private lateinit var tvAccessibilityStatus: TextView
    private lateinit var tvStatus: TextView
    private lateinit var etWebSocketUrl: EditText

    private val qrLauncher = registerForActivityResult(ScanContract()) { result ->
        val contents = result.contents
        if (!contents.isNullOrBlank()) {
            etWebSocketUrl.setText(contents)
            tvStatus.text = "Đã quét QR: $contents"
        }
    }

    private val projectionLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        if (result.resultCode == Activity.RESULT_OK && result.data != null) {
            val wsUrl = etWebSocketUrl.text.toString().trim()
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
            tvStatus.text = "Đang chiếu màn hình tới $wsUrl"
        } else {
            tvStatus.text = "Người dùng từ chối quyền chia sẻ màn hình"
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        tvAccessibilityStatus = findViewById(R.id.tvAccessibilityStatus)
        tvStatus = findViewById(R.id.tvStatus)
        etWebSocketUrl = findViewById(R.id.etWebSocketUrl)

        findViewById<Button>(R.id.btnEnableAccessibility).setOnClickListener {
            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
        }

        findViewById<Button>(R.id.btnScanQr).setOnClickListener {
            val options = ScanOptions().apply {
                setDesiredBarcodeFormats(ScanOptions.QR_CODE)
                setPrompt("Quét mã QR trên cửa sổ DroidMirror (Mac)")
                setBeepEnabled(false)
                setOrientationLocked(true)
            }
            qrLauncher.launch(options)
        }

        findViewById<Button>(R.id.btnStartMirror).setOnClickListener {
            val url = etWebSocketUrl.text.toString().trim()
            if (!url.startsWith("ws://")) {
                Toast.makeText(this, "Vui lòng quét QR hoặc nhập địa chỉ ws://...", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }
            val projectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            projectionLauncher.launch(projectionManager.createScreenCaptureIntent())
        }

        findViewById<Button>(R.id.btnStopMirror).setOnClickListener {
            val stopIntent = Intent(this, ScreenCaptureService::class.java).apply {
                action = ScreenCaptureService.ACTION_STOP
            }
            startService(stopIntent)
            tvStatus.text = "Đã dừng chiếu màn hình"
        }

        WebSocketClientManager.statusListener = object : WebSocketClientManager.StatusListener {
            override fun onConnected() {
                runOnUiThread {
                    tvStatus.text = "Đã kết nối WebSocket tới Mac!"
                }
            }

            override fun onDisconnected(reason: String) {
                runOnUiThread {
                    tvStatus.text = "Đã ngắt kết nối: $reason"
                }
            }

            override fun onError(error: String) {
                runOnUiThread {
                    tvStatus.text = "Lỗi WebSocket: $error"
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        val enabled = RemoteControlAccessibilityService.isEnabled()
        tvAccessibilityStatus.text = if (enabled) {
            "Trạng thái Trợ năng: Đã bật (Sẵn sàng điều khiển từ xa)"
        } else {
            "Trạng thái Trợ năng: Chưa bật (Bấm nút bên dưới để cấp quyền)"
        }
    }
}
