package cat.sergicastillo.clau

import androidx.compose.ui.platform.testTag

import androidx.compose.material.icons.filled.Lock

import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Path
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.ui.semantics.heading
import androidx.compose.foundation.rememberScrollState
import android.content.SharedPreferences
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.ArrowUpward
import androidx.compose.material.icons.filled.Cable
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material.icons.filled.Piano
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Smartphone
import androidx.compose.material.icons.filled.Speed
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch

/** Quines lliçons s'han acabat. Es desa a l'aparell i enlloc més. */
class LessonProgress(private val prefs: SharedPreferences, private val course: Course) {
    var done by mutableStateOf(prefs.getStringSet(KEY, emptySet())!!.toSet()); private set

    fun isDone(lesson: Lesson) = lesson.id in done

    fun complete(lesson: Lesson) {
        if (lesson.id in done) return
        done = done + lesson.id
        prefs.edit().putStringSet(KEY, done).apply()
    }

    /** La primera lliçó que encara no s'ha fet. */
    val next: Lesson? get() = course.allLessons.firstOrNull { it.id !in done }

    /** Les millors estrelles de cada pas (1 a 3), per «lliçó/instrument/pas», com a l'iPhone. Només es guarda la millor. */
    var stars by mutableStateOf(readStars()); private set

    private fun readStars(): Map<String, Int> {
        val json = org.json.JSONObject(prefs.getString(STARS, "{}") ?: "{}")
        return json.keys().asSequence().associateWith { json.getInt(it) }
    }

    private fun starKey(lesson: Lesson, instrument: Instrument, step: Int) =
        "${lesson.id}/${if (instrument == Instrument.SCREEN) "screen" else "real"}/$step"

    /** Desa les estrelles d'un pas, si són més que les que ja tenia. */
    fun record(lesson: Lesson, instrument: Instrument, step: Int, earned: Int) {
        val key = starKey(lesson, instrument, step)
        if (earned <= (stars[key] ?: 0)) return
        stars = stars + (key to earned)
        prefs.edit().putString(STARS, org.json.JSONObject(stars).toString()).apply()
    }

    /** Les millors estrelles d'un pas (0 si encara no s'ha fet). */
    fun stars(lesson: Lesson, instrument: Instrument, step: Int) = stars[starKey(lesson, instrument, step)] ?: 0

    /** Les estrelles de tota la lliçó, i les que s'hi poden guanyar: 3 per cada pas de tocar. */
    fun total(lesson: Lesson, instrument: Instrument): Pair<Int, Int> {
        val steps = lesson.steps(instrument)
        val scored = steps.indices.filter { steps[it].scored }
        return scored.sumOf { stars(lesson, instrument, it) } to 3 * scored.size
    }

    private companion object {
        const val KEY = "lessons.done"
        const val STARS = "lessons.stars"
    }
}

