package cat.sergicastillo.clau

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotateRad
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/**
 * Un pentagrama (o dos, per a les dues mans) amb clau i notes, dibuixat a mà. És StaffView.swift traduït:
 * si canvia el dibuix d'una app, cal canviar el de l'altra.
 */
/** `narrow`: el pentagrama de dues mans té poc ample (el Fold tancat i dret): cada rengle porta la meitat de temps. */
class StaffLayout(val score: Score, val wide: Boolean, val narrow: Boolean = false) {
    class Placed(val index: Int, val tone: Tone, val start: Double, val size: Double)
    class System(val notes: MutableList<Placed> = mutableListOf(), var total: Double = 0.0, var isFirst: Boolean = false, var isLast: Boolean = false)

    val meter: Double get() = score.meter.toDouble()

    val capacity: Double
        get() {
            val rowBeats = score.rowBeats
            val single = if (score.meter == 3) 6.0 else 8.0
            if (narrow && score.grand && score.bars) return min(rowBeats?.toDouble() ?: single, single)
            if (rowBeats != null && !wide) return rowBeats.toDouble()
            val whole = score.tones.sumOf { it.beats }
            if (score.grand && score.bars && whole <= single + 0.001) return max(meter, ceil(whole / meter) * meter)
            return if (score.grand) 2 * single else single
        }

    fun size(tone: Tone): Double = if (score.bars || score.counts) tone.beats else 1.0

    val rowLimit: Double
        get() {
            if (score.bars) return capacity
            val whole = score.tones.sumOf { size(it) }
            val rows = max(1.0, ceil(whole / capacity))
            return ceil(whole / rows)
        }

    val systems: List<System> by lazy {
        val result = mutableListOf<System>()
        var system = System(isFirst = true)
        val limit = rowLimit
        for ((index, tone) in score.tones.withIndex()) {
            val size = size(tone)
            if (system.total + size > limit + 0.001 && system.notes.isNotEmpty()) {
                result.add(system)
                system = System()
            }
            system.notes.add(Placed(index, tone, system.total, size))
            system.total += size
        }
        system.isLast = true
        result.add(system)
        result
    }

    val rowCount: Int get() = systems.size
    fun row(of: Int): Int = systems.indexOfFirst { s -> s.notes.any { it.index == of } }.coerceAtLeast(0)

    /** Alçada d'un rengle, en unitats de `spacing`. */
    val systemHeight: Float get() = 2f + 4f + (if (score.grand) 4.2f + 4f else 0f) + (if (score.names || score.counts) 3.9f else 2.8f)
}

@Composable
fun StaffView(
    score: Score,
    modifier: Modifier = Modifier,
    current: Int? = null,
    done: Int = 0,
    marks: List<RhythmJudge.Mark> = emptyList(),
    beat: Double? = null,
    spacing: Float = 9.5f,
    wide: Boolean = false,
    narrow: Boolean = false,
    rowModifier: (Int) -> Modifier = { Modifier },
) {
    val layout = StaffLayout(score, wide, narrow)
    val measurer = rememberTextMeasurer()
    val notes = score.tones.joinToString(", ") { if (it.rest) "silenci" else it.name }
    val name = if (score.grand) "Pentagrama de les dues mans" else if (score.bass) "Pentagrama en clau de fa" else "Pentagrama"
    Column(modifier.semantics { contentDescription = if (notes.isEmpty()) name else "$name: $notes" }, verticalArrangement = Arrangement.spacedBy(2.dp)) {
        for ((row, system) in layout.systems.withIndex()) {
            Canvas(rowModifier(row).fillMaxWidth().height((layout.systemHeight * spacing).dp)) {
                StaffPainter(layout, current, done, marks, beat, spacing.dp.toPx(), measurer, this).draw(system, size.width)
            }
        }
    }
}

