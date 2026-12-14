package cat.sergicastillo.clau

import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * Mira si un ritme s'ha tocat a temps. És la mateixa lògica que `RhythmJudge` de l'app de l'iPhone (Rhythm.swift),
 * traduïda: si canvia una, cal canviar l'altra. Els temps són segons des del primer cop del ritme.
 */
class RhythmJudge(tones: List<Tone>, private val beat: Double, slack: Double = 0.0, val exact: Boolean = false) {
    enum class Mark { PENDING, HIT, WRONG, MISSED }

    private class Note(val time: Double, val beats: Double, val written: Double, val midi: Int, val pitchClass: Int, val toneIndex: Int)
    private class Press(val midi: Int, val time: Double, val result: String)
    private class Pair(val heard: Int, val wanted: Int)
    private class Cut(val note: Int, val beats: Double, val number: Int)

    val tolerance: Double
    var countIn = 4
    val flats: Set<Int>
    val length: Double

    private val notes: List<Note>
    private val toneCount: Int
    private val hasChords: Boolean
    private val rests: List<ClosedFloatingPointRange<Double>>
    private val marks: Array<Mark>

    private var extras = 0
    private var early = 0
    private var late = 0
    private var strays = 0
    private var restStrays = 0
    private var firstWrong: Pair? = null
    private var firstWrongNote: Int? = null
    private var firstOctaveNote: Int? = null
    private val presses = mutableListOf<Press>()
    private var cutShort: Cut? = null
    private val offTime = mutableSetOf<Int>()
    private val earlyClaims = linkedSetOf<Int>()
    private var aheadRun = 0
    private var behindRun = 0
    private var lostAhead = false
    private var lostBehind = false
    private var lostAheadFrom: Int? = null
    private var lostBehindFrom: Int? = null
    private var aheadKeys = 0
    private var behindKeys = 0
    private var upKeys = 0
    private var downKeys = 0
    private var firstUp: Pair? = null
    private var firstDown: Pair? = null
    private var firstOctave: Pair? = null
    private val down = mutableMapOf<Int, Int>()
    private val letGo = mutableSetOf<Int>()

    init {
        flats = (tones.filter { it.flat && !it.rest }.map { Music.pitchClass(it.midi) } +
            tones.filter { it.flat }.flatMap { t -> t.others.map { Music.pitchClass(it.midi) } }).toSet()
        var time = 0.0
        val notes = mutableListOf<Note>()
        val rests = mutableListOf<ClosedFloatingPointRange<Double>>()
        for ((index, tone) in tones.withIndex()) {
            // Swift fa servir un interval obert per dalt; aquí es resta una mica per fer el mateix.
            if (tone.rest) rests.add(time..(time + tone.beats * beat - 1e-9))
            if (!tone.rest) {
                notes.add(Note(time, tone.beats, tone.written, tone.midi, Music.pitchClass(tone.midi), index))
                for (other in tone.others) notes.add(Note(time, tone.beats, other.written, other.midi, Music.pitchClass(other.midi), index))
            }
            time += tone.beats * beat
        }
        var gap = beat
        for (i in 0 until notes.size - 1) {
            val d = notes[i + 1].time - notes[i].time
            if (d > 0.001) gap = min(gap, d)
        }
        this.notes = notes
        length = time
        toneCount = tones.size
        hasChords = tones.any { !it.rest && it.chord.isNotEmpty() }
        this.rests = rests
        tolerance = max(0.12, min(0.30 * beat, 0.45 * gap)) + slack
        marks = Array(notes.size) { Mark.PENDING }
    }

