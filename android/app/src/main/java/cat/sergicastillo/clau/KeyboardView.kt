package cat.sergicastillo.clau

import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.Animatable
import android.os.SystemClock
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.ScreenRotation
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.PointerId
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Les dades de què es pinta a cada tecla. Igual que KeyboardView.swift. */
class KeyboardState(
    val keyboard: Keyboard,
    val target: Int? = null,
    val sounding: Int? = null,
    val alsoTarget: List<Int> = emptyList(),
    val alsoSounding: List<Int> = emptyList(),
    val fingerKeys: Set<Int>? = null,
    /** L'última tecla jutjada: bota (bé) o tremola (malament). */
    val flash: KeyFlash? = null,
)

/**
 * Teclat dibuixat. Sense `onPress` només ensenya on és cada tecla; amb `onPress` es pot tocar amb tots els dits alhora.
 * `fills`: omple l'espai que li donen. `pages`: si les tecles queden massa estretes, ensenya una octava i deixa passar a les altres.
 */
@Composable
fun KeyboardView(
    state: KeyboardState,
    modifier: Modifier = Modifier,
    onPress: ((Int, Double) -> Unit)? = null,
    onRelease: ((Int) -> Unit)? = null,
    fills: Boolean = false,
    pages: Boolean = false,
) {
    val keyboard = state.keyboard
    val allWhites = (keyboard.low..keyboard.high).count { !Music.isBlack(it) }
    val bothHands = keyboard.score?.grand == true
    var pageStart by remember(keyboard) { mutableStateOf<Int?>(null) }

    val sized = if (fills) modifier else modifier
        .fillMaxWidth()
        .aspectRatio(allWhites / if (allWhites > 14) 5.6f else 3.4f)
        .heightIn(max = 190.dp)

    BoxWithConstraints(sized) {
        val narrow = maxWidth / maxOf(allWhites, 1) < 30.dp
        val paged = pages && !bothHands && narrow
        val turn = onPress != null && bothHands && narrow && maxWidth < maxHeight * 3
        val low = if (paged) pageStart ?: keyboard.low else keyboard.low
        val high = if (paged) minOf(low + 11, keyboard.high) else keyboard.high
        Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            if (paged) {
                Row(Modifier.fillMaxWidth().height(44.dp).padding(horizontal = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    TextButton(onClick = { pageStart = maxOf(keyboard.low, low - 12) }, enabled = low > keyboard.low) {
                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowLeft, null, tint = Theme.ink)
                        Text("Més greu", color = Theme.ink, fontWeight = FontWeight.SemiBold)
                    }
                    Spacer(Modifier.weight(1f))
                    TextButton(onClick = { pageStart = minOf(low + 12, keyboard.high - 11) }, enabled = low + 12 <= keyboard.high) {
                        Text("Més agut", color = Theme.ink, fontWeight = FontWeight.SemiBold)
                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = Theme.ink)
                    }
                }
            }
            if (turn) {
                Row(Modifier.fillMaxWidth().height(20.dp), horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Filled.ScreenRotation, null, tint = Theme.soft, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(6.dp))
                    Text("De costat, les tecles són més grans", color = Theme.soft, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
                }
            }
            Keys(state, low, high, Modifier.fillMaxWidth().weight(1f), onPress, onRelease)
        }
    }
}

