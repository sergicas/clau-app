package cat.sergicastillo.clau

import android.annotation.SuppressLint
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTimestamp
import android.media.AudioTrack
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.math.max
import kotlin.math.min

/** El rellotge de tota l'app, en segons: el mateix per al pols, els dits, el piano per cable i el micròfon. */
object Clock {
    fun now(): Double = source()

    /** D'on surt l'hora. Les proves hi posen el rellotge de mentida de Robolectric. */
    var source: () -> Double = { System.nanoTime() / 1e9 }
}

/**
 * Toca els exemples per l'altaveu i escolta el piano pel micròfon. El so del micròfon s'analitza al moment i es llença:
 * no es grava ni surt de l'aparell. És el mateix que AudioEngine.swift, fet amb AudioTrack i AudioRecord.
 */
class AudioEngine {
    enum class MicState { UNKNOWN, GRANTED, DENIED }

    var micState by mutableStateOf(MicState.UNKNOWN)
    /** Volum que arriba al micròfon, de 0 a 1, per al mesurador. */
    var level by mutableFloatStateOf(0f)
        private set

    /** S'avisa al fil principal cada vegada que se sent una nota nova. */
    var onNote: ((Int) -> Unit)? = null
    /** Qui demana el permís del micròfon (l'activitat). Respon amb `permissionAnswered`. */
    var askPermission: (() -> Unit)? = null

    private val main = Handler(Looper.getMainLooper())

    // So de sortida.
    private class Voice(@Volatile var tone: PianoTone, val startSample: Long, val id: Int)
    private val lock = Any()
    private val voices = ArrayList<Voice>()
    private var nextVoice = 1
    private var renderSample = 0L
    private var outputRate = 48_000
    private var track: AudioTrack? = null
    private var renderThread: Thread? = null
    @Volatile private var running = false
    @Volatile private var measuredDelay = 0.04

    // Escolta.
    private val windowSize = 4096
    private val hop = 2048
    private val attackSize = 1024
    @Volatile private var listening = false
    @Volatile private var muteUntil = 0.0
    private var wantsMicrophone = false
    private var record: AudioRecord? = null
    private var recordThread: Thread? = null
    @Volatile private var recording = false

    /** Engega el so. Amb `microphone`, a més, demana permís i escolta el piano. */
    fun start(microphone: Boolean) {
        wantsMicrophone = microphone
        startOutput()
        if (microphone) {
            when (micState) {
                MicState.GRANTED -> startRecording()
                else -> askPermission?.invoke()
            }
        } else {
            stopRecording()
        }
    }

    fun permissionAnswered(granted: Boolean) {
        micState = if (granted) MicState.GRANTED else MicState.DENIED
        if (granted && wantsMicrophone) startRecording()
    }

    /** Quan l'app torna a primer pla, enmig d'una lliçó: torna a sonar i a escoltar com abans. */
    fun resume() {
        if (wasRunning) start(wantsMicrophone)
        wasRunning = false
    }

    private var wasRunning = false

    /** Quan l'app passa a segon pla: res sona ni escolta. */
    fun pause() {
        wasRunning = running
        stopRecording()
        running = false
        renderThread?.join(500)
        renderThread = null
        track?.release()
        track = null
    }

    /** Per a les proves a l'ordinador: no obre el so. */
    var silent = false

