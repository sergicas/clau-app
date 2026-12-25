package cat.sergicastillo.clau

import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.roundToInt

/** Notes com a números MIDI: el do del mig és el 60. */
object Music {
    val names = listOf("do", "do♯", "re", "re♯", "mi", "fa", "fa♯", "sol", "sol♯", "la", "la♯", "si")
    /** Les tecles negres escrites amb bemoll: la tecla de l'esquerra de la blanca següent. */
    val flatNames = listOf("do", "re♭", "re", "mi♭", "mi", "fa", "sol♭", "sol", "la♭", "la", "si♭", "si")

    fun pitchClass(midi: Int): Int = ((midi % 12) + 12) % 12
    fun name(midi: Int): String = names[pitchClass(midi)]
    fun name(midi: Int, flat: Boolean): String = (if (flat) flatNames else names)[pitchClass(midi)]
    fun isBlack(midi: Int): Boolean = pitchClass(midi) in setOf(1, 3, 6, 8, 10)
    fun frequency(midi: Int): Double = 440.0 * 2.0.pow((midi - 69) / 12.0)
    fun midiFromFrequency(frequency: Double): Int = (69 + 12 * ln(frequency / 440.0) / ln(2.0)).roundToInt()
}

/** Amb què toca l'alumne. */
enum class Instrument { SCREEN, REAL }

/** Una nota d'un exemple: quina i quants temps dura. Igual que `Tone` de l'app de l'iPhone. */
data class Tone(
    val midi: Int,
    val beats: Double = 1.0,
    val rest: Boolean = false,
    val hold: Double? = null,
    val also: Int? = null,
    val alsoHold: Double? = null,
    val chord: List<Int> = emptyList(),
    val flat: Boolean = false,
) {
    /** El que dura escrita i el que sona. */
    val written: Double get() = hold ?: beats
    val alsoWritten: Double get() = alsoHold ?: written

    /** Les notes que comencen alhora amb la primera, i quant dura cada una. */
    val others: List<Other>
        get() = (if (also != null) listOf(Other(also, alsoWritten)) else emptyList()) +
            chord.map { Other(it, if (also == null) written else alsoWritten) }

    val name: String get() = Music.name(midi, flat)

    data class Other(val midi: Int, val written: Double)
}

sealed class Accept {
    object Any : Accept()
    data class Named(val pitchClass: Int) : Accept()
    data class Exact(val midi: Int) : Accept()

    fun matches(midi: Int): Boolean = when (this) {
        is Any -> true
        is Named -> Music.pitchClass(midi) == pitchClass
        is Exact -> midi == this.midi
    }
}

data class Goal(val accept: Accept, val label: String, val key: Int?)

data class Score(
    val tones: List<Tone>,
    val clef: Boolean = true,
    val names: Boolean = false,
    val counts: Boolean = false,
    val numbered: Boolean = false,
    val bars: Boolean = false,
    val bass: Boolean = false,
    val ends: Boolean = true,
    val repeats: Boolean = false,
    val grand: Boolean = false,
    val meter: Int = 4,
    val rowBeats: Int? = null,
)

data class Keyboard(
    val low: Int = 60,
    val high: Int = 71,
    val marked: List<Int> = emptyList(),
    val names: Map<Int, String> = emptyMap(),
    val fingers: Map<Int, Int> = emptyMap(),
    val flats: Set<Int> = emptySet(),
    val score: Score? = null,
) {
    companion object {
        val oneOctave = Keyboard()
    }
}

/** Les estrelles d'un pas acabat, com a l'iPhone (`Stars`). Tocar: 3 sense cap error, 2 amb un o dos, 1 amb més.
 *  A temps: 3 sense cap error a velocitat normal, 2 amb un o dos (o net però més lent), 1 amb més. */
object Stars {
    fun earned(slips: Int, rhythm: Boolean, normalSpeed: Boolean): Int =
        if (slips == 0) (if (rhythm && !normalSpeed) 2 else 3) else if (slips <= 2) 2 else 1
}

