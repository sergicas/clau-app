package cat.sergicastillo.clau

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.animation.core.withInfiniteAnimationFrameNanos
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** Com està el personatge guia: una clau de sol amb ulls. Igual que Guide.swift. */
enum class GuideMood { IDLE, HELLO, HAPPY, ALMOST, DANCE }

/**
 * El personatge guia. `trigger` canvia cada vegada que ha de reaccionar de nou, i `beat` a cada cop del metrònom,
 * perquè mogui el cap al pols. Sense animacions no es mou de lloc: només li canvia la cara.
 */
@Composable
fun Guide(mood: GuideMood = GuideMood.IDLE, trigger: Int = 0, beat: Int? = null, size: Dp, modifier: Modifier = Modifier) {
    val still = reduceMotion()
    var clock by remember { mutableFloatStateOf(0f) }
    // El rellotge corre sempre (respira i parpelleja). A les proves de Robolectric no: les proves esperen que la pantalla
    // estigui quieta, i no s'acabarien mai.
    LaunchedEffect(Unit) {
        if (android.os.Build.FINGERPRINT == "robolectric") return@LaunchedEffect
        val start = withInfiniteAnimationFrameNanos { it }
        while (true) withInfiniteAnimationFrameNanos { clock = (it - start) / 1e9f }
    }
    var moodStart by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(mood, trigger) { moodStart = clock }
    var beatStart by remember { mutableFloatStateOf(-10f) }
    LaunchedEffect(beat) { if (beat != null) beatStart = clock }

    val pose = guidePose(mood, clock - moodStart, clock - beatStart, clock, still)
    Canvas(modifier.size(size, size * 1.5f).clearAndSetSemantics { }) { drawGuide(pose) }
}

class GuidePose(
    var hop: Float = 0f, var tilt: Float = 0f, var squash: Float = 1f, var blink: Float = 0f,
    var laughing: Boolean = false, var mouthOpen: Boolean = false, var oh: Boolean = false, var look: Float = 0f,
)

fun guidePose(mood: GuideMood, t: Float, sinceBeat: Float, clock: Float, still: Boolean): GuidePose {
    val p = GuidePose()
    val pi = PI.toFloat()
    val blinkPhase = clock % 3.6f
    if (clock > 0f && blinkPhase < 0.14f) p.blink = sin(blinkPhase / 0.14f * pi)
    p.squash = 1f + 0.015f * sin(clock * 2.4f)
    when (mood) {
        GuideMood.IDLE -> {}
        GuideMood.HELLO -> if (t < 1.4f) {
            p.tilt = 9f * sin(t * 2 * pi * 1.4f) * (1 - t / 1.4f)
            p.hop = -6f * abs(sin(t * pi * 2.8f)) * (1 - t / 1.4f)
            p.mouthOpen = true
        }
        GuideMood.HAPPY -> if (t < 0.8f) {
            p.laughing = true; p.mouthOpen = true
            val q = min(t / 0.42f, 1f)
            p.hop = -11f * sin(q * pi)
            if (t < 0.08f) p.squash = 0.93f else if (q >= 1f) p.squash = 1f
        }
        GuideMood.ALMOST -> if (t < 1.2f) {
            p.oh = true; p.look = -2.6f
            if (t < 0.6f) p.tilt = 8f * sin(t * 4 * pi) * (1 - t / 0.6f)
        }
        GuideMood.DANCE -> {
            p.laughing = true; p.mouthOpen = true
            p.tilt = 11f * sin(clock * 2 * pi * 0.9f)
            p.hop = -7f * abs(sin(clock * 2 * pi * 0.9f))
        }
    }
    if (sinceBeat in 0f..0.28f) p.tilt += -7f * sin(sinceBeat / 0.28f * pi)
    if (still) { p.hop = 0f; p.tilt = 0f; p.squash = 1f }
    return p
}

/** L'arc de Sant Martí del rínxol i de la cua: quatre franges a dalt (de 4 a 70) i dues a baix (de 126 a 147). */
private val guideRainbow = listOf(Color(0.89f, 0.01f, 0.01f), Color(1f, 0.55f, 0f), Color(1f, 0.93f, 0f),
    Color(0f, 0.50f, 0.15f), Color(0f, 0.30f, 1f), Color(0.46f, 0.03f, 0.53f))