@Composable
private fun Keys(state: KeyboardState, low: Int, high: Int, modifier: Modifier, onPress: ((Int, Double) -> Unit)?, onRelease: ((Int) -> Unit)?) {
    val keyboard = state.keyboard
    val whites = (low..high).filter { !Music.isBlack(it) }
    val blacks = (low..high).filter { Music.isBlack(it) }
    var pressed by remember { mutableStateOf(setOf<Int>()) }
    val measurer = rememberTextMeasurer()
    val press by rememberUpdatedState(onPress)
    val release by rememberUpdatedState(onRelease)
    val still = reduceMotion()
    val flashTime = remember { Animatable(1f) }
    LaunchedEffect(state.flash?.serial) {
        if (state.flash == null) return@LaunchedEffect
        flashTime.snapTo(0f)
        flashTime.animateTo(1f, tween(500, easing = LinearEasing))
    }

    val description = when {
        state.target != null && state.alsoTarget.isNotEmpty() -> "Teclat. Tecles marcades: " + (state.alsoTarget + state.target).sorted().joinToString(", ") { spoken(keyboard, it) } + "."
        state.target != null -> "Teclat. Tecla marcada: ${spoken(keyboard, state.target)}."
        keyboard.marked.isNotEmpty() -> "Teclat. Tecles marcades: " + keyboard.marked.joinToString(", ") { spoken(keyboard, it) } + "."
        else -> "Teclat."
    }

    var touch = modifier.semantics { contentDescription = description }
    if (onPress != null) {
        touch = touch.pointerInput(whites, blacks) {
            // Tots els dits passen per aquí: cada dit que baixa compta una vegada, amb el seu instant.
            val held = mutableMapOf<PointerId, Int>()
            awaitPointerEventScope {
                while (true) {
                    val event = awaitPointerEvent()
                    for (change in event.changes) {
                        if (change.pressed && !change.previousPressed) {
                            val midi = keyAt(change.position, size.width.toFloat(), size.height.toFloat(), whites, blacks) ?: continue
                            held[change.id] = midi
                            val ago = (SystemClock.uptimeMillis() - change.uptimeMillis) / 1000.0
                            press?.invoke(midi, Clock.now() - ago)
                            change.consume()
                        } else if (!change.pressed && change.previousPressed) {
                            val midi = held.remove(change.id) ?: continue
                            if (midi !in held.values) release?.invoke(midi)
                            change.consume()
                        }
                    }
                    pressed = held.values.toSet()
                }
            }
        }
    }

    Canvas(touch) {
        val whiteWidth = size.width / maxOf(whites.size, 1)
        val blackWidth = whiteWidth * 0.62f
        val small = whiteWidth < 30.dp.toPx()
        val fingers = shownFingers(state)
        val flash = state.flash
        val motion = flash?.let { keyMotion(flashTime.value, it.good, still) }
        // La tecla jutjada: s'enfonsa i rebota (bé) o tremola (malament), i s'il·lumina de verd o de vermell.
        fun moved(midi: Int, left: Float, width: Float, height: Float, radius: CornerRadius, draw: () -> Unit) {
            if (flash?.midi != midi || motion == null) { draw(); return }
            val shift = motion.shift * density
            withTransform({
                translate(left = shift)
                scale(1f, motion.squash, pivot = Offset(left + width / 2, 0f))
            }) {
                draw()
                drawRoundRect((if (flash.good) Theme.sage else Theme.terra).copy(alpha = motion.glow), Offset(left, 0f), Size(width, height), radius)
            }
        }
        for ((index, midi) in whites.withIndex()) {
            val left = index * whiteWidth
            val colour = fill(state, midi, pressed, black = false)
            val radius = CornerRadius(5.dp.toPx())
            moved(midi, left, whiteWidth, size.height, radius) {
            drawRoundRect(colour ?: Theme.card, Offset(left, 0f), Size(whiteWidth, size.height), radius)
            drawRoundRect(Theme.ink.copy(alpha = 0.45f), Offset(left, 0f), Size(whiteWidth, size.height), radius, style = Stroke(1.dp.toPx()))
            var bottom = size.height - 6.dp.toPx()
            keyboard.names[midi]?.let { name ->
                val result = measurer.measure(Theme.musicText(name), TextStyle(color = Theme.ink, fontSize = if (small) 10.sp else 15.sp, lineHeight = if (small) 13.sp else 19.sp, fontWeight = FontWeight.SemiBold, fontFamily = Theme.serif))
                bottom -= result.size.height
                drawText(result, topLeft = Offset(left + (whiteWidth - result.size.width) / 2, bottom))
                bottom -= 3.dp.toPx()
            }
            fingers[midi]?.let { finger ->
                val d = (if (small) 17 else 24).dp.toPx()
                bottom -= d
                drawCircle(if (colour == null) Theme.ink.copy(alpha = 0.75f) else Theme.card, d / 2, Offset(left + whiteWidth / 2, bottom + d / 2))
                fingerText(this, measurer, "$finger", Offset(left + whiteWidth / 2, bottom + d / 2), if (small) 11 else 15, if (colour == null) Theme.card else Theme.ink)
            }
            }
        }
        for (midi in blacks) {
            val leftWhites = whites.count { it < midi }
            val left = leftWhites * whiteWidth - blackWidth / 2
            val height = size.height * 0.6f
            moved(midi, left, blackWidth, height, CornerRadius(4.dp.toPx())) {
            drawRoundRect(fill(state, midi, pressed, black = true) ?: Theme.ink, Offset(left, 0f), Size(blackWidth, height), CornerRadius(4.dp.toPx()))
            fingers[midi]?.let { finger ->
                val d = 20.dp.toPx()
                val center = Offset(left + blackWidth / 2, height - 5.dp.toPx() - d / 2)
                drawCircle(Theme.card, d / 2, center)
                fingerText(this, measurer, "$finger", center, 13, Theme.ink)
            }
            }
        }
    }
}

