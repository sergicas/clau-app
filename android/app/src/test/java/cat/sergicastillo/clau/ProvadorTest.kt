package cat.sergicastillo.clau

import android.content.Intent
import android.os.SystemClock
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.LooperMode
import org.robolectric.shadows.ShadowLog
import org.robolectric.shadows.ShadowLooper
import java.util.concurrent.TimeUnit

/** L'alumne de dins de l'app (el que fa servir `proves/fold.sh` al telèfon) acaba les lliçons i diu on és a cada pas. */
@RunWith(RobolectricTestRunner::class)
@LooperMode(LooperMode.Mode.PAUSED)
@Config(sdk = [34])
class ProvadorTest {
    @Before fun clock() { Clock.source = { SystemClock.uptimeMillis() / 1000.0 } }
    @After fun realClock() { Clock.source = { System.nanoTime() / 1e9 } }

    private fun lines() = ShadowLog.getLogsForTag("Clau-prova").map { it.msg }

    @Test fun recorre() {
        for (number in listOf(1, 26, 64)) {
            ShadowLog.clear()
            val intent = Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
                .putExtra("prova", true).putExtra("mut", true).putExtra("llico", number)
                .putExtra("instrument", "pantalla").putExtra("toca", "pantalla")
            ActivityScenario.launch<MainActivity>(intent).use {
                var waited = 0
                while (lines().none { it.startsWith("FI ") } && waited < 20 * 60 * 50) {
                    ShadowLooper.idleMainLooper(20, TimeUnit.MILLISECONDS)
                    waited++
                }
            }
            val log = lines()
            println(log.joinToString("\n"))
            val steps = MainActivity.current!!.steps.size
            assertTrue("L$number: ${log.lastOrNull()}", log.any { it == "FI L$number acabada, 0 passos saltats" })
            assertTrue("L$number: hi ha MAL", log.none { it.startsWith("MAL") })
            assertTrue("L$number: falten passos", log.count { it.startsWith("PAS ") } == steps)
        }
    }
}