private val guideBands = listOf(4f to 20.5f, 20.5f to 37f, 37f to 53.5f, 53.5f to 70f, 126f to 138f, 138f to 147f)
private val guideRainbowBrush = Brush.verticalGradient(
    *guideRainbow.indices.flatMap { i ->
        listOf((guideBands[i].first - 4f) / 143f to guideRainbow[i], (guideBands[i].second - 4f) / 143f to guideRainbow[i])
    }.toTypedArray(),
    startY = 4f, endY = 147f,
)
/** La cara, taronja daurat com les estrelles, amb una vora més fosca perquè es vegi sobre el paper. */
private val guideBody = Color(0.976f, 0.659f, 0.145f)
private val guideEdge = Color(0.788f, 0.455f, 0.039f)
private val guideInk = Color(0.169f, 0.149f, 0.133f)
private val guideLight = Color.White
private val guideCheek = Color(0.93f, 0.36f, 0.42f)
private val guideMouth = Color(0.85f, 0.25f, 0.30f)

/** El dibuix, en una caixa de 100 × 150 que s'escala a la mida que toqui. */
private fun DrawScope.drawGuide(pose: GuidePose) {
    val k = min(size.width / 100f, size.height / 150f)
    translate((size.width - 100 * k) / 2, (size.height - 150 * k) / 2) {
        scale(k, k, pivot = Offset.Zero) {
            translate(0f, pose.hop) {
                rotate(pose.tilt, pivot = Offset(50f, 146f)) {
                    scale(2 - pose.squash, pose.squash, pivot = Offset(50f, 146f)) { face(pose) }
                }
            }
        }
    }
}

private fun DrawScope.oval(x: Float, y: Float, w: Float, h: Float, color: Color) = drawOval(color, Offset(x, y), Size(w, h))

private fun DrawScope.face(pose: GuidePose) {
    val line = Path().apply {
        moveTo(40f, 82f)
        cubicTo(44f, 56f, 60f, 38f, 57f, 16f)
        cubicTo(55f, 2f, 42f, 8f, 44f, 22f)
        cubicTo(46f, 40f, 60f, 54f, 62f, 74f)
        moveTo(56f, 118f)
        cubicTo(60f, 130f, 54f, 142f, 42f, 140f)
    }
    // Primer la vora fosca, i a sobre el color.
    drawPath(line, guideEdge, style = Stroke(14f, cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawOval(guideEdge, Offset(30f, 132f), Size(15f, 15f), style = Stroke(3f))
    drawOval(guideEdge, Offset(17f, 66f), Size(66f, 62f), style = Stroke(3f))
    drawPath(line, guideRainbowBrush, style = Stroke(9f, cap = StrokeCap.Round, join = StrokeJoin.Round))
    oval(30f, 132f, 15f, 15f, guideRainbow[5])
    oval(17f, 66f, 66f, 62f, guideBody)
    for (x in listOf(24f, 64f)) oval(x, 103f, 12f, 7f, guideCheek.copy(alpha = 0.55f))
    for (x in listOf(39f, 61f)) {
        if (pose.laughing) {
            val arc = Path().apply { moveTo(x - 6.5f, 95f); quadraticTo(x, 84f, x + 6.5f, 95f) }
            drawPath(arc, guideInk, style = Stroke(3.2f, cap = StrokeCap.Round))
        } else {
            val open = max(1 - pose.blink, 0.08f)
            val h = 19f * open
            oval(x - 8f, 92f - h / 2, 16f, h, guideLight)
            drawOval(guideEdge, Offset(x - 8f, 92f - h / 2), Size(16f, h), style = Stroke(1.5f))
            if (open > 0.3f) {
                val px = x + 1.2f + pose.look
                oval(px - 4.4f, 93f - 4.4f * open, 8.8f, 8.8f * open, guideInk)
                oval(px - 2.8f, 93f - 3.2f * open, 2.6f, 2.6f * open, guideLight)
            }
        }
    }
    when {
        pose.oh -> {
            oval(46.5f, 106f, 7f, 8f, guideMouth)
            drawOval(guideInk, Offset(46.5f, 106f), Size(7f, 8f), style = Stroke(2f))
        }
        pose.mouthOpen -> {
            val open = Path().apply { moveTo(41f, 106f); quadraticTo(50f, 122f, 59f, 106f); close() }
            drawPath(open, guideMouth)
            drawPath(open, guideInk, style = Stroke(2f, join = StrokeJoin.Round))
        }
        else -> {
            val smile = Path().apply { moveTo(42f, 107f); quadraticTo(50f, 115f, 58f, 107f) }
            drawPath(smile, guideInk, style = Stroke(2.6f, cap = StrokeCap.Round))
        }
    }
}
