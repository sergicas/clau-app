package cat.sergicastillo.clau

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Map
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Què vol fer qui obre la pantalla de compra: desbloquejar un nivell (3, 4 o 5) o restaurar les compres. */
sealed interface PurchaseRequest {
    data class Level(val number: Int) : PurchaseRequest
    data object Restore : PurchaseRequest
}

/**
 * La pantalla de compra, com a l'iPhone. Abans de res, la barrera per a adults: Clau és per a nens, i comprar o
 * restaurar compres ho ha de fer un adult. Després, què inclou el nivell, el preu de Google Play i el botó de comprar.
 */
@Composable
fun PurchaseScreen(request: PurchaseRequest, course: Course, store: Store, onDone: () -> Unit) {
    var adultChecked by remember { mutableStateOf(false) }
    BackHandler(onBack = onDone)
    // Si es compra (o un pare o mare aprova una compra pendent), la pantalla es tanca sola.
    if (request is PurchaseRequest.Level) {
        LaunchedEffect(store.owned) { if (store.isUnlocked(request.number) && adultChecked) onDone() }
    }
    Box(Modifier.fillMaxSize().background(Theme.paper).safeDrawingPadding().imePadding()) {
        Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp, vertical = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Column(Modifier.widthIn(max = 560.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(20.dp)) {
                Row(Modifier.fillMaxWidth()) {
                    Box(Modifier.weight(1f))
                    Box(
                        Modifier.size(48.dp).clip().clickable(onClick = onDone).testTag("tanca-compra").semantics { contentDescription = "Tanca" },
                        contentAlignment = Alignment.Center,
                    ) { Icon(Icons.Filled.Close, null, tint = Theme.ink) }
                }
                if (!adultChecked) ParentalGate { adultChecked = true }
                else when (request) {
                    is PurchaseRequest.Level -> LevelOffer(request.number, course, store, onDone)
                    PurchaseRequest.Restore -> RestoreOffer(store)
                }
            }
        }
    }
}

private fun Modifier.clip() = this.then(Modifier.background(Theme.paper, CircleShape))

@Composable
private fun LevelOffer(number: Int, course: Course, store: Store, onDone: () -> Unit) {
    val level = course.levels.firstOrNull { it.number == number }
    val stages = course.stages.filter { level?.contains(it.id) == true }
    val lessons = stages.flatMap { it.lessons }
    val pieces = lessons.filter { it.isPiece }.map { it.title }
    val activity = LocalContext.current as? Activity
    var message by remember { mutableStateOf<String?>(null) }
    var waiting by remember { mutableStateOf(false) }

    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp), modifier = Modifier.semantics(mergeDescendants = true) { heading() }) {
        Box(Modifier.size(56.dp).background(Theme.level(number), CircleShape), contentAlignment = Alignment.Center) {
            Icon(Icons.Filled.Lock, null, tint = Theme.card, modifier = Modifier.size(26.dp))
        }
        Column {
            Text("Nivell $number", fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = Theme.soft)
            Text(level?.title ?: "", fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 32.sp, color = Theme.ink)
        }
    }
    Text(level?.summary ?: "", fontSize = 19.sp, color = Theme.ink)
    Column(
        Modifier.fillMaxWidth().background(Theme.card, RoundedCornerShape(18.dp)).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Map, null, tint = Theme.ink, modifier = Modifier.size(20.dp))
            Text("${lessons.size} lliçons en ${stages.size} etapes", fontSize = 17.sp, color = Theme.ink)
        }
        for (stage in stages) Text("• Etapa ${stage.id}: ${stage.title}", fontSize = 17.sp, color = Theme.soft)
        if (pieces.isNotEmpty()) Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Icon(Icons.Filled.MusicNote, null, tint = Theme.ink, modifier = Modifier.size(20.dp))
            Text("Peces: " + pieces.joinToString(", "), fontSize = 17.sp, color = Theme.ink)
        }
    }

    if (store.isUnlocked(number)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.CheckCircle, null, tint = Theme.sage)
            Text("Ja el tens desbloquejat.", fontSize = 18.sp, fontWeight = FontWeight.SemiBold, color = Theme.sage)
        }
        return
    }

    // El que respon Google Play després de la finestra de compra.
    LaunchedEffect(store.lastOutcome) {
        if (!waiting) return@LaunchedEffect
        when (store.lastOutcome) {
            Store.Outcome.PURCHASED -> onDone()
            Store.Outcome.PENDING -> message = "La compra està pendent d'aprovació. Quan s'aprovi, el nivell s'obrirà sol."
            Store.Outcome.FAILED -> message = "No s'ha pogut fer la compra. Torna-ho a provar d'aquí a una estona."
            Store.Outcome.CANCELLED, null -> {}
        }
        if (store.lastOutcome != null) waiting = false
    }
    val price = store.prices[number]
    LaunchedEffect(Unit) { if (price == null) store.start() }
    Box(Modifier.testTag("compra-nivell-$number")) {
        androidx.compose.runtime.CompositionLocalProvider(LocalLevelTint provides Theme.level(number)) { CompositionLocalButton {
            PrimaryButton(if (price != null) "Desbloqueja per $price" else "Desbloqueja", false, enabled = price != null && !waiting) {
                message = null
                waiting = activity != null && store.buy(activity, number)
                if (!waiting) message = "No s'ha pogut obrir la compra de Google Play. Torna-ho a provar d'aquí a una estona."
            }
        } }
    }
    if (price == null) Text(
        if (store.loadFailed) "Ara no es pot connectar amb Google Play. Torna-ho a provar d'aquí a una estona." else "Connectant amb Google Play…",
        fontSize = 15.sp, color = Theme.soft,
    )
    Text(
        "Compra única: el nivell queda desbloquejat per sempre en tots els aparells amb el mateix compte de Google Play. No és cap subscripció.",
        fontSize = 14.sp, color = Theme.soft,
    )
    RestoreButton(store) { message = it }
    message?.let { Text(it, Modifier.testTag("missatge-compra"), fontSize = 17.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink) }
}