    /** S'ha tocat una nota. Retorna si ha comptat per a alguna de les que s'esperaven. */
    fun heard(midi: Int, time: Double): Mark? {
        close(time)
        val pitchClass = Music.pitchClass(midi)
        val key = if (exact) midi else pitchClass

        // Una nota que s'havia tocat massa aviat i ara es toca al seu moment.
        earlyClaims.firstOrNull { abs(time - notes[it].time) <= tolerance && key(it) == key }?.let { index ->
            earlyClaims.remove(index)
            offTime.remove(index)
            marks[index] = Mark.HIT
            down[midi] = index
            early -= 1
            extras += 1
            presses.add(Press(midi, time, "nota ${index + 1}"))
            return Mark.HIT
        }

        // Una tecla equivocada ha ocupat el lloc d'una nota que comença alhora amb altres, i ara arriba la bona.
        val wrongIndex = notes.indices.firstOrNull { marks[it] == Mark.WRONG && key(it) == key && abs(time - notes[it].time) <= tolerance }
        if (wrongIndex != null && notes.indices.none { marks[it] == Mark.PENDING && key(it) == key && abs(time - notes[it].time) <= tolerance }) {
            val sibling = notes.indices.lastOrNull { marks[it] == Mark.PENDING && abs(notes[it].time - notes[wrongIndex].time) < 0.001 }
            if (sibling != null) {
                marks[wrongIndex] = Mark.HIT
                marks[sibling] = Mark.WRONG
                if (firstWrongNote == wrongIndex) firstWrong?.let { first ->
                    firstWrongNote = sibling
                    firstWrong = Pair(first.heard, notes[sibling].pitchClass)
                }
                if (firstOctaveNote == wrongIndex) firstOctave?.let { first ->
                    firstOctaveNote = null
                    firstOctave = null
                    if (firstWrong == null) { firstWrongNote = sibling; firstWrong = Pair(first.heard, notes[sibling].pitchClass) }
                }
                down[midi] = wrongIndex
                presses.add(Press(midi, time, "nota ${wrongIndex + 1}"))
                return Mark.HIT
            }
        }

        // La nota esperada més propera que encara no s'ha tocat.
        var nearest: Int? = null
        var distance = Double.POSITIVE_INFINITY
        for (index in notes.indices) {
            if (!isOpen(index)) continue
            val gap = abs(time - notes[index].time)
            val twin = nearest?.let { abs(gap - distance) < 0.0001 && key(index) == key && key(it) != key } ?: false
            if (gap < distance - 0.0001 || twin) {
                nearest = index
                distance = gap
            }
        }

        val index = nearest ?: run {
            extras += 1
            stray(time)
            presses.add(Press(midi, time, "de més"))
            return null
        }

        if (marks[index] == Mark.PENDING && distance <= tolerance) {
            if (key == key(index)) {
                marks[index] = Mark.HIT
                down[midi] = index
                aheadRun = 0
                behindRun = 0
                presses.add(Press(midi, time, "nota ${index + 1}"))
                return Mark.HIT
            }
            neighbour(index, key, time, behindOnly = true)?.let {
                playedOffTime(it, midi, time)
                return null
            }
            marks[index] = Mark.WRONG
            if (pitchClass == notes[index].pitchClass) {
                if (firstOctave == null) { firstOctave = Pair(midi, notes[index].midi); firstOctaveNote = index }
            } else if (firstWrong == null) {
                firstWrongNote = index
                firstWrong = Pair(midi, notes[index].pitchClass)
            }
            val next = index + 1 < notes.size && key(index + 1) == key
            val previous = index > 0 && key(index - 1) == key
            aheadRun = if (next) aheadRun + 1 else 0
            behindRun = if (previous) behindRun + 1 else 0
            if (next) aheadKeys += 1
            if (previous) behindKeys += 1
            if (pitchClass == whiteKey(notes[index].pitchClass, 1)) {
                upKeys += 1
                if (firstUp == null) firstUp = Pair(pitchClass, notes[index].pitchClass)
            }
            if (pitchClass == whiteKey(notes[index].pitchClass, -1)) {
                downKeys += 1
                if (firstDown == null) firstDown = Pair(pitchClass, notes[index].pitchClass)
            }
            if (aheadRun >= 3 && !lostAhead) { lostAhead = true; lostAheadFrom = index - 2 }
            if (behindRun >= 3 && !lostBehind) { lostBehind = true; lostBehindFrom = index - 2 }
            presses.add(Press(midi, time, "nota ${index + 1}, tecla equivocada"))
            return Mark.WRONG
        }

        if (distance < beat && key == key(index)) {
            playedOffTime(index, midi, time)
            return null
        }
        neighbour(index, key, time)?.let {
            playedOffTime(it, midi, time)
            return null
        }

        presses.add(Press(midi, time, "fora de temps, a prop de la nota ${index + 1}"))
        if (cutShort == null && time < notes[index].time) {
            val before = previous(index)
            if (before != null && notes[before].beats >= 2 && (marks[before] == Mark.HIT || before in offTime)) {
                cutShort = Cut(index, notes[before].beats, ordinal(before))
            }
        }
        extras += 1
        if (distance < 0.5 * beat) {
            if (time < notes[index].time) early += 1 else late += 1
        } else {
            stray(time)
        }
        return null
    }

    private fun key(index: Int): Int = if (exact) notes[index].midi else notes[index].pitchClass

