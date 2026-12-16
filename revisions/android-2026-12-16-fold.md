# Clau per a Android: revisió al Galaxy Z Fold 7 (2026-12-16)

- **Telèfon:** SM-F966U1 (RFCY81PZJVJ), connectat al Mac per cable, amb el sí d'en Sergi.
- **Mida provada:** el Fold era **obert**: 1968 × 2184 px a 420 ppp, és a dir, 750 × 832 dp. No he provat el Fold tancat (la pantalla de fora).
- **Mode:** només «pantalla». El micròfon i el piano per cable no s'han provat.
- **Codi:** commit bf5401e, amb els arranjaments de la primera volta (857d797). APK release de les 11:32.
- **Recorregut al Fold:** lliçons 1, 9 (ritme) i 24, dretes i de costat.
- **El que queda per fer al Fold:** les lliçons 42, 47, 52 i 65. Entre la primera tanda i la segona, el Fold es va desconnectar del Mac. Aquestes lliçons les he mirat només amb les captures de `PantallesTest`, fetes al Mac (vegeu l'apartat 4).
- `curs.json` és al dia: `Course.swift` és del 2026-12-08 i `curs.json` del 2026-12-14.
- **Com ha quedat el Fold:** amb **el gir automàtic desactivat**, i abans de la prova era activat.
  - El primer intent el vaig aturar a mitges, abans que l'script tornés a posar el gir com era.
  - La tanda següent va llegir aquest estat de «desactivat» com si fos l'original, i el va deixar així.
  - Quan es desconnecta el Fold, ja no el puc arreglar des del Mac. En Sergi l'ha de tornar a activar (Configuració ràpida → Rotació automàtica), o es pot fer amb `adb shell settings put system accelerometer_rotation 1` quan el Fold torni a ser connectat.
  - La resta ha quedat bé: l'app és la de debò i té la mateixa signatura, el progrés d'en Sergi es conserva i la pantalla ja no queda encesa per força (`svc power stayon false`).

## 1. En una frase

Al Fold obert, l'app s'instal·la, s'obre i fa les lliçons 1, 9 i 24 senceres, dreta i de costat, sense cap «MAL» i sense cap pas saltat. El jutge del ritme dona BÉ totes les voltes. Però amb el Fold obert i dret, la partitura de dos rengles no hi cap: el que tapa és justament el final que explica el text.

## 2. Problemes

Fitxers del Fold: `build/fold-lot1/captures/` (al Mac). Fulls de contactes: `build/fold-lot1/full-{dret,costat}-00N.jpg`. Captures del Mac (sense telèfon): `android/app/build/captures/llicons/<mida>/lNN-pMM.png`.

### Errors

**E1. Obert i dret: el segon rengle de la partitura queda tallat i esvaït** (greu, vist al Fold)
- **On:**
  - Al Fold: `l24-p04-dret`, `l24-p05-dret`, `l24-p06-dret` i `l24-p07-dret` (fulls `full-dret-003` i `full-dret-004`).
  - Amb les captures del Mac, a obert-dret: `l47-p17`, `l47-p18`, `l52-p13` i `l65-p10`.
- **Què es veu:**
  - Del segon rengle només en surt la ratlla de dalt del pentagrama i l'esvaïment, amb el ⌄ al mig.
  - A `l24-p07-dret` el text diu «Els dos punts del final volen dir que es torna a començar». Dels dos punts de repetició només se'n veu un, mig tapat per l'esvaïment.
  - Entre la fila de velocitats i el teclat hi queden uns 40 dp buits. El teclat fa uns 200 dp d'alçada i només en calen 8 tecles.
- **Per què importa:** és el mode en què en Sergi té el Fold quan l'obre. L'alumne ha de llegir la peça abans de prémer «Comença», i el que el text li diu que miri no hi és.
- **Aquest error, al tancat i dret, s'ha arreglat:** a les captures del Mac, `tancat-dret/l24-p07.png` ja es veu sencer. L'arranjament de 857d797 (lletra i teclat més petits) només afecta el tancat i dret, i el problema ha quedat a l'obert i dret.
- **Arranjament:** a `LessonScreen.kt`, en el mode obert-dret (`roomy && !side`), quan el pas té partitura de més d'un rengle:
  - limitar l'alçada del teclat (per exemple a 150 dp) i treure l'espai buit entre la fila de velocitats i el teclat;
  - o fer que s'hi apliquin les mateixes reduccions que ja fa el tancat i dret.
  - Una prova a `PantallesTest` hauria de comprovar que, a 750 × 800 dp (l'alçada real menys la barra d'estat i la de gestos), l'última ratlla del pentagrama queda per sobre de la vora de la targeta.

**E2. El ♭ del xip «mi♭» encara és petit i desquadra el xip** (lleu; és a les captures del Mac, al Fold no hi he arribat)
- **On:** `tancat-dret/l52-p12.png`. Retall: `build/fold-lot1/zoom-l52p12.png`.
- **Què es veu:** el ♭ és prim, de la meitat de l'alçada de la lletra i més avall que «mi». El xip «mi♭» fa més alçada que «do» i «sol», i el text queda més avall que el dels altres dos.
- **Al pentagrama, en canvi, ja està bé:** a `l42-p05` el ♭ fa la mida del cap de la nota i es reconeix bé (retall `zoom-l42p05.png`). L'E2 de la primera volta ha quedat arreglat al pentagrama.
- **Arranjament:** a `GoalChips` (`LessonScreen.kt`), dibuixar el ♭ amb la mateixa mida de lletra que el nom, centrat a la mateixa línia de base (`baselineShift` o `alignByBaseline`), i amb una alçada de línia fixa perquè tots els xips facin el mateix.

**E3. Obert i de costat: la partitura és petita i sota hi queda un buit gran** (lleu; és l'E5 de la primera volta, encara hi és)
- **On:**
  - Al Fold: `l24-p01-costat` a `l24-p07-costat` (fulls `full-costat-003` i `full-costat-004`).
  - A les captures del Mac, a obert-costat: `l42-p05`, `l52-p13` i `l65-p06`.
- **Què es veu:** la partitura ocupa la meitat de dalt de la columna esquerra. Entre la partitura i el teclat hi ha uns 250–350 dp buits.
- **Arranjament:** el mateix de la primera volta. A `LessonScreen.kt`, on es crida `Staff`, quan `roomy && side`, fer servir un espaiat més gran o fer que la partitura creixi fins a omplir l'alçada lliure.

**E4. Mentre sona, la primera línia del text queda tallada sota la capçalera** (molt lleu; només es veu al Fold)
- **On:** `l24-p07-dret-sonant.png`.
- **Què es veu:** quan la vista es desplaça per seguir la nota que sona, «Per acabar, dues vegades seguides…» queda mig tapat per la barra de progrés.
- **Per què importa:** poc. Mentre toca, l'alumne mira la partitura. Però la lletra a mitges fa lleig.
- **Arranjament:** a `LessonScreen.kt`, fer que el desplaçament automàtic deixi el text fora del tot, o que la zona de desplaçament comenci sota la capçalera amb una vora esvaïda.

### Coses del telèfon que convé saber (no són errors de pantalla)

**T1. El so surt 0,143 s després de la nota**
- **On:** a tots els registres, per exemple `registre-l24-dret-pantalla.txt`: «sortida de so 0,143 s», el mateix valor a totes les voltes.
- **Què vol dir:** `AudioEngine` mesura el retard real de l'AudioTrack amb `getTimestamp`, i al Fold és de 143 ms. El jutge del ritme el compensa, i per això dona BÉ.
- **El que no està resolt:** quan l'alumne toca una tecla de la pantalla, la nota li sona 143 ms més tard. A partir de 50 ms, aquest retard ja es nota.
- **Què en penso:**
  - Pot ser que l'AudioTrack no hagi obtingut el camí ràpid, tot i demanar-lo amb `PERFORMANCE_MODE_LOW_LATENCY`. Cal mirar `track.performanceMode` després de crear-lo i escriure'l al registre.
  - Si no l'obté, es pot fer servir AAudio o Oboe en mode exclusiu, o una mida de memòria intermèdia igual a `AudioManager.PROPERTY_OUTPUT_FRAMES_PER_BUFFER`.
  - Abans de fer res, en Sergi hauria de provar-ho tocant: si el so li arriba tard.

**T2. Al Fold, la lletra surt més petita que a les captures del Mac**
- **On:** compara `build/fold-lot1/captures/l24-p07-dret.png` amb `android/app/build/captures/llicons/obert-dret/l24-p07.png`.
- **Què es veu:** el mateix text fa dues línies al Fold i tres a la captura del Mac, amb la mateixa amplada de 750 dp.
- **Què vol dir:** probablement el Fold té la mida de lletra del sistema per sota de la normal. Quan el Fold torni a ser connectat, es pot comprovar amb `adb shell settings get system font_scale`. Això fa que al Fold hi càpiga més del que diuen les captures. Si en Sergi posa la lletra gran, l'E1 serà pitjor.

**T3. Coses del sistema que es posen damunt de l'app**
- La pestanya del panell lateral de Samsung (Edge panel) surt a la vora dreta, a totes les captures. No tapa res.
- Les notificacions sí que tapen coses: a `l24-p05-costat-sonant` una notificació de l'app de Claude tapa la capçalera. És cosa de la prova, però a l'alumne li pot passar amb qualsevol notificació.

### Problemes pedagògics

**P1. Obert i dret, passos de mirar sense partitura: el teclat salta de lloc**
- **On:** `l01-p03-dret`, on el teclat és al mig de la pantalla, i `l01-p04-dret`, on és a baix de tot.
- **Què passa:** l'alumne hi ha posat la mà al pas 3 i, al pas 4, el teclat se li mou. És poca cosa, però és la primera lliçó.
- **Proposta:** a `LessonScreen.kt`, posar sempre el teclat a la mateixa alçada, a baix de tot.

**P2. Obert i de costat, passos de mirar amb dibuix: el dibuix queda lluny del text**
- **On:** `l01-p01-costat`, `l01-p02-costat` i `l09-p01-costat`.
- **Què passa:** el dibuix surt a baix de tot de la columna, uns 350 dp per sota del text que l'explica.
- **Proposta:** posar el dibuix just sota el text.

**P3. Segueixen pendents de la primera volta**
- **P1 anterior:** els dits de les tecles negres abans de «Comença» (L42). A `tancat-dret/l42-p05` només hi ha números a les tecles blanques; les dues negres marcades no en porten.
- **P2 anterior:** les tecles estretes amb el Fold tancat i dret.

## 3. El que va bé

- **Al Fold** (`build/fold-lot1/resum.txt`):
  - L1, L9 i L24 acabades, dretes i de costat, amb 0 passos saltats i cap «MAL». En total, 46 captures.
  - Cap tancament de l'app.
  - Tots els passos de tocar i de ritme donen «BE». L'informe del jutge diu BÉ a les 9 voltes de ritme. Els temps tocats cauen sobre els esperats amb un error de 0,01 s com a molt, i el pols de la L24 (0,909 s) està ben aplicat.
- **Obert i de costat:**
  - La columna de la dreta no tapa res i el text del pas es llegeix sencer a tots els passos.
  - Els botons «Comença», «Salta», «Ara jo», el ▶ i les velocitats hi caben.
  - La partitura de la L24 es veu sencera, amb els dos punts de repetició.
- **Obert i dret:**
  - Els passos de ritme amb xips (L9) es veuen bé, i els xips es tornen verds a mesura que toca.
  - El pols marca el primer temps en vermell i els altres en daurat.
  - El botó «Sonant…» queda gris mentre sona.
- **Arranjaments de la primera volta, comprovats amb les captures del Mac:**
  - **E1 anterior (tancat i dret, l'última nota sortia del pentagrama):** arreglat. A `l47-p17`–`p19`, la partitura ara va de dos en dos compassos i cada nota cap.
  - **E2 anterior, al pentagrama:** arreglat. Els ♭ es llegeixen bé.
  - **E3 anterior, al tancat i dret:** arreglat a `l24-p07`. A `l47-p17` i `l52-p13`, en canvi, encara cal desplaçar per veure l'últim rengle.
  - **E4 anterior (L65 p6):** arreglat. Els acords amb punt ja no s'encavalquen.

## 4. Què no s'ha pogut comprovar

- **Lliçons 42, 47, 52 i 65 al Fold.**
  - El primer intent de la tanda llarga (les set lliçons alhora) el vaig aturar jo mateix. Les ordres en segon pla del Mac s'aturen als 30 minuts, i la tanda no hi cabia.
  - La primera tanda (1, 9 i 24) es va fer bé, d'11:36 a 11:43. Quan vaig engegar la segona (42 i 47), a les 12:04, el Mac ja no veia el Fold.
  - `adb devices` surt buit, i `system_profiler SPUSBDataType` tampoc no troba cap aparell Samsung. Per tant, no és cosa d'adb: el cable s'ha desendollat o el telèfon ha canviat el mode USB (per exemple, a «Només càrrega»).
  - Ho vaig tornar a provar una vegada, reiniciant el servidor d'adb, i no hi era. Aquestes lliçons les he mirat només amb les captures del Mac.
- **El Fold tancat (la pantalla de fora):** el Fold era obert tota l'estona, i des d'aquí no el puc plegar.
- **Coses que són d'en Sergi:**
  - si és còmode tocar amb els dits;
  - com sona de debò, i sobretot si el retard de 143 ms es nota (T1);
  - el piano per cable (Yamaha P-225);
  - el micròfon, que ha deixat per més endavant.
- **Els tocs de debò:** `Provador.kt` toca cridant `runner.keyPressed` directament. No toca el vidre, i per això la volta no prova si el teclat de la pantalla reconeix bé els dits.

## 5. Què ha millorat o empitjorat des de `android-2026-12-16.md`

- **Ha millorat:**
  - l'última nota que sortia del pentagrama al tancat i dret;
  - els ♭ ♯ ♮ al pentagrama;
  - el text llarg al tancat i dret, a la L24;
  - els acords amb punt de la L65.
- **Segueix igual:**
  - el buit de l'obert i de costat (ara E3);
  - el ♭ dels xips (ara E2, més lleu que abans);
  - els dits de les tecles negres de la L42 (P1 anterior).
- **Nou, o que la primera volta no havia vist:**
  - **E1:** al Fold obert i dret, la partitura de dos rengles no hi cap. La primera volta deia que a obert-dret «hi cap», però en aquella mida només s'hi van mirar els fulls 10 i 16.
  - **E4**, i també **T1–T3**, que només es veuen al telèfon.

## Eines

- **`proves/fold.py`, arreglat:**
  - El Fold té dues pantalles, i `screencap` escriu un avís de text («Multiple displays were found…») davant del PNG. Per això les captures no s'obrien i els fulls de contactes sortien grisos.
  - Ara `screenshot()` treu tot el que va abans de la signatura del PNG.
  - Les captures del lot d'avui les he arreglat a mà de la mateixa manera, i n'he refet els fulls.
- **Proposta per a `fold.py`, que no he fet:**
  - Que no esborri `build/fold/` sencer en començar, o que accepti una carpeta de sortida. Així les tandes de menys de 30 minuts no es trepitgen.
  - Que desi a un fitxer l'estat del gir automàtic de quan comença, i no el torni a llegir si una tanda anterior s'ha interromput.

---

## Segona volta al Fold: commit 8a73147 (12:20–12:52)

- **APK:** fet de nou amb `./gradlew assembleRelease` (12:19).
- **Mida:** Fold **obert**, 1968 × 2184 px (750 × 832 dp). La lletra del sistema és a `font_scale` 0,9, i això confirma el T2.
- **Com s'ha fet:** una lliçó per crida a `fold.sh`. Abans de cada una, el gir automàtic era a 1.
- **Resultats:**

| Lliçó | Dret | De costat | Fitxers |
|---|---|---|---|
| 24 | acabada, 0 saltats | acabada, 0 saltats | `build/fold-2-l24/` |
| 42 | acabada, 0 saltats | acabada, 0 saltats | `build/fold-2-l42/` |
| 47 | acabada, 0 saltats | **no ha arribat al final**: el registre s'acaba al pas 6 (`registre-l47-costat-pantalla.txt`) | `build/fold-2-l47/` |
| 52, 65 | no provades | no provades | — |

- **Per què s'atura:** cap a les 12:52, a mitja L47 de costat, el Fold **s'ha tornat a desconnectar**. No hi ha cap tancament de l'app al registre: és el mateix d'abans, el Mac ja no el veu ni pel USB.
  - Les dues vegades ha passat al cap d'uns 20–25 minuts de connexió: 11:35 → abans de les 12:04, i 12:20 → 12:52. Pot ser el cable, el port o una opció d'estalvi del USB del telèfon.
  - No ho he tornat a provar.
- **Com ha quedat el Fold:** amb l'adb caigut, l'script no ha pogut restaurar res. **El Fold s'ha quedat de costat i amb el gir automàtic desactivat** (`accelerometer_rotation` 0, `user_rotation` 1).
  - En Sergi ha d'activar la Rotació automàtica a la configuració ràpida.
  - O, quan el Fold torni a ser connectat: `adb shell settings put system accelerometer_rotation 1` i `adb shell settings put system user_rotation 0`.
  - `svc power stayon usb` tampoc no s'ha pogut desfer, però només té efecte mentre és endollat al USB.
- **Al jutge del ritme, tot bé:** cap «MAL», i totes les voltes de ritme BÉ amb 0,143 s de sortida de so (el mateix que a la primera volta).

### Resultats dels arranjaments de 8a73147

**Arranjament 1 (la partitura s'ajusta a l'espai del Fold obert): ha anat bé a mitges.**

- **Dret, partitures d'una mà de dos rengles: ara hi caben.**
  - `l24-p01-dret`, `l24-p05-dret` i `l24-p07-dret` es veuen sencers.
  - A `l24-p07-dret` es veuen els dos punts de repetició.
- **Dret, passos de ritme amb els cercles de temps sota cada nota: el segon rengle encara queda tallat.**
  - A `l24-p06-dret`, els caps de les notes de sota el pentagrama (els do) queden esvaïts. Retall: `build/fold-2-l24/zoom-l24-p06-dret.png`.
  - A `l24-p04-dret`, els cercles del segon rengle queden sota l'esvaïment.
- **Dret, dues mans en dos sistemes: no hi caben, i ara és més greu que abans.** Vegeu el N1, més avall.
- **Dret, un sol sistema de dues mans:** la partitura s'estira una mica massa. Els cercles de temps queden sota l'esvaïment i surt el ⌄ de «n'hi ha més», encara que no n'hi hagi. Passa a gairebé tots els passos de la L42 i la L47, per exemple `l42-p04-dret`, `l42-p10-dret`, `l47-p14-dret` i `l47-p16-dret`.
- **De costat, en general va bé.**
  - Les partitures de dos sistemes omplen la columna i es veuen grans i senceres: `l42-p18-costat` i `l42-p19-costat`.
  - Les d'un sol rengle, en canvi, només creixen fins on deixa l'amplada, i a sota encara hi queda buit (`l42-p01-costat`, `l42-p17-costat`, `l47-p03-costat`). Es veuen bé.
  - Però amb quatre rengles s'estira massa: vegeu el N2.

**Arranjament 2 (♭ amb `noto_music_text.ttf`):** el ♭ dels textos de la L42 i la L47 es veu bé. **El xip «mi♭» (L52 p12) no l'he pogut veure al Fold**, perquè la L52 ha quedat per provar.

### Problemes nous

**N1. Obert i dret, dues mans en dos sistemes: no es veu la mà esquerra del segon sistema** (greu)
- **On:** `l42-p18-dret`, `l42-p19-dret` i `l42-p20-dret` (`build/fold-2-l42/full-dret-006.jpg` i `-007`), i `l47-p17-dret`, `l47-p18-dret` i `l47-p19-dret` (`build/fold-2-l47/full-dret-006.jpg`).
- **Què es veu:**
  - Del segon sistema només surt el pentagrama de la clau de sol.
  - De la clau de fa en surt un tros esvaït, o res: a `l42-p18-dret` no surt.
  - Tota la partitura és petita, perquè l'espaiat ha baixat fins al mínim (`least` = 8).
- **Per què importa:**
  - És la peça sencera de la lliçó, amb les dues mans.
  - Abans de prémer «Comença», l'alumne no veu què fa l'esquerra a la segona meitat.
  - Mentre sona, la vista es desplaça, amaga el text i llavors sí que hi cap (`l47-p18-dret-sonant`). Però abans de tocar no.
- **Causa probable:** a `LessonScreen.fitSpacing`, quan `fit < least` es queda amb `least`, i la partitura sencera ja no hi cap. A més, l'alçada que calcula és més petita que la que dibuixa de debò. Vegeu el N3.
- **Arranjament:** al Fold obert i dret, quan `fit < least` i la partitura és de dues mans:
  - fer servir rengles de dos compassos (`narrow`, com al tancat i dret), que ocupen més alçada però amb un espaiat més gran;
  - o donar-li l'alçada que ara té el teclat: per exemple, limitar el teclat a 150 dp en aquests passos.
  - Fer abans el N3.

**N2. Obert i de costat, quatre rengles: la partitura s'estira massa i l'últim rengle queda tallat contra el teclat** (mitjà)
- **On:** `l47-p02-costat` i `l47-p02-costat-sonant` (`build/fold-2-l47/full-costat-001.jpg`).
- **Què es veu:** de l'últim rengle se'n veu la meitat, esvaït i amb el ⌄. La targeta de la partitura arriba fins a tocar el teclat.
- **Per què importa:** el text diu «Escolta la melodia sencera», i el final no es veu. Abans de l'arranjament 1, aquesta partitura sí que hi cabia.
- **Arranjament:** el mateix del N3.

**N3. `fitSpacing` calcula una alçada de partitura més petita que la de debò** (la causa del N1, el N2 i els ⌄ de més)
- **On:** `LessonScreen.kt`, a la línia 551 i les següents.
- **Què passa:**
  - El càlcul `(room.height - 12 - 2*(rows-1)) / (rows * systemHeight)` no té en compte l'esvaïment de sota ni el ⌄ (uns 20 dp).
  - Tampoc no hi compta del tot la fila dels cercles de temps, ni les notes que surten per sota del pentagrama amb ratlles addicionals (el do central a la clau de sol).
  - Per això, sempre que la partitura omple l'espai just, l'última fila queda sota l'esvaïment.
- **Arranjament:**
  - Restar a `room.height` l'alçada de l'esvaïment i del ⌄, i un marge.
  - Fer servir per a cada sistema l'alçada real que dibuixa `StaffView`, amb els caps que surten del pentagrama.
  - Afegir una prova a `PantallesTest` (o una prova unitària) que, a 750 × 790 dp (l'alçada útil real del Fold dret) i a 1000 × 700 dp (de costat), comprovi per a totes les partitures de `curs.json` que l'alçada dibuixada és ≤ `room.height`.

### Què queda per provar al Fold

- La L47 de costat a partir del pas 6.
- La L52 sencera, amb el xip «mi♭».
- La L65 sencera.
- El Fold tancat (en Sergi l'ha de plegar).
- El micròfon i el piano per cable.

---

## Tercera volta al Fold: commit 3a185b5 (13:26–13:56)

- **APK:** el release de les 13:23, fet amb 3a185b5.
- **Mida:** Fold **obert**, 1968 × 2184 px (750 × 832 dp), amb `font_scale` 0,9.
- **Com s'ha fet:** una lliçó per crida a `fold.sh`, mirant abans que adb veiés el telèfon.

| Lliçó | Dret | De costat | Fitxers |
|---|---|---|---|
| 52 | acabada, 0 saltats, cap «MAL» | acabada, 0 saltats, cap «MAL» | `build/fold-3-l52/` |
| 65 | no provada: el Fold s'havia desconnectat abans | — | — |
| 47 de costat, 42 dret p18–p20 | no provades | — | — |

- **Jutge del ritme:** totes les voltes de la L52 BÉ, amb 0,143–0,144 s de sortida de so.

### Com han anat els arranjaments, a la L52

**La partitura, obert i dret: hi cap amb dos sistemes, i no amb tres o més.**
- **Dues mans en dos sistemes, o d'un sistema:** hi caben sencers, amb els cercles de temps i sense el ⌄. Per exemple, `l52-p03`, `p04`, `p06`, `p08`, `p09`, `p11`, `p13`, `p15`, `p17` i `p18-dret` (fulls `full-dret-001` a `-006`). El N1, el N3 i els ⌄ de més de la segona volta estan arreglats per a aquests casos.
- **Dues mans en tres o quatre sistemes (la peça sencera): encara no hi caben.**
  - On: `l52-p02-dret`, `l52-p21-dret`, `l52-p22-dret` i `l52-p23-dret` (fulls `full-dret-001`, `-007` i `-008`).
  - L'espaiat baixa al mínim (6,5) i el teclat es fa petit, però l'últim sistema surt tallat, amb la clau de fa esvaïda o sense.
  - La partitura és molt petita: els caps de les notes fan uns 2 mm.
  - És la peça sencera, la que l'alumne ha de llegir abans de tocar. El coordinador ja ho preveia per a la L65 p16, però a la L52 també passa, en quatre passos.

**La partitura, obert i de costat: va bé fins a dos sistemes; amb més, no hi cap.**
- **Fins a dos sistemes, va bé.** Les partitures s'estiren i omplen la columna, i es veuen grans i senceres (`l52-p03`, `p04`, `p18-costat`). Les d'un sistema de quatre compassos queden limitades per l'amplada i deixen buit a sota (`l52-p17`, `p19`, `p20-costat`), però es llegeixen bé.
- **N4 (nou, mitjà): les peces senceres de dues mans no hi caben.**
  - On: `l52-p02-costat`, `l52-p21-costat`, `l52-p22-costat` i `l52-p23-costat` (fulls `full-costat-001` i `-008`).
  - De costat, la columna esquerra posa dos compassos per rengle, i la peça de 12 compassos fa 6 sistemes. Se'n veuen tres i mig: el quart queda tallat contra el teclat, amb el ⌄.
  - Per què importa: és la mateixa peça que no hi cap al dret, i de costat és com el text recomana tocar-la («Si toques a la pantalla del telèfon, posa'l de costat»).
  - Arranjament:
    - En aquest cas, posar 4 compassos per rengle, que ja hi cabien a la L42 p18–p19 de costat.
    - O, quan hi ha més de dos sistemes, deixar que es vegin els dos primers sencers i un indicador clar de «desplaça», en lloc d'un tros tallat.

**El xip «mi♭» (L52 p12): arreglat.**
- On: `zoom-l52-p12-dret.png` i `zoom-l52-p12-costat.png`, a `build/fold-3-l52/`.
- Els tres xips fan la mateixa alçada i el text és a la mateixa línia.
- El ♭ es llegeix bé, de l'alçada de la «i». Només és una mica més prim que la lletra en negreta, sense importància.

### La connexió

- **Quan es desconnecta:** el vigilant (`build/vigilant-1.txt`, cada 20 s) va veure el Fold per última vegada a les **13:56:01** i ja no a les **13:56:22**. Això va ser mig minut després que `fold.sh` acabés la L52 i tornés a posar el gir.
- **Les tres vegades han estat uns 30 minuts.** L'historial de bateria del telèfon (`dumpsys battery`) té un esdeveniment de cable (`current_event 0x40000004`) a cada connexió i desconnexió:

| Volta | Connexió | Desconnexió | Durada |
|---|---|---|---|
| 1 | ~11:34 | 12:04:04 | ~30 min |
| 2 | 12:23:31 | 12:53:31 | 30 min exactes |
| 3 | 13:26:09 | ~13:56:10 | ~30 min |

- **No és la pantalla ni el bloqueig.**
  - A totes les línies del vigilant, fins a l'última, el telèfon era `mWakefulness=Awake` i `isKeyguardShowing=false`.
  - La segona vegada va passar a mitja lliçó, amb l'app en marxa.
- **No és el Mac adormit.** `pmset` diu `sleep 0`, perquè Amphetamine i altres programes l'impedeixen. El vigilant i les ordres van seguir funcionant.
- **El telèfon nota que el cable s'ha desconnectat**, i després el corrent de càrrega es torna negatiu (`current_avg` -14999 a les 12:53). El port deixa de donar corrent i dades alhora, i el Mac no veu el telèfon ni a `system_profiler SPUSBDataType`.
- **Dades que vaig apuntar a les 13:27:**
  - `stay_on_while_plugged_in` = 2 (només USB), però el telèfon diu `AC powered: true, USB powered: false`: veu el Mac com a carregador de corrent. Per tant, «mantenir la pantalla encesa mentre carrega» no s'hi aplica, i la pantalla s'apaga als 5 minuts (`screen_off_timeout` 300000). Mentre hi ha una lliçó a la pantalla no passa, perquè `LessonScreen` fa servir `keepScreenOn`.
  - `block_usb_lock=1`: Samsung bloqueja el USB quan el telèfon és bloquejat. Aquest cop no ha estat la causa, perquè no estava bloquejat, però entre tandes llargues podria passar.
  - Auto Blocker (`rampart_*`): `rampart_blocked_adb_cmd=0`, no bloqueja ordres d'adb.
  - `sys.usb.config` = `sec_charging,adb`.
- **Què en penso:** un tall a 30 minuts exactes apunta a una regla de temps, no a res del que fa l'app. Pot ser un concentrador o un cable amb control de càrrega, o una opció de càrrega o de protecció de bateria del telèfon. Des del 12:12 el telèfon té `protection:1` (protecció de la bateria al 100 %).
- **Per provar-ho**, cal anar canviant una sola cosa cada vegada:
  - un altre cable, o directament un port del Mac sense concentrador;
  - desactivar la protecció de la bateria;
  - posar el USB del telèfon a «Transferència de fitxers».
- **El registre del sistema del Mac** (`log show`) no ha tornat res des d'aquí.

### Com ha quedat el Fold

- **Gir:** `fold.sh` va tornar a posar `accelerometer_rotation` 1 i `user_rotation` 0 a les 13:55, quan el Fold encara era connectat. El resum diu «gir automàtic restaurat». Després no ho he pogut comprovar, perquè ja no hi era.
- **Pantalla:** `svc power stayon false` també es va aplicar.

### Què queda per provar al Fold

- La L65 sencera, amb la L65 p16 de tres sistemes.
- La L47 de costat a partir del pas 6.
- La L42 dreta, p18–p20, per veure el N1 amb 3a185b5.
- El Fold tancat, el micròfon i el piano per cable.
- **Consell:** com que es desconnecta als 30 minuts, cal fer tandes més curtes i, entre tanda i tanda, desendollar i tornar a endollar el cable. Amb aquest temps hi caben unes dues lliçons llargues per connexió: la L52, dreta i de costat, va trigar 25 minuts.
