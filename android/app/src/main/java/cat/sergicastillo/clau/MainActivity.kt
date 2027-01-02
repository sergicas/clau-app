package cat.sergicastillo.clau

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.core.content.ContextCompat

class MainActivity : ComponentActivity() {
    private val audio = AudioEngine()
    private lateinit var midi: MidiInput
    private lateinit var store: Store

    private val permission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        audio.permissionAnswered(granted)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        // Les proves automàtiques obren l'app amb «prova»: no desa el progrés i obre la lliçó que diuen.
        val test = intent.getBooleanExtra("prova", false)
        val prefs = getSharedPreferences(if (test) "prova" else "clau", MODE_PRIVATE)
        if (test) prefs.edit().clear().apply()

        val course = Course.parse(assets.open("curs.json").bufferedReader().use { it.readText() })
        val progress = LessonProgress(prefs, course)
        // Les proves del mapa en demanen unes quantes de fetes («fetes»: quantes, des de la primera).
        if (test) course.allLessons.take(intent.getIntExtra("fetes", 0)).forEach { progress.complete(it) }
        midi = MidiInput(this)
        // Les compres. A la versió de proves (DEBUG) amb «prova», tot és obert, tret que la prova digui «compres»
        // (les proves de les compres). A la versió de debò, només Google Play obre els nivells 3, 4 i 5.
        val allOpen = BuildConfig.DEBUG && test && !intent.getBooleanExtra("compres", false)
        store = Store(this, everythingOpen = allOpen, offline = test)
        audio.silent = intent.getBooleanExtra("mut", false)

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
            audio.micState = AudioEngine.MicState.GRANTED
        }
        audio.askPermission = { permission.launch(Manifest.permission.RECORD_AUDIO) }

        val startLesson = intent.getIntExtra("llico", 0).let { number -> course.allLessons.firstOrNull { it.number == number } }
        intent.getStringExtra("instrument")?.let { prefs.edit().putString(INSTRUMENT, if (it == "piano") Instrument.REAL.name else Instrument.SCREEN.name).apply() }
        val startStep = intent.getIntExtra("pas", 0)
        // Només a les proves: obrir la lliçó per la pantalla d'inici, per fer-ne la captura.
        val showIntro = intent.getBooleanExtra("inici", false)
        // Només per a l'agent provador-android: l'app recorre sola la lliçó (vegeu Provador.kt).
        val autoplay = intent.getStringExtra("toca")?.takeIf { test }

        setContent {
            MaterialTheme(colorScheme = lightColorScheme(primary = Theme.ink, background = Theme.paper, surface = Theme.card)) {
              androidx.compose.material3.ProvideTextStyle(androidx.compose.ui.text.TextStyle(fontFamily = Theme.rounded)) {
                var instrument by remember { mutableStateOf(Instrument.entries.firstOrNull { it.name == prefs.getString(INSTRUMENT, null) } ?: Instrument.SCREEN) }
                // Una lliçó d'un nivell tancat no s'obre: surt la pantalla de compra (amb la barrera per a adults).
                var purchase by remember { mutableStateOf<PurchaseRequest?>(null) }
                var open by remember { mutableStateOf(startLesson?.takeIf { store.isUnlocked(it, course) }) }
                val openLesson: (Lesson) -> Unit = { lesson ->
                    if (store.isUnlocked(lesson, course)) open = lesson
                    else {
                        open = null
                        purchase = PurchaseRequest.Level(course.levelOf(lesson))
                    }
                }
                val list = rememberLazyListState()

                LaunchedEffect(Unit) { if (!test) midi.start() }
                // Qui endolla un piano el vol tocar: es tria sol.
                LaunchedEffect(midi.connected) {
                    if (midi.connected) {
                        instrument = Instrument.REAL
                        prefs.edit().putString(INSTRUMENT, instrument.name).apply()
                    }
                }

                val lesson = open
                val request = purchase
                if (request != null) {
                    PurchaseScreen(request, course, store) { purchase = null }
                } else if (lesson != null && !store.isUnlocked(lesson, course)) {
                    // Per si de cas: una lliçó tancada no es dibuixa mai.
                    LaunchedEffect(lesson) { open = null }
                } else if (lesson == null) {
                    CourseScreen(
                        course, progress, instrument,
                        onInstrument = {
                            instrument = it
                            prefs.edit().putString(INSTRUMENT, it.name).apply()
                        },
                        midi = midi, listState = list,
                        store = store,
                        onOpen = openLesson,
                        onPurchase = { purchase = it },
                    )
                } else {
                    key(lesson.id) {
                        val runner = remember { LessonRunner(lesson, instrument, prefs) }
                        runner.onStars = { step, stars -> progress.record(lesson, runner.instrument, step, stars) }
                        current = runner
                        LaunchedEffect(Unit) {
                            if (lesson == startLesson && startStep > 0) runner.goTo(startStep - 1)
                            if (lesson == startLesson && autoplay != null) Provador(runner, lesson, autoplay).run()
                        }
                        LessonScreen(
                            lesson, runner, course, audio, midi, progress,
                            onClose = { open = null },
                            onNext = openLesson,
                            isUnlocked = { store.isUnlocked(it, course) },
                            onFinished = { progress.complete(lesson) },
                            // Les proves obren la lliçó directament al pas que volen, sense l'inici (si no demanen «inici»).
                            intro = !(test && lesson == startLesson) || showIntro,
                        )
                    }
                }
            }
          }
            }
    }

    override fun onStart() {
        super.onStart()
        audio.resume()
        // En tornar a l'app, es torna a preguntar a Google Play (una compra pendent pot haver-se aprovat).
        store.start()
    }

    override fun onDestroy() {
        store.end()
        super.onDestroy()
    }

    override fun onStop() {
        audio.pause()
        super.onStop()
    }

    companion object {
        private const val INSTRUMENT = "instrument"

        /** La lliçó oberta, perquè les captures de PantallesTest puguin anar a cada pas. */
        @androidx.annotation.VisibleForTesting
        var current: LessonRunner? = null
    }
}
