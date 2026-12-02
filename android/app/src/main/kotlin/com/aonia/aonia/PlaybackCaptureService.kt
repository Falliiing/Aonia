package com.aonia.aonia

import android.annotation.SuppressLint
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ResultReceiver
import android.os.SystemClock
import android.util.Base64
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread

@android.annotation.TargetApi(29)
class PlaybackCaptureService : Service() {
    private companion object {
        const val CAPTURE_SECONDS = 15
        const val PREVIEW_SECONDS = 8
        const val FINGERPRINT_RATE = 8000
    }
    private val main = Handler(Looper.getMainLooper())
    private var receiver: ResultReceiver? = null
    private var projection: MediaProjection? = null
    @Volatile private var running = false
    private val callback = object : MediaProjection.Callback() {
        override fun onStop() { if (running) finish(null, "系统已结束播放捕获") }
    }
    override fun onBind(intent: Intent?): IBinder? = null
    @Suppress("DEPRECATION")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (running) return START_NOT_STICKY
        receiver = intent?.getParcelableExtra("receiver")
        try {
            val notifications = getSystemService(NotificationManager::class.java)
            notifications.createNotificationChannel(NotificationChannel("device-recognition", "设备播放识曲", NotificationManager.IMPORTANCE_LOW))
            startForeground(8095, Notification.Builder(this, "device-recognition").setSmallIcon(R.drawable.ic_stat_music).setContentTitle("正在识别设备播放的音乐").setOngoing(true).build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
            val grant = intent?.getParcelableExtra<Intent>("grant") ?: error("no grant")
            val source = getSystemService(MediaProjectionManager::class.java).getMediaProjection(Activity.RESULT_OK, grant) ?: error("no projection")
            projection = source
            source.registerCallback(callback, main)
            running = true
            thread(name = "Aonia playback sample") {
                try {
                    val samples = record(source) { preview ->
                        main.post {
                            if (running) receiver?.send(Activity.RESULT_FIRST_USER, Bundle().apply { putString("pcm", preview) })
                        }
                    }
                    main.post { if (running) finish(samples, null) }
                } catch (_: Exception) { main.post { if (running) finish(null, "未能捕获设备播放，请检查音频输出或播放应用的捕获限制") } }
            }
        } catch (_: Exception) { finish(null, "系统未允许捕获设备播放") }
        return START_NOT_STICKY
    }

    @SuppressLint("MissingPermission")
    private fun record(source: MediaProjection, onPreview: (String) -> Unit): String {
        val config = AudioPlaybackCaptureConfiguration.Builder(source)
            .addMatchingUsage(AudioAttributes.USAGE_MEDIA).addMatchingUsage(AudioAttributes.USAGE_GAME).addMatchingUsage(AudioAttributes.USAGE_UNKNOWN).build()
        val rate = 48000
        val format = AudioFormat.Builder().setSampleRate(rate).setEncoding(AudioFormat.ENCODING_PCM_16BIT).setChannelMask(AudioFormat.CHANNEL_IN_MONO).build()
        val bufferSize = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        val input = AudioRecord.Builder().setAudioPlaybackCaptureConfig(config).setAudioFormat(format).setBufferSizeInBytes(maxOf(8192, bufferSize * 2)).build()
        try {
            input.startRecording()
            val result = ByteBuffer.allocate(CAPTURE_SECONDS * FINGERPRINT_RATE * Short.SIZE_BYTES).order(ByteOrder.LITTLE_ENDIAN)
            val previewBytes = PREVIEW_SECONDS * FINGERPRINT_RATE * Short.SIZE_BYTES
            val chunk = ShortArray(2048)
            val until = SystemClock.elapsedRealtime() + (CAPTURE_SECONDS + 5) * 1000L
            var count = 0
            var sum = 0
            while (running && result.hasRemaining() && SystemClock.elapsedRealtime() < until) {
                val read = input.read(chunk, 0, chunk.size, AudioRecord.READ_NON_BLOCKING)
                check(read >= 0)
                if (read == 0) { Thread.sleep(12); continue }
                for (index in 0 until read) {
                    sum += chunk[index].toInt()
                    if (++count == rate / FINGERPRINT_RATE) {
                        result.putShort((sum / count).toShort())
                        count = 0
                        sum = 0
                        if (result.position() == previewBytes && running) {
                            onPreview(Base64.encodeToString(result.array(), 0, previewBytes, Base64.NO_WRAP))
                        }
                        if (!result.hasRemaining()) break
                    }
                }
            }
            check(!result.hasRemaining())
            return Base64.encodeToString(result.array(), Base64.NO_WRAP)
        } finally { try { input.stop() } finally { input.release() } }
    }

    private fun finish(pcm: String?, error: String?) {
        running = false
        projection?.unregisterCallback(callback)
        projection?.stop()
        projection = null
        receiver?.send(if (pcm == null) Activity.RESULT_CANCELED else Activity.RESULT_OK, Bundle().apply { putString("pcm", pcm); putString("error", error) })
        receiver = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }
    override fun onDestroy() {
        running = false
        projection?.unregisterCallback(callback)
        projection?.stop()
        receiver = null
        super.onDestroy()
    }
}
