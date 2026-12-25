package cat.sergicastillo.clau

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.unit.em

/** El color del nivell de la lliçó oberta: els botons principals el fan servir. */
val LocalLevelTint = staticCompositionLocalOf { Theme.ink }

/** Paper crema, tinta fosca i llautó: el mateix aspecte de quadern que l'app de l'iPhone. */
object Theme {
    val paper = Color(0.965f, 0.941f, 0.894f)
    val card = Color(0.992f, 0.980f, 0.953f)
    val ink = Color(0.169f, 0.149f, 0.133f)
    val soft = ink.copy(alpha = 0.62f)
    val line = ink.copy(alpha = 0.14f)
    val brass = Color(0.737f, 0.506f, 0.157f)
    /** El daurat barrejat amb la tinta: una tecla negra marcada. */
    val brassDark = Color(0.510f, 0.364f, 0.147f)
    val sage = Color(0.420f, 0.540f, 0.380f)
    val terra = Color(0.710f, 0.333f, 0.227f)

    /** El color viu de cada nivell, com a l'iPhone: verd, taronja, blau, lila i vermell. */
    fun level(number: Int): Color = when (number) {
        1 -> Color(0.180f, 0.545f, 0.341f)
        2 -> Color(0.851f, 0.400f, 0.098f)
        3 -> Color(0.137f, 0.420f, 0.761f)
        4 -> Color(0.490f, 0.302f, 0.722f)
        else -> Color(0.800f, 0.208f, 0.247f)
    }

    /** Nunito (llicència OFL, `res/font/nunito.ttf`): una lletra arrodonida, com la de l'iPhone. Una sola lletra variable. */
    @OptIn(androidx.compose.ui.text.ExperimentalTextApi::class)
    val rounded = FontFamily(
        listOf(400, 500, 600, 700, 800).map { w ->
            Font(R.font.nunito, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w)))
        }
    )
    /** La lletra dels títols. Abans era de llibre (serif); ara és arrodonida. */
    val serif = rounded
    /** La lletra de les claus de sol i de fa (Noto Music, llicència OFL). */
    val music = FontFamily(Font(R.font.noto_music))

    /** Només ♭ ♯ ♮ de la mateixa lletra, amb l'alçada de línia d'una lletra normal: dins un text no fa les línies més altes. */
    private val musicInText = FontFamily(Font(R.font.noto_music_text))

    /**
     * Un text amb ♭ ♯ ♮ dibuixats amb la lletra musical: amb la d'Android surten minúsculs.
     * A la lletra musical són petits per a la mida del text, i per això es fan més grans.
     */
    fun musicText(text: String): AnnotatedString = buildAnnotatedString {
        for (char in text) {
            if (char == '♭' || char == '♯' || char == '♮') withStyle(SpanStyle(fontFamily = musicInText, fontSize = 1.4.em)) { append(char) } else append(char)
        }
    }
}
