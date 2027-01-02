package cat.sergicastillo.clau

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.DirectionsWalk
import androidx.compose.material.icons.automirrored.filled.QueueMusic
import androidx.compose.material.icons.automirrored.filled.Undo
import androidx.compose.material.icons.filled.AvTimer
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.StarBorder
import androidx.compose.material.icons.filled.BackHand
import androidx.compose.material.icons.filled.Bedtime
import androidx.compose.material.icons.filled.Cable
import androidx.compose.material.icons.filled.Chair
import androidx.compose.material.icons.filled.Eco
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Hearing
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Looks4
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material.icons.filled.NightsStay
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.PanTool
import androidx.compose.material.icons.filled.Piano
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.ScreenRotation
import androidx.compose.material.icons.filled.Thunderstorm
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.WbSunny
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch

/** La pantalla d'una lliçó. El mateix que LessonView.swift, adaptat a Android i al Fold obert. */
@OptIn(ExperimentalFoundationApi::class, ExperimentalLayoutApi::class)
@Composable
fun LessonScreen(
    lesson: Lesson,
    runner: LessonRunner,
    course: Course,
    audio: AudioEngine,
    midi: MidiInput,
    progress: LessonProgress,
    onClose: () -> Unit,
    onNext: (Lesson) -> Unit,
    onFinished: () -> Unit,
    isUnlocked: (Lesson) -> Boolean = { true },
    /** Abans del primer pas, una pantalla amb l'objectiu i l'esforç. Les proves que obren un pas concret se la salten. */
    intro: Boolean = true,
) {
    val view = LocalView.current
    // La lliçó no comença (ni sona ni escolta) fins que es toca «Comença».
    var started by remember(runner) { mutableStateOf(!intro) }
    DisposableEffect(runner, started) {
        if (!started) return@DisposableEffect onDispose {}
        view.keepScreenOn = true
        runner.begin(audio, midi)
        onDispose {
            view.keepScreenOn = false
            runner.end()
        }
    }
    LaunchedEffect(runner.finished) { if (runner.finished) onFinished() }
    LaunchedEffect(midi.connected, started) { if (started) runner.cableChanged(midi.connected) }
    BackHandler(onBack = onClose)

    BoxWithConstraints(Modifier.fillMaxSize().background(Theme.paper).safeDrawingPadding()) {
        // Telèfon de costat (o la pantalla de fora del Fold de costat): hi ha poca alçada.
        val compact = maxHeight < 480.dp
        // El Fold obert o una tauleta: hi ha lloc de sobres.
        val roomy = maxWidth >= 600.dp && maxHeight >= 600.dp
        // De costat (el telèfon, o el Fold obert): els botons van a una columna a la dreta i la partitura queda a la vista.
        val side = compact || (roomy && maxWidth > maxHeight)
        // El teclat, tan alt com es pugui sense tapar la partitura.
        val keyboardHeight = if (compact) 178.dp else if (roomy) (maxHeight * 0.28f).coerceIn(180.dp, 240.dp) else 240.dp
        // El Fold tancat i dret: la partitura de dues mans va de dos en dos compassos, i hi ha poca alçada per a tot.
        val narrow = !side && maxWidth < 480.dp
        // Un mòbil petit i dret (360 × 640, per exemple): tot una mica més petit, perquè la partitura hi càpiga.
        val small = !side && !roomy && maxHeight < 760.dp
        // Un mòbil estret (360 d'ample): el pols i la velocitat, més petits, perquè «Normal» no es talli.
        val slim = !side && maxWidth < 390.dp
        val ui = LessonUi(lesson, runner, course, audio, progress, compact, roomy, side, narrow, small, slim, if (small) 200.dp else keyboardHeight, onClose, onNext, isUnlocked)
        Box(Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize()) {
          CompositionLocalProvider(LocalLevelTint provides Theme.level(course.levelOf(lesson))) {
            with(ui) {
                when {
                    !started -> Intro { started = true }
                    runner.finished -> { Header(inColumn = false); Finished() }
                    runner.instrument == Instrument.SCREEN -> ScreenLayout()
                    else -> { Header(inColumn = false); RealLayout() }
                }
            }
          }
        }
        // Quan s'acaba la lliçó, confeti.
        if (runner.finished) Confetti(Modifier.matchParentSize())
        }
    }
}