/** Un pas on es toca i l'app ho comprova: dona estrelles. */
val Step.scored: Boolean get() = this is Step.Play || this is Step.Rhythm

sealed class Step {
    abstract val text: String

    /** Mira: una idea i un dibuix (un símbol, un teclat o una partitura). */
    data class Look(override val text: String, val symbol: String?, val keyboard: Keyboard?, val staff: Score?) : Step()
    /** Escolta: l'app toca. Amb `pulse`, sonen els cops abans i el pols segueix durant l'exemple. */
    data class Listen(override val text: String, val tones: List<Tone>, val bpm: Double, val keyboard: Keyboard, val pulse: Boolean) : Step()
    /** Toca: l'alumne toca i l'app escolta. `distinct`: no val repetir la mateixa tecla. */
    data class Play(override val text: String, val goals: List<Goal>, val rounds: Int, val keyboard: Keyboard, val distinct: Boolean) : Step()
    /** Toca a temps: l'app marca el pols i mira que cada nota caigui al seu cop. */
    data class Rhythm(override val text: String, val tones: List<Tone>, val bpm: Double, val rounds: Int, val keyboard: Keyboard) : Step()
}

data class Lesson(
    val id: String,
    val number: Int,
    val title: String,
    val summary: String,
    val minutes: Int,
    /** Quant costa, comparada amb el que ja se sap en arribar-hi: 1 poc, 2 una mica, 3 força. */
    val effort: Int,
    /** Què se sabrà fer en acabar-la: a la llista del curs, a l'inici de la lliçó i, de la següent, al final. */
    val goal: String,
    val steps: List<Step>,
    val isPiece: Boolean,
    val screenSteps: List<Step>?,
) {
    fun steps(instrument: Instrument): List<Step> = if (instrument == Instrument.SCREEN) screenSteps ?: steps else steps
}

/** Per a la llista del curs. */
/** Per al final de la lliçó d'abans, després d'«Esforç:». */
fun effortWord(effort: Int) = listOf("petit", "mitjà", "gran")[effort - 1]

data class Stage(val id: Int, val title: String, val summary: String, val lessons: List<Lesson>)

data class Level(val number: Int, val title: String, val summary: String, val first: Int, val last: Int) {
    fun contains(stage: Int) = stage in first..last
}

/** El curs sencer. Surt de l'app de l'iPhone (`Course.swift`) amb `proves/exporta.sh`: les dues apps tenen les mateixes lliçons. */
class Course(val stages: List<Stage>, val levels: List<Level>) {
    val allLessons: List<Lesson> = stages.flatMap { it.lessons }

    /** El nivell (1 a 5) on és una lliçó: dona el color de la lliçó. */
    fun levelOf(lesson: Lesson): Int {
        val stage = stages.firstOrNull { s -> s.lessons.any { it.id == lesson.id } }?.id ?: 1
        return levels.firstOrNull { it.contains(stage) }?.number ?: 1
    }

    fun lessonAfter(lesson: Lesson): Lesson? {
        val index = allLessons.indexOfFirst { it.id == lesson.id }
        return if (index >= 0 && index + 1 < allLessons.size) allLessons[index + 1] else null
    }