/** La pantalla del curs: el títol, on continuar, l'índex, amb què es toca i totes les lliçons. */
@Composable
fun CourseScreen(
    course: Course,
    progress: LessonProgress,
    instrument: Instrument,
    onInstrument: (Instrument) -> Unit,
    midi: MidiInput,
    listState: LazyListState = rememberLazyListState(),
    store: Store? = null,
    onOpen: (Lesson) -> Unit,
    onPurchase: (PurchaseRequest) -> Unit = {},
) {
    // Quins nivells estan oberts: l'1 i el 2 sempre; el 3, el 4 i el 5, si s'han comprat.
    val unlocked: (Int) -> Boolean = { store?.isUnlocked(it) ?: true }
    val scope = rememberCoroutineScope()
    // On és cada etapa a la llista, per poder-hi baixar des de l'índex.
    val stageItem = remember(course) {
        val map = mutableMapOf<Int, Int>()
        var item = 4 // títol, continua, índex, instrument
        for (level in course.levels) {
            item++ // títol del nivell
            for (stage in course.stages.filter { level.contains(it.id) }) map[stage.id] = item++
        }
        map
    }
    val toIndex: () -> Unit = { scope.launch { listState.animateScrollToItem(2) } }
    val belowIndex by remember { derivedStateOf { listState.firstVisibleItemIndex > 3 } }

    Box(Modifier.fillMaxSize().background(Theme.paper).safeDrawingPadding()) {
        LazyColumn(
            Modifier.fillMaxSize(), state = listState,
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(26.dp),
            contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 22.dp, vertical = 24.dp),
        ) {
            val width = Modifier.widthIn(max = 640.dp).fillMaxWidth()
            item { Column(width) { Title() } }
            item { Column(width) { progress.next?.let { ContinueCard(it, progress.done.isEmpty(), Theme.level(course.levelOf(it)), locked = !unlocked(course.levelOf(it)), level = course.levelOf(it)) { onOpen(it) } } } }
            item { Column(width) { Index(course, progress) { stage -> scope.launch { listState.animateScrollToItem(stageItem[stage] ?: 0) } } } }
            item { Column(width) { InstrumentPicker(instrument, onInstrument, midi) } }
            for (level in course.levels) {
                item { Column(width) { LevelHeader(level, locked = !unlocked(level.number), price = store?.prices?.get(level.number)) { onPurchase(PurchaseRequest.Level(level.number)) } } }
                for (stage in course.stages.filter { level.contains(it.id) }) {
                    item { Column(width) { StageSection(stage, progress, instrument, Theme.level(level.number), toIndex, locked = !unlocked(level.number), levelNumber = level.number, onOpen) } }
                }
            }
            if (store != null) item { Column(width) { RestoreLink { onPurchase(PurchaseRequest.Restore) } } }
            item { Column(width) { PrivacyNote() } }
        }
        // Un botó fix per tornar a l'índex des de qualsevol lloc de la llista.
        AnimatedVisibility(belowIndex, Modifier.align(Alignment.BottomEnd).padding(end = 20.dp, bottom = 16.dp), enter = fadeIn(), exit = fadeOut()) {
            Row(
                Modifier.shadow(8.dp, CircleShape).clip(CircleShape).background(Theme.ink).clickable(onClick = toIndex)
                    .heightIn(min = 48.dp).padding(horizontal = 18.dp).semantics { contentDescription = "Torna a l'índex" },
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Icon(Icons.Filled.ArrowUpward, null, tint = Theme.card, modifier = Modifier.size(20.dp))
                Text("Índex", color = Theme.card, fontWeight = FontWeight.SemiBold, fontSize = 17.sp)
            }
        }
    }
}

@Composable
private fun Title() {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text("Clau", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 52.sp, color = Theme.ink)
        Text("Piano des de zero, una cosa cada vegada.", fontFamily = Theme.serif, fontSize = 20.sp, color = Theme.soft)
    }
}

@Composable
private fun ContinueCard(lesson: Lesson, first: Boolean, color: Color, locked: Boolean = false, level: Int = 1, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(color).clickable(onClick = onClick).padding(20.dp)
            .testTag("continua"),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text((if (locked) "Desbloqueja el nivell $level" else if (first) "Comença" else "Continua").uppercase(), color = Theme.card.copy(alpha = 0.75f), fontWeight = FontWeight.Bold, fontSize = 15.sp, letterSpacing = 1.2.sp)
            Text("${lesson.number}. ${lesson.title}", color = Theme.card, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 24.sp)
        }
        Icon(if (locked) Icons.Filled.Lock else Icons.Filled.PlayArrow, null, tint = Theme.card, modifier = Modifier.size(32.dp))
    }
}

/** El color de cada nivell: verd el fàcil, daurat el del mig, terra el difícil, negre el de concert i bronze el de mestre. */
private fun levelColor(level: Level): Color = Theme.level(level.number)

@Composable
private fun LevelIcon(level: Level, size: Int) {
    Box(Modifier.size(size.dp).background(levelColor(level), CircleShape), contentAlignment = Alignment.Center) {
        // L'agulla de l'indicador: com més nivell, més difícil.
        Icon(when { level.number >= 5 -> Icons.Filled.EmojiEvents; level.number == 4 -> Icons.Filled.Star; else -> Icons.Filled.Speed }, null, tint = Theme.card, modifier = Modifier.size((size * 0.55).dp))
    }
}

@Composable
private fun Index(course: Course, progress: LessonProgress, onStage: (Int) -> Unit) {
    Column(
        Modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(18.dp)).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Row(verticalAlignment = Alignment.Bottom) {
            Text("Índex", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 20.sp, color = Theme.ink)
            Spacer(Modifier.weight(1f))
            Text("Lliçons", fontSize = 15.sp, color = Theme.soft)
        }
        // Els nivells l'un al costat de l'altre: es passa d'un a l'altre lliscant de costat.
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val cardWidth = minOf(maxWidth * 0.84f, 290.dp)
            Row(
                Modifier.horizontalScroll(rememberScrollState()).height(IntrinsicSize.Max),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                for (level in course.levels) LevelCard(level, course, progress, Modifier.width(cardWidth).fillMaxHeight(), onStage)
            }
        }
    }
}

