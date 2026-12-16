package cat.sergicastillo.clau

import android.util.Log
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext

/**
 * L'alumne de proves, dins de l'app: recorre una lliçó sencera al telèfon, amb so de debò, perquè l'agent
 * `provador-android` no hagi de tocar la pantalla. Només s'engega amb `adb shell am start … --es toca pantalla|micro`.
 * Cada línia que escriu al registre (etiqueta «Clau-prova») diu on és, perquè `proves/fold.sh` faci la captura.
 *
 * - `pantalla`: toca les tecles del teclat dibuixat (com un dit, però sense tocar el vidre), a temps.
 * - `micro`: l'instrument és un piano; per cada nota que cal tocar escriu «SONA midi» i espera que el Mac la faci
 *   sonar pels altaveus i que el micròfon la senti. Els passos de ritme es salten (el retard d'adb no deixa anar a temps).
 */
class Provador(private val runner: LessonRunner, private val lesson: Lesson, private val mode: String) {
    private val tag = "Clau-prova"
    private fun log(text: String) = Log.i(tag, text)

    private val where: String get() = "l%02d-p%02d".format(lesson.number, runner.stepIndex + 1)

    private suspend fun waitFor(seconds: Double, condition: () -> Boolean): Boolean {
        val end = Clock.now() + seconds
        while (!condition()) {
            if (Clock.now() > end) return false
            delay(20)
        }
        return true
    }

    private suspend fun waitUntil(time: Double) {
        val wait = time - Clock.now()
        if (wait > 0) delay((wait * 1000).toLong())
    }

    private fun keyFor(goal: Goal, keyboard: Keyboard, used: Set<Int>): Int? {
        goal.key?.let { if (goal.accept.matches(it) && it !in used) return it }
        return (keyboard.low..keyboard.high).firstOrNull { goal.accept.matches(it) && it !in used }
            ?: (36..96).firstOrNull { goal.accept.matches(it) && it !in used }
    }

    /** Al fil principal, amb les esperes del Handler (les mateixes que fa servir el LessonRunner). */
    suspend fun run() = withContext(Dispatchers.Main) { walk() }

    private suspend fun walk() {
        log("COMENÇA L${lesson.number} $mode ${runner.steps.size} passos")
        delay(1500)
        var guard = 0
        while (!runner.finished && guard++ < 200) {
            val index = runner.stepIndex
            val step = runner.step
            val kind = when (step) { is Step.Look -> "mira"; is Step.Listen -> "escolta"; is Step.Play -> "toca"; is Step.Rhythm -> "ritme" }
            log("PAS $where $kind")
            delay(1200)
            when (step) {
                is Step.Look -> runner.advance()
                is Step.Listen -> {
                    waitFor(2.0) { runner.isPlaying }
                    // A mig exemple, una altra captura: la partitura ha de seguir la nota que sona.
                    val length = 60 / (step.bpm * runner.speed.value) * step.tones.sumOf { it.beats }
                    delay((length * 500).toLong().coerceAtMost(8000))
                    if (runner.isPlaying) log("SONANT $where")
                    if (!waitFor(120.0) { runner.hasListened && !runner.isPlaying }) log("MAL $where: l'exemple no s'acaba")
                    runner.advance()
                }
                is Step.Play -> play(step)
                is Step.Rhythm -> rhythm(step)
            }
            if (!runner.finished && runner.stepIndex == index) {
                if (!waitFor(4.0) { runner.stepIndex != index || runner.finished }) {
                    log("MAL $where: no passa al pas següent")
                    runner.skip()
                }
            }
        }
        log("FI L${lesson.number} ${if (runner.finished) "acabada" else "NO ACABADA"}, ${runner.skipped} passos saltats")
    }

    private suspend fun play(step: Step.Play) {
        for (round in 0 until step.rounds) {
            val used = mutableSetOf<Int>()
            for (goal in step.goals) {
                val midi = keyFor(goal, step.keyboard, used)
                if (midi == null) {
                    log("MAL $where: cap tecla val per a «${goal.label}»")
                    runner.skip()
                    return
                }
                if (step.distinct) used.add(midi)
                if (mode == "micro") {
                    val before = runner.goalIndex to runner.round
                    log("SONA $midi")
                    if (!waitFor(6.0) { (runner.goalIndex to runner.round) != before || runner.stepComplete }) {
                        log("MAL $where: el micròfon no ha sentit ${Music.name(midi)} (${midi}) — diu «${runner.message}»")
                        runner.skip()
                        return
                    }
                    delay(400)
                } else {
                    runner.keyPressed(midi, Clock.now())
                    delay(250)
                    runner.keyReleased(midi)
                    delay(200)
                }
            }
        }
        if (runner.stepComplete) log("BE $where") else log("MAL $where: tocat bé i el pas no s'acaba (${runner.message})")
    }

    private class Touch(val time: Double, val midi: Int, val down: Boolean)

    private suspend fun rhythm(step: Step.Rhythm) {
        if (mode == "micro" || runner.selfChecked) {
            log("SALTA $where: el ritme no es prova amb el micròfon")
            runner.skip()
            return
        }
        runner.startRhythm()
        for (round in 0 until step.rounds) {
            if (!waitFor(5.0) { runner.rhythmPhase != LessonRunner.RhythmPhase.IDLE }) {
                log("MAL $where: el ritme no comença")
                break
            }
            val start = runner.rhythmStart
            val beat = 60 / (step.bpm * runner.speed.value)
            val touches = mutableListOf<Touch>()
            var at = 0.0
            for (tone in step.tones) {
                if (!tone.rest) {
                    touches.add(Touch(start + at * beat, tone.midi, true))
                    touches.add(Touch(start + (at + tone.written - 0.15) * beat, tone.midi, false))
                    for (other in tone.others) {
                        touches.add(Touch(start + at * beat, other.midi, true))
                        touches.add(Touch(start + (at + other.written - 0.15) * beat, other.midi, false))
                    }
                }
                at += tone.beats
            }
            var shot = false
            for (touch in touches.sortedWith(compareBy<Touch> { it.time }.thenBy { it.down })) {
                waitUntil(touch.time)
                if (touch.down) runner.keyPressed(touch.midi, Clock.now()) else runner.keyReleased(touch.midi)
                if (!shot && touch.time > start + at * beat / 2) {
                    log("SONANT $where")
                    shot = true
                }
            }
            if (!waitFor(at * beat + 4.0) { runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE }) {
                log("MAL $where: el ritme no s'acaba")
                break
            }
            if (runner.mood == LessonRunner.Mood.WRONG) {
                log("MAL $where: tocat a temps i diu «${runner.message}»")
                break
            }
        }
        if (runner.stepComplete) {
            log("BE $where")
        } else {
            log("MAL $where: el ritme no queda fet")
            runner.skip()
        }
    }
}
