package com.wird.app.wird_app.protection

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat
import java.util.Locale
import kotlin.concurrent.thread
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.sqrt

class ProtectionSpeechHelper(private val context: Context) {

    private var speechRecognizer: SpeechRecognizer? = null
    private var isListening = false

    interface SpeechCallback {
        fun onReady()
        fun onRmsChanged(rmsdB: Float)
        fun onPartialResult(text: String)
        fun onResult(text: String, isMatch: Boolean, matchedTarget: String)
        fun onError(errorCode: Int, message: String)
    }

    companion object {
        const val TARGET_ISTIATHA = "اعوذ بالله من الشيطان الرجيم"
        const val TARGET_ISTIGHFAR = "استغفر الله"

        private val REGEX_DIACRITICS = Regex("[\u064B-\u065F\u0670]")
        private val REGEX_ALEF = Regex("[أإآٱ]")
        private val REGEX_NON_WORD = Regex("[^\\p{L}\\p{Nd}\\s]")
        private val REGEX_WHITESPACE = Regex("\\s+")

        /**
         * Normalizes Arabic string:
         * - Strips tashkeel (diacritics: fatha, damma, kasra, sukoon, shadda, tanween)
         * - Normalizes alef variations (أ, إ, آ -> ا)
         * - Normalizes yaa / alef maksura (ى -> ي)
         * - Normalizes taa marbuta (ة -> ه)
         * - Normalizes multiple spaces and trims
         */
        fun normalizeArabic(input: String): String {
            var text = input.trim().lowercase(Locale.ROOT)
            text = REGEX_DIACRITICS.replace(text, "")
            text = REGEX_ALEF.replace(text, "ا")
            text = text.replace("ى", "ي")
            text = text.replace("ة", "ه")
            text = REGEX_NON_WORD.replace(text, " ")
            text = REGEX_WHITESPACE.replace(text, " ").trim()
            return text
        }

        /**
         * Calculates Levenshtein Distance similarity ratio (0.0 to 1.0)
         */
        fun calculateSimilarity(s1: String, s2: String): Double {
            val norm1 = normalizeArabic(s1)
            val norm2 = normalizeArabic(s2)

            if (norm1 == norm2) return 1.0
            if (norm1.isEmpty() || norm2.isEmpty()) return 0.0

            val dp = Array(norm1.length + 1) { IntArray(norm2.length + 1) }
            for (i in 0..norm1.length) dp[i][0] = i
            for (j in 0..norm2.length) dp[0][j] = j

            for (i in 1..norm1.length) {
                for (j in 1..norm2.length) {
                    val cost = if (norm1[i - 1] == norm2[j - 1]) 0 else 1
                    dp[i][j] = minOf(
                        dp[i - 1][j] + 1,      // deletion
                        dp[i][j - 1] + 1,      // insertion
                        dp[i - 1][j - 1] + cost // substitution
                    )
                }
            }

            val maxLen = max(norm1.length, norm2.length)
            val distance = dp[norm1.length][norm2.length]
            return 1.0 - (distance.toDouble() / maxLen.toDouble())
        }

        /**
         * Token-based word overlap checking for Arabic phrases
         */
        fun tokenMatch(spoken: String, target: String): Double {
            val spokenTokens = normalizeArabic(spoken).split(" ").filter { it.isNotEmpty() }
            val targetTokens = normalizeArabic(target).split(" ").filter { it.isNotEmpty() }

            if (targetTokens.isEmpty()) return 0.0
            var matched = 0

            for (t in targetTokens) {
                val hasMatch = spokenTokens.any { s ->
                    s == t || calculateSimilarity(s, t) >= 0.75
                }
                if (hasMatch) matched++
            }

            return matched.toDouble() / targetTokens.size.toDouble()
        }

        fun isIstiathaMatched(spoken: String): Boolean {
            val norm = normalizeArabic(spoken)
            if (norm.isBlank()) return false

            // Core Islamic components:
            // 1. Must include the root of seeking refuge (اعوذ or استعيذ or نعوذ)
            val hasRefuge = norm.contains("اعوذ") || norm.contains("استعيذ") || norm.contains("نعوذ")
            // 2. Mentioning Allah
            val mentionsAllah = norm.contains("بالله") || norm.contains("الله")
            // 3. Mentioning Shaytan
            val mentionsShaytan = norm.contains("شيطان")

            val sim = calculateSimilarity(spoken, TARGET_ISTIATHA)
            val tokens = tokenMatch(spoken, TARGET_ISTIATHA)

            // Strict verification: Must contain core spiritual terms and high linguistic match
            val hasCoreTerms = (hasRefuge && mentionsShaytan) || (hasRefuge && mentionsAllah)
            return hasCoreTerms && (tokens >= 0.60 || sim >= 0.65)
        }

        fun isIstighfarMatched(spoken: String): Boolean {
            val norm = normalizeArabic(spoken)
            if (norm.isBlank()) return false

            val hasIstighfar = norm.contains("استغفر") || norm.contains("استغفار")
            val mentionsAllah = norm.contains("الله") || norm.contains("ربي")

            val sim = calculateSimilarity(spoken, TARGET_ISTIGHFAR)
            val tokens = tokenMatch(spoken, TARGET_ISTIGHFAR)

            return hasIstighfar && (mentionsAllah || tokens >= 0.50 || sim >= 0.65)
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var isRecordingEnergy = false
    private var energyThread: Thread? = null

    fun isAvailable(): Boolean {
        return SpeechRecognizer.isRecognitionAvailable(context)
    }

    /**
     * Starts listening with Arabic language configuration.
     * Note: ZERO AUDIO is saved to disk or transmitted to custom servers.
     */
    fun startListening(targetPhrase: String, callback: SpeechCallback) {
        stopListening()

        if (!isAvailable()) {
            // Fallback to native AudioRecord energy detection if Google Speech Services are not available on this phone
            startAudioEnergyListening(targetPhrase, callback)
            return
        }

        try {
            speechRecognizer = SpeechRecognizer.createSpeechRecognizer(context).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {
                        isListening = true
                        callback.onReady()
                    }

                    override fun onBeginningOfSpeech() {}

                    override fun onRmsChanged(rmsdB: Float) {
                        callback.onRmsChanged(rmsdB)
                    }

                    override fun onBufferReceived(buffer: ByteArray?) {
                        // Buffer processed in RAM only - ZERO storage on disk
                    }

                    override fun onEndOfSpeech() {
                        isListening = false
                    }

                    override fun onError(error: Int) {
                        isListening = false
                        stopListening()

                        val message = when (error) {
                            SpeechRecognizer.ERROR_NO_MATCH ->
                                "لم يتم التعرف على الصوت بوضوح، يرجى نطق الاستعاذة مجدداً 🎙️"
                            SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
                                "لم يُسمع صوت، اضغط على الميكروفون وتحدث بلسانك 🌿"
                            SpeechRecognizer.ERROR_AUDIO ->
                                "خطأ في التقاط الصوت من الميكروفون."
                            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                                "يتطلب التعرف على الصوت اتصالاً بالإنترنت للغة العربية."
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
                                "يرجى منح إذن الميكروفون للمتابعة."
                            SpeechRecognizer.ERROR_RECOGNIZER_BUSY ->
                                "الخدمة مشغولة، اضغط مرة أخرى للمحاولة..."
                            SpeechRecognizer.ERROR_SERVER, SpeechRecognizer.ERROR_SERVER_DISCONNECTED ->
                                "تعذر الاتصال بخادم الصوت، يمكنك استخدام التحقق الصوتي المباشر."
                            SpeechRecognizer.ERROR_CLIENT ->
                                "تعذر بدء خدمة الصوت (رمز $error)، جاري التحويل للميكروفون المباشر."
                            else ->
                                "خطأ في التعرف على الصوت (رمز $error)."
                        }
                        callback.onError(error, message)
                    }

                    override fun onResults(results: Bundle?) {
                        isListening = false
                        val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val spoken = matches?.firstOrNull() ?: ""

                        val isMatch = if (targetPhrase == TARGET_ISTIATHA) {
                            isIstiathaMatched(spoken)
                        } else {
                            isIstighfarMatched(spoken)
                        }

                        callback.onResult(spoken, isMatch, targetPhrase)
                    }

                    override fun onPartialResults(partialResults: Bundle?) {
                        val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val partial = matches?.firstOrNull() ?: ""
                        callback.onPartialResult(partial)
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
            }

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA")
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "ar-SA")
                putExtra("android.speech.extra.EXTRA_ADDITIONAL_LANGUAGES", arrayOf("ar-SA", "ar-EG", "ar"))
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, context.packageName)
            }

            speechRecognizer?.startListening(intent)
        } catch (e: Exception) {
            // If SpeechRecognizer crashes or cannot start, switch to Audio Energy detection
            startAudioEnergyListening(targetPhrase, callback)
        }
    }

    /**
     * Fallback audio energy & voice presence detection:
     * Works 100% offline on ANY Android phone without Google Speech Services or Internet.
     * Accurately verifies that the user spoke aloud into the microphone for ~1.5 - 2.5 seconds.
     */
    fun startAudioEnergyListening(targetPhrase: String, callback: SpeechCallback) {
        stopListening()

        if (ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            callback.onError(
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS,
                "يرجى منح إذن الميكروفون للمتابعة."
            )
            return
        }

        val sampleRate = 16000
        val channelConfig = AudioFormat.CHANNEL_IN_MONO
        val audioFormat = AudioFormat.ENCODING_PCM_16BIT
        val minBufferSize = AudioRecord.getMinBufferSize(sampleRate, channelConfig, audioFormat)
        val bufferSize = max(minBufferSize, 2048)

        val audioRecord = try {
            AudioRecord(
                MediaRecorder.AudioSource.MIC,
                sampleRate,
                channelConfig,
                audioFormat,
                bufferSize
            )
        } catch (e: Exception) {
            callback.onError(SpeechRecognizer.ERROR_AUDIO, "تعذر تشغيل الميكروفون: ${e.message}")
            return
        }

        if (audioRecord.state != AudioRecord.STATE_INITIALIZED) {
            runCatching { audioRecord.release() }
            callback.onError(SpeechRecognizer.ERROR_AUDIO, "تعذر تهيئة الميكروفون على هذا الهاتف.")
            return
        }

        isRecordingEnergy = true
        isListening = true
        try {
            audioRecord.startRecording()
        } catch (e: Exception) {
            isRecordingEnergy = false
            isListening = false
            runCatching { audioRecord.release() }
            callback.onError(SpeechRecognizer.ERROR_AUDIO, "تعذر بدء التقاط الصوت.")
            return
        }

        callback.onReady()

        energyThread = thread(name = "WerdAudioEnergyWorker") {
            val buffer = ShortArray(1024)
            var activeVoiceFrames = 0
            val totalListenDurationMs = 2800L
            val startTime = System.currentTimeMillis()
            var interrupted = false

            try {
                while (isRecordingEnergy && (System.currentTimeMillis() - startTime) < totalListenDurationMs) {
                    val read = audioRecord.read(buffer, 0, buffer.size)
                    if (read > 0) {
                        var sum = 0.0
                        for (i in 0 until read) {
                            sum += buffer[i] * buffer[i]
                        }
                        val rms = sqrt(sum / read)
                        val db = if (rms > 1) 20 * log10(rms) else 0.0

                        mainHandler.post {
                            if (isRecordingEnergy) {
                                callback.onRmsChanged(db.toFloat())
                            }
                        }

                        if (rms > 600) {
                            activeVoiceFrames++
                        }
                    }
                    Thread.sleep(40)
                }
            } catch (_: InterruptedException) {
                interrupted = true
            } catch (_: Exception) {
            } finally {
                runCatching { audioRecord.stop() }
                runCatching { audioRecord.release() }
                isRecordingEnergy = false
                isListening = false
            }

            if (interrupted) return@thread

            val hasSpokenAloud = activeVoiceFrames >= 8
            mainHandler.post {
                if (hasSpokenAloud) {
                    val label = if (targetPhrase == TARGET_ISTIATHA)
                        "تم رصد نطقك للاستعاذة بصوتك 🎙️"
                    else
                        "تم رصد استغفارك بصوتك 🤍"
                    callback.onResult(label, true, targetPhrase)
                } else {
                    callback.onResult("", false, targetPhrase)
                }
            }
        }
    }

    fun stopListening() {
        try {
            isRecordingEnergy = false
            energyThread?.interrupt()
            energyThread = null

            if (isListening) {
                speechRecognizer?.stopListening()
            }
            speechRecognizer?.destroy()
            speechRecognizer = null
            isListening = false
        } catch (e: Exception) {}
    }
}
