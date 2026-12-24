package cat.sergicastillo.clau

import cat.sergicastillo.clau.RhythmJudge.Mark.HIT
import cat.sergicastillo.clau.RhythmJudge.Mark.MISSED
import cat.sergicastillo.clau.RhythmJudge.Mark.PENDING
import cat.sergicastillo.clau.RhythmJudge.Mark.WRONG
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.File
import kotlin.random.Random

/**
 * Les mateixes proves que `proves/main.swift` fa amb el motor de l'iPhone: el detector de notes i el jutge del ritme
 * han de fer el mateix a les dues apps. Si se n'afegeix una allà, cal afegir-la aquí.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class MotorTest {
    private val sampleRate = 48_000.0
    private val windowSize = 4096
    private val hop = 2048
    private val attackSize = 1024
    private val failures = mutableListOf<String>()

    private class Played(val midi: Int, val start: Double, val hold: Double, val gain: Float = 0.3f)

    private fun render(notes: List<Played>, seconds: Double, noise: Float = 0f): FloatArray {
        val out = FloatArray((seconds * sampleRate).toInt())
        for (note in notes) {
            val tone = PianoTone(Music.frequency(note.midi), note.hold, note.gain)
            val first = (note.start * sampleRate).toInt()
            val last = minOf(out.size, first + (tone.totalDuration * sampleRate).toInt())
            for (index in first until last) out[index] += tone.sample((index - first) / sampleRate)
        }
        if (noise > 0) {
            val random = Random(7)
            for (index in out.indices) out[index] += (random.nextFloat() * 2 - 1) * noise
        }
        return out
    }

    private fun listen(audio: FloatArray): List<Int> {
        val tracker = NoteTracker()
        val heard = mutableListOf<Int>()
        var position = 0
        while (position + windowSize <= audio.size) {
            val level = Pitch.rms(audio, position + windowSize - attackSize, attackSize)
            val frequency = if (level > 0.006f) Pitch.detect(audio, position, windowSize, sampleRate) else null
            tracker.feed(level, frequency)?.let { heard.add(it) }
            position += hop
        }
        return heard
    }

    private fun check(name: String, got: List<Int>, expected: List<Int>) {
        if (got != expected) failures.add("$name: esperat ${expected.map(Music::name)}, sentit ${got.map { Music.name(it) + (it / 12 - 1) }}")
    }

    private fun verify(name: String, condition: Boolean) {
        if (!condition) failures.add(name)
    }

    private fun sequence(midis: List<Int>, every: Double, hold: Double) =
        midis.mapIndexed { index, midi -> Played(midi, 0.3 + index * every, hold) }

    private fun finish() {
        failures.forEach { println("  MAL  $it") }
        assertTrue("${failures.size} proves han fallat:\n" + failures.joinToString("\n"), failures.isEmpty())
    }

    @Test fun sentir() {
        for (midi in 36..96) {
            val got = listen(render(listOf(Played(midi, 0.3, 0.8)), 1.6))
            if (got != listOf(midi)) failures.add("${Music.name(midi)}${midi / 12 - 1}: sentit $got")
        }
        val oda = listOf(64, 64, 65, 67, 67, 65, 64, 62, 60, 60, 62, 64, 64, 62, 62)
        check("Oda a l'alegria, notes separades", listen(render(sequence(oda, 0.6, 0.45), 10.0)), oda)
        check("Oda a l'alegria, notes que es trepitgen", listen(render(sequence(oda, 0.6, 0.8), 10.0)), oda)
        check("Oda a l'alegria, de pressa", listen(render(sequence(oda, 0.35, 0.3), 7.0)), oda)
        val fiveFingers = listOf(60, 62, 64, 65, 67, 65, 64, 62, 60)
        check("Cinc dits, lligat", listen(render(sequence(fiveFingers, 0.5, 0.55), 6.0)), fiveFingers)
        check("El mateix do tres vegades", listen(render(sequence(listOf(60, 60, 60), 0.7, 0.5), 3.0)), listOf(60, 60, 60))
        check("Tres dos de tres octaves", listen(render(sequence(listOf(48, 60, 72), 0.8, 0.6), 3.5)), listOf(48, 60, 72))
        check("Negres: do♯ i re♯", listen(render(sequence(listOf(61, 63), 0.7, 0.5), 2.5)), listOf(61, 63))
        check("Una nota llarga compta una sola vegada", listen(render(listOf(Played(64, 0.3, 3.5)), 4.2)), listOf(64))
        check("Nota fluixa", listen(render(listOf(Played(67, 0.3, 0.8, 0.05f)), 1.6)), listOf(67))
        check("Amb soroll de fons", listen(render(sequence(fiveFingers, 0.6, 0.5), 7.0, 0.01f)), fiveFingers)
        check("Només soroll: no ha de sentir res", listen(render(emptyList(), 3.0, 0.05f)), emptyList())
        check("Silenci: no ha de sentir res", listen(render(emptyList(), 2.0)), emptyList())
        finish()
    }

    /** Toca un ritme tal com és, amb cada nota desplaçada `offset` segons. */
    private fun perform(
        tones: List<Tone>, beat: Double, offset: Double = 0.0, skip: Set<Int> = emptySet(), extraAt: List<Double> = emptyList(),
        wrongAt: Set<Int> = emptySet(), exact: Boolean = false,
    ): RhythmJudge {
        val judge = RhythmJudge(tones, beat, exact = exact)
        val presses = mutableListOf<kotlin.Pair<Double, Int>>()
        var time = 0.0
        for ((index, tone) in tones.withIndex()) {
            if (!tone.rest && index !in skip) {
                presses.add(time + offset to if (index in wrongAt) tone.midi + 2 else tone.midi)
                for (other in tone.others) presses.add(time + offset to other.midi)
            }
            time += tone.beats * beat
        }
        for (extra in extraAt) presses.add(extra to 60)
        for ((at, midi) in presses.sortedBy { it.first }) judge.heard(midi, at)
        judge.close(Double.POSITIVE_INFINITY)
        return judge
    }

    private fun judge(tones: List<Tone>, beat: Double, exact: Boolean = false, play: RhythmJudge.() -> Unit): RhythmJudge {
        val judge = RhythmJudge(tones, beat, exact = exact)
        judge.play()
        judge.close(Double.POSITIVE_INFINITY)
        return judge
    }

    private fun t(vararg midis: Int, beats: Double = 1.0) = midis.map { Tone(it, beats) }
    private val rest = Tone(0, rest = true)

    @Test fun ritme() {
        val four = t(60, 60, 60, 60)
        verify("Quatre dos a temps", perform(four, 1.0).passed)
        verify("Una mica abans i una mica després encara val", perform(four, 1.0, 0.2).passed && perform(four, 1.0, -0.2).passed)
        val lateJudge = perform(four, 1.0, 0.4)
        verify("Massa tard no val, i ho diu", !lateJudge.passed && "tard" in lateJudge.verdict)
        val earlyJudge = perform(four, 1.0, -0.4)
        verify("Massa aviat no val, i ho diu", !earlyJudge.passed && "avançat" in earlyJudge.verdict)
        verify("Una nota de menys no val", !perform(four, 1.0, skip = setOf(2)).passed)
        verify("Una nota equivocada no val", !perform(four, 1.0, wrongAt = setOf(1)).passed)
        verify("No tocar res no val", !perform(four, 1.0, skip = setOf(0, 1, 2, 3)).passed)
        val withRest = listOf(Tone(60), Tone(60), rest, Tone(60))
        verify("Amb un silenci, a temps", perform(withRest, 1.0).passed)
        val inRest = perform(withRest, 1.0, extraAt = listOf(2.0))
        verify("Tocar durant el silenci no val, i ho diu", !inRest.passed && "silenci" in inRest.verdict)
        val restLater = listOf(Tone(60), Tone(62), Tone(64), rest, Tone(65))
        val farFromRest = perform(restLater, 1.0, extraAt = listOf(0.5))
        verify("Una nota de més lluny del silenci no diu «silenci»", !farFromRest.passed && "silenci" !in farFromRest.verdict)
        val intoRest = perform(restLater, 1.0, extraAt = listOf(3.0))
        verify("Una nota de més dins del silenci sí que ho diu", !intoRest.passed && "silenci" in intoRest.verdict)
        val longNotes = listOf(Tone(60, 2.0), Tone(60, 2.0))
        verify("Tornar a tocar una nota llarga no val", !perform(longNotes, 1.0, extraAt = listOf(1.0)).passed)
        val halves = listOf(Tone(60), Tone(60, 0.5), Tone(62, 0.5), Tone(64, 2.0))
        verify("Notes de mig cop a temps", perform(halves, 1.0).passed)
        verify("Notes de mig cop: el marge es fa estret", RhythmJudge(halves, 1.0).tolerance < 0.25)
        verify("Marques: el silenci queda pendent", perform(withRest, 1.0).toneMarks == listOf(HIT, HIT, PENDING, HIT))

        val figures = listOf(Tone(64), Tone(64), Tone(64, 2.0), Tone(64, 4.0))
        val hurried = judge(figures, 1.0) { for (time in listOf(0.0, 1.0, 2.0, 3.0)) heard(64, time) }
        verify("No esperar una blanca: diu quina nota i quants cops dura", !hurried.passed && "La nota 3 dura 2 cops" in hurried.verdict)

        val lateEntry = perform(four, 1.0, 1.0)
        verify("Entrar un cop tard: ho diu", !lateEntry.passed && "has entrat tard" in lateEntry.verdict)
        val earlyEntry = perform(four, 1.0, -1.0)
        verify("Entrar un cop abans: ho diu", !earlyEntry.passed && "abans d'hora" in earlyEntry.verdict)

        val compas = t(60, 62, 64, 65) + listOf(Tone(67, 2.0), Tone(64, 2.0)) + t(65, 65, 64, 64) + listOf(Tone(62, 2.0), Tone(60, 2.0))
        fun ownTempo(tones: List<Tone>, beat: Double, played: Double) = judge(tones, beat) {
            var time = 0.0
            for (tone in tones.filter { !it.rest }) {
                heard(tone.midi, time * played)
                time += tone.beats
            }
        }
        val slower = ownTempo(compas, 0.909, 1.0)
        verify("Tempo propi més lent: diu que va més a poc a poc", !slower.passed && "més a poc a poc que el pols" in slower.verdict)
        val faster = ownTempo(compas, 1.136, 1.0)
        verify("Tempo propi més ràpid: diu que va més de pressa", !faster.passed && "més de pressa que el pols" in faster.verdict)
        val behind = judge(compas, 0.909) {
            var at = 0.0
            for ((index, tone) in compas.withIndex()) {
                if (index > 0) heard(compas[index - 1].midi, at)
                at += tone.beats * 0.909
            }
        }
        verify("Anar una nota enrere no es diu tecla equivocada", !behind.passed && "Has tocat" !in behind.verdict)
        val oneLate = perform(compas, 0.909, skip = setOf(3))
        val lateOnce = judge(compas, 0.909) {
            var time = 0.0
            for ((index, tone) in compas.withIndex()) {
                heard(tone.midi, time + if (index == 3) 0.35 else 0.0)
                time += tone.beats * 0.909
            }
        }
        verify("Una sola nota tard en dotze compta com un error, i es perdona", lateOnce.errors == 1 && lateOnce.passed && oneLate.errors == 1)
        val corrected = judge(four, 1.0) { for (time in listOf(0.0, 1.0, 1.6, 2.0, 3.0)) heard(60, time) }
        verify("Tocar massa aviat i després al seu moment: un sol error", corrected.errors == 1 && corrected.toneMarks == listOf(HIT, HIT, HIT, HIT))

        val stepwise = t(60, 62, 64, 65)
        val slip = perform(stepwise, 1.0, wrongAt = setOf(0))
        verify("Tecla de la nota següent, a temps: un error i diu la tecla", slip.errors == 1 && "Has tocat re on anava do" in slip.verdict)
        val slip22 = judge(compas, 0.909) {
            var time = 0.0
            for ((index, tone) in compas.withIndex()) {
                heard(if (index == 1) 64 else tone.midi, time)
                time += tone.beats * 0.909
            }
        }
        verify("L22: una tecla veïna en dotze notes es perdona", slip22.errors == 1 && slip22.passed)
        val hint = RhythmJudge(stepwise, 1.0)
        hint.heard(62, 0.0)
        hint.close(1.0)
        verify("Després de tocar re on anava do, al cop 2 l'app marca el re", hint.nextToneIndex == 1)
        val unITres = t(60, 64, 60, 64, beats = 2.0)
        val lastEarly = judge(unITres, 1.0) { for ((index, time) in listOf(0.0, 2.0, 4.0, 5.3).withIndex()) heard(unITres[index].midi, time) }
        verify("Escurçar l'última blanca no es diu «vas més de pressa que el pols»", "que el pols" !in lastEarly.verdict)

        val escala = t(60, 62, 64, 65, 67, 65, 64, 62)
        val ahead = judge(escala, 1.0) { for (index in 0 until escala.size - 1) heard(escala[index + 1].midi, index.toDouble()) }
        verify("Una nota per davant tota l'estona: ho diu", !ahead.passed && "una nota per davant" in ahead.verdict)
        val llarga = listOf(Tone(62), Tone(60, 4.0), Tone(64))
        val farLate = judge(llarga, 1.0) { heard(60, 1.0); heard(62, 5.0) }
        verify("Una nota no es reconeix quatre cops després del seu moment", "Has tocat re on anava mi" in farLate.verdict)

        val odaGraus = t(64, 64, 65, 67, 67, 65, 64, 62)
        val tecla = mapOf(60 to 62, 62 to 64, 64 to 65, 65 to 67, 67 to 69)
        val shifted = judge(odaGraus, 1.0) { for ((index, tone) in odaGraus.withIndex()) heard(tecla.getValue(tone.midi), index.toDouble()) }
        verify("Mà una tecla amunt, a temps: no es diu «vas una nota endarrerit»", "una nota" !in shifted.verdict)
        verify("Mà una tecla amunt, a temps: diu que toca una tecla més amunt", "una tecla més amunt" in shifted.verdict)
        val teclaAvall = mapOf(62 to 60, 64 to 62, 65 to 64, 67 to 65)
        val shiftedDown = judge(odaGraus, 1.0) { for ((index, tone) in odaGraus.withIndex()) heard(teclaAvall.getValue(tone.midi), index.toDouble()) }
        verify("Mà una tecla avall, a temps: diu que toca una tecla més avall", "una tecla més avall" in shiftedDown.verdict)
        val escalaCinc = t(60, 62, 64, 65, 67)
        val ambigu = judge(escalaCinc, 1.0) { for ((index, tone) in escalaCinc.withIndex()) heard(tecla.getValue(tone.midi), index.toDouble()) }
        verify("Do re mi fa sol una tecla amunt: és la mà", "una tecla més amunt" in ambigu.verdict)
        val blanques = listOf(Tone(64, 2.0), Tone(67, 2.0), Tone(65), Tone(64), Tone(62, 2.0), Tone(60), Tone(62), Tone(64), Tone(65), Tone(64, 4.0))
        val rushed = judge(blanques, 1.0) {
            for ((midi, time) in listOf(64 to 0.0, 67 to 1.5, 65 to 3.0, 64 to 4.0, 62 to 5.0, 60 to 7.0, 62 to 8.0, 64 to 9.0, 65 to 10.0, 64 to 11.0)) heard(midi, time)
        }
        verify("Blanques escurçades i després un cop avançat: es parla de la blanca", "dura 2 cops" in rushed.verdict)

        val aheadCinc = judge(escalaCinc, 1.0) { for (index in 0 until escalaCinc.size - 1) heard(escalaCinc[index + 1].midi, index.toDouble()) }
        verify("Do re mi fa sol una nota per davant: diu «per davant»", "una nota per davant" in aheadCinc.verdict)

        val l24 = course().allLessons.first { it.number == 24 }
        val last24 = l24.steps.last() as Step.Rhythm
        val corre = judge(last24.tones, 60 / (last24.bpm * 0.8)) {
            val tocat = listOf(
                60 to 0.12, 60 to 0.91, 60 to 1.93, 62 to 2.74, 64 to 3.76, 62 to 5.60, 60 to 7.42, 64 to 8.35, 62 to 9.35,
                62 to 10.26, 60 to 11.21, 60 to 14.94, 60 to 15.86, 60 to 16.76, 62 to 17.68, 64 to 18.51, 62 to 19.77,
                60 to 21.06, 64 to 21.85, 62 to 22.97, 62 to 23.77, 60 to 24.76,
            )
            for ((midi, time) in tocat) heard(midi, time)
        }
        verify("Qui corre i escurça la blanca no rep «vas una nota endarrerit»", "endarrerit" !in corre.verdict)

        val dos = List(6) { Tone(60) }
        val dosAmunt = judge(dos, 1.0) { for (index in dos.indices) heard(62, index.toDouble()) }
        verify("Tot el do amb el re: diu «Has tocat re on anava do»", "Has tocat re on anava do" in dosAmunt.verdict)

        val refet = listOf(Tone(64), Tone(64), Tone(64, 2.0)) + t(60, 62, 64, 65, 67, 65, 64, 62, 60, 62, 64, 65, 67, 65, 64, 62)
        val refetJudge = judge(refet, 1.0) {
            var time = 0.0
            for ((index, tone) in refet.withIndex()) {
                when {
                    index == 3 -> heard(tone.midi, time - 0.5)
                    index < 11 || index + 1 >= refet.size -> heard(tone.midi, time)
                    else -> heard(refet[index + 1].midi, time)
                }
                time += tone.beats
            }
        }
        verify("Blanca escurçada al principi, refet, i perdut més tard: diu «per davant»", "una nota per davant" in refetJudge.verdict)
        finish()
    }

    @Test fun duesMansIAcords() {
        val low = t(48, 60, 48, 60)
        fun play(keys: List<Int>, exact: Boolean) = judge(low, 1.0, exact) { for ((i, key) in keys.withIndex()) heard(key, i.toDouble()) }
        verify("Tecla exacta: les octaves bones passen", play(listOf(48, 60, 48, 60), true).passed)
        val octave = play(listOf(60, 60, 60, 60), true)
        verify("Tecla exacta: el do del mig no val per al greu, i ho diu", !octave.passed && "do més avall" in octave.verdict)
        verify("Sense tecla exacta (micròfon): el nom basta", play(listOf(60, 60, 60, 60), false).passed)
        val wrongName = play(listOf(48, 62, 48, 60), true)
        verify("Tecla exacta: una nota de nom equivocat ho continua dient així", !wrongName.passed && "Has tocat re on anava do" in wrongName.verdict)

        val half = listOf(Tone(60, 2.0), Tone(62), Tone(64))
        fun hold(release: Double?) = judge(half, 1.0) {
            heard(60, 0.0)
            if (release != null) released(60, release)
            heard(62, 2.0)
            released(62, 2.2)
            heard(64, 3.0)
        }
        verify("Blanca aguantada fins al final: passa", hold(1.95).passed)
        verify("Blanca deixada anar mig cop abans: encara passa", hold(1.55).passed)
        val short = hold(0.4)
        verify("Blanca deixada anar de seguida: no passa, i ho diu", !short.passed && "Mantén la tecla apretada" in short.verdict)
        verify("Blanca deixada anar: la marca surt malament", short.toneMarks == listOf(WRONG, HIT, HIT))
        verify("Sense saber quan s'aixeca (micròfon): passa", hold(null).passed)

        val bass = listOf(Tone(48, 1.0, hold = 4.0), Tone(64), Tone(64), Tone(64))
        val early = judge(bass, 1.0, true) {
            heard(48, 0.0); released(48, 1.1)
            for (time in 1..3) heard(64, time.toDouble())
        }
        verify("Nota de sota deixada anar al segon cop: no passa", !early.passed && "dura 4 cops" in early.verdict)
        val kept = judge(bass, 1.0, true) {
            heard(48, 0.0)
            for (time in 1..3) heard(64, time.toDouble())
            released(48, 3.9)
        }
        verify("Nota de sota aguantada: passa", kept.passed)

        val junts = listOf(Tone(60, also = 48), Tone(62, also = 50), Tone(64, 2.0, also = 52))
        val totesDues = judge(junts, 1.0) { for ((midi, at) in listOf(48 to 0.02, 60 to -0.03, 62 to 1.0, 50 to 1.04, 52 to 2.0, 64 to 2.01)) heard(midi, at) }
        verify("Les dues mans a cada cop: passa", totesDues.passed)
        verify("Les dues mans: totes les marques bones", totesDues.toneMarks == listOf(HIT, HIT, HIT))
        verify("Dues notes alhora no estrenyen el marge", RhythmJudge(junts, 1.0).tolerance >= 0.29)
        val unaMa = judge(junts, 1.0) { for ((midi, at) in listOf(60 to 0.0, 62 to 1.0, 64 to 2.0)) heard(midi, at) }
        verify("Només una mà: no passa", !unaMa.passed)
        verify("Només una mà: les marques diuen que falta l'altra", unaMa.toneMarks == listOf(MISSED, MISSED, MISSED))
        val mirall = listOf(Tone(60, also = 55), Tone(62, also = 53))
        val creuat = judge(mirall, 1.0) { for ((midi, at) in listOf(55 to 0.0, 60 to 0.02, 53 to 1.0, 62 to 1.01)) heard(midi, at) }
        verify("Notes diferents alhora, primer l'esquerra: passa", creuat.passed)
        val junts4 = listOf(Tone(60, also = 48), Tone(62, also = 50), Tone(64, also = 52), Tone(65, also = 53), Tone(67, 4.0, also = 55), Tone(65, also = 53))
        val tallat = judge(junts4, 1.0) {
            for ((midi, at) in listOf(60 to 0.0, 48 to 0.0, 62 to 1.0, 50 to 1.0, 64 to 2.0, 52 to 2.0, 65 to 3.0, 53 to 3.0, 67 to 4.0, 55 to 4.0, 65 to 6.0, 53 to 6.0)) heard(midi, at)
        }
        verify("Sol llarg escurçat amb les dues mans: diu la nota 5", "La nota 5 dura 4 cops" in tallat.verdict)

        val acord = listOf(Tone(60, 2.0, chord = listOf(64, 67)), Tone(60, 2.0, chord = listOf(65, 69)))
        verify("Dos acords de tres notes: passen", perform(acord, 0.9).passed && perform(acord, 0.9, exact = true).passed)
        val arpegiat = judge(acord, 0.9) { for ((midi, time) in listOf(60 to 0.0, 64 to 0.06, 67 to 0.12, 69 to 1.8, 60 to 1.84, 65 to 1.9)) heard(midi, time) }
        verify("Les tres notes no cauen exactament alhora, en qualsevol ordre: passa", arpegiat.passed)
        val coix = judge(acord, 0.9) { for ((midi, time) in listOf(60 to 0.0, 67 to 0.0, 60 to 1.8, 65 to 1.8, 69 to 1.8)) heard(midi, time) }
        verify("Un acord sense la nota del mig: no passa, i la marca és dolenta", !coix.passed && coix.toneMarks[0] != HIT && coix.toneMarks[1] == HIT)
        val altre = judge(acord, 0.9) { for ((midi, time) in listOf(60 to 0.0, 64 to 0.0, 67 to 0.0, 60 to 1.8, 64 to 1.8, 67 to 1.8)) heard(midi, time) }
        verify("L'acord de do on anava el de fa: no passa", !altre.passed)
        val dosMenors = listOf(Tone(60, chord = listOf(64, 67)), Tone(60, chord = listOf(64, 67)), Tone(60, chord = listOf(63, 67), flat = true), Tone(60, chord = listOf(63, 67), flat = true)) +
            List(4) { Tone(60, chord = listOf(64, 67)) }
        val totMajor = judge(dosMenors, 0.9) { for (index in 0 until 8) for (midi in listOf(60, 64, 67)) heard(midi, index * 0.9) }
        verify("Dos acords menors tocats com a majors, de vuit: no passa", !totMajor.passed && perform(dosMenors, 0.9).passed)
        val ambMelodia = listOf(Tone(67, also = 48, alsoHold = 4.0, chord = listOf(52, 55)), Tone(65), Tone(64), Tone(62))
        verify("Melodia amb acord a l'esquerra: passa", perform(ambMelodia, 0.9, exact = true).passed && ambMelodia[0].others.all { it.written == 4.0 })
        val primerMal = judge(ambMelodia, 0.9, true) { for ((midi, time) in listOf(50 to 0.0, 67 to 0.01, 48 to 0.02, 55 to 0.03, 65 to 0.9, 64 to 1.8, 62 to 2.7)) heard(midi, time) }
        verify("Amb l'acord, la primera tecla equivocada només és un error", primerMal.errors == 1)
        verify("I el missatge diu la tecla que anava allà", primerMal.verdict == "Has tocat re on anava mi.")
        val mansMal = judge(ambMelodia, 0.9, true) {
            for ((midi, time) in listOf(50 to 0.0, 48 to 0.01, 55 to 0.02, 67 to 0.03, 67 to 0.05, 65 to 0.9, 64 to 1.8, 62 to 2.7)) heard(midi, time)
        }
        verify("Repetir una nota bona no en tapa una d'equivocada", mansMal.errors >= 2)
        val aixecat = judge(ambMelodia + ambMelodia, 0.9, true) {
            for (bar in 0 until 2) {
                val start = bar * 3.6
                for (midi in listOf(67, 48, 52, 55)) heard(midi, start)
                if (bar == 0) for (midi in listOf(48, 52, 55)) released(midi, start + 0.5)
                for ((index, midi) in listOf(65, 64, 62).withIndex()) heard(midi, start + 0.9 * (index + 1))
            }
        }
        verify("Aixecar un acord massa aviat és un sol error, no tres", aixecat.errors == 1 && aixecat.toneMarks[0] == WRONG)
        finish()
    }

    private fun course() = Course.parse(File("src/main/assets/curs.json").readText())

    @Test fun curs() {
        val course = course()
        for (lesson in course.allLessons) {
            for (step in lesson.steps) {
                if (step !is Step.Rhythm) continue
                val tones = step.tones
                val beats = tones.sumOf { it.beats }
                val meter = (step.keyboard.score?.meter ?: 4).toDouble()
                if (beats % meter != 0.0) failures.add("lliçó ${lesson.number}: un ritme dura $beats cops i no fa compassos sencers")
                if (!perform(tones, 60 / step.bpm).passed || !perform(tones, 60 / step.bpm, exact = true).passed) {
                    failures.add("lliçó ${lesson.number}: un ritme tocat perfecte no passa")
                }
                val chords = tones.any { it.chord.isNotEmpty() }
                val allowed = tones.filter { !it.rest }.sumOf { 1 + if (chords) 0 else it.others.size } / 8
                val single = tones.indexOfFirst { !it.rest && it.others.isEmpty() }.takeIf { it >= 0 }
                val needed = if (single == null) 1 + (tones.firstOrNull()?.others?.size ?: 0) else 1
                if (allowed >= needed && !perform(tones, 60 / step.bpm, skip = setOf(single ?: 0)).passed) {
                    failures.add("lliçó ${lesson.number}: un ritme llarg no perdona una nota")
                }
            }
        }
        val numbers = course.allLessons.map { it.number }
        verify("${numbers.size} lliçons numerades seguides", numbers == (1..numbers.size).toList())
        verify("Cap lliçó repeteix identificador", course.allLessons.map { it.id }.toSet().size == numbers.size)
        verify("Estrelles: 3 sense errors, 2 amb un o dos, 1 amb més; a temps, 3 només a velocitat normal",
            Stars.earned(0, false, false) == 3 && Stars.earned(2, false, true) == 2 && Stars.earned(3, false, true) == 1 &&
                Stars.earned(0, true, true) == 3 && Stars.earned(0, true, false) == 2 && Stars.earned(5, true, true) == 1)
        finish()
    }
}