/** Un nivell de l'índex: el títol i les seves etapes, en una targeta. */
@Composable
private fun LevelCard(level: Level, course: Course, progress: LessonProgress, modifier: Modifier, onStage: (Int) -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Column(
        modifier.background(Theme.paper, shape).border(1.5.dp, levelColor(level).copy(alpha = 0.5f), shape).padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        Row(
            Modifier.padding(bottom = 6.dp).semantics(mergeDescendants = true) { heading() },
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            LevelIcon(level, 30)
            Column {
                Text("Nivell ${level.number}", fontWeight = FontWeight.SemiBold, fontSize = 15.sp, color = Theme.soft)
                Text(level.title, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.ink)
            }
        }
        for (stage in course.stages.filter { level.contains(it.id) }) IndexRow(stage, progress) { onStage(stage.id) }
    }
}

@Composable
private fun IndexRow(stage: Stage, progress: LessonProgress, onClick: () -> Unit) {
    val done = stage.lessons.count(progress::isDone)
    val first = stage.lessons.firstOrNull()?.number ?: 0
    val last = stage.lessons.lastOrNull()?.number ?: 0
    val state = if (done == stage.lessons.size) ", feta" else if (done > 0) ", $done de ${stage.lessons.size} fetes" else ""
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 6.dp)
            .semantics(mergeDescendants = true) { contentDescription = "Etapa ${stage.id}, ${stage.title}, lliçons $first a $last$state" },
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text(stage.title, Modifier.weight(1f), fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.ink, maxLines = 1, overflow = TextOverflow.Ellipsis)
        if (done == stage.lessons.size) Icon(Icons.Filled.CheckCircle, null, tint = Theme.sage, modifier = Modifier.size(20.dp))
        else if (done > 0) Text("$done/${stage.lessons.size}", fontSize = 15.sp, color = Theme.soft)
        Text("$first–$last", fontSize = 15.sp, color = Theme.soft)
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = Theme.soft, modifier = Modifier.size(18.dp))
    }
}

/** Amb què es toca: el teclat de la pantalla o un piano de debò. */
@Composable
private fun InstrumentPicker(instrument: Instrument, onInstrument: (Instrument) -> Unit, midi: MidiInput) {
    Column(
        Modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(18.dp)).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("Amb què toques?", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 20.sp, color = Theme.ink)
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Option(instrument == Instrument.SCREEN, "La pantalla", Icons.Filled.Smartphone, Modifier.weight(1f)) { onInstrument(Instrument.SCREEN) }
            Option(instrument == Instrument.REAL, "Un piano", Icons.Filled.Piano, Modifier.weight(1f)) { onInstrument(Instrument.REAL) }
        }
        if (midi.connected) {
            // Es veu triï el que triï: així se sap si el cable funciona.
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Icon(Icons.Filled.Cable, null, tint = Theme.sage)
                Text("Piano connectat per cable" + (midi.name?.let { ": $it" } ?: ""), fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.sage)
            }
        }
        Text(
            if (instrument == Instrument.SCREEN) {
                if (midi.connected) "Ara toques al teclat dibuixat. Per tocar amb el piano, tria «Un piano»."
                else "Toques al teclat dibuixat. Amb el telèfon de costat, o obert del tot, les tecles són gairebé tan amples com les d'un piano."
            } else {
                if (midi.connected) "Clau sap exactament quines tecles toques, també quan en toques dues alhora."
                else "Posa el telèfon al faristol, amb el volum alt. Clau t'escolta amb el micròfon mentre toques. Si tens un piano digital, el pots connectar amb un cable."
            },
            fontSize = 17.sp, lineHeight = 24.sp, color = Theme.ink,
        )
    }
}

@Composable
private fun Option(selected: Boolean, title: String, icon: androidx.compose.ui.graphics.vector.ImageVector, modifier: Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(12.dp)
    Row(
        modifier.heightIn(min = 48.dp).clip(shape).background(if (selected) Theme.ink else Theme.paper)
            .border(1.5.dp, Theme.ink.copy(alpha = if (selected) 0f else 0.3f), shape).clickable(onClick = onClick)
            .semantics { contentDescription = title + if (selected) ", triat" else "" },
        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, null, tint = if (selected) Theme.card else Theme.ink, modifier = Modifier.size(20.dp))
        Spacer(Modifier.width(8.dp))
        Text(title, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = if (selected) Theme.card else Theme.ink)
    }
}