    companion object {
        fun parse(json: String): Course {
            val root = JSONObject(json)
            val stages = root.getJSONArray("stages").objects().map { stage ->
                Stage(
                    stage.getInt("id"), stage.getString("title"), stage.getString("summary"),
                    stage.getJSONArray("lessons").objects().map(::lesson),
                )
            }
            val levels = root.getJSONArray("levels").objects().map {
                Level(it.getInt("number"), it.getString("title"), it.getString("summary"), it.getInt("first"), it.getInt("last"))
            }
            return Course(stages, levels)
        }

        private fun JSONArray.objects(): List<JSONObject> = (0 until length()).map { getJSONObject(it) }
        private fun JSONArray.ints(): List<Int> = (0 until length()).map { getInt(it) }

        private fun lesson(o: JSONObject) = Lesson(
            id = o.getString("id"), number = o.getInt("number"), title = o.getString("title"), summary = o.getString("summary"),
            minutes = o.getInt("minutes"), effort = o.optInt("effort", 2).coerceIn(1, 3),
            goal = o.optString("goal").ifBlank { o.getString("summary") }, steps = o.getJSONArray("steps").objects().map(::step), isPiece = o.optBoolean("isPiece"),
            screenSteps = o.optJSONArray("screenSteps")?.objects()?.map(::step),
        )

        private fun tone(o: JSONObject) = Tone(
            midi = o.getInt("m"), beats = o.getDouble("b"), rest = o.optBoolean("r"),
            hold = if (o.has("h")) o.getDouble("h") else null,
            also = if (o.has("a")) o.getInt("a") else null,
            alsoHold = if (o.has("ah")) o.getDouble("ah") else null,
            chord = o.optJSONArray("c")?.ints() ?: emptyList(),
            flat = o.optBoolean("f"),
        )

        private fun tones(a: JSONArray) = a.objects().map(::tone)

        private fun score(o: JSONObject) = Score(
            tones = tones(o.getJSONArray("tones")), clef = o.getBoolean("clef"), names = o.getBoolean("names"),
            counts = o.getBoolean("counts"), numbered = o.getBoolean("numbered"), bars = o.getBoolean("bars"), bass = o.getBoolean("bass"),
            ends = o.getBoolean("ends"), repeats = o.getBoolean("repeats"), grand = o.getBoolean("grand"), meter = o.getInt("meter"),
            rowBeats = if (o.has("rowBeats")) o.getInt("rowBeats") else null,
        )

        private fun keyboard(o: JSONObject): Keyboard {
            val names = o.optJSONObject("names")?.let { n -> n.keys().asSequence().associate { it.toInt() to n.getString(it) } } ?: emptyMap()
            val fingers = o.optJSONObject("fingers")?.let { n -> n.keys().asSequence().associate { it.toInt() to n.getInt(it) } } ?: emptyMap()
            return Keyboard(
                low = o.getInt("low"), high = o.getInt("high"), marked = o.optJSONArray("marked")?.ints() ?: emptyList(),
                names = names, fingers = fingers, flats = o.optJSONArray("flats")?.ints()?.toSet() ?: emptySet(),
                score = o.optJSONObject("score")?.let(::score),
            )
        }

        private fun accept(o: JSONObject): Accept = when (o.getString("kind")) {
            "named" -> Accept.Named(o.getInt("value"))
            "exact" -> Accept.Exact(o.getInt("value"))
            else -> Accept.Any
        }

        private fun step(o: JSONObject): Step = when (o.getString("type")) {
            "look" -> Step.Look(
                o.getString("text"), o.optString("symbol").ifEmpty { null },
                o.optJSONObject("keyboard")?.let(::keyboard), o.optJSONObject("staff")?.let(::score),
            )
            "listen" -> Step.Listen(o.getString("text"), tones(o.getJSONArray("tones")), o.getDouble("bpm"), keyboard(o.getJSONObject("keyboard")), o.getBoolean("pulse"))
            "play" -> Step.Play(
                o.getString("text"),
                o.getJSONArray("goals").objects().map { Goal(accept(it.getJSONObject("accept")), it.getString("label"), if (it.has("key")) it.getInt("key") else null) },
                o.getInt("rounds"), keyboard(o.getJSONObject("keyboard")), o.getBoolean("distinct"),
            )
            else -> Step.Rhythm(o.getString("text"), tones(o.getJSONArray("tones")), o.getDouble("bpm"), o.getInt("rounds"), keyboard(o.getJSONObject("keyboard")))
        }
    }
}
