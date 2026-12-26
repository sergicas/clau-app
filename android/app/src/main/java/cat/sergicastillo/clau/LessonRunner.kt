package cat.sergicastillo.clau

import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlin.math.ceil

/** Porta l'alumne pas a pas per una lliçó. La mateixa lògica que LessonRunner.swift. */
/** Una tecla que l'app acaba de jutjar: bota si és bona i tremola si no ho és. `serial` canvia a cada toc. */
data class KeyFlash(val midi: Int, val good: Boolean, val serial: Int)

class LessonRunner(val lesson: Lesson, val instrument: Instrument, private val prefs: SharedPreferences) {
    enum class Mood { NEUTRAL, GOOD, WRONG }
    enum class RhythmPhase { IDLE, COUNT_IN, PLAYING }

    enum class Speed(val value: Double, val label: String) {
        SLOWEST(0.6, "Molt lent"), SLOW(0.8, "Lent"), NORMAL(1.0, "Normal");
    }

    val steps: List<Step> = lesson.steps(instrument)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    var stepIndex by mutableIntStateOf(0); private set
    var finished by mutableStateOf(false); private set

    var sounding by mutableStateOf<Int?>(null); private set
    var soundingIndex by mutableStateOf<Int?>(null); private set
    var soundingAlso by mutableStateOf<List<Int>>(emptyList()); private set
    var isPlaying by mutableStateOf(false); private set
    var hasListened by mutableStateOf(false); private set

    var goalIndex by mutableIntStateOf(0); private set
    var round by mutableIntStateOf(0); private set
    var stepComplete by mutableStateOf(false); private set
    var message by mutableStateOf(""); private set
    var mood by mutableStateOf(Mood.NEUTRAL); private set

    var rhythmPhase by mutableStateOf(RhythmPhase.IDLE); private set
    var count by mutableStateOf<Int?>(null); private set
    /** Canvia a cada cop del metrònom, perquè el personatge mogui el cap al pols. */
    var countSerial by mutableIntStateOf(0); private set
    var marks by mutableStateOf<List<RhythmJudge.Mark>>(emptyList()); private set
    var rhythmTarget by mutableStateOf<Int?>(null); private set
    var rhythmBeat by mutableStateOf<Double?>(null); private set
    var rhythmTargetAlso by mutableStateOf<List<Int>>(emptyList()); private set
    var rhythmIndex by mutableStateOf<Int?>(null); private set

    var cable by mutableStateOf(false); private set
    var awaitingVerdict by mutableStateOf(false); private set
    var skipped by mutableIntStateOf(0); private set
    /** Errors del pas d'ara: notes falses i, a temps, cada nota fallada (una volta que no passa en val dues). */
    private var slips = 0
    /** Les estrelles que s'acaben de guanyar en aquest pas (de 1 a 3), mentre es diu «Molt bé». */
    var stars by mutableStateOf<Int?>(null); private set
    /** Es crida quan un pas s'acaba bé, amb el número del pas i les estrelles: la lliçó les desa. */
    var onStars: ((Int, Int) -> Unit)? = null

    /** L'última tecla jutjada, perquè el teclat la faci botar (bé) o tremolar (malament). */
    var flash by mutableStateOf<KeyFlash?>(null); private set
    private var flashSerial = 0
    private fun flash(midi: Int, good: Boolean) {
        flashSerial += 1
        flash = KeyFlash(midi, good, flashSerial)
    }
    var pressCount by mutableIntStateOf(0); private set

    var speed by mutableStateOf(Speed.entries.firstOrNull { it.value == prefs.getFloat("velocitat", 1f).toDouble() } ?: Speed.NORMAL)
        private set

    fun chooseSpeed(value: Speed) {
        speed = value
        prefs.edit().putFloat("velocitat", value.value.toFloat()).apply()
    }

    val usesMicrophone: Boolean get() = instrument == Instrument.REAL && !cable

    val selfChecked: Boolean
        get() {
            val s = step as? Step.Rhythm ?: return false
            if (!usesMicrophone) return false
            return s.tones.any { it.others.isNotEmpty() || it.written > it.beats + 0.001 }
        }