    private fun startOutput() {
        if (running || silent) return
        outputRate = AudioTrack.getNativeOutputSampleRate(AudioTrack.MODE_STREAM).takeIf { it > 0 } ?: 48_000
        val minBuffer = AudioTrack.getMinBufferSize(outputRate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_FLOAT)
        val made = AudioTrack.Builder()
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            .setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_FLOAT).setSampleRate(outputRate).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
            .setBufferSizeInBytes(max(minBuffer, 4 * 512))
            .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
        track = made
        made.play()
        running = true
        renderThread = Thread({ renderLoop(made) }, "clau-so").apply {
            priority = Thread.MAX_PRIORITY
            start()
        }
    }

    private fun renderLoop(track: AudioTrack) {
        android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_URGENT_AUDIO)
        val frames = 256
        val buffer = FloatArray(frames)
        var written = 0L
        val stamp = AudioTimestamp()
        var lastMeasure = 0L
        while (running) {
            synchronized(lock) {
                val base = renderSample
                val rate = outputRate.toDouble()
                for (frame in 0 until frames) {
                    var value = 0f
                    for (voice in voices) value += voice.tone.sample((base + frame - voice.startSample) / rate)
                    buffer[frame] = SoftLimit.apply(value)
                }
                renderSample = base + frames
                val now = renderSample
                voices.removeAll { (now - it.startSample) / rate > it.tone.totalDuration }
            }
            val result = track.write(buffer, 0, frames, AudioTrack.WRITE_BLOCKING)
            if (result < 0) break
            written += result
            // Quant triga a sortir el que s'escriu: el que encara és a la cua, segons el rellotge del so.
            if (written - lastMeasure > outputRate / 2 && track.getTimestamp(stamp)) {
                lastMeasure = written
                val queued = (written - stamp.framePosition).toDouble() / outputRate - (System.nanoTime() - stamp.nanoTime) / 1e9
                if (queued in 0.0..0.5) measuredDelay = 0.8 * measuredDelay + 0.2 * queued
            }
        }
    }

    /** Toca una nota ara mateix. `seconds` és el temps que es manté premuda. */
    fun play(midi: Int, seconds: Double, gain: Float = 0.32f) {
        val tone = PianoTone(Music.frequency(midi), seconds, gain)
        synchronized(lock) { voices.add(Voice(tone, renderSample, 0)) }
        muteUntil = max(muteUntil, Clock.now() + tone.totalDuration + 0.35)
    }

    /** Comença una nota que sona mentre s'aguanta la tecla. Retorna amb què aturar-la. */
    fun noteOn(midi: Int, gain: Float = 0.32f): Int {
        val tone = PianoTone(Music.frequency(midi), 5.0, gain)
        synchronized(lock) {
            val id = nextVoice++
            voices.add(Voice(tone, renderSample, id))
            return id
        }
    }

    fun noteOff(id: Int) {
        synchronized(lock) {
            val voice = voices.firstOrNull { it.id == id } ?: return
            val elapsed = (renderSample - voice.startSample).toDouble() / outputRate
            voice.tone = PianoTone(voice.tone.frequency, max(elapsed, 0.22), voice.tone.gain)
        }
    }

    /** El que triga el so a sortir de l'aparell. */
    val outputDelay: Double get() = measuredDelay

    /** Un cop del pols: curt i sec. El primer de cada compàs sona més agut. */
    fun click(accent: Boolean) {
        val tone = PianoTone(if (accent) 1568.0 else 1046.5, 0.035, if (accent) 0.30f else 0.22f)
        synchronized(lock) { voices.add(Voice(tone, renderSample, 0)) }
        muteUntil = max(muteUntil, Clock.now() + 0.2)
    }

    fun stopPlaying() {
        synchronized(lock) { voices.clear() }
        muteUntil = Clock.now() + 0.25
    }

    // Escoltar.

    fun setListening(on: Boolean) {
        listening = on
        if (!on) main.post { level = 0f }
    }

    @SuppressLint("MissingPermission")
    private fun startRecording() {
        if (recording) return
        val rate = 48_000
        val minBuffer = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_FLOAT)
        if (minBuffer <= 0) return
        val made = listOf(MediaRecorder.AudioSource.UNPROCESSED, MediaRecorder.AudioSource.VOICE_RECOGNITION, MediaRecorder.AudioSource.MIC)
            .firstNotNullOfOrNull { source ->
                try {
                    AudioRecord(source, rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_FLOAT, max(minBuffer, hop * 4 * 4))
                        .takeIf { it.state == AudioRecord.STATE_INITIALIZED } ?: null
                } catch (e: Exception) {
                    null
                }
            } ?: return
        record = made
        made.startRecording()
        recording = true
        recordThread = Thread({ listenLoop(made, rate.toDouble()) }, "clau-micro").apply { start() }
    }

    private fun stopRecording() {
        if (!recording) return
        recording = false
        recordThread?.join(500)
        recordThread = null
        record?.stop()
        record?.release()
        record = null
        setListening(false)
    }

    private fun listenLoop(record: AudioRecord, sampleRate: Double) {
        val chunk = FloatArray(hop)
        var pending = FloatArray(windowSize * 4)
        var count = 0
        var tracker = NoteTracker()
        while (recording) {
            val read = record.read(chunk, 0, hop, AudioRecord.READ_BLOCKING)
            if (read <= 0) continue
            if (!listening || Clock.now() <= muteUntil) {
                if (count > 0) {
                    count = 0
                    tracker = NoteTracker()
                }
                continue
            }
            if (count + read > pending.size) pending = pending.copyOf(max(pending.size * 2, count + read))
            System.arraycopy(chunk, 0, pending, count, read)
            count += read

            val heard = ArrayList<Int>()
            var loudest = 0f
            var position = 0
            while (position + windowSize <= count) {
                val level = Pitch.rms(pending, position + windowSize - attackSize, attackSize)
                loudest = max(loudest, level)
                val frequency = if (level > tracker.silence) Pitch.detect(pending, position, windowSize, sampleRate) else null
                tracker.feed(level, frequency)?.let { heard.add(it) }
                position += hop
            }
            if (position > 0) {
                System.arraycopy(pending, position, pending, 0, count - position)
                count -= position
                val shown = min(1f, loudest * 6)
                main.post {
                    if (listening) {
                        level = shown
                        for (midi in heard) onNote?.invoke(midi)
                    }
                }
            }
        }
    }
}