private class StaffPainter(
    val layout: StaffLayout,
    val current: Int?,
    val done: Int,
    val marks: List<RhythmJudge.Mark>,
    val beat: Double?,
    val s: Float,
    val measurer: TextMeasurer,
    val scope: DrawScope,
) {
    val score = layout.score
    val meter = layout.meter

    class Staff(val bass: Boolean, val bottom: Float)
    class Beamed(val note: StaffLayout.Placed, val tone: Tone)
    data class BeamKey(val index: Int, val midi: Int)
    class BeamTip(val down: Boolean, val tip: Float)
    class BeamLine(val from: Float, val to: Float, val y: Float, val down: Boolean, val color: Color)

    val topPad = 2.0f * s
    val bottomPad = (if (score.names || score.counts) 3.9f else 2.8f) * s
    val gap = 4.2f * s
    val bottomLine = topPad + 4 * s + (if (score.grand) gap + 4 * s else 0f)

    val staves: List<Staff> =
        if (score.grand) listOf(Staff(false, topPad + 4 * s), Staff(true, bottomLine)) else listOf(Staff(score.bass, bottomLine))

    fun staff(tone: Tone): Staff {
        if (!score.grand || tone.rest) return staves[0]
        return if (tone.midi >= 60) staves[0] else staves[1]
    }

    fun others(tone: Tone): List<Tone> =
        tone.others.map { Tone(midi = it.midi, beats = tone.beats, hold = if (it.written == tone.beats) null else it.written, flat = tone.flat) }

    fun stemDown(tone: Tone, staff: Staff, all: List<Tone>): Boolean {
        val steps = all.filter { this.staff(it).bass == staff.bass }.map { step(it.midi, it.flat, staff.bass) }
        if (steps.size <= 1) return step(tone.midi, tone.flat, staff.bass) >= 4
        return steps.max() - 4 >= 4 - steps.min()
    }

    fun color(index: Int): Color {
        if (index < marks.size) {
            when (marks[index]) {
                RhythmJudge.Mark.HIT -> return Theme.sage
                RhythmJudge.Mark.WRONG, RhythmJudge.Mark.MISSED -> return Theme.terra
                RhythmJudge.Mark.PENDING -> {}
            }
        }
        if (index == current) return Theme.brass
        if (index < done) return Theme.sage
        return Theme.ink
    }

    fun step(midi: Int, flat: Boolean = false, bass: Boolean): Int {
        val letters = intArrayOf(0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6)
        val octave = midi / 12 - 1
        val letter = letters[Music.pitchClass(midi)] + if (flat && Music.isBlack(midi)) 1 else 0
        return if (bass) (octave - 2) * 7 + letter - 4 else (octave - 4) * 7 + letter - 2
    }

    fun accidentals(system: StaffLayout.System): Map<Int, Map<Int, String>> {
        val result = mutableMapOf<Int, MutableMap<Int, String>>()
        var state = mutableMapOf<String, Int>()
        var bar = -1
        fun sign(tone: Tone): String? {
            val bass = staff(tone).bass
            val key = "$bass-${step(tone.midi, tone.flat, bass)}"
            val alteration = if (Music.isBlack(tone.midi)) (if (tone.flat) -1 else 1) else 0
            val before = if (score.bars) state[key] ?: 0 else 0
            state[key] = alteration
            if (alteration == before) return null
            return if (alteration == 1) "♯" else if (alteration == -1) "♭" else "♮"
        }
        for (note in system.notes) {
            if (note.tone.rest) continue
            val thisBar = floor((note.start + 0.001) / meter).toInt()
            if (thisBar != bar) { state = mutableMapOf(); bar = thisBar }
            for (tone in listOf(note.tone) + others(note.tone)) {
                sign(tone)?.let { result.getOrPut(note.index) { mutableMapOf() }[tone.midi] = it }
            }
        }
        return result
    }

    fun y(step: Int, staff: Staff): Float = staff.bottom - step * s / 2

    private fun line(from: Offset, to: Offset, color: Color, width: Float, cap: StrokeCap = StrokeCap.Butt) =
        scope.drawLine(color, from, to, width, cap)

    private fun text(text: String, center: Offset, sizePx: Float, color: Color, weight: FontWeight = FontWeight.Normal, family: FontFamily? = null) {
        val style = TextStyle(color = color, fontSize = with(scope) { sizePx.toSp() }, fontWeight = weight, fontFamily = family)
        val result = measurer.measure(text, style)
        scope.drawText(result, topLeft = Offset(center.x - result.size.width / 2f, center.y - result.size.height / 2f))
    }

    /**
     * ♭ ♯ ♮ amb la lletra Noto Music, com les claus: l'em fa 4 espais. La línia de base va mig espai (una mica menys
     * per al bemoll, que té la panxa a baix) sota l'altura de la nota, perquè el signe quedi centrat a la nota.
     */
    private fun accidental(sign: String, centerX: Float, centerY: Float, color: Color) {
        val style = TextStyle(color = color, fontSize = with(scope) { (4 * s).toSp() }, fontFamily = Theme.music)
        val result = measurer.measure(sign, style)
        val baseline = centerY + (if (sign == "♭") 0.4f else 0.52f) * s
        scope.drawText(result, topLeft = Offset(centerX - result.size.width / 2f + 0.1f * s, baseline - result.firstBaseline))
    }

    fun draw(system: StaffLayout.System, width: Float) {
        val lineColor = Theme.soft
        var left = if (score.numbered) 2.2f * s else 0.4f * s
        val lineStart = left
        val clefX = left + 0.3f * s
        left += if (score.clef) 3.8f * s else 0.8f * s
        val meterX = left + 0.6f * s
        if (score.bars && system.isFirst) left += 2.0f * s

        val right = width - 1.0f * s
        val room = max(right - left, 1f)
        val total = if (score.bars) layout.capacity else max(layout.rowLimit, 5.0)

        val perNote = if (score.bars) 0.8f * s else 0f
        val weights = mutableMapOf<Int, Double>()
        var weightSum = 0.0
        for (note in system.notes) {
            val weight = if (score.bars) 2 * min(max(note.size, 0.5), 1.0) else 1.0
            weights[note.index] = weight
            weightSum += weight
        }
        val quarterWeight = if (score.bars) 2.0 else 1.0
        val barPad = if (score.bars) 0.9f * s else 0f
        val quarters = max(0.0, total - system.total)
        val bars = if (score.bars) max(0, ceil(total / meter).toInt() - 1) else 0
        val signs = accidentals(system)
        val signPad = 1.3f * s
        val signed = signs.keys
        val signedCount = system.notes.count { it.index in signed }

        val beams = mutableListOf<List<Beamed>>()
        if (score.bars) {
            for (bass in staves.map { it.bass }.toSet()) {
                var pending = mutableListOf<Beamed>()
                for (note in system.notes) {
                    val mine = mutableListOf<Tone>()
                    if (!note.tone.rest) for (tone in listOf(note.tone) + others(note.tone)) if (staff(tone).bass == bass) mine.add(tone)
                    var entry: Beamed? = null
                    if (mine.size == 1 && abs(mine[0].written - 0.5) < 0.001 && abs(note.tone.beats - 0.5) < 0.001) entry = Beamed(note, mine[0])
                    val last = pending.lastOrNull()
                    if (entry != null && last != null && floor(last.note.start + 0.001) == floor(note.start + 0.001) &&
                        abs(last.note.start + 0.5 - note.start) < 0.001) {
                        pending.add(entry)
                        continue
                    }
                    if (pending.size > 1) beams.add(pending)
                    pending = if (entry != null) mutableListOf(entry) else mutableListOf()
                }
                if (pending.size > 1) beams.add(pending)
            }
        }
        val beamed = mutableSetOf<BeamKey>()
        for (group in beams) for (entry in group) beamed.add(BeamKey(entry.note.index, entry.tone.midi))
        fun flagged(note: StaffLayout.Placed): Boolean {
            if (note.tone.rest) return false
            if (note.tone.written < 1 && BeamKey(note.index, note.tone.midi) !in beamed) return true
            for (other in note.tone.others) if (other.written < 1 && BeamKey(note.index, other.midi) !in beamed) return true
            return false
        }
        fun dotted(note: StaffLayout.Placed): Boolean {
            if (note.tone.rest) return note.tone.beats in listOf(0.75, 1.5, 3.0)
            return (listOf(note.tone.written) + note.tone.others.map { it.written }).any { it == 1.5 || it == 3.0 }
        }
        fun endsBar(note: StaffLayout.Placed): Boolean {
            if (!score.bars) return false
            val end = (note.start + note.size) / meter
            return abs(end - floor(end + 0.5)) < 0.001
        }
        val tailPads = mutableMapOf<Int, Float>()
        for (note in system.notes) {
            var pad = 0f
            if (flagged(note)) pad += (if (endsBar(note)) 1.4f else 0.8f) * s
            if (dotted(note)) pad += (if (endsBar(note)) 0.5f else 0.6f) * s
            if (endsBar(note) && beamed.any { it.index == note.index }) pad += 0.5f * s
            tailPads[note.index] = pad
        }
        fun tailPad(note: StaffLayout.Placed) = tailPads[note.index] ?: 0f
        val tails = tailPads.values.sum()
        var beatWidth = max(room - (weightSum + quarters * quarterWeight).toFloat() * perNote - bars * barPad - signedCount * signPad - tails, room * 0.3f) / total.toFloat()

        fun xAt(beat: Double): Float {
            val notesBefore = system.notes.filter { it.start < beat - 0.001 }
            val past = max(0.0, beat - system.total)
            val crossed = if (score.bars) min(floor((beat + 0.001) / meter).toInt(), bars) else 0
            val signedBefore = notesBefore.count { it.index in signed }
            var tailsBefore = 0f
            for (note in notesBefore) tailsBefore += tailPads[note.index] ?: 0f
            var weightBefore = past * quarterWeight
            for (note in notesBefore) weightBefore += weights[note.index] ?: 1.0
            return left + beat.toFloat() * beatWidth + weightBefore.toFloat() * perNote + crossed * barPad + signedBefore * signPad + tailsBefore
        }

        fun headX(note: StaffLayout.Placed): Float {
            val slot = note.size.toFloat() * beatWidth + (weights[note.index] ?: 1.0).toFloat() * perNote
            val offset = if (score.bars) 1.0f * s else min(slot * 0.42f, 1.7f * s)
            val sign = if (note.index in signed) signPad else 0f
            return xAt(note.start) + (if (score.bars) max(offset, 0.85f * s) else offset) + sign
        }

        val clearance = (if (system.isLast && (score.ends || score.repeats)) 1.9f else 1.2f) * s
        system.notes.lastOrNull()?.let { last ->
            if (score.bars) {
                val over = headX(last) + clearance + tailPad(last) - right
                if (over > 0 && last.start > 0) beatWidth = max(beatWidth - over / last.start.toFloat(), beatWidth * 0.6f)
            }
        }

        var end: Float? = null
        if (score.bars && system.notes.isNotEmpty()) {
            val onBar = system.total < total - 0.001 && system.total % meter < 0.001
            val clear = system.notes.last().let { headX(it) + clearance + tailPad(it) }
            end = max(xAt(system.total) - (if (onBar) barPad else 0f), min(clear, right))
        }
        val finalBar = system.isLast && (score.ends || score.repeats)
        val lineEnd = if (system.isLast) end?.let { it + if (finalBar) 0.19f * s else 0.06f * s } ?: (width - 0.2f * s) else width - 0.2f * s

        if (score.numbered) {
            val only = staves.first()
            for (l in 0 until 5) text("${l + 1}", Offset(0.9f * s, only.bottom - l * s), 0.95f * s, Theme.brass, FontWeight.Bold)
        }
        for (staff in staves) {
            for (l in 0 until 5) {
                val lineY = staff.bottom - l * s
                line(Offset(lineStart, lineY), Offset(lineEnd, lineY), lineColor, max(1f, s * 0.09f))
            }
        }
        if (score.grand) line(Offset(lineStart, topPad), Offset(lineStart, bottomLine), Theme.ink, max(1.5f, s * 0.14f))
        if (score.clef) for (staff in staves) drawClef(staff, clefX)
        if (score.bars && system.isFirst) {
            for (staff in staves) {
                for ((l, digit) in listOf(3 to score.meter, 1 to 4)) {
                    text("$digit", Offset(meterX, staff.bottom - l * s), 2.5f * s, Theme.ink, FontWeight.Bold, Theme.serif)
                }
            }
        }

        val beamTips = mutableMapOf<BeamKey, BeamTip>()
        val beamLines = mutableListOf<BeamLine>()
        for (group in beams) {
            val home = staff(group[0].tone)
            val steps = group.map { step(it.tone.midi, it.tone.flat, home.bass) }
            val down = steps.max() - 4 >= 4 - steps.min()
            val centers = steps.map { y(it, home) }
            val tip = if (down) centers.max() + 3.2f * s else centers.min() - 3.2f * s
            val rx = 0.64f * s
            val xs = group.map { headX(it.note) + if (down) -rx * 0.93f else rx * 0.93f }
            for (entry in group) beamTips[BeamKey(entry.note.index, entry.tone.midi)] = BeamTip(down, tip)
            val tint = color(group[0].note.index)
            val same = group.all { color(it.note.index) == tint }
            beamLines.add(BeamLine(xs.first(), xs.last(), tip, down, if (same) tint else Theme.ink))
        }

        val soundingUntil = mutableMapOf<Boolean, Double>()
        for ((position, note) in system.notes.withIndex()) {
            val start = xAt(note.start)
            val slot = note.size.toFloat() * beatWidth + (weights[note.index] ?: 1.0).toFloat() * perNote
            val x = headX(note)
            val nextX = if (position + 1 < system.notes.size) headX(system.notes[position + 1]) else x + slot
            val tint = color(note.index)
            val home = staff(note.tone)

            if (score.bars && note.start > 0 && note.start % meter == 0.0) barline(start - barPad / 2 - 0.1f * s, max(1f, s * 0.11f))

            if (note.tone.rest) {
                if (!score.grand) drawRest(note.tone.beats, x, tint, home)
            } else {
                if (note.index == current) {
                    val center = y(step(note.tone.midi, note.tone.flat, home.bass), home)
                    scope.drawCircle(Theme.brass.copy(alpha = 0.22f), 1.5f * s, Offset(x, center))
                }
                val together = listOf(note.tone) + others(note.tone)
                val beam = beamTips[BeamKey(note.index, note.tone.midi)]
                drawNote(note.tone, x, tint, home, beam?.down ?: stemDown(note.tone, home, together), signs[note.index]?.get(note.tone.midi), beam?.tip)
                for (twin in together.drop(1)) {
                    val other = staff(twin)
                    if (note.index == current) {
                        val center = y(step(twin.midi, twin.flat, other.bass), other)
                        scope.drawCircle(Theme.brass.copy(alpha = 0.22f), 1.5f * s, Offset(x, center))
                    }
                    val twinBeam = beamTips[BeamKey(note.index, twin.midi)]
                    drawNote(twin, x, tint, other, twinBeam?.down ?: stemDown(twin, other, together), signs[note.index]?.get(twin.midi), twinBeam?.tip)
                }
            }
            if (score.grand) {
                val together = if (note.tone.rest) emptyList() else listOf(note.tone) + others(note.tone)
                val playing = together.map { staff(it).bass }.toSet()
                val barStart = floor(note.start / meter) * meter
                for (other in staves) {
                    if (other.bass in playing || (soundingUntil[other.bass] ?: 0.0) > note.start + 0.001) continue
                    val playsInBar = system.notes.any { placed ->
                        placed.start >= barStart - 0.001 && placed.start < barStart + meter - 0.001 && !placed.tone.rest &&
                            (listOf(placed.tone) + others(placed.tone)).any { staff(it).bass == other.bass }
                    }
                    if (playsInBar) drawRest(note.tone.beats, x, if (note.tone.rest) tint else Theme.ink, other)
                }
                for (twin in together) {
                    val bass = staff(twin).bass
                    soundingUntil[bass] = max(soundingUntil[bass] ?: 0.0, note.start + twin.written)
                }
            }

            if (score.counts) {
                drawPips(note.index, x, nextX)
            } else if (score.names && !note.tone.rest) {
                text(note.tone.name, Offset(x, bottomLine + 2.9f * s), 1.3f * s, if (tint == Theme.ink) Theme.soft else tint, FontWeight.SemiBold)
            }
        }

        for (l in beamLines) {
            val thick = 0.45f * s
            val stem = max(1f, s * 0.13f)
            val top = if (l.down) l.y - thick else l.y
            scope.drawRect(l.color, Offset(l.from - stem / 2, top), Size(l.to - l.from + stem, thick))
        }

        if (score.grand && score.bars) {
            var bar = 0.0
            while (bar < system.total - 0.001) {
                val inBar = system.notes.filter { it.start >= bar - 0.001 && it.start < bar + meter - 0.001 && !it.tone.rest }
                for (staff in staves) {
                    val plays = inBar.any { note -> staff(note.tone).bass == staff.bass || others(note.tone).any { staff(it).bass == staff.bass } }
                    if (!plays) drawRest(4.0, (xAt(bar) + xAt(min(bar + meter, total)) - barPad) / 2, Theme.ink, staff)
                }
                bar += meter
            }
        }

        end?.let { e ->
            if (finalBar) {
                barline(e - 0.55f * s, max(1f, s * 0.11f))
                barline(e, s * 0.38f)
                if (score.repeats) {
                    for (staff in staves) for (st in listOf(3, 5)) scope.drawCircle(Theme.ink, 0.22f * s, Offset(e - 1.25f * s + 0.22f * s, y(st, staff)))
                }
            } else {
                barline(e, max(1f, s * 0.11f))
            }
        }
    }

    fun drawPips(index: Int, x: Float, nextX: Float) {
        val tone = score.tones[index]
        val start = score.tones.take(index).sumOf { it.beats }
        val whole = (tone.beats + 0.001).toInt()
        val pips = if (tone.beats - whole > 0.01) whole + 1 else max(whole, 1)
        val gap = max((nextX - x) / (pips + 0.6f), 0.85f * s)
        val y = bottomLine + 2.9f * s
        val total = score.tones.sumOf { it.beats }
        val now = beat?.let { if (total > 0) it % total else it }
        fun radius(pip: Int) = (if (pip < whole) 0.3f else 0.2f) * s
        for (pip in 1 until max(pips, 1)) {
            line(Offset(x + (pip - 1) * gap + radius(pip - 1), y), Offset(x + pip * gap - radius(pip), y), Theme.soft.copy(alpha = 0.62f * 0.6f), max(1f, s * 0.08f))
        }
        for (pip in 0 until pips) {
            val r = radius(pip)
            val c = Offset(x + pip * gap, y)
            if (now != null && now >= start + pip && now < start + tone.beats) scope.drawCircle(Theme.brass, r, c)
            else if (now != null && now >= start + tone.beats) scope.drawCircle(Theme.soft, r, c)
            else scope.drawCircle(Theme.soft, r, c, style = Stroke(max(1f, s * 0.11f)))
        }
    }

    fun barline(x: Float, width: Float) = line(Offset(x, topPad), Offset(x, bottomLine), Theme.ink, width)

    /** Noto Music: la línia de base de les claus és la ratlla de sota, i un em fa quatre espais (tot el pentagrama). */
    fun drawClef(staff: Staff, x: Float) {
        val symbol = if (staff.bass) "𝄢" else "𝄞"
        val style = TextStyle(color = Theme.ink, fontSize = with(scope) { (4 * s).toSp() }, fontFamily = Theme.music)
        val result = measurer.measure(symbol, style)
        scope.drawText(result, topLeft = Offset(x, staff.bottom - result.firstBaseline))
    }

    fun drawNote(tone: Tone, x: Float, color: Color, staff: Staff, down: Boolean, sign: String?, stemTip: Float?) {
        val position = step(tone.midi, tone.flat, staff.bass)
        val centerY = y(position, staff)
        val rx = 0.64f * s
        val ry = 0.44f * s

        if (sign != null) {
            accidental(sign, x - 1.55f * s, centerY, color)
        }
        val ledgers = mutableListOf<Int>()
        if (position <= -2) { var l = -2; while (l >= position) { ledgers.add(l); l -= 2 } }
        if (position >= 10) { var l = 10; while (l <= position) { ledgers.add(l); l += 2 } }
        for (l in ledgers) {
            val ly = y(l, staff)
            line(Offset(x - 0.95f * s, ly), Offset(x + 0.95f * s, ly), Theme.soft, max(1f, s * 0.09f))
        }

        scope.withTransform({
            translate(x, centerY)
            rotateRad(-0.38f, pivot = Offset.Zero)
        }) {
            if (tone.written >= 2) {
                val outer = Path().apply { addOval(Rect(-rx, -ry, rx, ry)) }
                val inner = Path().apply { addOval(Rect(-rx * 0.74f, -ry * 0.52f, rx * 0.74f, ry * 0.52f)) }
                drawPath(Path.combine(PathOperation.Difference, outer, inner), color)
            } else {
                drawOval(color, Offset(-rx, -ry), Size(2 * rx, 2 * ry))
            }
        }

        if (tone.written < 4) {
            val direction = if (down) 1f else -1f
            val stemX = if (down) x - rx * 0.93f else x + rx * 0.93f
            val tip = stemTip ?: (centerY + direction * 3.2f * s)
            line(Offset(stemX, centerY + direction * 0.12f * s), Offset(stemX, tip), color, max(1f, s * 0.13f))
            if (tone.written < 1 && stemTip == null) {
                val flag = Path().apply {
                    moveTo(stemX, tip)
                    cubicTo(stemX + 0.1f * s, tip - direction * 0.9f * s, stemX + 1.25f * s, tip - direction * 1.0f * s, stemX + 0.75f * s, tip - direction * 2.0f * s)
                }
                scope.drawPath(flag, color, style = Stroke(s * 0.22f, cap = StrokeCap.Round))
            }
        }
        if (tone.written == 1.5 || tone.written == 3.0) {
            val onLine = position % 2 == 0
            scope.drawCircle(color, 0.17f * s, Offset(x + rx + 0.35f * s + 0.17f * s, centerY - (if (onLine) 0.25f * s else 0f)))
        }
    }

    fun drawRest(beats: Double, x: Float, color: Color, staff: Staff) {
        val middle = staff.bottom - 2 * s
        when {
            beats >= 4 -> scope.drawRect(color, Offset(x - 0.65f * s, middle - s), Size(1.3f * s, 0.5f * s))
            beats >= 2 -> scope.drawRect(color, Offset(x - 0.65f * s, middle - 0.5f * s), Size(1.3f * s, 0.5f * s))
            beats < 1 -> {
                scope.drawCircle(color, 0.275f * s, Offset(x - 0.2f * s + 0.275f * s, middle - 0.95f * s + 0.275f * s))
                line(Offset(x + 0.35f * s, middle - 0.75f * s), Offset(x - 0.15f * s, middle + 0.95f * s), color, s * 0.2f, StrokeCap.Round)
            }
            else -> {
                val path = Path().apply {
                    moveTo(x - 0.25f * s, middle - 1.35f * s)
                    lineTo(x + 0.32f * s, middle - 0.55f * s)
                    lineTo(x - 0.22f * s, middle + 0.05f * s)
                    lineTo(x + 0.35f * s, middle + 0.7f * s)
                    quadraticTo(x - 0.75f * s, middle + 0.55f * s, x + 0.05f * s, middle + 1.4f * s)
                }
                scope.drawPath(path, color, style = Stroke(s * 0.3f, cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
        }
        if (abs(beats - 1.5) < 0.001 || abs(beats - 3) < 0.001 || abs(beats - 0.75) < 0.001) {
            scope.drawCircle(color, 0.22f * s, Offset(x + 0.75f * s + 0.22f * s, middle - 0.72f * s + 0.22f * s))
        }
    }
}