    val startsTogether: Boolean get() = (step as? Step.Rhythm)?.tones?.any { it.others.isNotEmpty() } ?: false

    private fun beatLength(bpm: Double) = 60 / (bpm * speed.value)

    private var judge: RhythmJudge? = null
    private var patternStart = 0.0

    /** Quan cau la primera nota del ritme, a l'hora de [Clock]: per a les proves. */
    internal val rhythmStart: Double get() = patternStart + (audio?.outputDelay ?: 0.0)
    private var rhythmTask: Job? = null
    private val microphoneDelay = 0.12
    private val heldVoices = mutableMapOf<Int, Int>()
    private val used = mutableSetOf<Int>()
    private var playback: Job? = null
    private var advancing: Job? = null
    private var audio: AudioEngine? = null
    private var midi: MidiInput? = null

    val step: Step get() = steps[minOf(stepIndex, steps.size - 1)]

    fun begin(audio: AudioEngine, midi: MidiInput) {
        this.audio = audio
        this.midi = midi
        midi.start()
        cable = midi.connected
        midi.onNote = { note, time -> if (!isPlaying) heard(note, time) }
        midi.onRelease = { note, time -> releasedInRhythm(note, time) }
        audio.start(usesMicrophone)
        audio.onNote = { note -> if (usesMicrophone) heard(note) }
        enterStep()
    }

    /** S'ha endollat o desendollat el piano a mitja lliçó: es canvia de manera d'escoltar. */
    fun cableChanged(on: Boolean) {
        if (on == cable) return
        cable = on
        audio?.start(usesMicrophone)
        if (on) audio?.setListening(false)
        else if (usesMicrophone && step is Step.Play && !stepComplete) audio?.setListening(true)
    }

    fun end() {
        stopStep()
        audio?.setListening(false)
        audio?.onNote = null
        midi?.onNote = null
        midi?.onRelease = null
        scope.cancel()
    }

    // Avançar.

    fun skip() {
        skipped += 1
        advance()
    }

    fun advance() {
        stopStep()
        if (stepIndex + 1 < steps.size) {
            stepIndex += 1
            enterStep()
        } else {
            finished = true
        }
    }

    fun goTo(index: Int) {
        if (index !in steps.indices || (index == stepIndex && !finished)) return
        stopStep()
        finished = false
        stepIndex = index
        enterStep()
    }

    private fun stopStep() {
        playback?.cancel()
        advancing?.cancel()
        rhythmTask?.cancel()
        for (voice in heldVoices.values) audio?.noteOff(voice)
        heldVoices.clear()
        audio?.stopPlaying()
        audio?.setListening(false)
        sounding = null
        soundingAlso = emptyList()
        soundingIndex = null
        rhythmBeat = null
        isPlaying = false
    }

    private fun enterStep() {
        goalIndex = 0
        round = 0
        used.clear()
        stepComplete = false
        message = ""
        mood = Mood.NEUTRAL
        hasListened = false
        rhythmPhase = RhythmPhase.IDLE
        count = null
        judge = null
        rhythmTarget = null
        rhythmTargetAlso = emptyList()
        rhythmIndex = null
        rhythmBeat = null
        awaitingVerdict = false
        marks = emptyList()
        slips = 0
        stars = null
        when (val s = step) {
            is Step.Look -> {}
            is Step.Listen -> playExample(0.6)
            is Step.Play -> if (usesMicrophone) audio?.setListening(true)
            is Step.Rhythm -> marks = List(s.tones.size) { RhythmJudge.Mark.PENDING }
        }
    }

    // Teclat de la pantalla.

    fun keyPressed(midi: Int, time: Double?) {
        heldVoices.remove(midi)?.let { audio?.noteOff(it) }
        audio?.let { heldVoices[midi] = it.noteOn(midi, keyGain) }
        pressCount += 1
        if (instrument != Instrument.SCREEN || isPlaying) return
        heard(midi, time)
    }

    private val keyGain: Float
        get() = if ((step as? Step.Rhythm)?.tones?.any { it.chord.isNotEmpty() } == true) 0.2f else 0.32f

