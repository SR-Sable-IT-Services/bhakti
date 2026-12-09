package com.sablesit.bhakti.bhakti_speaker

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Channel `com.sablesit.bhakti/speaker`: schedule(list of entries) and cancelAll(). */
class BhaktiSpeakerPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.sablesit.bhakti/speaker").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        context = null
    }

    @Suppress("UNCHECKED_CAST")
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = context ?: return result.error("no_context", "not attached", null)
        try {
            when (call.method) {
                "schedule" -> {
                    val list = (call.arguments as List<Map<String, Any?>>).map { SpeakStore.fromMap(it) }
                    SpeakStore.replace(ctx, list)
                    result.success(null)
                }
                "cancelAll" -> {
                    SpeakStore.replace(ctx, emptyList())
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("speaker_failed", e.message, null)
        }
    }
}