private fun fingerText(scope: DrawScope, measurer: androidx.compose.ui.text.TextMeasurer, text: String, center: Offset, size: Int, color: Color) {
    val result = measurer.measure(text, TextStyle(color = color, fontSize = size.sp, fontWeight = FontWeight.Bold))
    scope.drawText(result, topLeft = Offset(center.x - result.size.width / 2f, center.y - result.size.height / 2f))
}

/** La mateixa geometria amb què es dibuixen les tecles. */
private fun keyAt(point: Offset, width: Float, height: Float, whites: List<Int>, blacks: List<Int>): Int? {
    if (whites.isEmpty() || width <= 0) return null
    val whiteWidth = width / whites.size
    val blackWidth = whiteWidth * 0.62f
    if (point.y <= height * 0.6f) {
        for (black in blacks) {
            val left = whites.count { it < black } * whiteWidth - blackWidth / 2
            if (point.x >= left && point.x < left + blackWidth) return black
        }
    }
    val index = (point.x / whiteWidth).toInt()
    return whites.getOrNull(index)
}

private fun fill(state: KeyboardState, midi: Int, pressed: Set<Int>, black: Boolean): Color? {
    if (midi in pressed || midi == state.sounding || midi in state.alsoSounding) return Theme.sage
    if (midi == state.target || midi in state.alsoTarget) return Theme.brass
    if (midi in state.keyboard.marked) return if (black) Theme.brassDark else Theme.brass.copy(alpha = 0.45f)
    return null
}

/** Els números de dit que es veuen: en una mà que porta el mateix dit a dues tecles veïnes, només els de `fingerKeys`. */
private fun shownFingers(state: KeyboardState): Map<Int, Int> {
    val fingerKeys = state.fingerKeys ?: return state.keyboard.fingers
    val all = state.keyboard.fingers
    val repeats = listOf(true, false).filter { left ->
        val hand = all.filter { (it.key < 60) == left }
        hand.any { a -> hand.any { b -> a.key < b.key && b.key - a.key <= 2 && a.value == b.value } }
    }
    return all.filter { (it.key < 60) !in repeats || it.key in fingerKeys }
}

private fun spoken(keyboard: Keyboard, midi: Int): String {
    val tones = (keyboard.score?.tones ?: emptyList()).filter { it.flat && !it.rest }
    val flats = keyboard.flats + tones.flatMap { t -> listOf(t.midi) + t.others.map { it.midi } }.map { Music.pitchClass(it) }
    return Music.name(midi, Music.pitchClass(midi) in flats)
}
