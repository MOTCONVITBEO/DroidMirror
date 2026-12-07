package com.droidmirror.companion

import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

class AdbTileService : TileService() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var observeJob: Job? = null

    override fun onStartListening() {
        super.onStartListening()
        AdbPortManager.refreshEnvironment(this)

        observeJob?.cancel()
        observeJob = scope.launch {
            AdbPortManager.uiState.collectLatest { state ->
                updateTileUI(state)
            }
        }
    }

    override fun onStopListening() {
        super.onStopListening()
        observeJob?.cancel()
        observeJob = null
    }

    override fun onClick() {
        super.onClick()
        AdbPortManager.refreshEnvironment(this)
        val state = AdbPortManager.uiState.value

        if (!state.shizukuRunning || !state.shizukuPermissionGranted) {
            val intent = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startActivityAndCollapse(
                    android.app.PendingIntent.getActivity(
                        this,
                        0,
                        intent,
                        android.app.PendingIntent.FLAG_IMMUTABLE
                    )
                )
            } else {
                @Suppress("DEPRECATION")
                startActivityAndCollapse(intent)
            }
            return
        }

        if (state.isPortOpen) {
            AdbPortManager.disableTcpipPort(this, "Đã tắt nhanh ADB 5555 từ Quick Settings.")
        } else {
            AdbPortManager.enableFixedTcpipPort(this, port = 5555, timeoutMinutes = 3)
        }
    }

    private fun updateTileUI(state: AdbPortUiState) {
        val tile = qsTile ?: return
        tile.label = getString(R.string.tile_adb_label)
        tile.state = if (state.isPortOpen) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = when {
                !state.shizukuRunning -> "Chưa bật Shizuku"
                !state.shizukuPermissionGranted -> "Chưa cấp quyền"
                state.isPortOpen && state.isClientConnected -> "Đã nối ${state.connectedClientIP ?: ""}"
                state.isPortOpen -> "Mở • ${state.remainingSeconds}s"
                else -> "Đang khóa"
            }
        }
        tile.updateTile()
    }
}
