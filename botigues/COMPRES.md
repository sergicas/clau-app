# Les compres de Clau

**Decisió (confirmada per en Sergi):**
- Clau es descarrega gratis. Els nivells 1 (Inicial) i 2 (Mitjà), lliçons 1 a 52, són gratuïts.
- Els nivells 3 (Avançat, lliçons 53–65), 4 (Concert, 66–77) i 5 (Mestre, 78–89) es desbloquegen cadascun per sempre
  amb una compra única de 2,95 € (preu d'Espanya). No hi ha subscripció.

Qui fa què:
- **Sabrina:** App Store Connect (productes, preus, textos, revisió). No toca el codi.
- **Claude:** el codi, les proves i les captures.
- **En Sergi:** dona el sí final. No s'envia res a Apple ni a Google sense aquest sí.

## iPhone (StoreKit 2)

Productes no consumibles creats per Sabrina a App Store Connect. El codi fa servir aquests identificadors exactes:

| Nivell | Identificador | Lliçons |
|---|---|---|
| 3 · Avançat | `cat.sergicastillo.clau.level3` | 53–65 (etapes 9–11) |
| 4 · Concert | `cat.sergicastillo.clau.level4` | 66–77 (etapes 12–15) |
| 5 · Mestre | `cat.sergicastillo.clau.level5` | 78–89 (etapes 16–19) |

Al codi:
- `Clau/Store.swift`:
  - Els productes, la compra i «Restaura les compres» (`AppStore.sync`).
  - Els drets surten només de `Transaction.currentEntitlements`. Compten les transaccions verificades per StoreKit,
    d'aquests tres productes, que no s'hagin retornat.
  - L'app no desa enlloc cap «comprat» propi.
  - `Transaction.updates` s'escolta des que s'obre l'app. Així arriben les compres aprovades per un adult
    («Demana-ho»), les fetes en un altre aparell i els retorns.
  - El preu és sempre `Product.displayPrice`, el de la botiga del país de qui compra. Si no es pot connectar amb
    l'App Store, el botó de comprar queda desactivat i ho diu.
- `Clau/PurchaseView.swift`:
  - La finestra de compra.
  - Al davant hi ha **la barrera per a adults** (`ParentalGate`): una multiplicació escrita amb lletres («Quant fa
    sis per vuit?») que canvia cada vegada i també quan es falla.
  - Fins que no es respon bé, no es veu ni el preu ni cap botó de comprar o de restaurar.
- `Clau/CourseView.swift`: **l'única porta per obrir una lliçó** és `start(_:)`. Totes les entrades hi passen:
  - la llista de lliçons;
  - la targeta «Continua», que diu «Desbloqueja el nivell 3» quan la lliçó següent és de pagament;
  - el botó «Comença la següent» del final d'una lliçó, que diu «Desbloqueja el nivell 3» en acabar la 52.

  A més, la pantalla de lliçó no s'obre mai si el seu nivell no està desbloquejat
  (`fullScreenCover` → `store.isUnlocked`).
- A la llista, cada nivell de pagament té el botó «Desbloqueja el nivell N» amb el preu. Les seves lliçons hi
  surten, amb un cadenat.
- A baix de tot del curs hi ha «Restaura les compres», també amb la barrera.
- Proves automàtiques:
  - `-tot-obert` obre els cinc nivells, i `-fetes N` marca les N primeres lliçons com a fetes.
  - Només funcionen a les compilacions de proves (`#if DEBUG`). La compilació de la botiga les ignora.
- Versió **1.0, build 3**, a `project.yml`. La build 2, que ja és a App Store Connect, no té les compres i
  **no s'ha d'enviar a revisió**.

### Proves sense cobraments

Primer, proves amb productes de prova locals (`botigues/Clau.storekit`, a l'iPhone per cable):

```bash
xcodebuild -project Clau.xcodeproj -scheme Clau -destination "id=00008140-001154DA2EE3001C" -derivedDataPath build/ddtest -allowProvisioningUpdates test -only-testing:ClauTests
```

`ClauTests/CompresTest.swift` comprova que:
- sense comprar, només s'obren els nivells 1 i 2, i totes les lliçons de pagament estan tancades;
- els identificadors són els d'App Store Connect;
- el preu ve de StoreKit, en euros;
- comprar un nivell només obre aquell nivell;
- la compra es manté en tornar a obrir l'app;
- una compra retornada torna a tancar el nivell;
- amb «Demana-ho», la compra queda pendent i el nivell tancat fins que un adult l'aprova;
- una compra fallida no obre res;
- restaurar recupera les compres.

Després, proves de pantalla a l'iPhone (`ClauUITests/Compres.swift`, `-only-testing:ClauUITests/Compres`):
- Tocar la lliçó 53 no l'obre, i surt la barrera:
  - abans de respondre-la, no hi ha cap botó de comprar;
  - una resposta dolenta no deixa passar;
  - la bona ensenya què inclou el nivell i el preu.
- La lliçó 52, que és gratuïta, s'obre.
- Amb les 52 primeres lliçons fetes, «Continua» diu «Desbloqueja el nivell 3» i porta a la barrera, no a la lliçó.
- «Restaura les compres» també passa per la barrera.
- Treu les captures per a la revisió d'Apple.

**Sandbox amb els productes de debò** (a mà, sense cobrar). Cal una persona amb el telèfon:
1. A App Store Connect, Sabrina crea un compte de proves sandbox (Usuaris i accés → Sandbox).
2. A l'iPhone: Configuració → Desenvolupador → Compte d'Apple de sandbox → entrar-hi amb aquest compte.
3. Instal·lar la build 3 des del Mac (l'app de proves fa servir el sandbox) i, per a cada nivell 3, 4 i 5:
   1. Tocar «Desbloqueja», respondre la pregunta i comprar. Comprovar que el nivell s'obre i els altres no.
   2. Esborrar l'app, tornar-la a instal·lar i tocar «Restaura les compres». Comprovar que es recuperen.
4. Perquè els productes surtin al sandbox, a App Store Connect han d'estar complets (preu, nom, descripció i captura
   de revisió) i l'acord de **Paid Apps** ha d'estar acceptat i actiu (Acords, impostos i banca).

### Captures per a la revisió d'Apple

Una per producte, de la pantalla de compra amb el preu, feta a l'iPhone de debò. Són a `botigues/revisio/`.

**Nota per a la revisió** (App Review Information → Notes). Afegir-la a la nota de `FITXA.md`:
> Levels 1 and 2 are free. Levels 3, 4 and 5 are unlocked with one non-consumable in-app purchase each. Because the app is for children, a parental gate comes before any purchase or restore: it asks a multiplication written in Catalan words (for example, "Quant fa sis per vuit?" means "What is six times eight?"; type 48). To reach a purchase: scroll down to "Nivell 3" and tap "Desbloqueja el nivell 3", or tap any lesson with a lock. "Restaura les compres" is at the bottom of the course list.

## Android (Google Play): fet el 2-1-2027, amb el sí d'en Sergi

En Sergi ho va acordar el 2-1-2027 («Sí, fes-les»): igual que a l'iPhone. **No s'ha creat cap producte a Google Play.** Els ha de crear qui porti Play Console, amb aquestes dades:
- Tres productes únics (no consumibles): `cat.sergicastillo.clau.level3`, `cat.sergicastillo.clau.level4` i `cat.sergicastillo.clau.level5`.
- Preu: 2,95 € a Espanya. Els altres països, convertits per Google.

Què fa el codi (`android/.../Store.kt` i `PurchaseScreen.kt`):
- Fa servir Google Play Billing 8.
- En obrir l'app i cada vegada que s'hi torna, pregunta a Google Play quines compres hi ha (`queryPurchasesAsync`). Això també fa de «restaurar».
- Google Play és qui mana. Si una compra es retorna, el nivell es torna a tancar. Les compres que ja se saben es desen a l'aparell, perquè sense connexió el nivell continuï obert.
- Cada compra es confirma a Google Play (`acknowledgePurchase`). Si no es confirma en 3 dies, Google la retorna.
- Les compres pendents (per exemple, les que ha d'aprovar un pare o una mare) no obren res fins que s'aproven.
- Les entrades a les lliçons, com a l'iPhone:
  - Totes passen per `MainActivity.openLesson`: la llista, «Continua», «Comença la següent» i obrir-la en engegar l'app.
  - Una lliçó tancada no es dibuixa mai.
  - Abans del preu, surt la mateixa barrera per a adults.
- Tot obert només a la versió de proves (`BuildConfig.DEBUG`) amb `prova`. La prova `compres` el torna a tancar. A la versió de la botiga, `llico` no obre cap lliçó tancada, i `prova` i `fetes` no obren cap nivell.
- **Pendent:** comprovar la signatura de cada compra amb la clau pública de l'app (Play Console → Monetització). Quan la tinguem, es posa al codi.

Proves (`android/app/src/test/.../CompresTest.kt`, 7 proves, totes bé):
- sense comprar, només són obertes les lliçons de l'1 a la 52;
- la lliçó 53 demana la barrera;
- una resposta dolenta no deixa passar;
- la bona ensenya el nivell i el preu;
- la 52 s'obre;
- obrir la 53 en engegar l'app no entra;
- amb 52 lliçons fetes, «Continua» diu «Desbloqueja el nivell 3» i porta a la barrera;
- el nivell 4 té el botó per desbloquejar;
- restaurar també passa per la barrera.

Captures: `botigues/google-play/compres/`.

**Al Fold (APK instal·lat a mà, no des de Google Play):** els nivells 3, 4 i 5 surten tancats, i no es poden comprar, perquè Google Play només ven a les apps que s'han instal·lat des de la botiga.

## Què queda

Vegeu el resum del final de la feina, a `TRASPAS.md`.
