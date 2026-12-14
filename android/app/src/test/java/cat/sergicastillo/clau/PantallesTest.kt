package cat.sergicastillo.clau

import android.content.Intent
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.onRoot
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import com.github.takahirom.roborazzi.captureRoboImage
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Dibuixa l'app a les mides del Galaxy Z Fold 7 i en desa les captures a `build/captures/`.
 * Tancat: la pantalla de fora (411 × 960 dp). Obert: la de dins (750 × 832 dp).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class PantallesTest {
    @get:Rule val compose = createEmptyComposeRule()

    private val sizes = listOf(
        "tancat-dret" to "w411dp-h960dp-port-xxhdpi",
        "tancat-costat" to "w960dp-h411dp-land-xxhdpi",
        "obert-dret" to "w750dp-h832dp-port-xxhdpi",
        "obert-costat" to "w832dp-h750dp-land-xxhdpi",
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

    @Test fun tancatDret() = shoot(sizes[0])
    @Test fun tancatCostat() = shoot(sizes[1])
    @Test fun obertDret() = shoot(sizes[2])
    @Test fun obertCostat() = shoot(sizes[3])
}
