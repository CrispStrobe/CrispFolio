package com.crispstrobe.crispfolio

import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class MainActivity : FlutterActivity() {
    private var tts: TextToSpeech? = null
    private var ready = false
    private var channel: MethodChannel? = null
    private val pending = mutableListOf<(Boolean) -> Unit>()
    private val main = Handler(Looper.getMainLooper())
    private var generation = 0
    private var reading: Pair<String, MethodChannel.Result>? = null
    private val timeout = Runnable { stopReading() }

    // Engine callbacks run on binder threads and may outlive a cancelled request.
    private val progress = object : UtteranceProgressListener() {
        override fun onStart(id: String) {}
        override fun onDone(id: String) { main.post { finish(id, true) } }
        @Deprecated("Required by UtteranceProgressListener")
        override fun onError(id: String) { main.post { finish(id, false) } }
        override fun onError(id: String, errorCode: Int) { main.post { finish(id, false) } }
        override fun onStop(id: String, interrupted: Boolean) { main.post { finish(id, false) } }
    }

    private fun finish(id: String, success: Boolean) {
        val active = reading ?: return
        if (active.first != id) return
        reading = null
        main.removeCallbacks(timeout)
        active.second.success(success)
    }

    private fun stopReading() {
        val active = reading ?: return
        finish(active.first, false)
        if (ready) runCatching { tts?.stop() }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "crispfolio/learning_voice")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "stopReading" -> {
                    stopReading()
                    result.success(null)
                    return@setMethodCallHandler
                }
                "voices", "speak", "read" -> Unit
                else -> {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
            }
            val language = call.argument<String>("language").orEmpty()
            val read = call.method == "read"
            val id = UUID.randomUUID().toString()
            if (call.method != "voices") stopReading()
            if (read) {
                reading = id to result
                main.postDelayed(timeout, 85_000L)
            }
            withTts { ok ->
                // Stop also invalidates a read queued before TTS initialization.
                if (read && reading?.first != id) return@withTts
                val engine = tts
                val voices = runCatching {
                    if (ok && engine != null) localVoices(engine, language) else emptyList()
                }.getOrDefault(emptyList())
                if (call.method == "voices") {
                    result.success(voices.map {
                        mapOf("id" to it.name, "label" to "${it.name} · ${it.locale.toLanguageTag()}")
                    })
                    return@withTts
                }
                val accepted = runCatching {
                    val word = call.argument<String>("word").orEmpty()
                    val voice = voices.firstOrNull { it.name == call.argument<String>("voice") }
                    engine != null && voice != null &&
                        word.isNotBlank() && (!read || word.length <= 400) &&
                        word.length <= TextToSpeech.getMaxSpeechInputLength() &&
                        engine.setVoice(voice) == TextToSpeech.SUCCESS &&
                        engine.setSpeechRate(0.8f) == TextToSpeech.SUCCESS &&
                        engine.speak(word, TextToSpeech.QUEUE_FLUSH, null, id) == TextToSpeech.SUCCESS
                }.getOrDefault(false)
                if (!read) result.success(accepted) else if (!accepted) finish(id, false)
            }
        }
    }

    private fun localVoices(engine: TextToSpeech, language: String): List<Voice> =
        engine.voices.orEmpty().filter {
            !it.isNetworkConnectionRequired &&
                it.locale.language.equals(language, ignoreCase = true) &&
                !it.features.orEmpty().contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)
        }.sortedBy { it.name }

    private fun withTts(action: (Boolean) -> Unit) {
        if (ready) {
            action(true)
            return
        }
        pending.add(action)
        if (tts != null) return
        val request = ++generation
        try {
            tts = TextToSpeech(applicationContext) { status ->
                // Always post, even when the constructor calls back synchronously.
                main.post {
                    if (generation == request) initialized(status == TextToSpeech.SUCCESS)
                }
            }
        } catch (_: Exception) {
            initialized(false)
        }
    }

    private fun initialized(ok: Boolean) {
        ready = ok && runCatching {
            tts?.setOnUtteranceProgressListener(progress) == TextToSpeech.SUCCESS
        }.getOrDefault(false)
        if (!ready) {
            runCatching { tts?.shutdown() }
            tts = null
        }
        val callbacks = pending.toList()
        pending.clear()
        callbacks.forEach { it(ready) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ++generation
        channel?.setMethodCallHandler(null)
        channel = null
        stopReading()
        pending.toList().forEach { it(false) }
        pending.clear()
        ready = false
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