    fun keyReleased(midi: Int) {
        heldVoices.remove(midi)?.let { audio?.noteOff(it) }
        if (instrument != Instrument.SCREEN) return
        releasedInRhythm(midi, null)
    }

    // Escoltar.

    val meter: Int
        get() = when (val s = step) {
            is Step.Listen -> s.keyboard.score?.meter ?: 4
            is Step.Rhythm -> s.keyboard.score?.meter ?: 4
            else -> 4
        }

    private class Example(val tones: List<Tone>, val bpm: Double, val pulse: Boolean)

    private val example: Example?
        get() = when (val s = step) {
            is Step.Listen -> Example(s.tones, s.bpm, s.pulse)
            is Step.Rhythm -> if (rhythmPhase == RhythmPhase.IDLE && !stepComplete) Example(s.tones, s.bpm, true) else null
            else -> null
        }

    private class Event(val time: Double, val tick: Int?, val piece: Double?, val tone: Tone?, val index: Int)

    fun playExample(after: Double = 0.0) {
        val example = example ?: return
        advancing?.cancel()
        playback?.cancel()
        audio?.stopPlaying()
        isPlaying = true
        count = null
        rhythmBeat = null
        val beat = beatLength(example.bpm)
        val meter = meter
        val lead = if (example.pulse) meter else 0
        val total = example.tones.sumOf { it.beats }
        val ticks = if (example.pulse) lead + ceil(total).toInt() else 0
        val origin = Clock.now() + after + 0.05
        val first = origin + lead * beat

        val events = mutableListOf<Event>()
        for (tick in 0 until ticks) events.add(Event(origin + tick * beat, tick, null, null, 0))
        for (half in 0 until ceil(2 * total).toInt()) {
            val piece = half / 2.0
            events.add(Event(first + piece * beat, null, piece, null, 0))
        }
        var at = first
        for ((index, tone) in example.tones.withIndex()) {
            events.add(Event(at, null, null, tone, index))
            at += tone.beats * beat
        }
        events.sortBy { it.time }
        val end = at

        playback = scope.launch {
            var held = listOf<Pair<Int, Double>>()
            for (event in events) {
                sleepUntil(event.time)
                if (!isActive) return@launch
                event.tick?.let {
                    audio?.click(it % meter == 0)
                    count = it % meter + 1
                }
                event.piece?.let { rhythmBeat = it }
                event.tone?.let { tone ->
                    sounding = if (tone.rest) null else tone.midi
                    held = held.filter { it.second > event.time + 0.001 } +
                        (if (tone.rest) emptyList() else tone.others.map { it.midi to event.time + it.written * beat })
                    soundingAlso = held.map { it.first }.filter { it != tone.midi || tone.rest }
                    soundingIndex = event.index
                    if (!tone.rest) {
                        val gain = if (tone.chord.isEmpty()) 0.32f else 0.2f
                        audio?.play(tone.midi, tone.written * beat * 0.92, gain)
                        for (other in tone.others) audio?.play(other.midi, other.written * beat * 0.92, gain)
                    }
                }
            }
            sleepUntil(end)
            if (!isActive) return@launch
            sounding = null
            soundingAlso = emptyList()
            soundingIndex = null
            count = null
            rhythmBeat = null
            isPlaying = false
            hasListened = true
        }
    }

    private suspend fun sleepUntil(time: Double) {
        val wait = time - Clock.now()
        if (wait > 0) delay((wait * 1000).toLong())
    }

    // Tocar a temps.

