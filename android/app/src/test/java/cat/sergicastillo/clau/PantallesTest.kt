package cat.sergicastillo.clau

import android.content.Intent
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.hasScrollToNodeAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performScrollToNode
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import com.github.takahirom.roborazzi.captureRoboImage
import org.junit.Assume.assumeTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Dibuixa l'app a les mides del Galaxy Z Fold 7 i en desa les captures a `build/captures/`.
 * Tancat: la pantalla de fora (411 × 960 dp). Obert: la de dins (750 × 832 dp), sense la barra d'estat ni la de navegació,
 * que al Fold se'n mengen uns 40 dp, dret o de costat, perquè les captures mostrin el lloc que hi ha de debò.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class PantallesTest {
    @get:Rule val compose = createEmptyComposeRule()

    private val sizes = listOf(
        "tancat-dret" to "w411dp-h960dp-port-xxhdpi",
        "tancat-costat" to "w960dp-h411dp-land-xxhdpi",
        "obert-dret" to "w750dp-h790dp-port-xxhdpi",
        "obert-costat" to "w832dp-h710dp-land-xxhdpi",
        // Un mòbil Android petit, com els que fa servir molta gent.
        "petit-dret" to "w360dp-h640dp-port-xxhdpi",
        // Un mòbil corrent de 360 × 780, sense les barres del sistema.
        "mitja-dret" to "w360dp-h720dp-port-xxhdpi",
    )

    /** Les lliçons i els passos que es miren: un de cada mena. */
    private val shots = listOf(
        Triple(0, 0, "pantalla"),   // el curs
        Triple(1, 1, "pantalla"),   // mira, amb dibuix
        Triple(1, 3, "pantalla"),   // toca
        Triple(64, 4, "pantalla"),  // toca a temps, dues mans
        Triple(64, 10, "pantalla"), // escolta
        Triple(30, 2, "pantalla"),
        Triple(64, 4, "piano"),     // amb un piano de debò
    )

    private fun shoot(size: Pair<String, String>) {
        RuntimeEnvironment.setQualifiers(size.second)
        for ((lesson, step, instrument) in shots) {
            val intent = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
                .putExtra("prova", true).putExtra("mut", true)
                .putExtra("llico", lesson).putExtra("pas", step).putExtra("instrument", instrument)
            ActivityScenario.launch<MainActivity>(intent).use {
                compose.waitForIdle()
                val name = if (lesson == 0) "curs" else "l$lesson-p$step-$instrument"
                compose.onRoot().captureRoboImage("build/captures/${size.first}/$name.png")
            }
        }
    }

    /**
     * Les captures per a la fitxa de Google Play: un telèfon de 411 × 820 dp (1233 × 2460 px: Google Play no vol més de 2 a 1), amb sis lliçons fetes.
     * Surten a `build/captures/botiga/`.
     */
    @Test fun botiga() {
        RuntimeEnvironment.setQualifiers("w411dp-h820dp-port-xxhdpi")
        val shots = listOf(Triple(0, 0, "1-curs"), Triple(0, -1, "2-mapa"), Triple(24, 4, "3-llegir"), Triple(40, 3, "4-escolta"), Triple(64, 4, "5-dues-mans"))
        for ((lesson, step, name) in shots) {
            val intent = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
                .putExtra("prova", true).putExtra("mut", true).putExtra("fetes", 6)
                .putExtra("llico", lesson).putExtra("pas", maxOf(step, 0)).putExtra("instrument", "pantalla")
            ActivityScenario.launch<MainActivity>(intent).use {
                compose.waitForIdle()
                if (step < 0) {
                    compose.onNode(hasScrollToNodeAction()).performScrollToNode(hasText("Els cinc dits"))
                    compose.waitForIdle()
                }
                compose.onRoot().captureRoboImage("build/captures/botiga/$name.png")
            }
        }
    }

    /** El mapa del curs, amb les cinc primeres lliçons fetes: a l'etapa 1 i a l'etapa 2. */
    @Test fun mapa() {
        RuntimeEnvironment.setQualifiers(sizes[0].second)
        val intent = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
            .putExtra("prova", true).putExtra("mut", true).putExtra("llico", 0).putExtra("fetes", 5)
        ActivityScenario.launch<MainActivity>(intent).use {
            compose.waitForIdle()
            for ((stage, name) in listOf("Etapa 1 ·" to "mapa-1", "Etapa 2 ·" to "mapa-2")) {
                compose.onNode(hasScrollToNodeAction()).performScrollToNode(hasText(stage, substring = true))
                compose.waitForIdle()
                compose.onRoot().captureRoboImage("build/captures/${sizes[0].first}/$name.png")
            }
        }
    }

    /**
     * Una captura de cada pas de les lliçons que diu `-Pllicons=64,65` (o `totes`), a les quatre mides, a
     * `build/captures/llicons/<mida>/lNN-pMM.png`. Sense `-Pllicons`, no fa res.
     */
    @Test fun llicons() {
        val wanted = System.getProperty("clau.llicons").orEmpty()
        assumeTrue(wanted.isNotBlank())
        val course = Course.parse(java.io.File("src/main/assets/curs.json").readText())
        val numbers = if (wanted == "totes") course.allLessons.map { it.number } else wanted.split(",").map { it.trim().toInt() }
        for ((name, qualifiers) in sizes) {
            RuntimeEnvironment.setQualifiers(qualifiers)
            for (number in numbers) {
                // L'inici de la lliçó, amb l'objectiu i l'esforç.
                val start = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
                    .putExtra("prova", true).putExtra("mut", true).putExtra("llico", number).putExtra("instrument", "pantalla").putExtra("inici", true)
                ActivityScenario.launch<MainActivity>(start).use {
                    compose.waitForIdle()
                    compose.onRoot().captureRoboImage("build/captures/llicons/$name/l%02d-p00.png".format(number))
                }
                val intent = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
                    .putExtra("prova", true).putExtra("mut", true).putExtra("llico", number).putExtra("instrument", "pantalla")
                ActivityScenario.launch<MainActivity>(intent).use {
                    compose.waitForIdle()
                    val runner = MainActivity.current!!
                    for (index in runner.steps.indices) {
                        compose.runOnUiThread { runner.goTo(index) }
                        compose.waitForIdle()
                        compose.onRoot().captureRoboImage("build/captures/llicons/$name/l%02d-p%02d.png".format(number, index + 1))
                    }
                    // El final, amb la lliçó que ve (saltant l'últim pas, perquè surti també l'avís dels passos saltats).
                    compose.runOnUiThread { runner.skip() }
                    compose.waitForIdle()
                    compose.onRoot().captureRoboImage("build/captures/llicons/$name/l%02d-p%02d.png".format(number, runner.steps.size + 1))
                }
            }
        }
    }

    @Test fun tancatDret() = shoot(sizes[0])
    @Test fun tancatCostat() = shoot(sizes[1])
    @Test fun obertDret() = shoot(sizes[2])
    @Test fun obertCostat() = shoot(sizes[3])
}
