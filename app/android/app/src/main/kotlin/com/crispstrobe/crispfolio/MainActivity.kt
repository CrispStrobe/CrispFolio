package com.crispstrobe.crispfolio

import android.speech.tts.TextToSpeech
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "crispfolio/learning_voice")
        channel?.setMethodCallHandler { call, result ->
            val language = call.argument<String>("language").orEmpty()
            if (call.method != "voices" && call.method != "speak") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            withTts { ok ->
                try {
                    val engine = tts
                    val voices = if (ok && engine != null) localVoices(engine, language) else emptyList()
                    when (call.method) {
                        "voices" -> result.success(voices.map {
                            mapOf("id" to it.name, "label" to "${it.name} · ${it.locale.toLanguageTag()}")
                        })
                        "speak" -> {
                            val word = call.argument<String>("word").orEmpty()
                            val voice = voices.firstOrNull { it.name == call.argument<String>("voice") }
                            val played = engine != null && voice != null &&
                                word.isNotBlank() && word.length <= TextToSpeech.getMaxSpeechInputLength() &&
                                engine.setVoice(voice) == TextToSpeech.SUCCESS &&
                                engine.setSpeechRate(0.8f) == TextToSpeech.SUCCESS &&
                                engine.speak(word, TextToSpeech.QUEUE_FLUSH, null, UUID.randomUUID().toString()) ==
                                    TextToSpeech.SUCCESS
                            result.success(played)
                        }
                    }
                } catch (_: Exception) {
                    if (call.method == "voices") result.success(emptyList<Any>()) else result.success(false)
                }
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
        tts = TextToSpeech(applicationContext) { status ->
            runOnUiThread {
                ready = status == TextToSpeech.SUCCESS
                if (!ready) {
                    tts?.shutdown()
                    tts = null
                }
                val callbacks = pending.toList()
                pending.clear()
                callbacks.forEach { it(ready) }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        pending.toList().forEach { it(false) }
        pending.clear()
        ready = false
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
