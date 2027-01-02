package cat.sergicastillo.clau

import android.content.Intent
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasScrollToNodeAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ActivityScenario
import androidx.test.core.app.ApplicationProvider
import com.github.takahirom.roborazzi.captureRoboImage
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Les compres a Android, com les proves de l'iPhone (`ClauUITests/Compres.swift`): sense comprar, només s'obren els
 * nivells 1 i 2; tota entrada a una lliçó de pagament passa per la barrera per a adults, i el preu només surt després.
 * L'app s'obre amb «compres»: les proves no obren tots els nivells i no es connecten a Google Play (el preu és d'exemple).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class CompresTest {
    @get:Rule val compose = createEmptyComposeRule()

    private fun intent(fetes: Int = 0, llico: Int = 0): Intent {
        MainActivity.current = null
        return intent2(fetes, llico)
    }

    private fun intent2(fetes: Int, llico: Int) =
        Intent(ApplicationProvider.getApplicationContext(), MainActivity::class.java)
            .putExtra("prova", true).putExtra("mut", true).putExtra("compres", true)
            .putExtra("fetes", fetes).putExtra("llico", llico).putExtra("instrument", "pantalla")

    private val numbers = mapOf("tres" to 3, "quatre" to 4, "cinc" to 5, "sis" to 6, "set" to 7, "vuit" to 8, "nou" to 9)

    /** Respon la barrera: llegeix «Quant fa set per vuit?» i hi escriu 56 (o una resposta dolenta). */
    private fun answerGate(right: Boolean = true) {
        val question = compose.onNodeWithTag("barrera-pregunta").fetchSemanticsNode().config[SemanticsProperties.Text].joinToString { it.text }
        val words = Regex("Quant fa (\\w+) per (\\w+)\\?").find(question)!!.groupValues
        val product = numbers[words[1]]!! * numbers[words[2]]!!
        compose.onNodeWithTag("barrera-resposta").performTextInput("${if (right) product else product + 1}")
        compose.onNodeWithText("Continua").performClick()
        compose.waitForIdle()
    }

    private fun openRow(number: Int) {
        val row = hasContentDescription("Lliçó $number,", substring = true)
        compose.onNode(hasScrollToNodeAction()).performScrollToNode(row)
        compose.onNode(row).performClick()
        compose.waitForIdle()
    }

    @Test fun nomesElsNivells1i2SonGratuits() {
        val store = Store(ApplicationProvider.getApplicationContext(), offline = true)
        assertTrue(store.isUnlocked(1))
        assertTrue(store.isUnlocked(2))
        for (level in 3..5) assertFalse(store.isUnlocked(level))
        assertEquals(setOf(3, 4, 5), Store.productIds.keys)
        assertEquals("cat.sergicastillo.clau.level3", Store.productIds[3])
        assertEquals("cat.sergicastillo.clau.level4", Store.productIds[4])
        assertEquals("cat.sergicastillo.clau.level5", Store.productIds[5])
        // Les lliçons: de la 53 a la 89 són de pagament; de l'1 a la 52, no.
        val course = Course.parse(java.io.File("src/main/assets/curs.json").readText())
        val paid = course.allLessons.filterNot { store.isUnlocked(it, course) }.map { it.number }
        assertEquals((53..89).toList(), paid)
    }

    @Test fun unaLliçoDePagamentDemanaLaBarrera() {
        RuntimeEnvironment.setQualifiers("w411dp-h960dp-port-xxhdpi")
        ActivityScenario.launch<MainActivity>(intent()).use {
            compose.waitForIdle()
            openRow(53)
            // No s'ha obert la lliçó: surt la barrera, i encara no hi ha cap preu ni botó de comprar.
            compose.onNodeWithText("Demana-ho a un adult").assertExists()
            compose.onNodeWithTag("compra-nivell-3").assertDoesNotExist()
            compose.onRoot().captureRoboImage("build/captures/compres/barrera.png")
            // Una resposta dolenta no deixa passar i en surt una altra.
            answerGate(right = false)
            compose.onNodeWithTag("barrera-error").assertExists()
            compose.onNodeWithTag("compra-nivell-3").assertDoesNotExist()
            // La bona ensenya què inclou el nivell i el preu.
            answerGate()
            compose.onNodeWithText("Desbloqueja per 2,95 €").assertExists()
            compose.onNodeWithText("No és cap subscripció", substring = true).assertExists()
            compose.onRoot().captureRoboImage("build/captures/compres/nivell-3.png")
            // Tanca: torna al curs, sense lliçó oberta.
            compose.onNodeWithTag("tanca-compra").performClick()
            compose.waitForIdle()
            assertNull(MainActivity.current)
        }
    }

    @Test fun laLliço52EsGratuita() {
        ActivityScenario.launch<MainActivity>(intent()).use {
            compose.waitForIdle()
            openRow(52)
            compose.onNodeWithText("Demana-ho a un adult").assertDoesNotExist()
            assertEquals(52, MainActivity.current?.lesson?.number)
        }
    }

    @Test fun obrirLaLliçoDirectamentTampocNoEntra() {
        // Fins i tot demanant la lliçó 53 en obrir l'app, no s'obre.
        ActivityScenario.launch<MainActivity>(intent(llico = 53)).use {
            compose.waitForIdle()
            assertNull(MainActivity.current)
            compose.onNodeWithText("Clau").assertExists()
        }
    }

    @Test fun continuaNoObreUnNivellTancat() {
        RuntimeEnvironment.setQualifiers("w411dp-h960dp-port-xxhdpi")
        ActivityScenario.launch<MainActivity>(intent(fetes = 52)).use {
            compose.waitForIdle()
            compose.onNodeWithText("DESBLOQUEJA EL NIVELL 3").assertExists()
            compose.onRoot().captureRoboImage("build/captures/compres/curs-continua.png")
            compose.onNodeWithTag("continua").performClick()
            compose.waitForIdle()
            compose.onNodeWithText("Demana-ho a un adult").assertExists()
            compose.onRoot().captureRoboImage("build/captures/compres/continua.png")
        }
    }

    @Test fun elNivellTancatTeUnBotoPerDesbloquejar() {
        ActivityScenario.launch<MainActivity>(intent()).use {
            compose.waitForIdle()
            compose.onNode(hasScrollToNodeAction()).performScrollToNode(hasTestTag("desbloqueja-nivell-4"))
            compose.onRoot().captureRoboImage("build/captures/compres/curs-nivell-4.png")
            compose.onNodeWithTag("desbloqueja-nivell-4").performClick()
            compose.waitForIdle()
            answerGate()
            compose.onNodeWithText("Desbloqueja per 2,95 €").assertExists()
            compose.onNodeWithText("Concert", substring = true).assertExists()
        }
    }

    @Test fun restaurarPassaPerLaBarrera() {
        ActivityScenario.launch<MainActivity>(intent()).use {
            compose.waitForIdle()
            compose.onNode(hasScrollToNodeAction()).performScrollToNode(hasTestTag("restaura-compres-curs"))
            compose.onNodeWithTag("restaura-compres-curs").performClick()
            compose.waitForIdle()
            compose.onNodeWithText("Demana-ho a un adult").assertExists()
            compose.onNodeWithTag("restaura-compres").assertDoesNotExist()
            answerGate()
            compose.onNodeWithTag("restaura-compres").assertExists()
            // Sense Google Play (a les proves no s'hi connecta), diu que no s'ha pogut connectar, i no obre res.
            compose.onNode(hasText("Restaura les compres") and hasClickAction()).performClick()
            compose.waitForIdle()
            compose.onNodeWithTag("missatge-compra").assertExists()
            compose.onNodeWithText("No s'ha pogut connectar", substring = true).assertExists()
        }
    }
}