@Composable
private fun LevelHeader(level: Level, locked: Boolean = false, price: String? = null, onUnlock: () -> Unit = {}) {
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(Modifier.padding(top = 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            LevelIcon(level, 40)
            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text("Nivell ${level.number} · ${level.title}", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 28.sp, color = Theme.ink)
                Text(level.summary, fontSize = 15.sp, color = Theme.soft)
            }
        }
        // Un nivell tancat: què costa i un botó per desbloquejar-lo (porta a la barrera per a adults).
        if (locked) Row(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(levelColor(level).copy(alpha = 0.12f))
                .border(1.5.dp, levelColor(level).copy(alpha = 0.5f), RoundedCornerShape(16.dp)).clickable(onClick = onUnlock)
                .padding(16.dp).testTag("desbloqueja-nivell-${level.number}"),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Icon(Icons.Filled.Lock, null, tint = levelColor(level), modifier = Modifier.size(24.dp))
            Column(Modifier.weight(1f)) {
                Text("Desbloqueja el nivell ${level.number}", fontWeight = FontWeight.Bold, fontSize = 18.sp, color = Theme.ink)
                Text("Compra única" + (price?.let { ", $it" } ?: "") + ". Sense subscripció.", fontSize = 15.sp, color = Theme.soft)
            }
        }
    }
}

@Composable
private fun StageSection(stage: Stage, progress: LessonProgress, instrument: Instrument, color: Color, toIndex: () -> Unit, locked: Boolean = false, levelNumber: Int = 1, onOpen: (Lesson) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text("Etapa ${stage.id} · ${stage.title}", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 24.sp, color = Theme.ink)
                Text(stage.summary, fontSize = 17.sp, color = Theme.soft)
            }
            Spacer(Modifier.width(8.dp))
            // Tornar a l'índex sense haver de pujar a mà.
            Box(Modifier.heightIn(min = 44.dp).clickable(onClick = toIndex).semantics { contentDescription = "Torna a l'índex" }, contentAlignment = Alignment.Center) {
                Row(
                    Modifier.heightIn(min = 36.dp).border(1.5.dp, Theme.ink.copy(alpha = 0.3f), CircleShape).padding(horizontal = 12.dp),
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    Icon(Icons.Filled.ArrowUpward, null, tint = Theme.ink, modifier = Modifier.size(16.dp))
                    Text("Índex", fontWeight = FontWeight.SemiBold, fontSize = 15.sp, color = Theme.ink)
                }
            }
        }
        // El mapa de l'etapa: un camí que va de lliçó en lliçó.
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Theme.card).padding(vertical = 8.dp)) {
            val next = progress.next
            for ((index, lesson) in stage.lessons.withIndex()) {
                val done = progress.isDone(lesson)
                val road = MapRoad(
                    index, stage.lessons.size,
                    walkedIn = index > 0 && progress.isDone(stage.lessons[index - 1]), walkedOut = done,
                )
                LessonRow(lesson, done, !done && next?.id == lesson.id, progress.total(lesson, instrument), color, road, locked, levelNumber) { onOpen(lesson) }
            }
        }
    }
}

/** El tros de camí d'una fila del mapa: on és la parada, i si el camí que hi arriba i el que en surt ja s'han fet. */
private class MapRoad(val index: Int, val count: Int, val walkedIn: Boolean, val walkedOut: Boolean)

/** On cau cada parada del camí, d'esquerra a dreta: fa una ziga-zaga suau. Igual que a l'iPhone. */
private val mapWiggle = listOf(26f, 42f, 54f, 42f)
private fun mapStop(index: Int) = mapWiggle[index % mapWiggle.size]
private const val MAP_STOP_Y = 32f