    /** S'ha deixat anar una tecla. Una nota de dos cops o més s'ha d'aguantar gairebé fins al final. */
    fun released(midi: Int, time: Double) {
        val index = down.remove(midi) ?: return
        if (marks[index] != Mark.HIT) return
        val note = notes[index]
        if (!(note.written >= 2 && time < note.time + (note.written - 0.5) * beat)) return
        letGo.add(index)
        presses.add(Press(midi, time, "nota ${index + 1} deixada anar a ${String.format(Locale.ROOT, "%.1f", (time - note.time) / beat)} de ${note.written.toInt()} cops"))
    }

    private fun stray(time: Double) {
        strays += 1
        if (rests.any { time in it }) restStrays += 1
    }

    private fun shortened(cut: Int, lost: Int): Boolean = cut <= lost && (cut until max(cut, lost)).none { marks[it] == Mark.HIT }

    private fun whiteKey(pitchClass: Int, step: Int): Int? {
        val white = listOf(0, 2, 4, 5, 7, 9, 11)
        val position = white.indexOf(pitchClass)
        if (position < 0) return null
        return white[(position + step + white.size) % white.size]
    }

    private fun isOpen(index: Int): Boolean = marks[index] == Mark.PENDING || (marks[index] == Mark.MISSED && index !in offTime)

    private fun neighbour(index: Int, key: Int, time: Double, behindOnly: Boolean = false): Int? {
        val candidates = if (behindOnly) listOf(index - 1, index - 2) else listOf(index - 1, index + 1, index - 2, index + 2)
        return candidates.firstOrNull { other ->
            other in notes.indices && isOpen(other) && key(other) == key &&
                abs(time - notes[other].time) <= min(abs(notes[other].time - notes[index].time), 2 * beat) + tolerance
        }
    }

    private fun playedOffTime(index: Int, midi: Int, time: Double) {
        marks[index] = Mark.MISSED
        offTime.add(index)
        val ahead = time < notes[index].time
        if (ahead) { early += 1; earlyClaims.add(index) } else late += 1
        presses.add(Press(midi, time, "nota ${index + 1}, ${if (ahead) "abans" else "després"} d'hora"))
        if (cutShort == null && ahead) {
            val before = previous(index)
            if (before != null && notes[before].beats >= 2 && (marks[before] == Mark.HIT || before in offTime)) {
                cutShort = Cut(index, notes[before].beats, ordinal(before))
            }
        }
    }

    private fun previous(index: Int): Int? = notes.indices.lastOrNull { it < index && notes[it].time < notes[index].time - 0.001 }

    private fun ordinal(index: Int): Int = notes.filter { it.time <= notes[index].time + 0.001 }.map { it.toneIndex }.toSet().size

    /** Dona per perdudes les notes que ja haurien d'haver sonat. */
    fun close(time: Double) {
        for (index in notes.indices) {
            if (marks[index] == Mark.PENDING && notes[index].time + tolerance < time) marks[index] = Mark.MISSED
        }
    }

    /** Una marca per cada element de `tones`; els silencis queden sempre pendents. */
    val toneMarks: List<Mark>
        get() {
            val result = MutableList(toneCount) { Mark.PENDING }
            val seen = mutableSetOf<Int>()
            for ((index, note) in notes.withIndex()) {
                val mark = if (index in letGo) Mark.WRONG else marks[index]
                if (seen.add(note.toneIndex)) {
                    result[note.toneIndex] = mark
                } else if (mark != Mark.HIT && (result[note.toneIndex] == Mark.HIT || mark == Mark.WRONG ||
                        (mark == Mark.MISSED && result[note.toneIndex] == Mark.PENDING))) {
                    result[note.toneIndex] = mark
                }
            }
            return result
        }

    /** Posició, dins de `tones`, de la propera nota que cal tocar. */
    val nextToneIndex: Int?
        get() {
            val index = marks.indexOfFirst { it == Mark.PENDING }
            return if (index < 0) null else notes[index].toneIndex
        }

    private val missed: Int get() = marks.count { it == Mark.MISSED }
    private val wrong: Int get() = marks.count { it == Mark.WRONG }
    private val lifted: Int get() = if (hasChords) letGo.map { notes[it].toneIndex }.toSet().size else letGo.size

    val errors: Int get() = missed + wrong + extras + lifted

    /** En un ritme curt han de sortir totes; en un de llarg es perdona una nota de cada vuit. */
    val passed: Boolean get() = errors <= (if (hasChords) notes.map { it.toneIndex }.toSet().size else notes.size) / 8

    private val wholeShift: Double?
        get() {
            if (presses.size != notes.size || notes.size <= 1) return null
            val shifts = presses.zip(notes).map { it.first.time - it.second.time }
            val mean = shifts.sum() / shifts.size
            if (!(abs(mean) > 0.5 * beat && shifts.all { abs(it - mean) <= tolerance })) return null
            return mean / beat
        }

