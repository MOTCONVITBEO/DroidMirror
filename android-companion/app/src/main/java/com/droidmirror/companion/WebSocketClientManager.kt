package com.droidmirror.companion

import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import okio.ByteString.Companion.toByteString
import java.util.concurrent.TimeUnit

object WebSocketClientManager {

    interface StatusListener {
        fun onConnected()
        fun onDisconnected(reason: String)
        fun onError(error: String)
    }

    private val client = OkHttpClient.Builder()
        .pingInterval(15, TimeUnit.SECONDS)
        .connectTimeout(10, TimeUnit.SECONDS)
        .build()

    private var webSocket: WebSocket? = null
    @Volatile
    var isConnected: Boolean = false
        private set

    var statusListener: StatusListener? = null
    var commandHandler: ((String) -> Unit)? = null

    fun connect(url: String) {
        disconnect()
        val request = Request.Builder().url(url).build()
        webSocket = client.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                isConnected = true
                statusListener?.onConnected()
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                commandHandler?.invoke(text)
            }

            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                isConnected = false
                webSocket.close(1000, null)
                statusListener?.onDisconnected(reason.ifEmpty { "Đã đóng kết nối" })
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                isConnected = false
                statusListener?.onError(t.message ?: "Lỗi kết nối WebSocket")
            }
        })
    }

    fun sendFrame(jpegBytes: ByteArray): Boolean {
        val ws = webSocket ?: return false
        if (!isConnected) return false
        return ws.send(jpegBytes.toByteString())
    }

    fun disconnect() {
        isConnected = false
        webSocket?.close(1000, "Client stopped")
        webSocket = null
    }
}
