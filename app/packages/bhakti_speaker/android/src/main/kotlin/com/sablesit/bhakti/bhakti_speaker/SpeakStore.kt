package com.sablesit.bhakti.bhakti_speaker

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/** One spoken update. [date] (YYYY-MM-DD) identifies it. */
data class SpeakItem(
    val date: String,
    val atMillis: Long,
    val text: String,
    val lang: String,
    val title: String,
    val waitForUnlock: Boolean,
) {
    fun toJson() = JSONObject()
        .put("date", date).put("atMillis", atMillis).put("text", text)
        .put("lang", lang).put("title", title).put("waitForUnlock", waitForUnlock)
}

/**
 * The saved schedule (so alarms can be set again after a reboot and the service can find its
 * text) and the alarms themselves.
 */
object SpeakStore {
    private const val PREFS = "bhakti_speaker"
    private const val ITEMS = "items"
    private const val SPOKEN = "spoken"

    /** An alarm that fires later than this after its time is ignored (the phone was off). */
    const val MAX_LATE_MS = 6L * 60 * 60 * 1000

    fun fromMap(m: Map<String, Any?>) = SpeakItem(
        date = m["date"] as String,
        atMillis = (m["atMillis"] as Number).toLong(),
        text = m["text"] as String,
        lang = m["lang"] as String,
        title = m["title"] as String,
        waitForUnlock = m["waitForUnlock"] as Boolean,
    )

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun load(c: Context): List<SpeakItem> {
        val s = prefs(c).getString(ITEMS, null) ?: return emptyList()
        return try {
            val a = JSONArray(s)
            (0 until a.length()).map {
                val o = a.getJSONObject(it)
                SpeakItem(
                    o.getString("date"), o.getLong("atMillis"), o.getString("text"),
                    o.getString("lang"), o.getString("title"), o.getBoolean("waitForUnlock"),
                )
            }
        } catch (e: Exception) {
            emptyList()
        }
    }

    fun find(c: Context, date: String): SpeakItem? = load(c).firstOrNull { it.date == date }

    /** Cancels every alarm set so far, saves [items] and sets an alarm for each future one. */
    fun replace(c: Context, items: List<SpeakItem>) {
        load(c).forEach { cancel(c, it.date) }
        val arr = JSONArray()
        items.forEach { arr.put(it.toJson()) }
        prefs(c).edit().putString(ITEMS, arr.toString()).apply()
        armAll(c)
    }

    /** Sets the alarms for saved items that are still in the future (also after a reboot). */
    fun armAll(c: Context) {
        val now = System.currentTimeMillis()
        load(c).filter { it.atMillis > now }.forEach { arm(c, it) }
    }

    private fun requestCode(date: String) = date.replace("-", "").toInt()

    private fun pending(c: Context, date: String, flags: Int): PendingIntent? {
        val intent = Intent(c, SpeakAlarmReceiver::class.java).putExtra("date", date)
        return PendingIntent.getBroadcast(
            c, requestCode(date), intent, flags or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun arm(c: Context, item: SpeakItem) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = pending(c, item.date, PendingIntent.FLAG_UPDATE_CURRENT)!!
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, item.atMillis, pi)
        else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, item.atMillis, pi)
    }

    private fun cancel(c: Context, date: String) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        pending(c, date, PendingIntent.FLAG_NO_CREATE)?.let { am.cancel(it); it.cancel() }
    }

    fun markSpoken(c: Context, date: String) = prefs(c).edit().putString(SPOKEN, date).apply()
    fun alreadySpoken(c: Context, date: String) = prefs(c).getString(SPOKEN, null) == date
}