    fun startRhythm() {
        val s = step as? Step.Rhythm ?: return
        if (stepComplete || rhythmPhase != RhythmPhase.IDLE || isPlaying) return
        rhythmTask?.cancel()
        advancing?.cancel()
        val beat = beatLength(s.bpm)
        val microphone = usesMicrophone
        val own = selfChecked
        val leftHand = s.tones.any { t -> !t.rest && (t.midi < 60 || t.others.any { it.midi < 60 }) }
        val high = s.tones.any { !it.rest && it.midi >= 72 }
        val judge = RhythmJudge(s.tones, beat, if (microphone) 0.06 else 0.0, !microphone && (leftHand || high))
        judge.countIn = meter
        this.judge = if (own) null else judge
        marks = if (own) List(s.tones.size) { RhythmJudge.Mark.PENDING } else judge.toneMarks
        awaitingVerdict = false
        rhythmTarget = null
        rhythmTargetAlso = emptyList()
        say("", Mood.NEUTRAL)
        rhythmBeat = null
        rhythmPhase = RhythmPhase.COUNT_IN

        val origin = Clock.now() + 0.5
        val meter = meter
        val lead = meter.toDouble()
        val start = origin + lead * beat
        patternStart = start
        val ticks = meter + ceil(judge.length / beat).toInt()
        val lag = inputDelay

        rhythmTask = scope.launch {
            for (half in 0 until 2 * ticks) {
                sleepUntil(origin + half / 2.0 * beat)
                if (!isActive) return@launch
                if (half % 2 == 1) {
                    if (half > 2 * meter) rhythmBeat = half / 2.0 - lead
                    continue
                }
                val tick = half / 2
                val counting = tick < meter
                if (counting || !microphone || own) audio?.click(tick % meter == 0)
                count = tick % meter + 1
                countSerial += 1
                if (tick == meter - 1) {
                    if (microphone && !own) audio?.setListening(true)
                    showRhythmTarget()
                }
                if (!counting) {
                    rhythmBeat = (tick - meter).toDouble()
                    rhythmPhase = RhythmPhase.PLAYING
                    this@LessonRunner.judge?.close(Clock.now() - start - lag)
                    refreshRhythm()
                }
            }
            sleepUntil(start + judge.length + if (own) 0.0 else judge.tolerance + lag)
            if (!isActive) return@launch
            if (own) askVerdict() else finishRhythm()
        }
    }

    private fun askVerdict() {
        rhythmPhase = RhythmPhase.IDLE
        rhythmBeat = null
        count = null
        awaitingVerdict = true
        say("", Mood.NEUTRAL)
    }

    fun selfVerdict(good: Boolean) {
        val s = step as? Step.Rhythm ?: return
        if (!awaitingVerdict) return
        awaitingVerdict = false
        if (!good) {
            slips += 2
            say("Cap problema. Si vols, escolta l'exemple i torna-hi.", Mood.WRONG)
            return
        }
        round += 1
        if (round >= s.rounds) {
            completeStep()
            return
        }
        say(if (s.rounds - round == 1) "Bé. Una vegada més." else "Bé. Torna-hi.", Mood.GOOD)
        advancing = scope.launch {
            delay(1600)
            startRhythm()
        }
    }

    private val inputDelay: Double get() = (audio?.outputDelay ?: 0.0) + if (usesMicrophone) microphoneDelay else 0.0

    private fun heardInRhythm(midi: Int, moment: Double?) {
        if (rhythmPhase == RhythmPhase.IDLE) return
        val judge = judge ?: return
        val s = step as? Step.Rhythm ?: return
        val beatLength = beatLength(s.bpm)
        var time = (moment ?: Clock.now()) - patternStart - (audio?.outputDelay ?: 0.0)
        if (usesMicrophone && moment == null) time -= microphoneDelay
        if (time <= -1.5 * beatLength) return
        val before = judge.toneMarks.toList()
        judge.heard(midi, time)
        val changed = before.zip(judge.toneMarks).filter { (a, b) -> a != b }.map { it.second }
        if (RhythmJudge.Mark.WRONG in changed) flash(midi, false) else if (RhythmJudge.Mark.HIT in changed) flash(midi, true)
        refreshRhythm()
    }

    private fun releasedInRhythm(midi: Int, moment: Double?) {
        if (rhythmPhase == RhythmPhase.IDLE || usesMicrophone) return
        val judge = judge ?: return
        judge.released(midi, (moment ?: Clock.now()) - patternStart - (audio?.outputDelay ?: 0.0))
        refreshRhythm()
    }

    private fun refreshRhythm() {
        val judge = judge ?: return
        marks = judge.toneMarks
        showRhythmTarget()
    }

