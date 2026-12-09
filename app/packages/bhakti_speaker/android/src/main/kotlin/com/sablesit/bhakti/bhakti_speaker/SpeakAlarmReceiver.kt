package com.sablesit.bhakti.bhakti_speaker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.content.ContextCompat

/** The alarm for one morning: starts the speaking service. */
class SpeakAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val date = intent.getStringExtra("date") ?: return
        val item = SpeakStore.find(context, date) ?: return
        if (System.currentTimeMillis() - item.atMillis > SpeakStore.MAX_LATE_MS) return
        try {
            ContextCompat.startForegroundService(
                context,
                Intent(context, SpeakService::class.java).putExtra("date", date),
            )
        } catch (e: Exception) {
            // Android refused a background start (for example without the exact-alarm
            // permission). The normal notification of the day is still there to tap.
            Log.w("BhaktiSpeaker", "could not start the speaking service: $e")
        }
    }
}
