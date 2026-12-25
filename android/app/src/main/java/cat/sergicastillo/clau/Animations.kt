package cat.sergicastillo.clau

import android.provider.Settings
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.Dp
import kotlinx.coroutines.delay
import kotlin.math.sin
import kotlin.random.Random

/** Si el telèfon té les animacions apagades (Opcions d'accessibilitat: «Suprimeix les animacions»). */
@Composable
fun reduceMotion(): Boolean {
    val context = LocalContext.current
    return remember { Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f }
}

/** Les estrelles que s'acaben de guanyar: cauen d'una en una i reboten. Sense animacions, només apareixen. Igual que a l'iPhone. */
@Composable
fun FallingStars(stars: Int, size: Dp, modifier: Modifier = Modifier) {
    val still = reduceMotion()
    Row(modifier, horizontalArrangement = Arrangement.spacedBy(size * 0.2f)) {
        for (star in 1..3) {
            val full = star <= stars
            val shown = remember { Animatable(if (full) 0f else 1f) }
            LaunchedEffect(Unit) {
                if (!full) return@LaunchedEffect
                delay((star - 1) * (if (still) 150L else 200L))
                shown.animateTo(1f, if (still) tween(200) else spring(dampingRatio = 0.5f, stiffness = 260f))
            }
            Icon(
                if (full) Icons.Filled.Star else Icons.Filled.StarBorder, null,
                tint = if (full) Theme.brass else Theme.line,
                modifier = Modifier.size(size).graphicsLayer {
                    val v = shown.value
                    alpha = v.coerceIn(0f, 1f)
                    if (!still) {
                        scaleX = 0.2f + 0.8f * v; scaleY = scaleX
                        translationY = -size.toPx() * 1.3f * (1f - v)
                        rotationZ = -60f * (1f - v)
                    }
                },
            )
        }
    }
}

/** Confeti dels colors dels nivells quan s'acaba una lliçó. No es pot tocar, i sense animacions no hi és. */
@Composable
fun Confetti(modifier: Modifier = Modifier) {
    if (reduceMotion()) return
    class Piece(val x: Float, val delay: Float, val speed: Float, val sway: Float, val spin: Float, val size: Float, val color: Color, val round: Boolean)
    val colors = (1..5).map { Theme.level(it) } + Theme.brass
    val pieces = remember {
        List(70) {
            Piece(Random.nextFloat(), Random.nextFloat() * 0.6f, 0.35f + Random.nextFloat() * 0.25f, 8f + Random.nextFloat() * 18f,
                2f + Random.nextFloat() * 5f, 6f + Random.nextFloat() * 5f, colors[Random.nextInt(colors.size)], Random.nextBoolean())
        }
    }
    val duration = 3.2f
    var t by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(Unit) {
        val start = withFrameNanos { it }
        while (t < duration + 0.8f) withFrameNanos { t = (it - start) / 1e9f }
    }
    if (t >= duration + 0.8f) return
    Canvas(modifier) {
        val unit = density
        for (p in pieces) {
            val age = t - p.delay
            if (age <= 0f) continue
            val y = -20f * unit + age * p.speed * size.height
            if (y > size.height + 20f * unit) continue
            val x = p.x * size.width + sin(age * 3f + p.x * 10f) * p.sway * unit
            val fade = ((duration - age) / 0.6f).coerceIn(0f, 1f)
            val w = p.size * unit
            val h = if (p.round) w else w / 2
            translate(x, y) {
                rotate(Math.toDegrees((age * p.spin).toDouble()).toFloat(), pivot = Offset.Zero) {
                    if (p.round) drawOval(p.color.copy(alpha = fade), Offset(-w / 2, -h / 2), Size(w, h))
                    else drawRect(p.color.copy(alpha = fade), Offset(-w / 2, -h / 2), Size(w, h))
                }
            }
        }
    }
}

/** Com es mou una tecla que l'app acaba de jutjar, al moment `t` (de 0 a 1) de l'animació. */
class KeyMotion(val squash: Float, val shift: Float, val glow: Float)

fun keyMotion(t: Float, good: Boolean, still: Boolean): KeyMotion {
    val glow = if (t < 0.12f) t / 0.12f * 0.55f else 0.55f * (1f - (t - 0.12f) / 0.88f)
    if (still || t >= 1f) return KeyMotion(1f, 0f, glow.coerceAtLeast(0f))
    val fade = 1f - t
    return if (good) KeyMotion(1f - 0.06f * sin(t * 3f * Math.PI.toFloat()) * fade, 0f, glow)
    else KeyMotion(1f, 6f * sin(t * 5f * Math.PI.toFloat()) * fade, glow)
}