@Composable
private fun MapColumn(lesson: Lesson, done: Boolean, here: Boolean, color: Color, road: MapRoad, modifier: Modifier, locked: Boolean = false) {
    val x = mapStop(road.index)
    Box(modifier) {
        Canvas(Modifier.matchParentSize()) {
            val dp = density
            fun draw(path: Path, walked: Boolean) {
                drawPath(
                    path, if (walked) color else Theme.ink.copy(alpha = 0.22f),
                    style = Stroke(
                        width = (if (walked) 7f else 5f) * dp, cap = StrokeCap.Round,
                        pathEffect = if (walked) null else PathEffect.dashPathEffect(floatArrayOf(0.1f * dp, 11f * dp)),
                    ),
                )
            }
            if (road.index > 0) draw(Path().apply {
                moveTo((mapStop(road.index - 1) + x) / 2 * dp, 0f)
                quadraticTo(x * dp, MAP_STOP_Y * 0.4f * dp, x * dp, MAP_STOP_Y * dp)
            }, road.walkedIn)
            if (road.index < road.count - 1) draw(Path().apply {
                moveTo(x * dp, MAP_STOP_Y * dp)
                quadraticTo(x * dp, size.height - 6f * dp, (x + mapStop(road.index + 1)) / 2 * dp, size.height)
            }, road.walkedOut)
        }
        // Feta: plena del color del nivell. On et toca: el personatge t'hi espera. Les peces són fites daurades.
        val markSize = if (here) 50.dp else if (lesson.isPiece) 46.dp else 40.dp
        Box(
            Modifier.offset(x = x.dp - markSize / 2, y = MAP_STOP_Y.dp - markSize / 2).size(markSize),
            contentAlignment = Alignment.Center,
        ) {
            when {
                // Una lliçó d'un nivell tancat: un cadenat.
                locked -> {
                    Box(Modifier.fillMaxSize().background(Theme.paper, CircleShape).border(2.dp, Theme.ink.copy(alpha = 0.22f), CircleShape))
                    Icon(Icons.Filled.Lock, null, tint = Theme.ink.copy(alpha = 0.55f), modifier = Modifier.size(18.dp))
                }
                here -> {
                    Box(Modifier.fillMaxSize().background(Theme.card, CircleShape).border(4.dp, color, CircleShape))
                    Guide(GuideMood.IDLE, size = 26.dp, modifier = Modifier.offset(y = (-1).dp))
                }
                lesson.isPiece -> {
                    Box(Modifier.fillMaxSize().background(Theme.card, CircleShape).background(if (done) Theme.brass else Theme.brass.copy(alpha = 0.28f), CircleShape)
                        .border(2.dp, Theme.brassDark.copy(alpha = if (done) 0f else 0.5f), CircleShape))
                    Icon(if (done) Icons.Filled.EmojiEvents else Icons.Filled.MusicNote, null,
                        tint = if (done) Theme.card else Theme.brassDark, modifier = Modifier.size(22.dp))
                }
                done -> {
                    Box(Modifier.fillMaxSize().background(color, CircleShape))
                    Icon(Icons.Filled.Check, null, tint = Color.White, modifier = Modifier.size(22.dp))
                }
                else -> {
                    Box(Modifier.fillMaxSize().background(Theme.paper, CircleShape).border(2.dp, Theme.ink.copy(alpha = 0.22f), CircleShape))
                    Text("${lesson.number}", fontWeight = FontWeight.Bold, fontSize = 16.sp, color = Theme.ink)
                }
            }
        }
    }
}

@Composable
private fun LessonRow(lesson: Lesson, done: Boolean, here: Boolean, stars: Pair<Int, Int>, color: Color, road: MapRoad, locked: Boolean = false, levelNumber: Int = 1, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().height(IntrinsicSize.Min).clickable(onClick = onClick).padding(end = 14.dp)
            .semantics(mergeDescendants = true) { contentDescription = "Lliçó ${lesson.number}, ${lesson.title}" + (if (done) ", feta" else "") +
                (if (here) ", et toca ara" else "") + (if (locked) ", cal desbloquejar el nivell $levelNumber" else "") +
                ". Objectiu: ${lesson.goal} Esforç ${effortWord(lesson.effort)}, ${lesson.minutes} minuts" +
                (if (stars.first > 0) ". ${stars.first} estrelles de ${stars.second}" else "") },
        verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        MapColumn(lesson, done, here, color, road, Modifier.width(82.dp).fillMaxHeight(), locked)
        Column(Modifier.weight(1f).padding(vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(lesson.title, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 20.sp, color = Theme.ink)
            Text(
                androidx.compose.ui.text.buildAnnotatedString {
                    pushStyle(androidx.compose.ui.text.SpanStyle(fontWeight = FontWeight.SemiBold, color = Theme.ink)); append("Objectiu: "); pop()
                    append(lesson.goal)
                },
                fontSize = 15.sp, color = Theme.soft,
            )
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Esforç:", fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink)
                EffortDots(lesson.effort)
                Text("${effortWord(lesson.effort)} · ${lesson.minutes} min", fontSize = 15.sp, color = Theme.soft)
                if (stars.first > 0) {
                    Icon(Icons.Filled.Star, null, tint = Theme.brass, modifier = Modifier.padding(start = 4.dp).size(16.dp))
                    Text("${stars.first}/${stars.second}", fontSize = 15.sp, color = Theme.soft)
                }
            }
        }
    }
}

@Composable
private fun PrivacyNote() {
    Text(
        "Si toques amb un piano de debò, Clau fa servir el micròfon només per saber quina nota toques. No grava res i no envia res enlloc.",
        Modifier.padding(top = 4.dp), fontSize = 13.sp, color = Theme.soft,
    )
}