    private fun showRhythmTarget() {
        val s = step as? Step.Rhythm
        val index = judge?.nextToneIndex
        if (s == null || index == null) {
            rhythmTarget = null
            rhythmTargetAlso = emptyList()
            rhythmIndex = null
            return
        }
        rhythmTarget = s.tones[index].midi
        rhythmTargetAlso = s.tones[index].others.map { it.midi }
        rhythmIndex = index
    }

    private fun finishRhythm() {
        val s = step as? Step.Rhythm ?: return
        val judge = judge ?: return
        judge.close(Double.POSITIVE_INFINITY)
        marks = judge.toneMarks
        rhythmTarget = null
        rhythmTargetAlso = emptyList()
        rhythmIndex = null
        rhythmBeat = null
        rhythmPhase = RhythmPhase.IDLE
        count = null
        audio?.setListening(false)
        android.util.Log.i("Clau", "lliçó ${lesson.number}, pas ${stepIndex + 1}, velocitat ${speed.label}, sortida de so ${"%.3f".format(audio?.outputDelay ?: 0.0)} s\n  ${judge.report}")
        slips += if (judge.passed) marks.count { it == RhythmJudge.Mark.WRONG || it == RhythmJudge.Mark.MISSED } else 2
        if (!judge.passed) {
            say(judge.verdict, Mood.WRONG)
            return
        }
        round += 1
        if (round >= s.rounds) {
            completeStep()
            return
        }
        say(if (s.rounds - round == 1) "Bé. Una vegada més." else "Bé. Torna-hi.", Mood.GOOD)
        advancing = scope.launch {
            delay(1600)
            startRhythm()
        }
    }

    // Tocar.

    private fun heard(midi: Int, moment: Double? = null) {
        if (step is Step.Rhythm) {
            heardInRhythm(midi, moment)
            return
        }
        val s = step as? Step.Play ?: return
        if (stepComplete || finished) return
        val goal = s.goals[goalIndex]
        if (s.distinct && goal.accept.matches(midi) && midi in used) {
            slips += 1
            flash(midi, false)
            say("Aquest ja l'has tocat. Busca'n un altre.", Mood.WRONG)
            return
        }
        if (!goal.accept.matches(midi)) {
            slips += 1
            flash(midi, false)
            say(wrongMessage(midi, goal), Mood.WRONG)
            return
        }
        used.add(midi)
        flash(midi, true)
        goalIndex += 1
        say("", Mood.GOOD)
        if (goalIndex != s.goals.size) return
        round += 1
        if (round >= s.rounds) {
            completeStep()
        } else {
            goalIndex = 0
            used.clear()
            say(if (s.rounds - round == 1) "Bé. Una vegada més." else "Bé. Torna-hi.", Mood.GOOD)
        }
    }

    private fun wrongMessage(midi: Int, goal: Goal): String {
        val accept = goal.accept
        if (accept is Accept.Exact && Music.pitchClass(accept.midi) == Music.pitchClass(midi)) {
            return if (midi < accept.midi) "Aquest ${Music.name(midi)} és més greu. Busca'l més a la dreta."
            else "Aquest ${Music.name(midi)} és més agut. Busca'l més a l'esquerra."
        }
        if (lesson.number < 3) {
            return if (Music.isBlack(midi)) "Has tocat una negra, però no és aquesta." else "Has tocat una tecla blanca. Busca la negra."
        }
        if (Music.isBlack(midi)) return "Has tocat una tecla negra. Busca la blanca."
        return "Has tocat ${Music.name(midi)}. No és aquesta."
    }

    private fun completeStep() {
        stepComplete = true
        audio?.setListening(false)
        val earned = Stars.earned(slips, step is Step.Rhythm, speed == Speed.NORMAL)
        stars = earned
        onStars?.invoke(stepIndex, earned)
        say(listOf("", "Fet.", "Molt bé.", "Perfecte!")[earned], Mood.GOOD)
        advancing = scope.launch {
            delay(1300)
            advance()
        }
    }

    private fun say(text: String, mood: Mood) {
        message = text
        this.mood = mood
    }
}