private class LessonUi(
    val lesson: Lesson,
    val runner: LessonRunner,
    val course: Course,
    val audio: AudioEngine,
    val progress: LessonProgress,
    val compact: Boolean,
    val roomy: Boolean,
    val side: Boolean,
    val narrow: Boolean,
    val small: Boolean,
    val slim: Boolean,
    val keyboardHeight: Dp,
    val onClose: () -> Unit,
    val onNext: (Lesson) -> Unit,
    val isUnlocked: (Lesson) -> Boolean,
) {
    val onScreen get() = runner.instrument == Instrument.SCREEN
    val step get() = runner.step

    // Capçalera.

    @Composable
    fun Header(inColumn: Boolean) {
        val rowForm = compact || inColumn
        val number = minOf(runner.stepIndex + 1, runner.steps.size)
        val top = @Composable {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp, if (compact) 36.dp else 44.dp).clickable(onClick = onClose).semantics { contentDescription = "Tanca la lliçó" }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Close, null, tint = Theme.ink)
                }
                if (!rowForm) Spacer(Modifier.weight(1f))
                Text("Lliçó ${lesson.number}", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.soft, maxLines = 1)
                StepMenu(number)
                if (!rowForm) {
                    Spacer(Modifier.weight(1f))
                    Spacer(Modifier.width(44.dp))
                }
            }
        }
        val bar = @Composable { modifier: Modifier ->
            // Tocant un guionet, es va a aquell pas, endavant o enrere. Cada guionet té 6 dp tocables a dalt i a baix.
            Row(modifier.semantics { contentDescription = "Pas $number de ${runner.steps.size}. Toca un guionet per anar a aquell pas" }) {
                for (index in runner.steps.indices) {
                    val color = if (index < runner.stepIndex || runner.finished) Theme.ink else if (index == runner.stepIndex) Theme.level(course.levelOf(lesson)) else Theme.line
                    Box(
                        Modifier.weight(1f).clickable(interactionSource = null, indication = null) { runner.goTo(index) }
                            .padding(horizontal = 2.5.dp, vertical = 6.dp),
                    ) {
                        Box(Modifier.fillMaxWidth().height(5.dp).background(color, CircleShape))
                    }
                }
            }
        }
        val horizontal = if (inColumn) 0.dp else 14.dp
        if (rowForm) {
            Row(Modifier.fillMaxWidth().padding(start = horizontal, end = horizontal, bottom = 0.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                top()
                bar(Modifier.weight(1f))
            }
        } else {
            Column(Modifier.fillMaxWidth().padding(start = horizontal, end = horizontal, bottom = 4.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                top()
                bar(Modifier.fillMaxWidth())
            }
        }
    }

    /** El número del pas. Si es toca, surt la llista de tots els passos per anar-hi directament. */
    @Composable
    fun StepMenu(number: Int) {
        var open by remember { mutableStateOf(false) }
        Box {
            Row(
                Modifier.heightIn(min = 44.dp).clickable { open = true }
                    .semantics { contentDescription = "Pas $number de ${runner.steps.size}. Tria un pas" },
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(" · Pas $number de ${runner.steps.size}", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.soft, maxLines = 1)
                Icon(Icons.Filled.KeyboardArrowDown, null, tint = Theme.soft, modifier = Modifier.size(20.dp))
            }
            DropdownMenu(open, onDismissRequest = { open = false }, modifier = Modifier.background(Theme.card)) {
                for ((index, s) in runner.steps.withIndex()) {
                    val here = index == runner.stepIndex && !runner.finished
                    DropdownMenuItem(
                        text = { Text("${index + 1}. ${shortText(s)}", color = Theme.ink, fontWeight = if (here) FontWeight.Bold else FontWeight.Normal) },
                        leadingIcon = if (here) ({ Icon(Icons.Filled.Check, null, tint = Theme.brass) }) else null,
                        onClick = { open = false; runner.goTo(index) },
                    )
                }
            }
        }
    }

    fun shortText(s: Step): String {
        val first = s.text.split(".", limit = 2).firstOrNull() ?: s.text
        return if (first.length > 48) first.take(46) + "…" else first
    }

    // Tocant en un piano de debò.

    @Composable
    fun ColumnScope.RealLayout() {
        val scroll = rememberScrollState()
        Box(Modifier.weight(1f).fillMaxWidth()) {
            Column(
                Modifier.fillMaxSize().verticalScroll(scroll).padding(horizontal = 22.dp).padding(top = 18.dp, bottom = 24.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Column(Modifier.widthIn(max = if (compact) 900.dp else 680.dp).fillMaxWidth()) {
                    if (compact) {
                        Row(horizontalArrangement = Arrangement.spacedBy(24.dp)) {
                            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(14.dp)) {
                                StepWords()
                                StepStatus()
                            }
                            Box(Modifier.weight(1f)) { StepPicture() }
                        }
                    } else {
                        Column(verticalArrangement = Arrangement.spacedBy(20.dp)) {
                            if (isPlayStep) {
                                StepWords(); StepPicture(); StepStatus()
                            } else {
                                StepHeading(); StepPicture(); StepText(); StepChips(); StepStatus()
                            }
                        }
                    }
                }
            }
            MoreBelow(scroll, Modifier.align(Alignment.BottomCenter))
        }
        Footer()
    }

    // Tocant a la pantalla.

    @Composable
    fun ColumnScope.ScreenLayout() {
        if (side) {
            Row(Modifier.weight(1f).fillMaxWidth().padding(horizontal = 22.dp).padding(top = 2.dp), horizontalArrangement = Arrangement.spacedBy(if (compact) 16.dp else 24.dp)) {
                Column(Modifier.weight(1f).fillMaxHeight()) {
                    Header(inColumn = true)
                    val scroll = rememberScrollState()
                    BoxWithConstraints(Modifier.weight(1f)) {
                        // El Fold obert de costat: la partitura s'estira fins a omplir l'espai que hi ha.
                        val room = if (roomy) DpSize(maxWidth, maxHeight - 34.dp - roomMargin) else null
                        Column(Modifier.fillMaxSize().verticalScroll(scroll)) {
                            if (sideText) { StepHeading(); Spacer(Modifier.height(6.dp)); StepChips(room = room) } else StepWords()
                        }
                        MoreBelow(scroll, Modifier.align(Alignment.BottomCenter), active = scoreRow == null)
                    }
                    LaunchedEffect(runner.stepIndex) { scroll.scrollTo(0) }
                }
                // El text (amb partitura), el pols, la velocitat i els botons, sempre a la vista.
                Column(Modifier.width(if (compact) 250.dp else 290.dp).fillMaxHeight().padding(top = if (compact) 6.dp else 14.dp, bottom = 8.dp), verticalArrangement = Arrangement.spacedBy(if (compact) 8.dp else 12.dp)) {
                    if (sideText) {
                        val scroll = rememberScrollState()
                        LaunchedEffect(runner.stepIndex) { scroll.scrollTo(0) }
                        Box(Modifier.weight(1f, fill = false).heightIn(min = 58.dp)) {
                            Text(Theme.musicText(step.text), Modifier.verticalScroll(scroll), fontFamily = Theme.serif, fontSize = if (compact) 16.sp else 19.sp, color = Theme.ink, lineHeight = if (compact) 21.sp else 26.sp)
                            MoreBelow(scroll, Modifier.align(Alignment.BottomCenter), small = true)
                        }
                    }
                    StepStatus()
                    SideButtons()
                }
            }
            if (showsKeyboard) {
                TouchKeyboard(Modifier.fillMaxWidth().height(keyboardHeight))
            } else if (step is Step.Look && (step as Step.Look).symbol != null) {
                SymbolPicture((step as Step.Look).symbol!!, Modifier.padding(horizontal = 22.dp).padding(bottom = 12.dp))
            }
        } else {
            Header(inColumn = false)
            val scroll = rememberScrollState()
            val scope = rememberCoroutineScope()
            val top = remember { BringIntoViewRequester() }
            val staffRequester = remember { BringIntoViewRequester() }
            var crowded by remember(runner.stepIndex) { mutableStateOf(false) }
            BoxWithConstraints(Modifier.weight(1f).fillMaxWidth()) {
                // El Fold obert i dret: la partitura es fa a la mida de l'espai que deixa el text, perquè es vegi sencera.
                val room = if (roomy) portraitRoom(maxWidth, maxHeight, crowded) else null
                // Si la partitura no hi cap ni petita (dues mans en dos sistemes), el teclat es fa més baix i el text més petit, i li deixen lloc.
                val score = stepScore
                if (room != null && score != null && fitsAt(score, room) < least(score)) SideEffect { crowded = true }
                Column(
                    Modifier.fillMaxSize().verticalScroll(scroll).padding(horizontal = if (slim) 16.dp else 22.dp).padding(top = if (small) 10.dp else 18.dp, bottom = 12.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Column(Modifier.widthIn(max = if (roomy) 760.dp else 640.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(if (small) 10.dp else 18.dp)) {
                        Box(Modifier.bringIntoViewRequester(top)) { StepHeading() }
                        (step as? Step.Look)?.symbol?.let { SymbolPicture(it) }
                        StepText(crowded)
                        Box(Modifier.bringIntoViewRequester(staffRequester)) { StepChips(follow = true, room = room) }
                    }
                }
                MoreBelow(scroll, Modifier.align(Alignment.BottomCenter), active = scoreRow == null)
            }
            LaunchedEffect(runner.stepIndex) { scroll.scrollTo(0) }
            // Quan comença a tocar o a sonar (no als passos d'escoltar), la partitura es fa veure.
            LaunchedEffect(runner.rhythmPhase, runner.isPlaying, runner.goalIndex) {
                val listen = step is Step.Listen
                if (scoreRow == null && ((runner.rhythmPhase != LessonRunner.RhythmPhase.IDLE) || (runner.isPlaying && !listen) || runner.goalIndex > 0)) {
                    scope.launch { staffRequester.bringIntoView() }
                }
            }
            // El pols, la velocitat i el que diu l'app queden fixos sobre el teclat.
            Column(
                Modifier.fillMaxWidth().background(Theme.paper).padding(horizontal = 22.dp, vertical = 6.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Column(Modifier.widthIn(max = if (roomy) 760.dp else 640.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) { StepStatus() }
            }
            if (showsKeyboard) TouchKeyboard(Modifier.fillMaxWidth().height(if (tight) (if (small) 150.dp else 196.dp) else if (crowded) 150.dp else if (roomy && stepScore != null) minOf(keyboardHeight, 196.dp) else keyboardHeight))
            Footer()
        }
    }

    /** Dret, amb el Fold tancat i partitura: tot una mica més petit, perquè la partitura es vegi sencera. */
    val tight: Boolean get() = narrow && onScreen && stepScore != null

    /** Un marge perquè la partitura no toqui l'esvaïment de sota: si toca, sembla que n'hi hagi més. */
    val roomMargin = 20.dp

    /** Dret, amb el Fold obert: l'alçada que queda per a la partitura sota el títol i el text del pas. */
    @Composable
    fun portraitRoom(width: Dp, height: Dp, crowded: Boolean): DpSize? {
        if (stepScore == null || (step as? Step.Look)?.symbol != null) return null
        val measurer = rememberTextMeasurer()
        val density = LocalDensity.current
        // El mateix estil que fa servir Text (amb l'espai entre lletres del tema), perquè surtin les mateixes línies.
        val style = LocalTextStyle.current
        val textWidth = minOf(width - 44.dp, 760.dp)
        val textHeight = with(density) {
            measurer.measure(
                Theme.musicText(step.text),
                style.merge(TextStyle(fontFamily = Theme.serif, fontSize = if (crowded) 21.sp else 24.sp, lineHeight = if (crowded) 28.sp else 32.sp)),
                constraints = Constraints(maxWidth = textWidth.roundToPx().coerceAtLeast(1)),
            ).size.height.toDp()
        }
        // Marges de dalt i de baix, el títol del pas i els dos espais entre peces.
        return DpSize(textWidth, height - 30.dp - 22.dp - 36.dp - textHeight - roomMargin)
    }

    /** De costat, amb partitura, el text del pas va a la columna dels botons i la partitura queda sola a l'esquerra. */
    val sideText: Boolean get() = stepScore != null

    val showsKeyboard: Boolean
        get() {
            val s = step
            return !(s is Step.Look && (s.staff != null || s.symbol != null))
        }

    @Composable
    fun TouchKeyboard(modifier: Modifier) {
        // Cada pas té el seu teclat nou (la pàgina d'octava torna a començar).
        androidx.compose.runtime.key(runner.stepIndex) {
            KeyboardView(
                keyboardState,
                modifier.padding(horizontal = 6.dp).padding(top = 6.dp),
                onPress = { midi, time -> runner.keyPressed(midi, time) },
                onRelease = { runner.keyReleased(it) },
                fills = true,
                pages = isPlayStep,
            )
        }
    }

    val keyboardState: KeyboardState
        get() = KeyboardState(stepKeyboard, stepTarget, runner.sounding, stepTargetAlso, runner.soundingAlso, stepFingerKeys, runner.flash)

    /** El rengle que s'ha de veure mentre sona o es toca: el de la nota següent. */
    val scoreRow: Int?
        get() {
            val score = stepScore ?: return null
            val layout = StaffLayout(score, wideFor(score), narrow)
            if (!(layout.rowCount > 1 || (side && onScreen))) return null
            val count = maxOf(score.tones.size, 1)
            return when (val s = step) {
                is Step.Look -> null
                is Step.Listen -> {
                    if (!runner.isPlaying) return null
                    val sounding = runner.soundingIndex ?: return null
                    val row = layout.row(minOf(sounding % count + 1, count - 1))
                    if (row == 0) null else row
                }
                is Step.Play -> if (runner.goalIndex > 0) layout.row(minOf(runner.goalIndex, count - 1)) else null
                is Step.Rhythm -> {
                    if (runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE) return null
                    runner.rhythmIndex?.let { return layout.row(it % count) }
                    val length = s.tones.sumOf { it.beats }
                    val next = ((runner.rhythmBeat ?: -1.0) + 1) % maxOf(length, 1.0)
                    var start = 0.0
                    for ((index, tone) in score.tones.withIndex()) {
                        start += tone.beats
                        if (next < start - 0.001) return layout.row(index)
                    }
                    null
                }
            }
        }

    // Peces d'un pas.

    val isPlayStep: Boolean get() = step is Step.Play || step is Step.Rhythm

    val stepKeyboard: Keyboard
        get() = when (val s = step) {
            is Step.Look -> s.keyboard ?: Keyboard.oneOctave
            is Step.Listen -> s.keyboard
            is Step.Play -> s.keyboard
            is Step.Rhythm -> s.keyboard
        }

    val stepScore: Score?
        get() = (step as? Step.Look)?.staff ?: stepKeyboard.score

    val stepTarget: Int?
        get() {
            stepScore?.let { if (!it.names) return null }
            if (step is Step.Rhythm) return runner.rhythmTarget
            val s = step as? Step.Play ?: return null
            if (runner.stepComplete) return null
            return s.goals[minOf(runner.goalIndex, s.goals.size - 1)].key
        }

    val stepTargetAlso: List<Int>
        get() {
            stepScore?.let { if (!it.names) return emptyList() }
            return if (step is Step.Rhythm) runner.rhythmTargetAlso else emptyList()
        }

    val stepFingerKeys: Set<Int>?
        get() {
            val score = stepScore ?: return null
            var keys = listOfNotNull(runner.sounding, runner.rhythmTarget, stepTarget) + runner.soundingAlso + runner.rhythmTargetAlso
            if (keys.isEmpty()) score.tones.firstOrNull { !it.rest }?.let { first -> keys = listOf(first.midi) + first.others.map { it.midi } }
            return keys.toSet()
        }

    @Composable
    fun StepHeading() {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            when (step) {
                is Step.Look -> StepLabel("Mira", Icons.Filled.Visibility)
                is Step.Listen -> StepLabel("Escolta", Icons.Filled.Hearing)
                is Step.Play -> StepLabel("Toca", Icons.Filled.Piano)
                is Step.Rhythm -> StepLabel("Toca a temps", Icons.Filled.AvTimer)
            }
            StepStars()
            Spacer(Modifier.weight(1f))
            // El personatge s'alegra amb cada tecla bona i fa «gairebé!» amb cada errada.
            val flash = runner.flash
            Guide(if (flash == null) GuideMood.IDLE else if (flash.good) GuideMood.HAPPY else GuideMood.ALMOST,
                flash?.serial ?: 0, runner.count?.let { runner.countSerial }, if (compact || small) 26.dp else 32.dp)
        }
    }

    /** Les estrelles del pas: les que s'acaben de guanyar, o si no, les millors d'abans. */
    @Composable
    fun StepStars() {
        val now = runner.stars
        if (now != null) {
            FallingStars(now, 24.dp, Modifier.semantics { contentDescription = "$now estrelles" })
        } else if (step.scored) {
            val best = progress.stars(lesson, runner.instrument, runner.stepIndex)
            if (best > 0) StarRow(best, 16.dp, Modifier.semantics { contentDescription = "El teu millor: $best estrelles" })
        }
    }

    /** Les estrelles de tota una lliçó: «★ 12 de 30». */
    @Composable
    fun LessonStars(l: Lesson) {
        val (got, max) = progress.total(l, runner.instrument)
        if (max == 0) return
        Row(
            Modifier.semantics(mergeDescendants = true) { contentDescription = "$got estrelles de $max" },
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            Icon(Icons.Filled.Star, null, tint = Theme.brass, modifier = Modifier.size(if (compact) 22.dp else 26.dp))
            Text("$got de $max", fontSize = if (compact) 20.sp else 24.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink)
        }
    }

    @Composable
    fun StepLabel(title: String, icon: ImageVector) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(icon, null, tint = Theme.level(course.levelOf(lesson)), modifier = Modifier.size(18.dp))
            Text(title.uppercase(), color = Theme.level(course.levelOf(lesson)), fontWeight = FontWeight.Bold, fontSize = 15.sp, letterSpacing = 1.2.sp)
        }
    }

    @Composable
    fun StepText(crowded: Boolean = false) {
        Text(
            Theme.musicText(step.text), fontFamily = Theme.serif, color = Theme.ink,
            fontSize = if (compact && onScreen) 20.sp else if (small) 18.sp else if (tight) 19.sp else if (crowded) 21.sp else if (roomy) 24.sp else 22.sp,
            lineHeight = if (compact && onScreen) 26.sp else if (small) 23.sp else if (tight) 25.sp else if (crowded) 28.sp else if (roomy) 32.sp else 30.sp,
        )
    }

    @Composable
    fun StepWords() {
        Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
            StepHeading()
            StepText()
            StepChips()
        }
    }

    @Composable
    fun StepChips(follow: Boolean = false, room: DpSize? = null) {
        val score = stepScore
        if (score != null) Staff(score, follow, room) else NoteChips()
    }

    @OptIn(ExperimentalFoundationApi::class)
    @Composable
    fun Staff(score: Score, follow: Boolean, room: DpSize? = null) {
        val count = maxOf(score.tones.size, 1)
        var current: Int? = null
        var done = 0
        var marks = emptyList<RhythmJudge.Mark>()
        when (step) {
            is Step.Look -> {}
            is Step.Listen -> current = runner.soundingIndex?.let { it % count }
            is Step.Play -> {
                done = if (runner.stepComplete) count else runner.goalIndex
                current = if (runner.stepComplete) null else runner.goalIndex
            }
            is Step.Rhythm -> {
                val position = runner.rhythmIndex ?: maxOf(runner.marks.size - 1, 0)
                val lap = position / count
                marks = runner.marks.drop(lap * count).take(count)
                current = if (runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE) null else runner.rhythmIndex?.let { it % count }
            }
        }
        val beat = if (step is Step.Rhythm || step is Step.Listen) runner.rhythmBeat else null
        val base = if (score.grand) (if (compact || small) 6.5f else if (side) 9f else if (roomy) 10.5f else 9f) else (if (compact) 9f else if (small) 10f else if (side) 13f else if (roomy) 15f else 13f)
        val spacing = if (room != null) fitSpacing(score, base, room) else base
        val rows = remember(score, compact, roomy, narrow) { List(StaffLayout(score, wideFor(score), narrow).rowCount) { BringIntoViewRequester() } }
        val row = scoreRow
        LaunchedEffect(row) { if (row != null) rows.getOrNull(row)?.bringIntoView() }
        StaffView(
            score, Modifier.background(Theme.card, RoundedCornerShape(16.dp)).padding(horizontal = 10.dp, vertical = 6.dp),
            current = current, done = done, marks = marks, beat = beat, spacing = spacing, wide = wideFor(score), narrow = narrow,
            rowModifier = { Modifier.bringIntoViewRequester(rows.getOrElse(it) { rows.last() }) },
        )
    }

    /**
     * Al Fold obert, la mida de la partitura perquè ompli l'espai que té: més gran si en sobra (de costat),
     * més petita si no hi cap (dret), però mai tan gran que les notes no hi càpiguen d'ample ni tan petita que no es llegeixi.
     */
    fun fitSpacing(score: Score, base: Float, room: DpSize): Float {
        val layout = StaffLayout(score, wideFor(score), narrow)
        val fit = fitsAt(score, room)
        val notes = layout.systems.maxOf { it.notes.size }
        val bars = if (score.bars) (layout.capacity / layout.meter).toInt() else 0
        val wide = (room.width.value - 20f) / (8f + notes * 2.8f + bars * 0.9f)
        val most = if (score.grand) 13f else 18f
        return when {
            fit >= base -> maxOf(base, minOf(fit, wide, most))
            else -> maxOf(fit, least(score))
        }
    }

    /** L'espaiat amb què la partitura sencera omple just l'alçada que té. */
    fun fitsAt(score: Score, room: DpSize): Float {
        val layout = StaffLayout(score, wideFor(score), narrow)
        val rows = layout.rowCount
        return (room.height.value - 12f - 2f * (rows - 1)) / (rows * layout.systemHeight)
    }

    /**
     * Rengles llargs, sense fer cas dels compassos per rengle de la lliçó (pensats per a un telèfon dret): de costat,
     * i amb el Fold obert les partitures de dues mans, que hi caben quatre compassos per rengle i així tenen la meitat de sistemes.
     */
    fun wideFor(score: Score): Boolean = compact || (roomy && score.grand)

    /** El més petit que es pot fer la partitura i que encara es llegeixi bé. */
    fun least(score: Score): Float = if (score.grand) 6.5f else 10f

    @Composable
    fun NoteChips() {
        when (val s = step) {
            is Step.Play -> if (s.goals.size > 1 || s.goals.firstOrNull()?.accept != Accept.Any) GoalChips(s.goals)
            is Step.Rhythm -> RhythmChips(s.tones)
            else -> {}
        }
    }

    @OptIn(ExperimentalLayoutApi::class)
    @Composable
    fun GoalChips(goals: List<Goal>) {
        val small = compact && onScreen
        FlowRow(
            Modifier.semantics { contentDescription = "Notes: " + goals.joinToString(", ") { it.label } },
            horizontalArrangement = Arrangement.spacedBy(7.dp), verticalArrangement = Arrangement.spacedBy(7.dp),
        ) {
            for ((index, goal) in goals.withIndex()) {
                val done = index < runner.goalIndex || runner.stepComplete
                val current = index == runner.goalIndex && !runner.stepComplete
                Text(
                    Theme.musicText(goal.label),
                    Modifier.background(if (done) Theme.sage else if (current) Theme.brass.copy(alpha = 0.35f) else Theme.card, CircleShape)
                        .border(if (current) 2.dp else 1.dp, if (current) Theme.brass else Theme.line, CircleShape)
                        .padding(horizontal = if (small) 10.dp else 13.dp, vertical = if (small) 5.dp else 8.dp),
                    fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = if (small) 17.sp else 20.sp,
                    lineHeight = if (small) 22.sp else 26.sp, color = if (done) Theme.card else Theme.ink,
                )
            }
        }
    }

    @OptIn(ExperimentalLayoutApi::class)
    @Composable
    fun RhythmChips(tones: List<Tone>) {
        val small = compact && onScreen
        FlowRow(
            Modifier.semantics { contentDescription = "Ritme: " + tones.joinToString(", ") { (if (it.rest) "silenci" else it.name) + " " + beatsLabel(it.written) } },
            horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            var start = 0.0
            for ((index, tone) in tones.withIndex()) {
                val mark = runner.marks.getOrElse(index) { RhythmJudge.Mark.PENDING }
                val now = runner.rhythmBeat?.let { it >= start && it < start + tone.written } ?: false
                start += tone.beats
                val shape = RoundedCornerShape(12.dp)
                Column(
                    Modifier.widthIn(min = ((if (small) 30 else 38) * tone.written.coerceIn(0.75, 2.6)).dp)
                        .background(chipFill(mark), shape)
                        .border(if (now) 3.dp else if (mark == RhythmJudge.Mark.PENDING) 1.dp else 0.dp, if (now) Theme.brass else Theme.line, shape)
                        .padding(horizontal = if (small) 5.dp else 7.dp, vertical = if (small) 3.dp else 6.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    val color = if (mark == RhythmJudge.Mark.PENDING) (if (tone.rest) Theme.soft else Theme.ink) else Theme.card
                    Text(Theme.musicText(if (tone.rest) "–" else tone.name), fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = if (small) 17.sp else 20.sp, lineHeight = if (small) 22.sp else 26.sp, color = color)
                    Text(beatsLabel(tone.written), fontSize = 11.sp, fontWeight = FontWeight.SemiBold, color = color.copy(alpha = color.alpha * 0.75f))
                }
            }
        }
    }

    fun chipFill(mark: RhythmJudge.Mark): Color = when (mark) {
        RhythmJudge.Mark.PENDING -> Theme.card
        RhythmJudge.Mark.HIT -> Theme.sage
        else -> Theme.terra
    }

    fun beatsLabel(beats: Double): String = when (beats) {
        0.5 -> "½"
        1.5 -> "1½"
        else -> beats.toInt().toString()
    }

    @Composable
    fun StepPicture() {
        val s = step
        when {
            s is Step.Look && s.symbol != null -> SymbolPicture(s.symbol)
            s is Step.Look && s.staff != null -> if (compact) KeyboardView(KeyboardState(Keyboard.oneOctave))
            else -> KeyboardView(KeyboardState(stepKeyboard, stepTarget, runner.sounding, stepTargetAlso, runner.soundingAlso, stepFingerKeys, runner.flash))
        }
    }

    @Composable
    fun SymbolPicture(name: String, modifier: Modifier = Modifier) {
        Box(modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(20.dp)).padding(vertical = 26.dp), contentAlignment = Alignment.Center) {
            Icon(symbol(name), null, tint = Theme.level(course.levelOf(lesson)), modifier = Modifier.size(92.dp))
        }
    }

    /** Els dibuixos de l'iPhone (SF Symbols) amb el seu equivalent d'Android. */
    fun symbol(name: String): ImageVector = when (name) {
        "metronome.fill" -> Icons.Filled.AvTimer
        "hand.raised.fill" -> Icons.Filled.PanTool
        "hand.raised.fingers.spread.fill" -> Icons.Filled.BackHand
        "rectangle.landscape.rotate" -> Icons.Filled.ScreenRotation
        "music.note.list" -> Icons.AutoMirrored.Filled.QueueMusic
        "music.mic" -> Icons.Filled.Mic
        "moon.stars.fill" -> Icons.Filled.NightsStay
        "moon.haze.fill" -> Icons.Filled.Bedtime
        "figure.walk" -> Icons.AutoMirrored.Filled.DirectionsWalk
        "cloud.sun.rain.fill" -> Icons.Filled.Thunderstorm
        "cloud.sun.fill" -> Icons.Filled.WbSunny
        "chair.fill" -> Icons.Filled.Chair
        "bell.fill" -> Icons.Filled.Notifications
        "leaf.fill" -> Icons.Filled.Eco
        "4.circle.fill" -> Icons.Filled.Looks4
        else -> Icons.Filled.MusicNote
    }

    // Estat: pols, velocitat, missatges.

    @Composable
    fun StepStatus() {
        when (val s = step) {
            is Step.Play -> {
                if (s.rounds > 1) RoundDots(s.rounds)
                if (onScreen) ScreenStatus() else ListeningRow()
            }
            is Step.Rhythm -> {
                if (side && onScreen) {
                    Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        PulseDots()
                        if (s.rounds > 1) RoundDots(s.rounds)
                    }
                    SpeedPicker()
                    if (runner.message.isEmpty()) Text(pulseText.ifEmpty { " " }, fontSize = 15.sp, fontWeight = FontWeight.Medium, color = Theme.soft)
                    else ScreenStatus()
                } else if (onScreen) {
                    if (s.rounds > 1) RoundDots(s.rounds)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        PulseDots()
                        Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
                        SpeedPicker()
                    }
                    if (runner.message.isEmpty()) Text(pulseText.ifEmpty { " " }, fontSize = 15.sp, fontWeight = FontWeight.Medium, color = Theme.soft)
                    else ScreenStatus()
                } else {
                    if (s.rounds > 1) RoundDots(s.rounds)
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        PulseDots()
                        Text(pulseText, Modifier.padding(start = 14.dp), fontSize = 15.sp, fontWeight = FontWeight.Medium, color = Theme.soft)
                        Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
                        SpeedPicker()
                    }
                    ListeningRow()
                }
            }
            is Step.Listen -> {
                if (onScreen && !side) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        if (s.pulse) PulseDots()
                        Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
                        SpeedPicker()
                    }
                    if (s.pulse) Text(pulseText.ifEmpty { " " }, fontSize = 15.sp, fontWeight = FontWeight.Medium, color = Theme.soft)
                } else if (onScreen) {
                    if (s.pulse) PulseDots()
                    SpeedPicker()
                } else {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        if (s.pulse) {
                            PulseDots()
                            Text(pulseText, Modifier.padding(start = 14.dp), fontSize = 15.sp, fontWeight = FontWeight.Medium, color = Theme.soft)
                        }
                        Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
                        SpeedPicker()
                    }
                }
            }
            is Step.Look -> {}
        }
    }

    @Composable
    fun SpeedPicker() {
        val busy = runner.rhythmPhase != LessonRunner.RhythmPhase.IDLE || runner.isPlaying
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.semantics { contentDescription = "Velocitat" }) {
            for (speed in LessonRunner.Speed.entries) {
                val chosen = runner.speed == speed
                Text(
                    speed.label,
                    Modifier.clip(CircleShape)
                        .background(if (chosen) Theme.ink else Theme.card, CircleShape)
                        .border(if (chosen) 0.dp else 1.dp, Theme.line, CircleShape)
                        .clickable(enabled = !busy) { runner.chooseSpeed(speed) }
                        .padding(horizontal = if (compact || slim) 8.dp else 11.dp, vertical = if (compact || slim) 4.dp else 6.dp),
                    fontSize = if (slim) 14.sp else 15.sp, fontWeight = if (chosen) FontWeight.Bold else FontWeight.Medium, maxLines = 1,
                    color = (if (chosen) Theme.card else Theme.ink).copy(alpha = if (busy) 0.5f else 1f),
                )
            }
        }
    }

    @Composable
    fun PulseDots() {
        Row(horizontalArrangement = Arrangement.spacedBy(if (slim) 7.dp else 10.dp), verticalAlignment = Alignment.CenterVertically) {
            for (beat in 1..runner.meter) {
                val on = runner.count == beat
                val scale by animateFloatAsState(if (on) 1.25f else 1f, label = "pols")
                Box(
                    Modifier.size(if (compact || slim) 16.dp else 22.dp).scale(scale)
                        .background(if (on) (if (beat == 1) Theme.terra else Theme.brass) else Theme.line, CircleShape),
                )
            }
        }
    }

    val pulseText: String
        get() = when (runner.rhythmPhase) {
            LessonRunner.RhythmPhase.COUNT_IN -> if (runner.meter == 3) "Escolta els tres cops" else "Escolta els quatre cops"
            LessonRunner.RhythmPhase.PLAYING -> "Ara tu"
            LessonRunner.RhythmPhase.IDLE ->
                if (runner.isPlaying && runner.sounding == null && runner.count != null) (if (runner.meter == 3) "Tres cops abans" else "Quatre cops abans") else ""
        }

    @Composable
    fun RoundDots(rounds: Int) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.semantics { contentDescription = "${runner.round} de $rounds vegades" }) {
            for (index in 0 until rounds) Box(Modifier.size(14.dp).background(if (index < runner.round) Theme.sage else Theme.line, CircleShape))
            Text("${runner.round} de $rounds", fontSize = 15.sp, color = Theme.soft)
        }
    }

    @Composable
    fun ScreenStatus() {
        if (runner.message.isEmpty()) return
        val wrong = runner.mood == LessonRunner.Mood.WRONG
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(if (wrong) Icons.AutoMirrored.Filled.Undo else Icons.Filled.Check, null, tint = if (wrong) Theme.terra else Theme.sage, modifier = Modifier.size(20.dp))
            Text(runner.message, fontSize = 17.sp, fontWeight = FontWeight.Medium, color = if (wrong) Theme.terra else Theme.sage)
        }
    }

    @Composable
    fun ListeningRow() {
        val context = LocalContext.current
        if (runner.usesMicrophone && audio.micState == AudioEngine.MicState.DENIED) {
            Column(Modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(16.dp)).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("Clau no té permís per fer servir el micròfon i no et pot sentir. L'hi pots donar a la Configuració, o continuar sense que t'escolti.", fontSize = 17.sp, color = Theme.ink)
                Text("Obre la Configuració", Modifier.clickable {
                    context.startActivity(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:" + context.packageName)))
                }, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, color = Theme.terra)
            }
            return
        }
        Row(Modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(16.dp)).padding(16.dp), horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
            val icon = if (runner.stepComplete) Icons.Filled.CheckCircle else if (runner.cable) Icons.Filled.Cable else if (runner.selfChecked) Icons.Filled.Hearing else Icons.Filled.Mic
            Icon(icon, null, tint = if (runner.stepComplete) Theme.sage else Theme.ink, modifier = Modifier.size(28.dp))
            Column(verticalArrangement = Arrangement.spacedBy(7.dp)) {
                Text(listeningText, fontSize = 17.sp, fontWeight = FontWeight.Medium, color = if (runner.mood == LessonRunner.Mood.WRONG) Theme.terra else Theme.ink)
                if (runner.usesMicrophone && !runner.selfChecked) {
                    Box(Modifier.fillMaxWidth().height(6.dp).background(Theme.line, CircleShape)) {
                        Box(Modifier.fillMaxWidth(audio.level).height(6.dp).background(Theme.sage, CircleShape))
                    }
                }
            }
        }
    }

    val listeningText: String
        get() {
            if (runner.message.isNotEmpty()) return runner.message
            if (runner.selfChecked) {
                val together = runner.startsTogether
                if (runner.awaitingVerdict) {
                    return if (together) "Ha sonat com l'exemple, amb les dues mans alhora i a temps?"
                    else "Ha sonat com l'exemple, a temps i amb la nota de sota aguantada?"
                }
                return when (runner.rhythmPhase) {
                    LessonRunner.RhythmPhase.IDLE ->
                        if (together) "Amb més d'una nota alhora el micròfon no et pot corregir. Toca amb el pols, escolta't i digues-me tu com ha anat."
                        else "Mentre la nota de sota encara sona, el micròfon no et pot corregir. Toca amb el pols, escolta't i digues-me tu com ha anat."
                    LessonRunner.RhythmPhase.COUNT_IN -> if (runner.meter == 3) "Encara no. Escolta els tres cops." else "Encara no. Escolta els quatre cops."
                    LessonRunner.RhythmPhase.PLAYING -> "Toca i escolta't."
                }
            }
            val hearing = if (runner.cable) "Piano connectat per cable." else "T'escolto."
            if (step is Step.Rhythm) {
                return when (runner.rhythmPhase) {
                    LessonRunner.RhythmPhase.IDLE -> if (runner.cable) "Piano connectat per cable. Prem «Comença» quan estiguis a punt." else "Prem «Comença» quan estiguis a punt."
                    LessonRunner.RhythmPhase.COUNT_IN -> if (runner.meter == 3) "Encara no. Escolta els tres cops." else "Encara no. Escolta els quatre cops."
                    LessonRunner.RhythmPhase.PLAYING -> hearing
                }
            }
            return if (runner.goalIndex == 0 && runner.round == 0) "$hearing Quan vulguis." else hearing
        }

    // Peu.

    @Composable
    fun Footer() {
        val content = @Composable { FooterButtons(side = false) }
        // Al mòbil petit, els botons van de costat, com quan el telèfon està de costat: hi queda més lloc per a la partitura.
        Box(Modifier.fillMaxWidth().background(Theme.paper).padding(horizontal = if (slim) 16.dp else 22.dp).padding(top = if (compact || small) 4.dp else 10.dp, bottom = if (compact || small) 6.dp else 14.dp), contentAlignment = Alignment.Center) {
            if (compact || roomy || small) {
                Row(Modifier.widthIn(max = 900.dp).fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                    CompositionLocalProvider(LocalButtonFill provides Modifier.weight(1f)) { content() }
                }
            } else {
                Column(Modifier.widthIn(max = 640.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp), horizontalAlignment = Alignment.CenterHorizontally) { content() }
            }
        }
    }

    /** Els botons de la columna de costat: escoltar i continuar, i «Comença» i «Salta», en una sola fila. */
    @Composable
    fun SideButtons() {
        val s = step
        val row = s is Step.Listen || (s is Step.Rhythm && !runner.awaitingVerdict && !(runner.selfChecked && runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE))
        if (row) Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            CompositionLocalProvider(LocalButtonFill provides Modifier.weight(1f)) { FooterButtons(side = true) }
        }
        else Column(verticalArrangement = Arrangement.spacedBy(8.dp)) { FooterButtons(side = true) }
    }

    @Composable
    fun FooterButtons(side: Boolean) {
        val small = side
        val skipLabel = if (side) "Salta" else if (onScreen) "Salta aquest pas" else "Continua sense comprovar"
        when (val s = step) {
            is Step.Look -> PrimaryButton("Continua", small) { runner.advance() }
            is Step.Listen -> {
                if (side) {
                    SecondaryButton(null, small, Icons.Filled.PlayArrow, enabled = !runner.isPlaying, width = 64.dp, description = "Torna-ho a escoltar") { runner.playExample() }
                } else {
                    SecondaryButton(if (runner.isPlaying) "Sonant…" else "Torna-ho a escoltar", small, Icons.Filled.PlayArrow, enabled = !runner.isPlaying) { runner.playExample() }
                }
                PrimaryButton(if (nextIsPlay) "Ara jo" else "Continua", small) { runner.advance() }
            }
            is Step.Play -> if (!runner.stepComplete) SkipButton(skipLabel, small)
            is Step.Rhythm -> {
                if (runner.awaitingVerdict) {
                    PrimaryButton("Sí, ha sortit bé", small, enabled = !runner.isPlaying) { runner.selfVerdict(true) }
                    SecondaryButton("Encara no", small, enabled = !runner.isPlaying) { runner.selfVerdict(false) }
                    SkipButton(if (runner.isPlaying) "Sonant…" else "Escolta l'exemple", small, enabled = !runner.isPlaying) { runner.playExample() }
                } else if (!runner.stepComplete) {
                    val busy = runner.rhythmPhase != LessonRunner.RhythmPhase.IDLE || runner.isPlaying
                    PrimaryButton(if (busy) "Sonant…" else if (runner.mood == LessonRunner.Mood.WRONG) "Torna-hi" else "Comença", small, Icons.Filled.AvTimer, enabled = !busy) { runner.startRhythm() }
                    if (runner.selfChecked && runner.rhythmPhase == LessonRunner.RhythmPhase.IDLE) {
                        SecondaryButton(if (runner.isPlaying) "Sonant…" else "Escolta l'exemple", small, Icons.Filled.PlayArrow, enabled = !runner.isPlaying) { runner.playExample() }
                    }
                    SkipButton(skipLabel, small)
                }
            }
        }
    }

    @Composable
    fun SkipButton(label: String, small: Boolean, enabled: Boolean = true, action: () -> Unit = { runner.skip() }) {
        Box(Modifier.heightIn(min = if (small) 36.dp else 44.dp).clip(RoundedCornerShape(8.dp)).clickable(enabled = enabled, onClick = action).padding(horizontal = 8.dp), contentAlignment = Alignment.Center) {
            Text(label, fontSize = if (small) 15.sp else 17.sp, color = Theme.soft, maxLines = 1)
        }
    }

    val nextIsPlay: Boolean
        get() {
            val next = runner.stepIndex + 1
            if (next >= runner.steps.size) return false
            val s = runner.steps[next]
            return s is Step.Play || s is Step.Rhythm
        }

    // Final.

    @Composable
    fun ColumnScope.Finished() {
        val next = course.lessonAfter(lesson)
        val title = if (lesson.isPiece && runner.skipped == 0) (if (lesson.number == 8) "Has tocat la teva primera peça." else "Has tocat la peça sencera.")
        else if (runner.skipped > 0) "Lliçó recorreguda." else "Lliçó acabada."
        Column(
            Modifier.weight(1f).fillMaxWidth().padding(horizontal = 22.dp).padding(bottom = 14.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(if (compact) 10.dp else 22.dp),
        ) {
            Spacer(Modifier.weight(1f))
            val done = @Composable { modifier: Modifier ->
                Column(modifier, horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(if (compact) 8.dp else 22.dp)) {
                    // El personatge balla.
                    Guide(GuideMood.DANCE, size = if (compact) 34.dp else 64.dp)
                    Text(title, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = if (compact) 24.sp else 34.sp, color = Theme.ink, textAlign = TextAlign.Center)
                    Text(lesson.title, fontFamily = Theme.serif, fontSize = 20.sp, color = Theme.soft, textAlign = TextAlign.Center)
                    LessonStars(lesson)
                    if (runner.skipped > 0) {
                        Text(
                            if (runner.skipped == 1) "Un pas l'has saltat sense comprovar. Quan puguis, torna-hi."
                            else "${runner.skipped} passos els has saltat sense comprovar. Quan puguis, torna-hi.",
                            fontSize = if (compact) 15.sp else 17.sp, color = Theme.soft, textAlign = TextAlign.Center,
                        )
                    }
                }
            }
            // Apaïsat, la lliçó que ve va al costat: a sota no hi cabria.
            if (compact) Row(Modifier.widthIn(max = 900.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                done(Modifier.weight(1f))
                if (next != null) NextCard(next, Modifier.weight(1f))
            }
            else Column(Modifier.widthIn(max = 640.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(22.dp)) {
                done(Modifier.fillMaxWidth())
                if (next != null) NextCard(next, Modifier.fillMaxWidth())
            }
            Spacer(Modifier.weight(1f))
            val buttons = @Composable {
                if (next != null) {
                    SecondaryButton("Torna al curs", false, onClick = onClose)
                    // Si la següent és d'un nivell tancat, el botó porta a la pantalla de compra.
                    PrimaryButton(if (isUnlocked(next)) "Comença la següent" else "Desbloqueja el nivell ${course.levelOf(next)}", false) { onNext(next) }
                } else {
                    PrimaryButton("Torna al curs", false, onClick = onClose)
                }
            }
            if (compact) Row(Modifier.widthIn(max = 900.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                CompositionLocalProvider(LocalButtonFill provides Modifier.weight(1f)) { buttons() }
            }
            else Column(Modifier.widthIn(max = 640.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) { buttons() }
        }
    }

    /** La lliçó que ve: què s'hi aprèn i quant costarà, perquè se sàpiga abans de començar-la. */
    @Composable
    fun NextCard(next: Lesson, modifier: Modifier) = GoalCard(next, modifier, heading = "LA SEGÜENT · LLIÇÓ ${next.number}")

    // Inici.

    /** Abans del primer pas: què s'hi aprèn i quant costarà, perquè se sàpiga a què s'enfronta des del principi. */
    @Composable
    fun ColumnScope.Intro(onStart: () -> Unit) {
        Box(
            Modifier.padding(horizontal = 14.dp).size(44.dp, if (compact) 36.dp else 44.dp).clickable(onClick = onClose)
                .semantics { contentDescription = "Tanca la lliçó" },
            contentAlignment = Alignment.Center,
        ) {
            Icon(Icons.Filled.Close, null, tint = Theme.ink)
        }
        Column(
            Modifier.weight(1f).fillMaxWidth().padding(horizontal = 22.dp).padding(bottom = 14.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(if (compact) 10.dp else 22.dp),
        ) {
            Spacer(Modifier.weight(1f))
            val stage = course.stages.firstOrNull { s -> s.lessons.any { it.id == lesson.id } }
            val titles = @Composable { modifier: Modifier ->
                Column(modifier, horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(if (compact) 6.dp else 10.dp)) {
                    // El personatge saluda.
                    Guide(GuideMood.HELLO, size = if (compact) 30.dp else 52.dp)
                    Text(if (lesson.isPiece) "LLIÇÓ ${lesson.number} · PEÇA" else "LLIÇÓ ${lesson.number}", fontSize = 13.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.8.sp, color = Theme.brassDark)
                    Text(lesson.title, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = if (compact) 28.sp else 34.sp, color = Theme.ink, textAlign = TextAlign.Center)
                    if (stage != null) Text("Etapa ${stage.id} · ${stage.title}", fontFamily = Theme.serif, fontSize = 18.sp, color = Theme.soft, textAlign = TextAlign.Center)
                }
            }
            // Apaïsat, l'objectiu i l'esforç van al costat.
            if (compact) Row(Modifier.widthIn(max = 900.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                titles(Modifier.weight(1f))
                GoalCard(lesson, Modifier.weight(1f))
            }
            else Column(Modifier.widthIn(max = 640.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(22.dp)) {
                titles(Modifier.fillMaxWidth())
                GoalCard(lesson, Modifier.fillMaxWidth())
            }
            Spacer(Modifier.weight(1f))
            val buttons = @Composable {
                SecondaryButton("Torna al curs", false, onClick = onClose)
                PrimaryButton("Comença", false, onClick = onStart)
            }
            if (compact) Row(Modifier.widthIn(max = 900.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                CompositionLocalProvider(LocalButtonFill provides Modifier.weight(1f)) { buttons() }
            }
            else Column(Modifier.widthIn(max = 640.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) { buttons() }
        }
    }

    /** L'objectiu i l'esforç d'una lliçó: a l'inici d'aquesta i, de la següent, al final. */
    @Composable
    fun GoalCard(l: Lesson, modifier: Modifier, heading: String? = null) {
        Column(
            modifier.background(Theme.card, RoundedCornerShape(16.dp)).padding(if (compact) 14.dp else 18.dp)
                .semantics(mergeDescendants = true) {},
            verticalArrangement = Arrangement.spacedBy(if (compact) 4.dp else 6.dp),
        ) {
            if (heading != null) {
                Text(heading, fontSize = 12.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.8.sp, color = Theme.brassDark)
                Text(l.title, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 20.sp, color = Theme.ink)
            }
            val size = if (compact) 15.sp else 17.sp
            Text(
                androidx.compose.ui.text.buildAnnotatedString {
                    pushStyle(androidx.compose.ui.text.SpanStyle(fontWeight = FontWeight.SemiBold, color = Theme.ink)); append("Objectiu: "); pop()
                    append(l.goal)
                },
                fontSize = size, color = Theme.soft,
            )
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Esforç:", fontSize = size, fontWeight = FontWeight.SemiBold, color = Theme.ink)
                EffortDots(l.effort)
                Text(effortWord(l.effort), fontSize = size, color = Theme.soft)
            }
            Text(
                androidx.compose.ui.text.buildAnnotatedString {
                    pushStyle(androidx.compose.ui.text.SpanStyle(fontWeight = FontWeight.SemiBold, color = Theme.ink)); append("Durada: "); pop()
                    append("${l.steps(runner.instrument).size} passos · uns ${l.minutes} minuts")
                },
                fontSize = size, color = Theme.soft,
            )
            val (got, max) = progress.total(l, runner.instrument)
            if (max > 0) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Estrelles:", fontSize = size, fontWeight = FontWeight.SemiBold, color = Theme.ink)
                Icon(if (got > 0) Icons.Filled.Star else Icons.Filled.StarBorder, null, tint = Theme.brass, modifier = Modifier.size(18.dp))
                Text("$got de $max", fontSize = size, color = Theme.soft)
            }
        }
    }
}

/** Tres estrelles, plenes les guanyades. */
@Composable
fun StarRow(stars: Int, size: Dp, modifier: Modifier = Modifier) {
    Row(modifier, horizontalArrangement = Arrangement.spacedBy(size * 0.2f)) {
        for (star in 1..3) Icon(
            if (star <= stars) Icons.Filled.Star else Icons.Filled.StarBorder, null,
            tint = if (star <= stars) Theme.brass else Theme.line, modifier = Modifier.size(size),
        )
    }
}

/** Quant costa una lliçó, amb tres punts: un, dos o tres de plens. */
@Composable
fun EffortDots(effort: Int) {
    Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        for (dot in 1..3) Box(Modifier.size(9.dp).background(if (dot <= effort) Theme.brass else Theme.line, CircleShape))
    }
}

/** Quan el que hi ha dins d'una llista no hi cap, una ombra a baix diu que n'hi ha més. */
@Composable
fun MoreBelow(scroll: ScrollState, modifier: Modifier, active: Boolean = true, small: Boolean = false) {
    if (!active || !scroll.canScrollForward) return
    Box(modifier.fillMaxWidth().height(if (small) 14.dp else 34.dp).background(Brush.verticalGradient(listOf(Theme.paper.copy(alpha = 0f), Theme.paper))), contentAlignment = Alignment.BottomCenter) {
        if (!small) Icon(Icons.Filled.KeyboardArrowDown, null, tint = Theme.soft)
    }
}

@Composable
fun PrimaryButton(label: String, small: Boolean, icon: ImageVector? = null, enabled: Boolean = true, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val shape = RoundedCornerShape(18.dp)
    val tint = LocalLevelTint.current
    Row(
        modifier.fillMaxWidthIfColumn().heightIn(min = if (small) 44.dp else 56.dp).clip(shape)
            .background(if (enabled) tint else tint.copy(alpha = 0.25f), shape)
            .clickable(enabled = enabled, onClick = onClick).padding(horizontal = 14.dp),
        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically,
    ) {
        if (icon != null) { Icon(icon, null, tint = Theme.card, modifier = Modifier.size(20.dp)); Spacer(Modifier.width(8.dp)) }
        Text(label, color = Theme.card, fontSize = if (small) 17.sp else 20.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
fun SecondaryButton(
    label: String?, small: Boolean, icon: ImageVector? = null, enabled: Boolean = true, width: Dp? = null,
    description: String? = null, modifier: Modifier = Modifier, onClick: () -> Unit,
) {
    val shape = RoundedCornerShape(18.dp)
    var m = modifier
    m = if (width != null) m.width(width) else m.fillMaxWidthIfColumn()
    Row(
        m.heightIn(min = if (small) 44.dp else 56.dp).clip(shape).background(Theme.card, shape)
            .border(1.5.dp, Theme.ink.copy(alpha = 0.35f), shape).clickable(enabled = enabled, onClick = onClick)
            .padding(horizontal = 14.dp).semantics { if (description != null) contentDescription = description },
        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically,
    ) {
        val tint = Theme.ink.copy(alpha = if (enabled) 1f else 0.4f)
        if (icon != null) Icon(icon, null, tint = tint, modifier = Modifier.size(20.dp))
        if (icon != null && label != null) Spacer(Modifier.width(8.dp))
        if (label != null) Text(label, color = tint, fontSize = if (small) 17.sp else 20.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

/** Com s'estira un botó: a tota l'amplada si van un sota l'altre; en una fila, es reparteixen el lloc. */
val LocalButtonFill = compositionLocalOf<Modifier> { Modifier.fillMaxWidth() }

@Composable
private fun Modifier.fillMaxWidthIfColumn(): Modifier = this.then(LocalButtonFill.current)
