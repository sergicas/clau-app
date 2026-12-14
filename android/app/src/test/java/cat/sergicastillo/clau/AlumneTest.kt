package cat.sergicastillo.clau

import android.content.Context
import android.os.SystemClock
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.LooperMode
import org.robolectric.shadows.ShadowLooper
import java.io.File
import java.util.concurrent.TimeUnit

/**
 * Un alumne que ho fa tot bé recorre totes les lliçons amb el LessonRunner d'Android: a la pantalla, i amb un piano
 * per cable. Toca cada nota a temps (amb el rellotge de mentida de Robolectric) i cada lliçó ha d'arribar al final
 * sense saltar cap pas.
 */
@RunWith(RobolectricTestRunner::class)
@LooperMode(LooperMode.Mode.PAUSED)
@Config(sdk = [34])
class AlumneTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val course = Course.parse(File("src/main/assets/curs.json").readText())
    private val failures = mutableListOf<String>()
    /** Quantes voltes de ritme s'han tocat i jutjat bé: si fos zero, la prova no provaria res. */
    private var rhythmRounds = 0
    private var playGoals = 0

    @Before fun clock() { Clock.source = { SystemClock.uptimeMillis() / 1000.0 } }
    @After fun realClock() { Clock.source = { System.nanoTime() / 1e9 } }

    private fun idle(seconds: Double) = ShadowLooper.idleMainLooper((seconds * 1000).toLong(), TimeUnit.MILLISECONDS)

    private fun waitUntil(time: Double) {
        while (Clock.now() < time) idle(0.005)
    }

    private fun waitFor(limit: Double, condition: () -> Boolean): Boolean {
        val end = Clock.now() + limit
        while (!condition()) {
            if (Clock.now() > end) return false
            idle(0.01)
        }
        return true
    }

    /** Una tecla que val per a aquest objectiu i que encara no s'ha fet servir. */
    private fun keyFor(goal: Goal, keyboard: Keyboard, used: Set<Int>): Int? {
        goal.key?.let { if (goal.accept.matches(it) && it !in used) return it }
        return (keyboard.low..keyboard.high).firstOrNull { goal.accept.matches(it) && it !in used }
            ?: (36..96).firstOrNull { goal.accept.matches(it) && it !in used }
    }

    private class Touch(val time: Double, val midi: Int, val down: Boolean)

    private fun play(runner: LessonRunner, lesson: Lesson, press: (Int, Double) -> Unit, release: (Int, Double) -> Unit) {
        var guard = 0
        while (!runner.finished && guard++ < 200) {
            val index = runner.stepIndex
            val where = "L${lesson.number} pas ${index + 1} (${runner.instrument})"
            when (val step = runner.step) {
                is Step.Look, is Step.Listen -> runner.advance()
                is Step.Play -> {
                    for (round in 0 until step.rounds) {
                        val used = mutableSetOf<Int>()
                        for (goal in step.goals) {
                            val midi = keyFor(goal, step.keyboard, used)
                            if (midi == null) { failures.add("$where: cap tecla val per a «${goal.label}»"); break }
                            if (step.distinct) used.add(midi)
                            playGoals++
                            press(midi, Clock.now())
                            idle(0.2)
                            release(midi, Clock.now())
                            idle(0.1)
                        }
                    }
                    if (!runner.stepComplete) failures.add("$where: tocat bé i el pas no s'acaba (${runner.message})")
                    if (!waitFor(3.0) { runner.stepIndex != index || runner.finished }) { failures.add("$where: no passa al pas següent"); runner.skip() }
                }
                is Step.Rhythm -> {
                    if (runner.selfChecked) {
                        failures.add("$where: amb cable no s'hauria de jutjar a orella")
                        runner.skip()
                        continue
                    }
                    runner.startRhythm()
                    for (round in 0 until step.rounds) {
                        if (!waitFor(5.0) { runner.rhythmPhase != LessonRunner.RhythmPhase.IDLE }) { failures.add("$where: el ritme no torna a començar"); break }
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
                        for (touch in touches.sortedWith(compareBy<Touch> { it.time }.thenBy { it.down })) {
                            waitUntil(touch.time)
                            if (touch.down) press(touch.midi, touch.time) else release(touch.midi, touch.time)
                        }
                        if (!waitFor(at * beat + 3.0) { runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE }) { failures.add("$where: el ritme no s'acaba"); break }
                        if (runner.mood == LessonRunner.Mood.WRONG) { failures.add("$where: tocat a temps i diu «${runner.message}»"); break }
                        rhythmRounds++
                    }
                    if (!runner.stepComplete) {
                        failures.add("$where: el ritme no queda fet")
                        runner.skip()
                        continue
                    }
                    if (!waitFor(3.0) { runner.stepIndex != index || runner.finished }) { failures.add("$where: no passa al pas següent"); runner.skip() }
                }
            }
        }
        if (!runner.finished) failures.add("L${lesson.number} (${runner.instrument}): no arriba al final")
        if (runner.skipped > 0) failures.add("L${lesson.number} (${runner.instrument}): ${runner.skipped} passos saltats")
    }

    private fun prefs() = context.getSharedPreferences("prova-alumne", Context.MODE_PRIVATE).also { it.edit().clear().apply() }

    @Test fun pantalla() {
        for (lesson in course.allLessons) {
            val audio = AudioEngine().apply { silent = true }
            val midi = MidiInput(context)
            val runner = LessonRunner(lesson, Instrument.SCREEN, prefs())
            runner.begin(audio, midi)
            play(runner, lesson, { key, time -> runner.keyPressed(key, time) }, { key, _ -> runner.keyReleased(key) })
            runner.end()
        }
        failures.forEach { println("  MAL  $it") }
        println("  $rhythmRounds voltes de ritme i $playGoals notes tocades")
        if (rhythmRounds < 100 || playGoals < 300) failures.add("massa poques voltes de ritme ($rhythmRounds) o notes ($playGoals)")
        assertTrue("${failures.size} problemes:\n" + failures.joinToString("\n"), failures.isEmpty())
    }

    @Test fun pianoPerCable() {
        for (lesson in course.allLessons) {
            val audio = AudioEngine().apply { silent = true }
            val midi = MidiInput(context)
            val runner = LessonRunner(lesson, Instrument.REAL, prefs())
            runner.begin(audio, midi)
            runner.cableChanged(true)
            play(runner, lesson, { key, time -> midi.onNote?.invoke(key, time) }, { key, time -> midi.onRelease?.invoke(key, time) })
            runner.end()
        }
        failures.forEach { println("  MAL  $it") }
        println("  $rhythmRounds voltes de ritme i $playGoals notes tocades")
        if (rhythmRounds < 100 || playGoals < 300) failures.add("massa poques voltes de ritme ($rhythmRounds) o notes ($playGoals)")
        assertTrue("${failures.size} problemes:\n" + failures.joinToString("\n"), failures.isEmpty())
    }
}
