package com.wird.app.wird_app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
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
    private val mainHandler = Handler(Looper.getMainLooper())
    private var initTimeoutRunnable: Runnable? = null

    fun rawNameForPrayer(prayerKey: String): String {
        return when (prayerKey.lowercase(Locale.US)) {
            "fajr" -> "pre_prayer_fajr"
            "dhuhr" -> "pre_prayer_dhuhr"
            "asr" -> "pre_prayer_asr"
            "maghrib" -> "pre_prayer_maghrib"
            "isha" -> "pre_prayer_isha"
            else -> "pre_prayer_dhuhr"
        }
    }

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

    private fun cancelInitTimeout() {
        initTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        initTimeoutRunnable = null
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

        // 1. Prefer high-quality bundled offline Arabic voice recording (pre_prayer_<prayer>.mp3)
        val rawName = rawNameForPrayer(prayerKey)
        if (playBundledRaw(appContext, rawName, alarmAttrs, onComplete)) {
            return true
        }

        // 2. Fallback to Android TTS only if bundled resource is unavailable
        val spokenText = spokenTextForPrayer(prayerKey, prayerName)
        val outFile = File(appContext.cacheDir, "wird_pre_prayer_tts.wav")
        val streamType = when (alarmAttrs.usage) {
            AudioAttributes.USAGE_ALARM -> AudioManager.STREAM_ALARM
            AudioAttributes.USAGE_NOTIFICATION,
            AudioAttributes.USAGE_NOTIFICATION_RINGTONE -> AudioManager.STREAM_NOTIFICATION
            else -> AudioManager.STREAM_MUSIC
        }

        return try {
            val timeout = Runnable { onComplete() }
            initTimeoutRunnable = timeout
            mainHandler.postDelayed(timeout, 12_000L)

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
                        override fun onStart(utteranceId: String?) {
                            if (utteranceId == "wird_pre_prayer_tts") {
                                mainHandler.post {
                                    cancelInitTimeout()
                                    val playbackSafety = Runnable { onComplete() }
                                    initTimeoutRunnable = playbackSafety
                                    mainHandler.postDelayed(playbackSafety, 15_000L)
                                }
                            }
                        }

                        override fun onDone(utteranceId: String?) {
                            if (utteranceId == "wird_pre_prayer_synth") {
                                mainHandler.post {
                                    cancelInitTimeout()
                                    playSynthesizedFile(outFile, alarmAttrs, onComplete)
                                }
                            } else {
                                mainHandler.post {
                                    cancelInitTimeout()
                                    onComplete()
                                }
                            }
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            if (utteranceId == "wird_pre_prayer_synth") {
                                mainHandler.post {
                                    engine.speak(spokenText, TextToSpeech.QUEUE_FLUSH, params, "wird_pre_prayer_tts")
                                }
                            } else {
                                mainHandler.post {
                                    cancelInitTimeout()
                                    onComplete()
                                }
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
                    mainHandler.post {
                        cancelInitTimeout()
                        onComplete()
                    }
                }
            }
            true
        } catch (e: Exception) {
            cancelInitTimeout()
            e.printStackTrace()
            false
        }
    }

    private fun playBundledRaw(
        context: Context,
        rawName: String,
        attrs: AudioAttributes,
        onComplete: () -> Unit
    ): Boolean {
        val resId = context.resources.getIdentifier(rawName, "raw", context.packageName)
        if (resId == 0) return false
        var mp: MediaPlayer? = null
        val completed = java.util.concurrent.atomic.AtomicBoolean(false)
        val finishOnce: () -> Unit = {
            if (completed.compareAndSet(false, true)) {
                cancelInitTimeout()
                onComplete()
            }
        }
        return try {
            val started = context.resources.openRawResourceFd(resId)?.use { afd ->
                mp = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    setOnCompletionListener { finishOnce() }
                    setOnErrorListener { _, _, _ ->
                        finishOnce()
                        true
                    }
                    setOnPreparedListener { player ->
                        runCatching { player.start() }.onFailure { finishOnce() }
                    }
                    prepareAsync()
                }
                true
            } ?: false
            if (!started) return false
            previewPlayer = mp
            cancelInitTimeout()
            val timeout = Runnable { finishOnce() }
            initTimeoutRunnable = timeout
            mainHandler.postDelayed(timeout, 15_000L)
            true
        } catch (_: Exception) {
            runCatching { mp?.release() }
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
        var mp: MediaPlayer? = null
        try {
            runCatching { previewPlayer?.stop() }
            runCatching { previewPlayer?.release() }
            previewPlayer = null

            mp = MediaPlayer().apply {
                setAudioAttributes(alarmAttrs)
                setDataSource(file.absolutePath)
                setOnCompletionListener { onComplete() }
                setOnErrorListener { _, _, _ ->
                    onComplete()
                    true
                }
                setOnPreparedListener { player ->
                    runCatching { player.start() }.onFailure { onComplete() }
                }
                prepareAsync()
            }
            previewPlayer = mp
            mainHandler.postDelayed({ onComplete() }, 15_000L)
        } catch (_: Exception) {
            runCatching { mp?.release() }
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

        if (!soundPath.isNullOrEmpty() && MainActivity.isSafeAppAudioPath(context, soundPath)) {
            var mp: MediaPlayer? = null
            try {
                mp = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setDataSource(soundPath)
                    setOnCompletionListener { stop() }
                    setOnErrorListener { _, _, _ ->
                        stop()
                        true
                    }
                    setOnPreparedListener { player ->
                        runCatching { player.start() }.onFailure { stop() }
                    }
                    prepareAsync()
                }
                previewPlayer = mp
                return
            } catch (_: Exception) {
                runCatching { mp?.release() }
            }
        }

        val rawToUse = if (fallbackRaw.isNotEmpty()) fallbackRaw else "fagr"
        val resId = context.resources.getIdentifier(rawToUse, "raw", context.packageName)
        if (resId != 0) {
            var mp: MediaPlayer? = null
            try {
                val ok = context.resources.openRawResourceFd(resId)?.use { afd ->
                    mp = MediaPlayer().apply {
                        setAudioAttributes(attrs)
                        setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                        setOnCompletionListener { stop() }
                        setOnErrorListener { _, _, _ ->
                            stop()
                            true
                        }
                        setOnPreparedListener { player ->
                            runCatching { player.start() }.onFailure { stop() }
                        }
                        prepareAsync()
                    }
                    true
                } ?: false
                if (ok) {
                    previewPlayer = mp
                    return
                }
            } catch (_: Exception) {
                runCatching { mp?.release() }
            }
        }

        previewSpokenAlert(context, "fajr", "الفجر")
    }

    fun stop() {
        cancelInitTimeout()
        mainHandler.removeCallbacksAndMessages(null)
        runCatching { activeTts?.stop() }
        runCatching { activeTts?.shutdown() }
        activeTts = null

        runCatching { previewPlayer?.stop() }
        runCatching { previewPlayer?.release() }
        previewPlayer = null
    }
}