@Composable
private fun RestoreOffer(store: Store) {
    var message by remember { mutableStateOf<String?>(null) }
    Text("Restaura les compres", Modifier.semantics { heading() }, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 32.sp, color = Theme.ink)
    Text(
        "Si ja havies desbloquejat algun nivell amb aquest compte de Google Play, en aquest aparell o en un altre, es tornarà a obrir.",
        fontSize = 17.sp, color = Theme.ink,
    )
    RestoreButton(store) { message = it }
    message?.let { Text(it, Modifier.testTag("missatge-compra"), fontSize = 17.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink) }
}

@Composable
private fun RestoreButton(store: Store, onMessage: (String) -> Unit) {
    var busy by remember { mutableStateOf(false) }
    Box(Modifier.testTag("restaura-compres")) {
        CompositionLocalButton {
            SecondaryButton("Restaura les compres", false, enabled = !busy) {
                busy = true
                store.start()
                store.refresh { ok ->
                    val levels = Store.productIds.keys.sorted().filter { store.isUnlocked(it) }
                    onMessage(
                        when {
                            !ok -> "No s'ha pogut connectar amb Google Play. Torna-ho a provar d'aquí a una estona."
                            levels.isEmpty() -> "No hi ha cap compra per restaurar amb aquest compte."
                            else -> "Fet. Tens desbloquejat: " + levels.joinToString(", ") { "nivell $it" } + "."
                        },
                    )
                    busy = false
                }
            }
        }
    }
}

/** Els botons de la pantalla de compra ocupen tota l'amplada. */
@Composable
private fun CompositionLocalButton(content: @Composable () -> Unit) {
    androidx.compose.runtime.CompositionLocalProvider(LocalButtonFill provides Modifier.fillMaxWidth(), content = content)
}

/**
 * La barrera per a adults: una multiplicació escrita amb lletres, que un nen petit no sap llegir ni fer i que canvia
 * cada vegada. Fins que no es respon bé, no es veu ni el preu ni cap botó de comprar.
 */
@Composable
fun ParentalGate(onPass: () -> Unit) {
    val words = mapOf(3 to "tres", 4 to "quatre", 5 to "cinc", 6 to "sis", 7 to "set", 8 to "vuit", 9 to "nou")
    var a by remember { mutableIntStateOf((3..9).random()) }
    var b by remember { mutableIntStateOf((3..9).random()) }
    var answer by remember { mutableStateOf("") }
    var wrong by remember { mutableStateOf(false) }
    val check = {
        if (answer.trim().toIntOrNull() == a * b) onPass()
        else {
            wrong = true
            answer = ""
            a = (3..9).random()
            b = (3..9).random()
        }
    }
    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("PER A ADULTS", fontSize = 15.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.2.sp, color = Theme.soft)
        Text("Demana-ho a un adult", Modifier.semantics { heading() }, fontFamily = Theme.serif, fontWeight = FontWeight.SemiBold, fontSize = 32.sp, color = Theme.ink)
        Text("Per continuar, un adult ha de respondre aquesta pregunta.", fontSize = 17.sp, color = Theme.ink)
        Text("Quant fa ${words[a]} per ${words[b]}?", Modifier.testTag("barrera-pregunta"), fontSize = 24.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink)
        OutlinedTextField(
            value = answer,
            onValueChange = { text -> answer = text.filter { it.isDigit() }.take(3) },
            modifier = Modifier.fillMaxWidth().testTag("barrera-resposta"),
            placeholder = { Text("Resposta") },
            singleLine = true,
            textStyle = TextStyle(fontSize = 24.sp, color = Theme.ink),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.NumberPassword, imeAction = ImeAction.Done),
            keyboardActions = KeyboardActions(onDone = { check() }),
        )
        if (wrong) Text("No és correcte. Aquí en tens una altra.", Modifier.testTag("barrera-error"), fontSize = 16.sp, fontWeight = FontWeight.SemiBold, color = Theme.terra)
        Box(Modifier.testTag("barrera-continua")) {
            CompositionLocalButton { PrimaryButton("Continua", false, enabled = answer.isNotBlank()) { check() } }
        }
    }
}

/** Un botó petit per restaurar les compres, al final de la llista del curs. */
@Composable
fun RestoreLink(onClick: () -> Unit) {
    Row(
        Modifier.heightIn(min = 48.dp).border(1.5.dp, Theme.ink.copy(alpha = 0.3f), RoundedCornerShape(14.dp)).clickable(onClick = onClick)
            .padding(horizontal = 16.dp).testTag("restaura-compres-curs"),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text("Restaura les compres", fontSize = 16.sp, fontWeight = FontWeight.SemiBold, color = Theme.ink)
    }
}
