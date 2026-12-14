package cat.sergicastillo.clau

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tanh

/** El mateix que Pitch.swift de l'app de l'iPhone: sentir quina nota sona i fer el so de piano. */
object Pitch {
    const val LOWEST = 55.0
    const val HIGHEST = 2100.0

    fun rms(samples: FloatArray, from: Int, count: Int): Float {
        if (count <= 0) return 0f
        var sum = 0f
        for (i in from until from + count) sum += samples[i] * samples[i]
        return sqrt(sum / count)
    }

    /** Algorisme YIN: la freqüència fonamental d'un so d'una sola nota, o null si no té una altura clara. */
    fun detect(samples: FloatArray, from: Int, count: Int, sampleRate: Double, threshold: Float = 0.15f): Double? {
        val maxTau = min((sampleRate / LOWEST).toInt(), count / 2)
        val minTau = max(2, (sampleRate / HIGHEST).toInt())
        val window = count - maxTau
        if (maxTau <= minTau + 2 || window <= maxTau) return null

        val difference = FloatArray(maxTau + 1)
        for (tau in 1..maxTau) {
            var sum = 0f
            var index = 0
            while (index < window) {
                val delta = samples[from + index] - samples[from + index + tau]
                sum += delta * delta
                index++
            }
            difference[tau] = sum
        }
        var running = 0f
        difference[0] = 1f
        for (tau in 1..maxTau) {
            running += difference[tau]
            difference[tau] = if (running == 0f) 1f else difference[tau] * tau / running
        }
        var tau = minTau
        while (tau < maxTau) {
            if (difference[tau] < threshold) {
                while (tau + 1 < maxTau && difference[tau + 1] < difference[tau]) tau++
                val left = difference[tau - 1]
                val center = difference[tau]
                val right = difference[tau + 1]
                val divisor = left + right - 2 * center
                val refined = if (divisor == 0f) tau.toFloat() else tau + (left - right) / (2 * divisor)
                return sampleRate / refined
            }
            tau++
        }
        return null
    }
}

/** Converteix mesures (volum i altura) en notes tocades: una nota compta una vegada per cada atac. */
class NoteTracker {
    val silence = 0.006f
    private val attackFloor = 0.012f
    private val attackRatio = 1.35f
    private val framesNeeded = 2

    private var candidate: Int? = null
    private var stable = 0
    private var armed = true
    private var previousLevel = 0f

    fun feed(level: Float, frequency: Double?): Int? {
        try {
            if (level < silence) {
                candidate = null
                stable = 0
                armed = true
                return null
            }
            if (level > attackFloor && level > previousLevel * attackRatio) {
                armed = true
                stable = 0
            }
            if (frequency == null) return null
            val midi = Music.midiFromFrequency(frequency)
            val current = candidate
            if (midi == current) {
                stable++
            } else if (current != null && !armed && Music.pitchClass(current) == Music.pitchClass(midi)) {
                // Mentre una nota s'apaga, el detector de vegades salta d'octava: no és una nota nova.
                return null
            } else {
                candidate = midi
                stable = 1
                armed = true
            }
            if (armed && stable >= framesNeeded) {
                armed = false
                return midi
            }
            return null
        } finally {
            previousLevel = level
        }
    }
}

/** Quan moltes notes coincideixen, la suma pot passar d'1: s'arrodoneix en lloc de tallar-la en sec. */
object SoftLimit {
    private const val KNEE = 0.8f

    fun apply(value: Float): Float {
        val size = abs(value)
        if (size <= KNEE) return value
        val room = 1 - KNEE
        val limited = KNEE + room * tanh((size - KNEE) / room)
        return if (value < 0) -limited else limited
    }
}

/** So de piano senzill, fet amb harmònics que s'apaguen. */
class PianoTone(val frequency: Double, val duration: Double, val gain: Float) {
    val totalDuration: Double get() = duration + RELEASE

    fun sample(time: Double): Float {
        if (time < 0 || time >= totalDuration) return 0f
        val phase = 2 * PI * frequency * time
        var value = sin(phase) * exp(-time * 1.6)
        value += 0.45 * sin(2 * phase) * exp(-time * 2.6)
        value += 0.22 * sin(3 * phase) * exp(-time * 3.8)
        value += 0.10 * sin(4 * phase) * exp(-time * 5.0)
        value += 0.05 * sin(5 * phase) * exp(-time * 6.5)
        val attack = min(1.0, time / 0.006)
        val tail = if (time > duration) max(0.0, 1 - (time - duration) / RELEASE) else 1.0
        return (value * attack * tail).toFloat() * gain
    }

    companion object {
        const val RELEASE = 0.12
    }
}
