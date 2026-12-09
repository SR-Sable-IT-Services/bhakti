package com.sablesit.bhakti.bhakti_speaker

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import java.util.Locale

/**
 * Speaks one morning update with the phone's text-to-speech, then stops itself. In "wait for
 * unlock" mode it first waits (up to [WAIT_MS]) for the phone to be unlocked, or speaks at once
 * if it is already in use. Runs as a foreground service so Android lets it start from the alarm.
 */
class SpeakService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var unlockReceiver: BroadcastReceiver? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var focus: AudioFocusRequest? = null
    private var item: SpeakItem? = null
    private var started = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val date = intent?.getStringExtra("date")
        val found = date?.let { SpeakStore.find(this, it) }
        if (found == null) {
            // Android requires startForeground after startForegroundService.
            promote("")
            stopSelf()
            return START_NOT_STICKY
        }
        item = found
        promote(found.title)
        if (started) return START_NOT_STICKY
        started = true
        if (SpeakStore.alreadySpoken(this, found.date)) {
            stopSelf()
            return START_NOT_STICKY
        }
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "bhakti:speak")
            .apply { acquire(WAIT_MS + 5 * 60 * 1000L) }
        if (found.waitForUnlock && !phoneInUse()) {
            waitForUnlock()
            handler.postDelayed({ stopSelf() }, WAIT_MS) // gave up: the notification is still there
        } else {
            speak()
        }
        return START_NOT_STICKY
    }

    private fun promote(title: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Morning voice", NotificationManager.IMPORTANCE_LOW),
            )
        }
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, CHANNEL)
        else @Suppress("DEPRECATION") Notification.Builder(this)
        val n = b.setContentTitle(title)
            .setSmallIcon(applicationInfo.icon)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIF_ID, n)
        }
    }

    /** Screen on and not locked. */
    private fun phoneInUse(): Boolean {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return pm.isInteractive && !km.isKeyguardLocked
    }

    private fun waitForUnlock() {
        val r = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                unregister()
                handler.removeCallbacksAndMessages(null)
                // A moment, so the home screen is up before the voice starts.
                handler.postDelayed({ speak() }, 1200)
            }
        }
        unlockReceiver = r
        val filter = IntentFilter(Intent.ACTION_USER_PRESENT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(r, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(r, filter)
        }
    }

    private fun unregister() {
        unlockReceiver?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        unlockReceiver = null
    }

    private fun speak() {
        val it = item ?: return stopSelf()
        tts = TextToSpeech(applicationContext) { status ->
            if (status != TextToSpeech.SUCCESS) return@TextToSpeech finish(false)
            val engine = tts ?: return@TextToSpeech finish(false)
            val locale = if (it.lang == "mr") Locale("mr", "IN") else Locale("en", "IN")
            val r = engine.setLanguage(locale)
            if (r == TextToSpeech.LANG_MISSING_DATA || r == TextToSpeech.LANG_NOT_SUPPORTED) {
                return@TextToSpeech finish(false)
            }
            engine.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),
            )
            requestFocus()
            engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(utteranceId: String?) {}
                override fun onDone(utteranceId: String?) {
                    if (utteranceId == LAST) handler.post { finish(true) }
                }
                @Deprecated("Deprecated in Java")
                override fun onError(utteranceId: String?) {
                    handler.post { finish(false) }
                }
            })
            val parts = chunks(it.text, TextToSpeech.getMaxSpeechInputLength() - 100)
            parts.forEachIndexed { i, part ->
                val id = if (i == parts.lastIndex) LAST else "part$i"
                engine.speak(part, TextToSpeech.QUEUE_ADD, null, id)
            }
        }
    }

    private fun requestFocus() {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                .setAudioAttributes(
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),
                ).build()
            focus = req
            am.requestAudioFocus(req)
        }
    }

    private fun finish(spoken: Boolean) {
        if (spoken) item?.let { SpeakStore.markSpoken(this, it.date) }
        else Log.w("BhaktiSpeaker", "text-to-speech failed or the language is missing")
        stopSelf()
    }

    override fun onDestroy() {
        unregister()
        handler.removeCallbacksAndMessages(null)
        tts?.stop()
        tts?.shutdown()
        tts = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { (getSystemService(Context.AUDIO_SERVICE) as AudioManager).abandonAudioFocusRequest(it) }
        }
        wakeLock?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "speak_service"
        private const val NOTIF_ID = 4711
        private const val LAST = "last"

        /** How long to wait for an unlock before giving up. */
        const val WAIT_MS = 4L * 60 * 60 * 1000

        /** Splits [text] on spaces into pieces of at most [max] characters. */
        fun chunks(text: String, max: Int): List<String> {
            if (text.length <= max) return listOf(text)
            val out = mutableListOf<String>()
            var rest = text
            while (rest.length > max) {
                var cut = rest.lastIndexOf(' ', max)
                if (cut <= 0) cut = max
                out.add(rest.substring(0, cut))
                rest = rest.substring(cut).trimStart()
            }
            if (rest.isNotEmpty()) out.add(rest)
            return out
        }
    }
}
