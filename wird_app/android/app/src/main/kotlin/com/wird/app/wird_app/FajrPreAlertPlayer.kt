package com.wird.app.wird_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.audiofx.LoudnessEnhancer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import java.io.File
import java.util.Locale

/**
 * Dedicated helper for Fajr pre-prayer alert (res/raw/fagr.mp3) and
 * Arabic spoken prayer-approaching alerts (for Dhuhr, Asr, Maghrib, Isha, and live previews).
 */
object FajrPreAlertPlayer {

    private var activeTts: TextToSpeech? = null
    private var previewPlayer: MediaPlayer? = null
    private var loudnessEnhancer: LoudnessEnhancer? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    fun spokenTextForPrayer(prayerKey: String, prayerName: String): String {
        return when (prayerKey.lowercase(Locale.US)) {
            "fajr" -> "اقتربت صلاة الفجر"
            "dhuhr" -> "اقتربت صلاة الظهر"
            "asr" -> "اقتربت صلاة العصر"
            "maghrib" -> "اقتربت صلاة المغرب"
            "isha" -> "اقتربت صلاة العشاء"
            else -> "اقتربت صلاة $prayerName"
        }
    }

    private fun selectMaleArabicVoice(engine: TextToSpeech) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return
        try {
            val voices = engine.voices ?: return
            val arabicVoices = voices.filter {
                it.locale?.language?.equals("ar", ignoreCase = true) == true
            }
            if (arabicVoices.isEmpty()) return

            fun maleScore(v: Voice): Int {
                val n = v.name.lowercase(Locale.US)
                var score = 0
                if (n.contains("female") || n.contains("-arc-") || n.contains("-arm-")) score -= 10
                if (n.contains("male") || n.contains("-ard-") || n.contains("-are-") || n.contains("-arz-")) score += 10
                if (!v.isNetworkConnectionRequired) score += 3
                return score
            }

            val best = arabicVoices.maxByOrNull { maleScore(it) }
            if (best != null) {
                engine.voice = best
            }
        } catch (_: Exception) {}
    }

    fun speak(
        context: Context,
        prayerKey: String,
        prayerName: String,
        alarmAttrs: AudioAttributes,
        onComplete: () -> Unit
    ): Boolean {
        stop()
        val appContext = context.applicationContext
        val spokenText = spokenTextForPrayer(prayerKey, prayerName)
        val outFile = File(appContext.cacheDir, "wird_pre_prayer_tts.wav")
        val streamType = if (alarmAttrs.usage == AudioAttributes.USAGE_ALARM) {
            AudioManager.STREAM_ALARM
        } else {
            AudioManager.STREAM_MUSIC
        }

        return try {
            activeTts = TextToSpeech(appContext) { status ->
                if (status == TextToSpeech.SUCCESS) {
                    val engine = activeTts ?: return@TextToSpeech
                    engine.language = Locale("ar")
                    selectMaleArabicVoice(engine)
                    engine.setPitch(0.84f)
                    engine.setSpeechRate(0.95f)
                    engine.setAudioAttributes(alarmAttrs)

                    val params = Bundle().apply {
                        putInt(TextToSpeech.Engine.KEY_PARAM_STREAM, streamType)
                        putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
                    }

                    engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {}
                        override fun onDone(utteranceId: String?) {
                            if (utteranceId == "wird_pre_prayer_synth") {
                                mainHandler.post {
                                    playSynthesizedFile(outFile, alarmAttrs, onComplete)
                                }
                            } else {
                                mainHandler.post { onComplete() }
                            }
                        }
                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            if (utteranceId == "wird_pre_prayer_synth") {
                                mainHandler.post {
                                    engine.speak(spokenText, TextToSpeech.QUEUE_FLUSH, params, "wird_pre_prayer_tts")
                                }
                            } else {
                                mainHandler.post { onComplete() }
                            }
                        }
                    })

                    val synthRes = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        if (outFile.exists()) outFile.delete()
                        engine.synthesizeToFile(spokenText, params, outFile, "wird_pre_prayer_synth")
                    } else {
                        TextToSpeech.ERROR
                    }

                    if (synthRes != TextToSpeech.SUCCESS) {
                        engine.speak(spokenText, TextToSpeech.QUEUE_FLUSH, params, "wird_pre_prayer_tts")
                    }
                } else {
                    mainHandler.post { onComplete() }
                }
            }
            mainHandler.postDelayed({ onComplete() }, 12_000L)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun playSynthesizedFile(
        file: File,
        alarmAttrs: AudioAttributes,
        onComplete: () -> Unit
    ) {
        if (!file.exists() || file.length() <= 100L) {
            onComplete()
            return
        }
        try {
            previewPlayer?.stop()
            previewPlayer?.release()
            previewPlayer = null
            loudnessEnhancer?.release()
            loudnessEnhancer = null

            val mp = MediaPlayer().apply {
                setAudioAttributes(alarmAttrs)
                setDataSource(file.absolutePath)
                setVolume(1.0f, 1.0f)
                setOnCompletionListener { onComplete() }
                setOnErrorListener { _, _, _ ->
                    onComplete()
                    true
                }
                prepare()
            }
            try {
                loudnessEnhancer = LoudnessEnhancer(mp.audioSessionId).apply {
                    setTargetGain(1200) // +12 dB loudness boost
                    enabled = true
                }
            } catch (_: Exception) {}
            mp.start()
            previewPlayer = mp
        } catch (_: Exception) {
            onComplete()
        }
    }

    fun previewSpokenAlert(context: Context, prayerKey: String = "dhuhr", prayerName: String = "الظهر") {
        stop()
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        speak(context, prayerKey, prayerName, attrs) {
            stop()
        }
    }

    fun previewFajrAlert(context: Context, soundPath: String?, fallbackRaw: String) {
        stop()
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        if (!soundPath.isNullOrEmpty() && File(soundPath).exists()) {
            try {
                previewPlayer = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setDataSource(soundPath)
                    setOnCompletionListener { stop() }
                    prepare()
                    start()
                }
                return
            } catch (_: Exception) {}
        }

        val rawToUse = if (fallbackRaw.isNotEmpty()) fallbackRaw else "fagr"
        val resId = context.resources.getIdentifier(rawToUse, "raw", context.packageName)
        if (resId != 0) {
            try {
                val afd = context.resources.openRawResourceFd(resId) ?: return
                previewPlayer = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    setOnCompletionListener { stop() }
                    prepare()
                    start()
                }
                return
            } catch (_: Exception) {}
        }

        previewSpokenAlert(context, "fajr", "الفجر")
    }

    fun stop() {
        mainHandler.removeCallbacksAndMessages(null)
        try {
            activeTts?.stop()
            activeTts?.shutdown()
        } catch (_: Exception) {}
        activeTts = null

        try {
            loudnessEnhancer?.release()
        } catch (_: Exception) {}
        loudnessEnhancer = null

        try {
            previewPlayer?.stop()
            previewPlayer?.release()
        } catch (_: Exception) {}
        previewPlayer = null
    }
}
