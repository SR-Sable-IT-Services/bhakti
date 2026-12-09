package com.sablesit.bhakti.bhakti_speaker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** After a reboot or an app update the alarms are gone: set the saved ones again. */
class SpeakBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        SpeakStore.armAll(context)
    }
}