    val ownTempo: Double?
        get() {
            val count = min(presses.size, notes.size)
            if (count < 5 || abs(presses.size - notes.size) > 1) return null
            val ratios = mutableListOf<Double>()
            for (i in 1 until count) {
                val wanted = notes[i].time - notes[i - 1].time
                val played = presses[i].time - presses[i - 1].time
                if (wanted > 0) ratios.add(played / wanted)
            }
            if (ratios.size < 4) return null
            val median = ratios.sorted()[ratios.size / 2]
            if (abs(median - 1) <= 0.08) return null
            val sameSide = ratios.count { if (median > 1) it > 1.04 else it < 0.96 }
            if (sameSide < 0.7 * ratios.size) return null
            return median
        }

    private fun named(pitchClass: Int): String = (if (pitchClass in flats) Music.flatNames else Music.names)[pitchClass]

    private val countInWord: String get() = if (countIn == 3) "tres" else "quatre"

    val report: String
        get() {
            val wanted = notes.withIndex().joinToString(" ") { (i, n) -> "${i + 1}:${named(n.pitchClass)}@${String.format(Locale.ROOT, "%.2f", n.time)}" }
            val played = presses.joinToString("; ") { "${named(Music.pitchClass(it.midi))}@${String.format(Locale.ROOT, "%.2f", it.time)} (${it.result})" }
            return "cop=${String.format(Locale.ROOT, "%.3f", beat)} marge=${String.format(Locale.ROOT, "%.3f", tolerance)}\n  esperat: $wanted\n  tocat: ${played.ifEmpty { "res" }}\n  ${if (passed) "BÉ" else "MAL: $verdict"}"
        }

    /** Què ha fallat, dit en una frase. */
    val verdict: String
        get() {
            if (missed == notes.size && extras == 0 && wrong == 0 && offTime.isEmpty()) {
                return "No he sentit cap nota. Entra just després dels $countInWord cops."
            }
            wholeShift?.let { shift ->
                return if (shift < 0) "El ritme és bo, però has entrat abans d'hora. Espera que acabin els $countInWord cops."
                else "El ritme és bo, però has entrat tard. La primera nota va just després dels $countInWord cops."
            }
            ownTempo?.let { ratio ->
                return if (ratio < 1) "Vas més de pressa que el pols. Segueix el pols: cada nota just quan toca el cop."
                else "Vas més a poc a poc que el pols. Segueix el pols: cada nota just quan toca el cop."
            }
            val handKeys = max(upKeys, downKeys)
            val melody = notes.map { it.pitchClass }.toSet().size >= 3
            val first = if (upKeys > downKeys) firstUp else firstDown
            if (melody && handKeys >= 3 && 2 * handKeys > notes.size && handKeys > aheadKeys && handKeys > behindKeys && first != null) {
                return "Toques les notes una tecla més ${if (upKeys > downKeys) "amunt" else "avall"}: on anava ${named(first.wanted)}, has tocat ${named(first.heard)}."
            }
            val cutFirst = cutShort?.let { cut -> lostAheadFrom?.let { shortened(cut.note, it) } ?: false } ?: false
            if (lostAhead && !cutFirst) return "Vas una nota per davant de la partitura. Toca la nota que s'encén, just amb el cop."
            val cutBeforeBehind = cutShort?.let { cut -> lostBehindFrom?.let { shortened(cut.note, it) } ?: false } ?: false
            if (lostBehind && !cutBeforeBehind) return "Vas una nota endarrerit. Toca la nota que s'encén, just amb el cop."
            cutShort?.let {
                val beats = it.beats.toInt()
                return "La nota ${it.number} dura $beats cops. Aguanta-la fins que hagin passat tots $beats i llavors toca la següent."
            }
            letGo.minOrNull()?.let {
                val beats = notes[it].written.toInt()
                return "La nota ${ordinal(it)} dura $beats cops. Mantén la tecla apretada fins que hagin passat tots $beats."
            }
            firstOctave?.let {
                val name = named(Music.pitchClass(it.wanted))
                return "Aquí anava un $name més ${if (it.wanted < it.heard) "avall" else "amunt"}. Mira quina tecla s'encén."
            }
            firstWrong?.let { return "Has tocat ${named(Music.pitchClass(it.heard))} on anava ${named(it.wanted)}." }
            if (early > 0 && early >= late) return "Vas avançat. Espera el cop abans de tocar."
            if (late > 0) return "Vas tard. Toca just quan sona el cop."
            if (restStrays > 0) return "Has tocat durant un silenci. Allà no es toca."
            if (missed > 0) return "T'has deixat alguna nota."
            return "Hi ha hagut notes de més."
        }
}
