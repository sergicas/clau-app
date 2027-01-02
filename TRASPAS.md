# Traspàs: on som amb Clau (2026-11-24)

## Estat
- Últim commit de codi: vegeu `git log` (sisena revisió, 2026-11-24). Tot està desat a git i pujat a GitHub. No hi ha canvis pendents.
- La darrera versió està instal·lada a l'iPhone (Release) i al Mac (`./mac.sh` → /Applications/Clau.app).
- `proves/prova.sh` diu «Tot bé.»

## Què s'ha fet en aquesta tanda (commits 85268c8 → d16f481)
- **Quarta i cinquena revisió del provador** (informes a `revisions/2026-11-22.md` i `revisions/2026-11-23.md`):
  - El jutge del ritme detecta quan l'alumne toca amb la mà desplaçada una tecla amunt o avall. El missatge diu quina tecla anava i quina ha tocat.
  - Una blanca escurçada té prioritat sobre «vas una nota per davant» i sobre «vas una nota endarrerit». La regla és `shortened()` a `Clau/Rhythm.swift`.
  - La L21, pas 3, té un text més curt.
- **Passos intermedis** abans dels salts de les blanques:
  - L10: «un do llarg i dos de curts».
  - L11: «un do de dos cops i dos mis».
  - L15: els trossos de la cançó es toquen de dos en dos.
  - L28: «només un do i un sol de dos cops».
- **Partitures amb compassos** (`Clau/StaffView.swift`): les notes i les barres de compàs tenen més aire. Les plicas ja no toquen les barres i el punt ja no toca la corxera.
- **Test d'interfície**: `launch()` fa `app.activate()` i comprova que Clau quedi al davant.

## Tanda del 2026-11-24 (commits 428093b i 33b2632)
- L32 vista a l'iPhone: el recorregut d'interfície ha passat.
- L24: pas 6 nou, «on es torna a començar» (el final i el principi, amb punts de pols), abans de tocar-la dues vegades (ara pas 7). La prova del «qui corre» de `proves/main.swift` agafa l'últim pas de la L24.
- Punts de pols (`StaffView.drawPips`): es reparteixen cap a la nota següent, amb un buit entre notes i una ratlleta que uneix els punts d'una mateixa nota.
- Sisena revisió del provador (`revisions/2026-11-24.md`): arreglats els punts sense compassos (L21, L28), la ratlla doble i el text del pas 6 de la L24. Després, també s'encenen els punts als passos d'escoltar (`playExample` publica `rhythmBeat`).

## L33, la primera de l'etapa 5 (2026-11-24)
- Etapa 5 «Les dues mans» oberta amb la L33 «Una nota llarga a sota» (`Course.notaDeSota`). Tres compassos: a cada un, l'esquerra toca una rodona (do, sol, do) sola al primer cop i l'aguanta; la dreta toca tres negres als cops 2, 3 i 4.
- Nou `Tone.hold`: la nota sona i s'escriu així de llarga, però la següent comença al cap de `beats`. El jutge del ritme no canvia, perquè només mira quan comença cada nota. El pentagrama de les dues mans posa un silenci a l'altra mà mentre la nota de sota sona sola.
- Alumne simulat (corregit el 2026-11-25: la xifra d'abans era la columna del «ritme propi», no la del principiant): el principiant passa un 84–90 % els passos d'un compàs i un 89–96 % els de tres; qui porta el seu propi tempo sense escoltar el pols, un 74 % i un 27 %.
- No s'ha vist a l'iPhone ni amb un piano de debò. No se sap si el micròfon reconeix bé la melodia mentre la nota de sota encara sona.

## L34, canviar la nota de sota (2026-11-24)
- L34 «Canviar la nota de sota» (`Course.canviarSota`). La nota de sota és una blanca (`hold: 2`): l'esquerra toca als cops 1 i 3 i la dreta, als cops 2 i 4. Tres compassos: do–sol i mi–re a sota, i per acabar el compàs del do llarg de la L33. Les mans continuen sense començar mai alhora.
- Alumne simulat (corregit el 2026-11-25, mateixa confusió de columnes): el principiant passa un 85–91 % els passos d'un compàs i un 91–98 % la resta; el «ritme propi», un 74 %, un 45 % i un 28 %.
- Com la L33, no s'ha vist a l'iPhone ni amb un piano de debò.

## L35, les dues mans alhora, i el piano per cable (2026-11-25)
- **Decisió d'en Sergi:** les dues coses. Amb un piano digital connectat per cable l'app ho corregeix tot; sense cable, als passos amb dues notes alhora l'alumne s'escolta i diu ell si ha sortit bé.
- `Tone.also`: una segona nota que comença alhora amb l'altra mà. El pentagrama la dibuixa al seu lloc, el teclat marca les dues tecles i l'exemple les fa sonar totes dues.
- `RhythmJudge` accepta dues notes al mateix moment (proves noves a `proves/main.swift`, «Dues notes alhora»). L'alumne simulat també toca la segona mà, amb un desajust de 25 ms.
- `Clau/MIDIInput.swift` (CoreMIDI, només escolta): detecta un piano endollat, descarta la sessió de xarxa i els busos interns, i passa cada tecla amb el seu instant. Quan hi ha cable, el micròfon no s'engega i el pols sona també mentre es toca. A la tria «Un piano» ho diu: «Piano connectat per cable».
- Sense cable (`LessonRunner.selfChecked`): l'app compta, marca el pols i al final pregunta «Ha sonat com l'exemple?», amb «Sí, ha sortit bé», «Encara no» i «Escolta l'exemple».
- A la pantalla (teclat dibuixat) les dues notes es comproven com amb el cable, perquè la pantalla sap totes les tecles.
- L35 «Les dues mans alhora» (`Course.mansAlhora`): la mateixa nota amb les dues mans, de quatre dos fins a pujar i baixar de do a sol. Principiant simulat: 90–100 %; «ritme propi», 34–89 %.
- **Provat al Mac** amb `proves/piano-virtual.swift` (un piano MIDI de mentida; es compila amb `swiftc -O -o build/piano-virtual proves/piano-virtual.swift`): Clau detecta el cable, rep les tecles (L1 acabada amb tres dos), jutja les dues mans a temps (L35 pas 4, «BÉ» al registre) i torna al mode d'escoltar-se quan es desendolla. El mode sense cable també s'ha recorregut al Mac.
- **No provat:** amb un piano digital de debò i un cable de debò, ni a l'iPhone (només s'hi ha instal·lat). Tampoc dos dits alhora a la pantalla del telèfon. El cable és USB; per Bluetooth no s'ha fet res.
- El projecte es regenera amb `xcodegen generate` quan s'afegeix un fitxer a Clau/.

## L36, moviment contrari (2026-11-26)
- L36 «Moviment contrari» (`Course.contrari`): la dreta puja des del do del mig i l'esquerra baixa des del sol, amb el mateix dit a les dues mans alhora (1 i 1, 2 i 2…). Primer els dos polzes, després tres notes, després les cinc obrint les mans i, per acabar, obrir i tancar en tres compassos. Fa servir `Tone.also` amb notes diferents a cada mà.
- `proves/llico.sh 36`: tot bé; en mode «octava» falla amb «Aquí anava un sol més avall» i en mode «solta» els passos curts fallen amb «Mantén la tecla apretada». En els passos de nou notes, aixecar el dit d'una sola nota llarga queda dins l'error que es perdona.
- Alumne simulat: principiant 88–100 %; «ritme propi», 36–91 %, com la L35. Amb micròfon tots els passos de tocar van al mode d'escoltar-se.
- Vista al Mac (primers passos). No s'ha vist a l'iPhone.

## L37, l'Oda amb acompanyament: la peça de l'etapa 5 (2026-11-27)
- L37 «L'Oda amb acompanyament» (`Course.odaAcompanyada`, peça): la melodia de sempre a la dreta i, a sota, una rodona per compàs (do o sol) que comença alhora amb la primera nota del compàs i s'aguanta. A l'últim compàs, sol i do de dos cops.
- Nou `Tone.alsoHold`: la nota de l'altra mà (`also`) dura més que la de dalt. Ho fan servir el pentagrama, el so, el jutge (cal aguantar-la, amb pantalla i cable) i `proves/llico.swift`.
- La prova del curs «un ritme llarg perdona una nota» ara compta les dues mans i salta una nota sola.
- `proves/llico.sh 37`: tot bé; en «octava» i «solta» fallen tots els passos de tocar.
- Alumne simulat (principiant / ritme propi): esquerra sola 63–70 % / 42–48 %; trossos 79–98 % / 32–47 %; la peça sencera (8 compassos) 50–86 % / 4–6 %. El ritme propi sense escoltar el pols no aguanta vuit compassos.
- No s'ha vist a l'iPhone ni amb un piano de debò.

## L38, el compàs de tres per quatre: etapa 6 nova (2026-11-28)
- Punt 14 de l'auditoria, primera part. Nova etapa 6 «Tres cops i tecles negres» (`Course.stage6`), pensada per als sostinguts i els bemolls després; «Sortir dels cinc dits» i «Acords» passen a ser la 7 i la 8.
- `Score.meter` (4 o 3). El pentagrama escriu el 3/4, posa les ratlles cada tres cops i, en 3/4, dos compassos per rengle (quatre amb les dues mans). `LessonRunner.meter` el treu del teclat del pas: el compte d'entrada és d'un compàs (tres cops), el cop fort és el primer de cada tres i els punts de pols de la pantalla són tres. Els textos «Escolta els tres cops» i «Tres cops abans».
- L38 «Comptar de tres en tres» (`Course.tresPerQuatre`): el pols de tres amb el do, la blanca amb punt (tres cops) i un vals de vuit compassos en dos trossos, a 66.
- `proves/llico.swift` espera els cops d'un compàs, i la prova del curs mira compassos sencers segons el compàs.
- `proves/llico.sh 38`: tot bé; en «solta» fallen tots els passos amb blanques. Alumne simulat (principiant / ritme propi): pols 76–83 % / 44–49 %; blanca amb punt 64–66 % / 50–53 %; primer tros 65–70 % / 24–29 %; vals sencer 40–47 % / 4–7 %.
- Vist al Mac: la llista amb l'etapa 6 i els tres punts de pols. No s'ha vist a l'iPhone.

## L39–L41, sostinguts, bemolls i becaires (2026-11-28)
- Punt 14 de l'auditoria, segona part. Tres lliçons noves a l'etapa 6: L39 «El sostingut» (fa♯, dit 4), L40 «El bemoll» (mi♭, dit 3; do-re-mi♭ sona trist) i L41 «El becaire» (el signe val fins a la ratlla de compàs; ♮ per tornar a la blanca).
- `Tone.flat`: una tecla negra s'escriu amb bemoll (al lloc de la blanca de la dreta) i es diu «mi♭» (`Music.flatNames`, `Tone.name`). Per defecte, sostingut.
- Pentagrama: dibuixa ♯, ♭ i ♮ davant del cap, amb lloc reservat perquè no toquin la nota d'abans (`StaffView.accidentals`). Una alteració val fins a la ratlla de compàs; sense compassos, cada nota alterada porta el signe.
- Teclat: el número del dit també surt sobre les tecles negres, i la blanca veïna porta el nom.
- Jutge: anomena les notes amb bemoll si el ritme les escriu així, i els missatges del compte d'entrada diuen «tres cops» en 3/4 (`RhythmJudge.countIn`, que el runner posa del compàs).
- `proves/llico.sh 39`, `40` i `41`: tot bé. Alumne simulat (principiant / ritme propi): L39 82–98 % / 22–78 %; L40 44–63 % / 14–39 %; L41 40–62 % / 10–33 %. No mesura que costi més trobar una tecla negra.
- Vist al Mac: el teclat de la L39 (dit 4 al fa♯) i el pas de tocar el mi♭ de la L40 (el mi blanc diu «No és aquesta», el mi♭ «Bé»). No s'ha vist a l'iPhone.
- ~~Pendent petit: la veu de VoiceOver diu el nom de les tecles negres sempre amb sostingut.~~ Fet el 2026-12-06: `Keyboard.flats` (L40–L42 i els acords amb mi♭) i els bemolls de la partitura del pas; `KeyboardView.spokenName`. Sense compilar.

## L42, la peça de l'etapa 6 (2026-11-29)
- «Vals de les tecles negres» (id "6-vals", `valsNegre`): vals nou, de vuit compassos, amb les dues mans. La dreta porta mi♭, fa♯ i becaire; l'esquerra, do o sol de tres cops (`withBass(..., 3)`). 20 passos: l'esquerra sola, la dreta sola, cada dos compassos, cada tros i tot sencer. Etapa 6 tancada.
- Pentagrama: l'última nota ja no toca la doble ratlla. En un rengle curt, la ratlla se'n va més a la dreta; en un de ple, les notes s'estrenyen una mica. Canvia el dibuix de les L32–L42 i n'he mirat una part (L32, L35, L37–L39 i L42).
- `llico.sh 42`: tot bé; «octava» i «solta» fallen on han de fallar. Alumne simulat (principiant / ritme propi): trossos 52–98 % / 21–77 %; sencer 53–62 % / 6–10 %.
- Compte: `llico.sh 42 0 octava` demana arguments separats (des de zsh, una variable amb espais és un sol argument i toca bé).
- Vist al Mac: la llista, la primera partitura i el teclat amb els dits a les negres. No s'ha vist a l'iPhone.

## L43–L45, etapa 7 començada: el pas del polze i l'escala de do (2026-11-29)
- `Course.stage7` «Sortir dels cinc dits» (surt de `upcoming`; «Acords» queda com a etapa 8). L43 «El pas del polze», L44 «L'escala de do, pujant», L45 «L'escala de do, baixant». Només mà dreta; l'esquerra i la peça són a les L46–L47.
- `scaleKeys`: teclat fins al do agut (72) amb els dits 1 2 3 1 2 3 4 5. L'app no comprova els dits, i el text de la L43 ho diu.
- `LessonRunner.startRhythm`: amb pantalla o cable, un ritme amb el do agut demana l'octava exacta. El marge d'un error cada vuit notes també hi val: en una escala sencera, un sol do a l'octava equivocada es perdona.
- `llico.swift`, «octava»: ara també baixa una octava les notes de 72 amunt.
- `llico.sh 43`, `44` i `45`: tot bé; «octava» falla als passos L44 7, 10, 11 i L45 3; «solta», als de nota llarga curts. Alumne simulat (principiant / ritme propi): L43 84–98 % / 23–77 %; L44 81–99 % / 25–78 %; L45 80–99 % / 20–62 %. No mesura el pas del polze.
- Partitures mirades totes. No s'ha vist a la pantalla del Mac (estava bloquejada) ni a l'iPhone.

## L46–L47: l'escala amb l'esquerra i la peça de l'etapa 7 (2026-11-29)
- L46 «L'escala amb l'esquerra» (do greu–do del mig, dits 5 4 3 2 1 3 2 1; el do del mig en clau de fa). L47 «Muntanya amunt»: peça pròpia de vuit compassos, la dreta per tota l'escala amb el pas del polze, l'esquerra amb do, fa i sol de quatre cops. Etapa 7 tancada.
- El primer intent de la peça (el començament de «Joy to the World») es va descartar: el principiant simulat només la passava un 9 %, perquè gairebé tot són notes llargues.
- Les dues mans de la L47 necessiten dues octaves (48–72): en un telèfon dret les tecles fan menys de 30 punts. El pas 7 demana posar-lo de costat. No s'ha vist a l'iPhone.
- Pentagrama: l'última nota d'un rengle ple tampoc no toca la ratlla simple (canvien les L39, L41 i L47).
- `llico.sh 46` i `47`: tot bé; «octava» falla a tots els passos amb esquerra i «solta», als de notes llargues. A la L47, «octava» no falla als passos 4 i 5 (un do agut entre vuit notes es perdona). Alumne simulat (principiant / ritme propi): L46 82–99 % / 18–76 %; L47 trossos 83–99 % / 41–77 %, sencera 96–100 % / 10–14 %.
- Vist al Mac: la llista i el teclat de la L46.

## Vist a l'iPhone (2026-11-30)
- iPhone 16 Pro Max, per cable: `testEtapesSisISet` obre la L42 i la L47, dret i de costat, i en captura els passos i la peça sencera sonant i tocant-se. Passa. El test no toca les notes: no s'hi ha provat tocar amb dos dits, ni cap telèfon més petit, ni un piano.
- Arreglat:
  - Amb les dues mans (`score.grand`), el teclat no es parteix mai en pàgines: a la L47 dret calien dues octaves i només se'n veia una. Les tecles fan 29,7 punts al Pro Max; en un telèfon petit, uns 25.
  - La partitura segueix el rengle que sona (`LessonView.scoreRow`, `follow`). De costat no es desplaçava, i el segon rengle de les peces no es veia mentre es tocava.
  - De costat, als passos d'escoltar, el pols i la velocitat no cabien en una ratlla i la columna tapava el final de la partitura: ara van en dues.
- Instal·lada la versió amb la L47 a l'iPhone (Release) i al Mac.

## L41 corregida (2026-12-01)
- En Sergi va avisar que l'explicació era errònia. El pas 2 deia que el bemoll s'acaba a la ratlla, però l'exemple ja l'havia anul·lat amb un becaire. Ara l'exemple és `becRatlla` (mi♭ re mi♭ do | mi do), sense becaire.
- A les L41 i L42 ja no es diu «el mi blanc»: es confon amb la blanca, la figura de dos cops. «Blanca» només es diu de la tecla o de la figura.
- En Sergi ha provat l'app a l'iPhone (2026-12-01) i ha dit «va bé».

## L48–L50, etapa 8 començada: els acords (2026-12-01)
- `Tone.chord`: les altres notes d'un acord. Són de la mà de `also` si n'hi ha, i si no, de la primera. `Tone.others` dona totes les notes que comencen amb la primera (`also` i `chord`), amb el que dura cada una: és el que fan servir el jutge, el runner, el pentagrama i les proves. `soundingAlso`, `rhythmTargetAlso`, `alsoTarget` ara són llistes.
- Jutge: cada nota de l'acord es jutja per separat, però en un ritme amb acords es perdona un error cada vuit acords (no cada vuit notes).
- Pentagrama: les notes d'un acord van sobre el mateix punt i amb els pals cap al mateix costat. No hi ha dibuix per a notes veïnes (segones) dins d'un acord: se superposarien.
- Amb micròfon, els acords plens van al mode d'escoltar-se (`selfChecked`).
- L48 «L'acord de do» (trencat i ple, cada mà), L49 «Els acords de fa i de sol» (esquerra: do-mi-sol, do-fa-la, si-re-sol), L50 «L'acord menor» (do-mi♭-sol, dreta). Falten acompanyar una melodia i la peça. Ja no queda cap etapa a `upcoming`; la secció «Més endavant» s'amaga.
- Alumne simulat (principiant / ritme propi): L48 81–97 % / 33–78 %; L49 80–99 % / 16–76 %; L50 84–98 % / 35–77 %. No mesura que costi trobar l'acord.
- L41: els textos ja no diuen que el becaire torna la nota «blanca» (en Sergi: semblava que convertia una negra en una blanca).
- No s'ha vist a l'iPhone, ni tocat amb tres dits, ni amb un piano.

## Agent provador-iphone (2026-12-04)
- `.claude/agents/provador-iphone.md` (també a `~/.claude/agents/`): fa al telèfon la volta que faria en Sergi. Només quan ell ha dit que es pot fer servir el telèfon.
- `proves/iphone.sh 51,52 [dret|costat] [toca]`: passa `Recorregut/testLlicons` (lliçons senceres pas a pas, captura de cada pas i del mig dels exemples; comprovacions de marcs: tecles < 30 punts, botons que tapen partitura o teclat, coses fora de pantalla, no poder passar de pas), treu les captures, en fa fulls de contactes a `build/iphone/`, esborra el runner i torna a instal·lar la Release.
- Les proves d'interfície no es poden fer al Mac («Designed for iPad»). Primera volta (2026-12-04): llegir la pantalla element per element trigava 34 min i s'aturava; ara una sola lectura (`app.snapshot()`), 94–112 s per lliçó i orientació. Informe: `revisions/iphone-2026-12-04.md`.
- Arreglat després de l'informe: dit 3 al mi♭ de l'esquerra (L52); un sol compàs a dues mans ocupa tot l'ample (`StaffView.capacity`); a l'exemple, les tecles de l'acord aguantat continuen enceses fins que s'acaba (`LessonRunner`, `held`); l'avís fals «tapa la partitura» quan la partitura és més alta que el ScrollView.
- Arreglat després (mateix dia): de costat, la partitura no fa cas de `rowBeats` (`StaffView.wide`): la peça de la L52 passa de 6 rengles a 3; quan el que hi ha dins d'un ScrollView no hi cap, surt una ombra amb una fletxa avall a baix (`MoreBelow`, iOS 18; no surt mentre la pantalla segueix la partitura); `follow` deixa el rengle a baix també per al rengle 0, i el text del pas no desapareix; a L51–L52 el teclat de dues mans acaba al sol4 (tecles de ~34 punts dret); el pas 1 de la L52 diu que es posi el telèfon de costat. Encara no vist al telèfon.
- Pendents de l'informe: ~~dits repetits a tecles veïnes quan el teclat marca tots els acords; tecla negra marcada translúcida; teclat buit al pas 1 de la L52~~ (fets el 2026-12-05, vegeu a sota). Posar «No molestar» abans d'una volta (banners a les captures).

## Els tres últims punts de l'informe de l'iPhone (2026-12-05, des del núvol, sense compilar)
- P2, dits repetits: si una mà porta el mateix dit a dues tecles veïnes (a dos semitons o menys: el 5 al si i al do, el 3 al mi i al mi♭), el número només surt a les tecles de l'acord que sona o que ve; abans de començar, a les de la primera nota (`KeyboardView.fingerKeys`, `LessonView.stepFingerKeys`). Les altres continuen marcades, sense número. A les escales (1 2 3 1 2 3 4 5) el dit repetit queda lluny i es veuen tots, com abans.
- P5: la tecla negra marcada és opaca, d'un daurat fosc (`Theme.brassDark`), i no deixa veure les blanques del darrere.
- P6: als passos «Mira» amb un dibuix (símbol) ja no surt el teclat buit. De costat, amb la pantalla, el dibuix surt on hi havia el teclat (abans no sortia enlloc). Canvia també les L12, L13, L14 i L25.
- Fet al núvol, on no hi ha Xcode: no s'ha compilat ni vist. Cal compilar-ho al Mac i mirar-ho al telèfon (L51, L52, L49 i el pas 1 de la L12, dret i de costat).
- Al telèfon hi ha una altra app «Clau» (`com.sergicastillo.clau` 1.0) que no és d'aquest projecte.
- `proves/so.sh [lliçó]`: renderitza el so de cada pas amb `PianoTone` i diu si satura (també a `revisa.sh`). Primera troballa: quan l'alumne tocava un acord a la pantalla (4 veus a 0,32) el pic arribava a 1,5–1,8 a 23 passos de L49–L52. Arreglat: als passos amb acords cada tecla sona a 0,2 (`LessonRunner.keyGain`); ara cap pas no satura.

## L51–L52, etapa 8 tancada: acompanyar i la peça (2026-12-01)
- L51 «Acompanyar una melodia» (melodia original, un acord per compàs a l'esquerra: do, fa, sol, do) i L52 «Núvols i claror» (peça original de dotze compassos: claror en do major, núvols amb do menor, claror). Amb això el curs previst és complet: 52 lliçons, 8 etapes.
- Jutge: (1) si la primera tecla d'un grup de notes alhora és equivocada, l'error passa a una germana pendent quan arriba la bona (abans una sola tecla feia fallar tot l'acord); (2) amb acords, aixecar-ne un massa aviat és un sol error. Cinc proves noves a `proves/main.swift`; les xifres de l'alumne a L1–L50 no canvien.
- `Score.rowBeats`: cops per rengle. Les partitures de dues mans amb bemolls en porten dos compassos (amb quatre, el signe tocava un pal). Els dibuixos de L1–L50 no canvien.
- Els acords sols es toquen en negres: en rodones, el principiant simulat només passava un 31 %.
- `proves/llico.sh`: 47, 49, 51 i 52 bé; 51 «octava» i «solta», falla com toca. Alumne (principiant / ritme propi): L51 81–100 % / 17–75 %; L52 passos 74–100 % / 16–47 %, peça sencera 60–78 % / 3–6 %.
- Vist al Mac (llista, L52 passos 1 i 2 sonant). Instal·lada a l'iPhone (Release), però no s'hi ha provat. Sense provar: amb els dits a la pantalla, piano, micròfon, com sona.

## Auditoria de ChatGPT (2026-11-25)
- 17 punts sobre el commit 44eb4ba (abans de la L35). Gairebé tots són certs; en Sergi ha dit de començar pels arreglos petits.
- **Fets:**
  - 3: el jutge dona una nota per perduda amb el mateix rellotge que els tocs (`LessonRunner.inputDelay`), i el final espera aquest retard.
  - 9: `rhythmBeat` va de mig cop en mig cop (Double), també als exemples: les corxeres a mig cop encenen el seu punt.
  - 10: «Has tocat durant un silenci» només si el toc cau dins d'un silenci (`RhythmJudge.rests`); prova nova a `proves/main.swift`.
  - 11: els passos saltats es compten (`LessonRunner.skip()`); el final diu «Lliçó recorreguda» i quants n'has saltat, i no «Has tocat la peça sencera». La lliçó continua quedant com a feta.
  - 17: textos de les L11, L20, L22 (els dos quatres) i L25 (què és una octava).
- **Fets després (mateix dia):**
  - 1: amb micròfon, els passos on la nota de sota encara sona quan entra la melodia (`hold`) van al mode d'escoltar-se (`LessonRunner.selfChecked`): L33 passos 5, 7, 9 i 10; L34 passos 4, 6, 7, 9 i 10. El text diu «Mentre la nota de sota encara sona, el micròfon no et pot corregir».
  - 2: amb la pantalla o el cable, quan el pas té notes de la mà esquerra el jutge demana la tecla exacta (`RhythmJudge.exact`). Si el nom és bo i l'octava no, diu «Aquí anava un do més avall». Amb micròfon n'hi ha prou amb el nom.
  - 4: amb la pantalla o el cable, una nota de dos cops o més s'ha d'aguantar fins a mig cop abans del final (`RhythmJudge.released`). Si no, la marca surt malament i diu «Mantén la tecla apretada». El cable també passa quan s'aixeca la tecla (`MIDIInput.onRelease`).
  - `proves/llico.sh <lliçó> [desplaçament] [bé|solta|octava]`: fa córrer el LessonRunner de debò i ara també aixeca els dits. L'alumne simulat no aixeca els dits ni s'equivoca d'octava: les seves xifres no canvien.
- **Pendents, per ordre:** micròfon: errors, permisos, fils i filtre d'octaves (5, 6, 8), millor amb un piano de debò; L24 per graons (12, ho ha de decidir en Sergi); ~~teclat en pantalles petites (13)~~ (avís de posar-lo de costat, 2026-12-06); compàs 3/4, alteracions i acords abans de les etapes 6–7 (14); publicar: política de privacitat dins l'app, Mac, fitxa (7, 15, 16).

## Decisions d'en Sergi
- En els ritmes curts no es perdona una blanca escurçada. Per això el principiant simulat es queda a uns 30 % als passos difícils, i en Sergi ho vol així.
- Mai simuladors d'iOS: les proves es fan a l'iPhone per cable.
- El provador no toca Clau/, ClauUITests/ ni el projecte, i no fa commits.
- Des del 2026-11-25 es pot pujar tot a internet (abans no es pujava res). El codi és a https://github.com/sergicas/clau-app, repositori públic des del 2026-11-25. Aquell dia es va demanar una auditoria a ChatGPT (xat «Fes una auditoria de l'app Clau…»); falta llegir-ne el resultat. Enviar res a Apple continua demanant el seu sí.
- A les L33 i L34 les dues mans mai comencen alhora (2026-11-24). Des de la L35 sí: amb cable ho comprova l'app i sense cable l'alumne s'escolta (2026-11-25).

## Pendent
1. ~~Veure la L32 a l'iPhone.~~ **Fet el 2026-11-24:** testLlegir i testEsquerra han passat (el telèfon anava per xarxa local, no per cable). Les captures e08, e09, g12 i g13 són correctes. Abans, dues proves d'interfície havien fallat amb «Timed out while enabling automation mode». Abans de provar-ho, cal:
   - que el telèfon estigui desbloquejat i amb la pantalla encesa;
   - que el Mode de desenvolupador estigui activat;
   - acceptar qualsevol avís que surti al telèfon.

   Ordre de prova:
   ```
   xcodebuild -project Clau.xcodeproj -scheme Clau -destination 'id=00008140-001154DA2EE3001C' \
     -derivedDataPath build/ddtest -resultBundlePath build/proves-iphone.xcresult test \
     -only-testing:ClauUITests/Recorregut/testLlegir -only-testing:ClauUITests/Recorregut/testEsquerra
   ```
   Després:
   - exportar les captures amb xcresulttool;
   - mirar e08-l32-peca, e09-l32-primer-tros, g12 i g13;
   - desinstal·lar el runner `cat.sergicastillo.clau.uitests.xctrunner`.
2. Coses obertes que en Sergi no ha demanat:
   - Ningú ha provat l'app amb un piano de debò.
   - ~~La L24, pas 6, és al 22 %.~~ 2026-11-24: nou pas 6 «on es torna a començar» (el final i el principi, 62 %) abans de les dues vegades (ara pas 7, 22–30 %). L'últim no pot pujar sense perdonar blanques: té sis notes llargues.
   - ~~La L35: cal triar com es comprova.~~ Triat i fet el 2026-11-25 (cable i escoltar-se). Falta provar-ho amb un piano digital de debò.
   - L'auditoria demanada a ChatGPT el 2026-11-25: falta llegir-ne el resultat.
   - ~~Els punts de pols de les notes llargues queden amuntegats.~~ 2026-11-24: es reparteixen des del cap de la nota fins al de la següent (`StaffView.drawPips`).

## So sense espetecs (2026-12-06)
- Una nota de `PianoTone` arriba gairebé al doble del seu guany en l'atac. Quan coincideixen l'acord, la melodia i el clic del pols, la suma passava d'1 (pic 1,27 a L51–L52) i l'app la tallava en sec. Baixar els volums no n'hi havia prou (tot a 0,16 encara feia 1,12).
- Ara `AudioEngine.render` passa per `SoftLimit` (Clau/Pitch.swift): fins a 0,8 no canvia res, i per sobre arrodoneix cap a 1 sense arribar-hi. `proves/so.sh` continua donant el pic de la suma, abans del limitador; els .wav ja surten com sonen a l'app (L52 pas 2: 0,996, cap mostra tallada).
- No s'ha escoltat al telèfon.

## Etapa 9: cançons per practicar (2026-12-06)
- En Sergi va demanar cançons senzilles a dues mans. Nova etapa 9 «Cançons per practicar» (`Course.stage9`), quatre cançons populars sense drets, la dreta sempre de do a sol:
  - L53 «El xai de la Maria» (Mary Had a Little Lamb), amb do o sol a sota (`bassSong`, com la L37).
  - L54 «Al clar de la lluna» (Au clair de la lune): només la frase del començament, que es canta dues vegades (la del mig surt dels cinc dits).
  - L55 «En Joanet» (Hänschen klein), amb els acords de do i sol (`chordSong`, com la L51).
  - L56 «Les campanetes» (la tornada de Jingle Bells), amb do, fa i sol. Ritme simplificat: sense corxeres ni punts.
- Totes són peces (`isPiece`): escoltar-la, la dreta sola, l'esquerra sola, trossos de quatre compassos i, a les llargues, meitats i sencera. L'esquerra sola amb acords va en negres (`leftOnly`); amb notes soles, do i sol de quatre cops (`odaBaixos`).
- Alumne simulat (principiant, molt lent): trossos 41–97 %; meitats 18–38 %; senceres L53 60 %, L54 (la frase) 44 %, L55 7 %, L56 14 %. Tenen moltes notes llargues, i el principiant n'escurça un 30 %. Com la L15, les senceres llargues queden baixes.
- `prova.sh`: «Tot bé» (56 lliçons). `so.sh`: com la L52 (pic de la suma 1,27, ara arrodonit pel limitador). `ClauUITests/Recorregut.swift`: `total = 56`.
- No s'ha vist ni compilat l'app (només el motor, a Linux). Cal mirar-ho al Mac i al telèfon.

## Teclat en telèfons petits (punt 13 de l'auditoria, 2026-12-06)
- Amb una mà, el teclat ja es partia en octaves si les tecles feien menys de 30 punts. Amb les dues mans no es pot partir. Hi caben la majoria (48–67, 12 blanques: uns 30 punts en un telèfon de 375); no hi caben L47 (15 blanques, uns 24) ni L51–L56 (13 blanques, uns 28).
- Ara, si es toca amb les dues mans i les tecles queden per sota de 30 punts, a sobre del teclat surt «De costat, les tecles són més grans» (`KeyboardView.turnHint`, identificador `posa-de-costat`). De costat no surt.
- Sense compilar ni veure. Al Mac, comprovar que el símbol `rectangle.landscape.rotate` es veu.

## Etapa 10: cançons d'un pas més (2026-12-06)
- En Sergi va demanar cançons més avançades i «modernes, tipus Let It Be». Les cançons modernes tenen drets: no s'hi posen. En lloc seu, melodies pròpies amb els acords del pop i clàssics sense drets. Després va demanar partitures de 30 o 40 compassos.
- `Course.stage10` «Cançons d'un pas més»:
  - L57 «L'acord de la menor» (`leftAm` = do, mi, la: del do, només es mou el polze) i els quatre acords del pop (do, sol, la menor, fa). No és peça.
  - L58 «Oh, Susanna» (Foster, 1848), 33 compassos: comença a mig compàs (`leftFirst`: l'esquerra sola al primer cop), la dreta fins al la (dits `susannaFingers`: 1 2 3 al do-re-mi, 4 al sol, 5 al la). Quatre estrofes; la 2a i la 4a amb l'esquerra a «um-pa» (`oomPah`: baix als cops 1 i 3, la resta de l'acord als 2 i 4).
  - L59 «Quan els sants» (When the Saints), 32 compassos: la cançó dues vegades; cada frase comença amb l'acord sol i la dreta al segon cop.
  - L60 «Quatre acords» (pròpia), 36 compassos: estrofa, tornada, estrofa, tornada i final, amb notes amb punt (1,5 + 0,5).
  - L61 «Pluja d'estiu» (pròpia, balada), 32 compassos: estrofa (la menor, fa, do, sol) i tornada (fa, do, sol, la menor), dues vegades.
- `bothKeys`, `bothListen`, `bothRhythm` i `handRhythm` accepten `fingers` (dits de la dreta). `bothKeys` arriba fins a la nota més aguda si passa del sol. `handKeys` ja no compta els silencis. `Tone.rightPart`: la dreta sola, amb silenci on l'esquerra toca sola.
- Alumne simulat (normal / principiant, molt lent): senceres L58 100 % / 84 %, L60 85 % / 8 %, L61 85 % / 6 %, L59 28 % / 0 %. L59 és plena de notes de quatre cops: els trossos van del 72 al 92 % per a l'alumne normal i del 24 al 68 % per al principiant.
- `prova.sh`: «Tot bé» (61 lliçons). `so.sh`: pic de la suma 1,30, arrodonit pel limitador. `Recorregut.swift`: `total = 61`.

## Etapa 11: nivell 3 (2026-12-06)
- En Sergi va demanar una tercera tanda, de nivell 3. `Course.stage11` «Nivell 3»; a les peces, el teclat no marca els dits (`noFingers`: `bothKeys` amb `fingers: [:]`).
  - L62 «L'acord de re major» (`leftD` = re, fa♯, la; dits 5 3 1) i sol–do–re–sol. `chordKeys`/`chordNotes` accepten `flat: false` (el fa♯ es diu sostingut) i `fingers`.
  - L63 «Minuet en sol» (Petzold, de l'àlbum d'Anna Magdalena Bach), 3/4, 32 compassos: la part A (16) amb acords aguantats (`bar3`) i un altre cop amb l'esquerra de vals (`waltz`: baix al 1r cop, resta de l'acord al 2n i al 3r). Dreta del fa♯4 al sol5.
  - L64 «Per a Elisa» (Beethoven), el tema quatre vegades, 33 compassos en 3/4: les semicorxeres de l'original (3/8) s'escriuen com a corxeres. L'esquerra va del la2 al si3 (mi-sol♯-si en lloc de mi2-mi3-sol♯3, per no allargar el teclat). Teclat del la2 al mi5.
  - L65 «Ciutat de nit» (pròpia), 32 compassos: síncopes (1, ½, 1, ½, 1) i, a la tornada, l'acord sol mig cop abans que la dreta (`leftAhead`, amb `hold: 4`).
- `bothKeys` comença més avall si l'esquerra hi baixa, i només posa `flats` sense partitura (amb partitura, el teclat ho treu de la partitura: el re♯ i el fa♯ es diuen sostinguts). `withChord(..., beats:)` per als compassos de tres. `measures` talla trossos per compassos.
- Alumne simulat (normal / principiant, molt lent): senceres L63 100 % / 67 %, L64 100 % / 100 %, L65 99 % / 71 %; trossos 87–100 % / 50–98 %. No mesura moure la mà ni trobar les notes sense números.
- `prova.sh`: «Tot bé» (65 lliçons). `so.sh`: cap pas no satura. `Recorregut.swift`: `total = 65`. Les partitures no s'han mirat dibuixades.

## Cançons de les etapes 9–11 refetes: menys sosses (2026-12-07)
- En Sergi va dir que les cançons eren «molt sosses». Tres canvis, a totes les cançons de les etapes 9, 10 i 11 (L53–L56, L58–L61, L63–L65; L57 i L62 no canvien):
  - **Velocitat de debò.** `bothListen`, `bothRhythm` i `handRhythm` accepten `bpm` (abans, sempre 60). L'exemple sona a la seva velocitat (Xai 100, Lluna 88, Joanet 104, Campanetes 116, Susanna 120, Sants 112, Quatre acords 96, Pluja 72, Minuet 116, Elisa 104, Ciutat 100) i es practica més lent (63–88). L'últim pas torna a pujar: sencera a la seva velocitat a les curtes; a les llargues, només un tros i una mica per sota (Campanetes 104, Susanna 104, Minuet 100, Ciutat 92), perquè l'alumne normal no passava.
  - **L'esquerra es mou.** Eina nova: `mel("e4 d4 c4:2 r:0.5 f#4:1.5")` escriu una melodia en text, i `song(melodia, play(acords, estil))` hi posa l'esquerra compàs per compàs i ho ajunta (amb `hold`/`alsoHold` on una mà aguanta mentre l'altra toca). Estils (`Comp`): `alternate` (do i sol, mig compàs cada una), `oomPah`, `arpeggio` (greu-mig-agut-mig), `rolling` (baix aguantat i arpegi a sobre, per a balades), `pop` (1, 2-i, 3-i), `beats`, `bassFirst`, `waltz`, `held`. Les cançons canvien d'estil a la segona vegada (Lluna, Susanna, Sants, Minuet).
  - **Ritmes de debò i melodies pròpies noves.** Campanetes i Susanna amb les notes amb punt de l'original. «Quatre acords», «Pluja d'estiu» i «Ciutat de nit» reescrites amb notes repetides ràpides, salts i una tornada que puja (fins al la o al do de dalt).
- S'han tret els ajudants vells d'aquestes etapes (`bassSong`, `chordSong`, `leftOnly`, `oomPah`, `leftFirst`, `bar3`, `waltz` de l'etapa 11, `Tone.withoutBass`/`rightPart`…). `measures` ara és de quatre cops si no es diu.
- `StaffView`: a les dues mans, si una mà calla mentre l'altra toca i no aguanta res, hi va el silenci (abans només amb `hold`), i hi ha el silenci de mig cop. Només si aquella mà toca en algun moment del compàs.
- Compassos: Xai 8, Lluna 8, Joanet 16, Campanetes 16, Susanna 33, Sants 32, Quatre acords 36, Pluja 32, Minuet 32, Elisa 33, Ciutat 32. Cap nota no passa la ratlla de compàs.
- Alumne simulat: tots els passos els passa l'alumne normal a molt lent; els avisos que queden són del principiant (l'esquerra sola de notes de dos cops a L53–L54, les senceres llargues) i Susanna més de pressa (alumne normal, lent: 56 %).
- `prova.sh`: «Tot bé» (65 lliçons). Sense compilar l'app (StaffView no es pot compilar a Linux) ni veure les partitures dibuixades: cal mirar-ho al Mac.
- Vist al Mac (dibuixades, 2026-12-07): amb quatre compassos per rengle, les corxeres es trepitjaven (Minuet, Ciutat de nit, Quatre acords). Ara `bothScore` posa dos compassos per rengle si alguna cosa comença a mig cop (`rowBeats = 2 * meter`), com ja feia amb els bemolls. De costat continuen sent quatre. La L60 no surt amb `pentagrama.sh --curs`: la imatge sencera és massa alta per a `ImageRenderer`.
- També al pentagrama: quan la melodia fa un silenci, l'esquerra (si no aguanta res) porta el seu silenci, i el silenci va al pentagrama de la mà que calla. Revisades dibuixades totes les partitures de L53–L65 (en trossos de tres passos, amb un dibuixant provisional a /tmp del Mac). Instal·lat a l'iPhone (b532084).
- Volta del provador a l'iPhone (L56 i L60, dret i de costat): cap problema als marcs, el so no satura en cap pas de L53–L65 (`so.sh`). Les banderoles de les corxeres soltes tocaven la ratlla de compàs: ara cada corxera solta guarda una mica d'espai darrere (476654e), instal·lat. Falten L58, L63, L64 i L65 al telèfon; el provador necessita en Sergi davant del Mac per aprovar ordres, i tandes de dues lliçons (el Mac atura les tasques de fons als 30 minuts).
- «Per a Elisa» (L64) tenia només el tema, quatre vegades. Ara és com la peça: el tema dues vegades (la segona acaba pujant la-si-do-re), la segona part en do major (la dreta aguanta, l'esquerra fa do-mi-sol, sol-sol-si i la-mi-la; l'esquerra del do no fa do-sol-do perquè el do central aniria a la clau de sol) i el pont de l'acord de mi cap al tema un cop més. Dos passos nous per a la segona part. 29 compassos. Instal·lat a l'iPhone (c1d7383).
- Al Mac, `~/.claude/settings.json` té ara regles `permissions.allow` per a les ordres de sempre (portar canvis amb `git -C …/clau-app`, `xcodebuild`, instal·lar amb `devicectl`, el dibuixant de /tmp/clau-revisio, `sips -c`, llegir el projecte). Còpia de l'anterior a `settings.json.abans-clau`. Al moment de posar-les, el Mac encara preguntava: potser cal reiniciar Claude Code al Mac.
- Pantalla del curs: índex just sota «Continua», per nivells (Inicial 1–4, Mitjà 5–8, Avançat 9–11, `Course.levels`), cada un amb el seu indicador d'agulla i color. Tocar una etapa hi baixa; cada etapa té un botó per tornar a l'índex. L'etapa 11 es diu ara «Bach, Beethoven i síncopes».
- Volta del provador a l'iPhone (L58, L63, L64, L65): `revisions/iphone-2026-12-08.md`. Arreglat: de costat, amb partitura, el text va a la columna dels botons (abans tallava la clau de fa); els passos d'escoltar no es mouen durant el compte enrere ni al primer rengle; el darrer rengle s'acaba a la doble barra; més lloc per a banderoles i punts abans d'una ratlla; «posa'l de costat» al començament del text. Dues corxeres seguides de la mateixa mà dins d'un cop van unides amb una barra horitzontal (3173153). Els acords de la L65 (P2): l'espai de més de cada nota va ara segons el que dura (una negra com dues corxeres) i el cap sempre a 1 espai del començament; han millorat, però no queden del tot iguals (6497098). En Sergi ho ha mirat a l'iPhone: es veuen separats.
- Piano per cable (Yamaha P-225, USB): GarageBand el sent, o sigui que el cable va bé. La pantalla del curs ara diu «Piano connectat per cable: nom» triï el que triï, i en endollar-lo es tria «Un piano». En Sergi ho ha provat: surt la frase verda i Clau passa a la nota següent quan toca la tecla bona. Abans no anava perquè tenia triada «La pantalla».
- Minuet (L63): ara té la segona part (compassos 17–32 de Petzold, dreta original; l'esquerra, acords al nostre estil: baix a l'u i acord al dos, amb mi menor i la major nous). L'escolta i el «sencer» són primera part + segona, una vegada cada una. Set passos nous; 25 minuts.
- Pantalla del curs: botó fix «↑ Índex» a baix a la dreta quan la llista ha baixat (iOS 18; abans, sempre), i el botó de cada etapa ara diu «Índex». En Sergi no veia el botó d'icona sola.
- Corxeres unides també quan l'altra mà toca alhora (és a l'altre pentagrama).
- Lliçó: a dalt, «Lliçó N · Pas X de Y ⌄». Tocant-lo, un menú amb tots els passos (número i començament del text) per anar a qualsevol (`LessonRunner.go(to:)`). En Sergi no sabia quin era «el pas 11»: a l'app no hi havia números. Instal·lat (ceb781e).
- Volta del provador a l'iPhone (L58, L63, L64, L65): `revisions/iphone-2026-12-09.md`. De costat, als passos amb partitura, el text del pas no es veia (la columna de la dreta no tenia alçada). Ara, de costat i tocant a la pantalla, la capçalera va només damunt de la partitura, la columna comença a dalt, el text té un mínim d'alçada (`.callout`), els botons són més baixos (`.controlSize(.small)` a `PrimaryButton`/`SecondaryButton`) i, a escoltar, «▶» i «Ara jo» van l'un al costat de l'altre. Vist a l'iPhone amb la L64 de costat (f169380): el text es veu sencer (tres o quatre ratlles), sense fletxa al damunt; als passos de tocar, «Comença» i «Salta» (curt; l'etiqueta d'accessibilitat continua sent «Salta aquest pas») van en una fila. Silenci d'un cop i mig (o tres) amb punt. Corxeres unides per pentagrama, també la de l'esquerra que és `also` de la dreta (Per a Elisa). «premudes» (només proves) a baix a la dreta. Pendent: la franja buida dret, sota la velocitat (P2).

## Índex horitzontal i nivell 4 començat (2026-12-16)
- Índex: cada nivell és una targeta amb les seves etapes, i es passa d'una a l'altra lliscant de costat (`CourseView.levelCard`, `CourseScreen.LevelCard`). En Sergi ho ha vist bé a l'iPhone.
- Nivell 4 «Concert» (negre, estrella), etapa 12 «El baix d'Alberti»: nou `Comp.alberti` (baix, dalt, mig, dalt, de mig en mig cop; amb `song(..., meter: 2)` canvia d'acord a cada mig compàs).
  - L66 «El baix d'Alberti»: do, fa i sol desplegats, amb números de dit a l'esquerra; després la dreta hi posa notes llargues.
  - L67 «Ah, vous dirai-je, maman» (popular francesa, domini públic; la melodia d'«Estrelleta»): 12 compassos, acords a cada mig compàs.
  - L68 «Sonatina en do» (peça pròpia): A, B (acaba al sol), A.
  - `proves/prova.sh`, `proves/llico.sh 66/67/68`, `proves/alumne.sh` (cap avís de les noves), `proves/android.sh 66,67,68` (AlumneTest 492 voltes): tot bé. `curs.json` exportat (68 lliçons).
- Etapa 13 «Tonalitats noves» (nivell 4):
  - L69 «L'escala de re major»: fa♯ i do♯, dits com la de do; acords de re i la major amb l'esquerra (el polze es queda al la); una melodia curta amb el baix d'Alberti.
  - L70 «El cànon de Pachelbel» (cap al 1680): el baix de vuit notes, a cada cop (`canonCops`: una nota per cop; amb notes de dos cops seguides l'alumne simulat corria i no passava), i les dues primeres frases del violí. Les notes de la dreta es practiquen primer sense pols. El sisè re del baix va amunt perquè l'esquerra no baixi tant.
  - L71 «Frère Jacques» en fa major: l'escala amb el si♭ (polze per sota després del dit 4) i la cançó amb l'acord de fa en «um-pa» (`leftFRoot`).
  - `keyKeys`: teclat per a escales que no són de do. `prova.sh`, `llico.sh 69/70/71`, `alumne.sh` (cap avís de les noves) i `android.sh 69,70,71`: tot bé.
- Etapa 14 «En menor» (nivell 4, 2026-12-17):
  - L72 «L'escala de la menor»: la natural (com la de do, des del la) i l'harmònica amb el sol♯; acords de la menor i mi major (`leftE` = si, mi, sol♯) i una melodia curta amb el baix d'Alberti.
  - L73 «Greensleeves» (popular anglesa, segle XVI, domini públic): 3/4 de vals, amb anacrusi (`greenAnacrusi`: dos cops de silenci i el la) i negres amb punt. Acords amb el baix de debò a sota (`gAm`, `gC`, `gG`, `gEm`, `gE`). És la més difícil de l'etapa per a l'alumne simulat (principiant ~45 % a la primera frase, molt lent), però sense avís.
  - L74 «Romança en la menor» (peça pròpia): A (la menor, re menor, mi, la menor), B (do, sol, fa, mi), A; baix d'Alberti. Acord nou: re menor (`leftDm`).
  - Android: el dibuix `leaf.fill` és `Icons.Filled.Eco`.
  - `prova.sh` (74 lliçons), `llico.sh 72/73/74`, `alumne.sh` (cap avís de les noves), `android.sh 72,73,74` (AlumneTest 567 voltes) i la compilació de l'iPhone: tot bé. Instal·lada a l'iPhone (Release, a45cb07).
- Etapa 15 «Dues veus» (nivell 4, 2026-12-17):
  - Nou `duet(dreta, esquerra)`: cada mà amb les seves notes i silencis; `hold` a l'esquerra aguanta una nota mentre comença la següent. `song` i `duet` comparteixen `together` (el `curs.json` de les lliçons 1–74 no ha canviat).
  - L75 «Dues veus»: notes llargues contra notes a cada cop, d'una mà i de l'altra, i moviment contrari.
  - L76 «Cànon a dues veus» (peça pròpia): quatre trossos de dos compassos sobre do i sol; l'esquerra repeteix la dreta dues octaves més avall, dos compassos tard.
  - L77 «Preludi en do» (Bach, «El clavecí ben temperat», 1722, domini públic): els onze primers compassos i un final en do. Cada dibuix una vegada per compàs, en corxeres (l'original, en semicorxeres i dues vegades). L'esquerra, una octava més avall que l'original (menys als compassos 10 i 11) perquè quedi a la clau de fa.
  - Les blanques seguides (tres o més) feien caure l'alumne principiant: el moviment contrari i el cànon van amb negres.
  - `prova.sh` (77 lliçons), `llico.sh 75/76/77`, `alumne.sh` (cap avís de les noves), `android.sh 75,76,77` (AlumneTest 598 voltes), compilació i instal·lació a l'iPhone: tot bé.
- Nivell 5 «Mestre» (bronze, `brassDark`; trofeu: `trophy.fill` a l'iPhone, `Icons.Filled.EmojiEvents` a Android): en Sergi va veure que el nivell 4 tenia més etapes que els altres (2026-12-17). El nivell 4 acaba a l'etapa 15 (L77 diu que és l'última del nivell 4) i el 5 comença a la 16. Les etapes noves van al nivell 5.
- Etapa 16 «Acords girats» (nivell 5, 2026-12-17):
  - Nou `coral(...)`: a cada moment, un acord a la dreta (`also` i `chord`) i el baix a l'esquerra (la nota principal). Amb el micròfon, doncs, se sent el baix.
  - L78 «Acords girats»: el do de la dreta girat i girat dues vegades, i do girat, fa i sol girat amb la mà quieta; al final, amb el baix a l'esquerra.
  - L79 «Amazing Grace» (himne; la melodia «New Britain», americana del 1829, domini públic) en sol: 3/4, anacrusi del re, vals a l'esquerra (sol, do i re). Les notes de la dreta sola es practiquen sense pols: amb pols, tantes blanques seguides feien caure l'alumne principiant.
  - L80 «Coral» (peça pròpia): dues frases de quatre compassos, acords a la dreta i baix a l'esquerra, a cada cop; la segona passa pel la menor, el re menor i el mi.
  - `prova.sh` (80 lliçons), `llico.sh 78/79/80`, `alumne.sh` (cap avís de les noves), `android.sh 78,79,80` (AlumneTest 629 voltes), compilació i instal·lació a l'iPhone: tot bé.
- Etapa 17 «Escales i arpegis» (nivell 5, 2026-12-18):
  - L81 «L'escala amb les dues mans»: la de do, a dues octaves de distància (`ambDuesMans`); a una sola octava, el do de dalt de l'esquerra s'escrivia a la clau de sol.
  - L82 «Arpegis»: el de do amb la dreta, una i dues octaves; amb l'esquerra des del do greu; i arpegis de do, fa i sol sobre el baix.
  - L83 «Estudi en do» (peça pròpia): A (escala de corxeres), B (arpegis), A; l'esquerra aguanta un acord per compàs. L'esquerra sola es practica amb un acord a cada cop (aguantats, l'alumne principiant no passava).
  - `prova.sh` (83 lliçons), `llico.sh 81/82/83`, `alumne.sh` (cap avís de les noves), `android.sh 81,82,83` i la compilació de l'iPhone: tot bé. Instal·lada a l'iPhone amb l'etapa 18; en Sergi hi veu les peces noves (2026-12-18).
- Etapa 18 «Clàssics famosos» (nivell 5, 2026-12-18): tres peces de domini públic.
  - L84 «Petita serenata nocturna» (Mozart, 1787): quatre compassos en sol; dreta sola, després en octaves (l'esquerra −24, `duet`), després amb acords gG i leftD aguantats.
  - L85 «A la cova del rei de la muntanya» (Grieg, 1875): en la menor, corxeres; esquerra en negres (`reiBaix`); cada vegada més de pressa (72 → 76 → 92).
  - L86 «Marxa turca» (Mozart, 1783), la peça de l'etapa: només la primera frase, amb les semicorxeres fetes corxeres; anacrusi «r:2 b4 a4 g#4 a4»; esquerra «um-pa» (tAm, tE, tG, tB, a sota de do central).
  - Al Fold obert i de costat, el darrer compàs de la Marxa turca queda sol en una línia (9 compassos); a les altres mides, bé.
  - `prova.sh` (86 lliçons), `llico.sh 84/85/86`, `alumne.sh` (cap avís), `android.sh 84,85,86`, compilació i instal·lació a l'iPhone: tot bé.
- Al Fold: Clau-0.3.apk (976cb63) instal·lada i funciona. Al Fold: Clau-0.8.apk (a1e3ab4, amb les etapes 14 a 17 i el nivell 5), instal·lada per en Sergi des del Drive (2026-12-18). Al Drive: Clau-1.0.apk (8bb7030, amb la icona definitiva del dinosaure, el mapa del curs, el personatge de l'arc de Sant Martí, les animacions, l'estil per a nens, les estrelles, les etapes 18 i 19, els guionets que es poden tocar, «La següent», la pantalla d'inici de cada lliçó i els objectius complets), encara no instal·lada al Fold; les anteriors són a la paperera. Per instal·lar un APK, cal apagar abans el Bloquejador automàtic de Samsung (es torna a encendre sol). Pendent: més etapes del nivell 4. A l'iPhone s'hi han vist els nivells en horitzontal (2026-12-16).
- Xcode 27.3 al Mac diu «CoreSimulator is out of date» i no carrega el connector de dispositius (CoreDevice): compila, però per instal·lar a l'iPhone potser cal obrir Xcode una vegada perquè acabi d'instal·lar els components.

## Clau per a Android (2026-12-14)
En Sergi la vol al Samsung Galaxy Z Fold 7, primer com a fitxer (APK) i sense Google Play. Res a Google Play sense el seu sí.
- Codi a `android/` (Kotlin + Compose, minSdk 29). Les lliçons no es copien a mà: `proves/exporta.sh` treu `Course.swift` a `android/app/src/main/assets/curs.json`. **Cada cop que canviï una lliçó, cal tornar-lo a passar.**
- El motor és una traducció línia per línia: `RhythmJudge.kt` (Rhythm.swift), `Pitch.kt` (Pitch.swift), `LessonRunner.kt`, `AudioEngine.kt` (AudioTrack + AudioRecord), `MidiInput.kt` (android.media.midi). Si es canvia el de l'iPhone, cal canviar el d'Android.
- Pantalla de la lliçó (`LessonScreen.kt`): dreta; de costat (columna de botons a la dreta, com a l'iPhone) quan l'alçada és < 480 dp o el Fold obert està de costat; i el Fold obert dret, amb el teclat que s'adapta a l'alçada. Les claus de sol i de fa es dibuixen amb la lletra Noto Music (OFL, `res/font`).
- Signatura: `android/app/clau-instal.keystore` (contrasenya `clau-android`), al repositori a propòsit: per actualitzar una app instal·lada a mà, totes les versions s'han de signar amb la mateixa clau, i el núvol s'esborra. Per a Google Play caldria una clau de pujada a part.
- Compilar al núvol: SDK a /opt/android-sdk (cmdline-tools, platforms;android-35, build-tools;35.0.0), `cd android && ANDROID_HOME=/opt/android-sdk ./gradlew assembleRelease` → `app/build/outputs/apk/release/app-release.apk` (2 MB).
- Proves, sense emulador (al núvol no n'hi pot haver): `./gradlew testDebugUnitTest`.
  - `MotorTest`: les mateixes proves que `proves/main.swift` (sentir notes, ritme, dues mans, acords, curs).
  - `AlumneTest`: un alumne que ho fa tot bé recorre les 65 lliçons a la pantalla i amb piano per cable, amb el rellotge de Robolectric (449 voltes de ritme).
  - `PantallesTest`: captures a les mides del Fold (tancat 411×960 dp, obert 750×832 dp, dret i de costat) a `app/build/captures/`.
  - Maven Central de vegades diu «429» des del núvol: per això `settings.gradle.kts` fa servir primer la còpia de Google.
- APK 0.1 al Drive d'en Sergi (Clau-0.1.apk). Al Fold (2026-12-16): s'instal·la i s'obre, el so de l'exemple se sent, i el teclat de la pantalla sona i fa passar a la nota següent.
- Encara no provat al Fold: el micròfon i el piano per cable (en Sergi ho ha deixat per més endavant).
- **Agent `provador-android`** (`.claude/agents/provador-android.md`), per provar en lloc d'en Sergi:
  - Sense telèfon: `proves/android.sh 8,30,64` (o `totes`): MotorTest, AlumneTest, ProvadorTest, una captura de cada pas a les quatre mides del Fold (`PantallesTest.llicons`, `-Pllicons=`), fulls de contactes i l'APK. Tot a `build/android/`.
  - Amb el Fold connectat al Mac: `proves/fold.sh 64 [dret,costat] [pantalla|micro]` (`proves/fold.py`). Instal·la l'APK, obre la lliçó amb `--es toca pantalla`, i l'app la recorre sola (`Provador.kt`, etiqueta de registre «Clau-prova»); l'script en fa una captura a cada pas. Amb `micro`, l'instrument és «Un piano» i el Mac fa sonar cada nota que cal pels altaveus (`afplay`). Tot a `build/fold/`.
  - Primera volta (sense telèfon): `revisions/android-2026-12-16.md`. Arreglat a Android: al Fold tancat i dret, les partitures de dues mans van de dos en dos compassos (`StaffLayout.narrow`; abans l'última nota sortia del pentagrama) i, amb partitura, el text i el teclat són una mica més petits; ♭ ♯ ♮ amb Noto Music (al pentagrama, als xips, al teclat i al text; la serif d'Android els feia minúsculs); lloc per al punt de les notes amb punt dins del compàs (L65 p6). Pendent: a l'iPhone, mirar si els acords amb punt de la L65 p6 també queden junts; als dos, P1 (abans de «Comença» només surt el dit de la primera nota a les tecles negres de la L42).
  - Per a la part del Fold, cal una vegada: al Mac, `proves/android-sdk.sh` (Java 17, eines d'Android i adb amb Homebrew; instal·la programes, cal el sí d'en Sergi); al Fold, Configuració → Quant al telèfon → Informació del programari → tocar set vegades «Número de compilació»; després Configuració → Opcions de desenvolupador → activar «Depuració USB»; endollar-lo al Mac i acceptar «Permetre la depuració USB?» (marcant «Permet sempre des d'aquest ordinador»).
  - Fet al Mac (2026-12-16): `proves/android-sdk.sh` (SDK a /opt/homebrew/share/android-commandlinetools). El Fold d'en Sergi ja té la depuració USB (adb: RFCY81PZJVJ, SM-F966U1).
  - Volta al Fold (2026-12-16, obert, dret i de costat, L1, L9, L24): `revisions/android-2026-12-16-fold.md`. Tot acaba bé. Arreglat després: al Fold obert la partitura es fa a la mida de l'espai que queda (`LessonUi.fitSpacing`: dret s'encongeix perquè es vegi sencera, de costat s'estira); ♭ ♯ ♮ dins el text amb `res/font/noto_music_text.ttf`, una còpia de Noto Music només amb aquests tres signes i alçada de línia normal (la de Noto Music feia els xips més alts). Vist al Fold: el so surt 143 ms tard (el jutge ho compensa; caldria saber si en Sergi ho nota), i la lletra del sistema del Fold és més petita que la de les captures. Pendents: L42, L47, L52, L65 al Fold (el cable es va desconnectar), i el Fold tancat. El provador va deixar el gir automàtic del Fold apagat.
  - Segona volta al Fold (8a73147, L24, L42, L47 fins al pas 6 de costat): tot acaba bé, però la partitura ajustada encara no hi cabia (l'alçada calculada no tenia en compte l'espai entre lletres del tema ni el marge de l'esvaïment). Arreglat després: `portraitRoom` mesura el text amb `LocalTextStyle`, hi ha un marge de 20 dp, i quan una partitura no hi cap ni petita (dues mans en dos sistemes) el teclat baixa a 150 dp i el text a 21 sp (`crowded`). Espaiat mínim: 6,5 (dues mans) i 10 (una mà). `PantallesTest` fa ara el Fold obert a 750 × 790 i 832 × 710 dp, el lloc que queda de debò sense les barres del sistema. Les peces de tres sistemes (L65 p16) encara no hi caben senceres: la vista segueix la nota mentre sona.
  - El Fold es desconnecta del Mac al cap d'uns 20–25 minuts (les dues vegades), i Samsung torna a encendre el Bloquejador automàtic, que apaga la depuració USB. Pendents al Fold: L47 de costat des del pas 6, L65, la L42 p18–p20 dreta, i el Fold tancat.
  - Tercera volta al Fold (3a185b5, L52): tot acaba bé; el xip «mi♭» ja és bé; les partitures d'un o dos sistemes hi caben dretes i de costat. Arreglat després: al Fold obert, les partitures de dues mans no fan cas de `rowBeats` (`LessonUi.wideFor`, com l'iPhone de costat): quatre compassos per rengle i la meitat de sistemes; de costat la L52 sencera ja hi cap. Dret, les peces de tres sistemes o més encara no hi caben senceres (la vista segueix la nota). El Fold es desconnecta exactament als 30 minuts de connectar-lo (tres vegades; el port deixa de donar corrent i dades alhora): cal provar un altre cable o un port sense concentrador. Mentrestant, com a molt dues lliçons per connexió.

## Eines útils
- Al núvol (Linux) no hi ha Xcode, però `proves/prova.sh` i `proves/so.sh` funcionen amb Swift per a Linux: es baixa de download.swift.org (swift-6.0.3, ubuntu24.04) a /opt/swift i `export PATH=/opt/swift/usr/bin:$PATH`. `llico.sh` no, perquè fa servir QuartzCore.
- Proves del motor: `proves/prova.sh`
- Alumne simulat: `proves/alumne.sh`
- Partitures dibuixades: `proves/pentagrama.sh --curs` → `build/revisio/llico-NN.png`
- Instal·lar a l'iPhone (Release):
  ```
  xcodebuild -project Clau.xcodeproj -scheme Clau -configuration Release -destination 'id=00008140-001154DA2EE3001C' -derivedDataPath build/ddiphone -allowProvisioningUpdates build
  xcrun devicectl device install app --device 00008140-001154DA2EE3001C build/ddiphone/Build/Products/Release-iphoneos/Clau.app
  ```
- Agent `provador-clau`: fa una revisió completa i n'escriu l'informe a `revisions/`.
- Navegar dins d'una lliçó (2026-12-18): tocant un dels guionets de dalt es va directament a aquell pas, endavant o enrere (`runner.go(to:)` / `runner.goTo`), a l'iPhone i a l'Android. Cada guionet té 6 punts tocables a dalt i a baix; l'espai de la capçalera s'ha reduït perquè res no es mogui. Amb VoiceOver, els guionets es poden lliscar amunt i avall. El menú «Pas N de M ⌄» continua igual. Instal·lat a l'iPhone; en Sergi ha confirmat que funciona.
- Què ve després i quant costa (2026-12-19): cada lliçó té un esforç d'1 a 3 a `Course.effort` (Course.swift), comparat amb el que ja se sap en arribar-hi: esforç petit, mitjà o gran. Les lliçons on el principiant de `alumne.sh` passa menys són de 3; `prova.sh` comprova que cada lliçó en tingui. Surt a la llista del curs («Tres notes alhora · 10 min · esforç mitjà») i, en acabar una lliçó, en un requadre «La següent · Lliçó N» amb el títol, «Objectiu:» i el resum, i «Esforç:» amb tres punts i «mitjà · uns 10 minuts» (en Sergi va demanar les paraules «Objectiu» i «Esforç»); el botó diu «Comença la següent». Apaïsat, el requadre va al costat. A l'Android igual (`effort` al curs.json). `android.sh` ara també fa la captura del final de cada lliçó. Instal·lat a l'iPhone (2026-12-19); en Sergi hi veu el requadre.
- Inici de cada lliçó (2026-12-20): abans del primer pas surt una pantalla amb «Lliçó N» (i «· Peça»), el títol, l'etapa i un requadre amb «Objectiu:», «Esforç:» (tres punts i petit/mitjà/gran) i «Durada:» (passos i minuts), i els botons «Torna al curs» i «Comença». La lliçó no sona ni escolta fins a «Comença» (`started` a LessonView.swift; `intro` a LessonScreen.kt). El requadre del final («La següent») és el mateix, amb el títol a dalt. Les proves se la salten (`-prova` a l'iPhone; a l'Android, `prova` sense `inici`); `android.sh` en fa la captura (`lNN-p00.png`). Instal·lat a l'iPhone.
- Objectius complets (2026-12-20): en Sergi va trobar pobre el resum curt, i va demanar que l'objectiu es vegi a tot arreu. Cada lliçó té ara un objectiu sencer a `Course.goals` (Course.swift): una frase que comença amb un verb i diu què sabrà fer l'alumne, de menys de 200 lletres (`prova.sh` comprova que n'hi hagi un per lliçó). Surt a la llista del curs («Objectiu: …» i a sota «Esforç: ●●○ mitjà · 10 min»), a la pantalla d'inici i al requadre «La següent». A l'Android igual (`goal` al curs.json). Instal·lat a l'iPhone; en Sergi hi veu l'objectiu a la llista i a l'inici.
- Etapa 19 «Música tranquil·la» (2026-12-21), quarta del nivell 5: L87 «Cançó de bressol» (Brahms, 1868, la primera meitat en do, vals amb l'acord de sol amb el fa), L88 «Gimnopèdia» (Satie, 1888, el començament: baix greu a l'u i acord aguantat al dos, sol i re amb la setena major) i L89 «Vals de les terceres» (peça pròpia: la dreta en terceres, l'esquerra una nota a cada cop; `valsCompas`). Esforç 2, 2 i 3. `prova.sh`, `llico.sh` 87–89 (la 89 tarda uns minuts, no està penjada), `alumne.sh` i `android.sh 87,88,89` bé. Instal·lat a l'iPhone.
- Mètode i joc (2026-12-21): en Sergi va demanar gamificació, la definició del mètode (units), i animacions divertides i un estil per a nens («recorda les animacions»). El pla és a `PLA-METODE-I-JOC.md` (nou fases; les animacions són la fase 4 i l'estil la 3). Fase 1 feta: cada lliçó diu quins dels cinc camins fa avançar (`Course.paths`: Teclat, Ritme, Lectura, Mans, Harmonia; `enum Skill`, perquè `Path` és de SwiftUI), `prova.sh` ho comprova i `METODE.md` surt del curs amb `proves/exporta.sh && python3 proves/metode.py` (cal refer-lo quan canviï una lliçó). L'app no canvia encara.
- Fase 2, les estrelles (2026-12-24): cada pas de tocar dona 1, 2 o 3 estrelles (`Stars.earned` a Course.swift i Model.kt: tocar, 3 sense errors, 2 amb un o dos, 1 amb més; a temps, 3 només sense errors i a velocitat Normal). Els errors es compten al runner (`slips`: nota falsa 1, nota fallada a temps 1, volta que no passa 2). En acabar el pas diu «Fet.», «Molt bé.» o «Perfecte!». Es desa la millor de cada pas per lliçó/instrument/pas (`LessonProgress.record`, clau «lessons.stars»). Es veuen: al costat de «Toca»/«Toca a temps» (les guanyades grosses, o la millor d'abans petita), al final («★ 12 de 21»), al requadre de l'inici i de «La següent» («Estrelles:») i a la llista del curs («★ 12/21»). Proves a prova.sh i MotorTest; `llico.sh` escriu les estrelles de cada pas. Instal·lat a l'iPhone (2026-12-25). Després d'aquesta instal·lació no sonava res fins que en Sergi va tancar Clau del tot i la va tornar a obrir: si torna a passar, és el primer que cal provar. En Sergi hi veu les estrelles.
- Fase 3, l'estil per a nens (2026-12-25): cada nivell té un color viu (`Theme.level`: verd, taronja, blau, lila, vermell; prou foscos per a lletra blanca). El color del nivell de la lliçó tenyeix els botons principals (`levelTint` a l'iPhone, `LocalLevelTint` a l'Android), el rètol del pas, el guionet del pas d'ara i el dibuix dels passos «Mira»; a la llista, els cercles dels nivells i el requadre «Comença/Continua». Lletra arrodonida: `.fontDesign(.rounded)` i `Theme.serif` arrodonida a l'iPhone; Nunito (OFL, `res/font/nunito.ttf`, variable, llicència a `assets/nunito-OFL.txt`) a l'Android, per a tot el text. Botons de 56 punts (44 els petits), cantonades de 18, lletra negreta. A les captures de Robolectric la Nunito surt sempre amb el mateix gruix; al telèfon, no. Instal·lat a l'iPhone; a en Sergi li agrada.
- Fase 4, les animacions (2026-12-25): el runner publica `flash` (`KeyFlash`: tecla, bé o malament, i un número que canvia a cada toc) quan jutja una tecla, també als passos a temps (si la marca canvia a encert o error). El teclat fa que la tecla bona s'enfonsi, rebotin i faci llum verda, i que la dolenta tremoli i es posi vermellosa (iPhone: `keyframeAnimator`; Android: `Animatable` i `withTransform` dins el Canvas). Les estrelles d'un pas cauen d'una en una (`FallingStars`), i en acabar la lliçó cau confeti dels colors dels nivells (`Confetti`, uns 4 segons, no es pot tocar). Amb «Reduir el moviment» (iPhone) o les animacions apagades (Android) només canvia el color, les estrelles apareixen i no hi ha confeti. A l'Android viu tot a `Animations.kt`. Les captures es fan quan les animacions ja han acabat: el confeti no s'hi veu. Instal·lat a l'iPhone; en Sergi hi veu les animacions.
- Fase 5, el personatge (2026-12-26): una clau de sol amb ulls, taronja daurat amb vora fosca (en Sergi no el vol negre). Dibuix propi en una caixa de 100 × 150 (`Guide.swift`: `GuideView`, `GuidePose`, `GuideDrawing`; `Guide.kt`: `Guide`, `guidePose`). Estats: quiet (respira i parpelleja), saluda (a l'inici de la lliçó), content (bota amb ulls de riure a cada tecla bona, amb `flash`), «gairebé!» (boca d'«o» i mira de reüll a cada errada) i balla (en acabar la lliçó, en lloc de la marca verda). Al costat del rètol del pas, i mou el cap a cada cop del metrònom (`countSerial`). Sense animacions només canvia la cara. A Robolectric el rellotge del personatge no corre (si no, les proves no s'acaben mai). Encara no té nom. Instal·lat a l'iPhone. Després, a petició d'en Sergi, el rínxol i la cua porten l'arc de Sant Martí (els sis colors de la bandera LGTBI+: quatre franges a dalt, dues a la cua; el tros de darrere la panxa no es veu) i la cara continua taronja perquè es llegeixi bé. Aquesta versió també és a l'iPhone; en Sergi el veu. No sonava perquè tenia triat «Un piano» (llavors l'app no fa sonar les tecles); amb «La pantalla», sona.
- Fase 6, el mapa del curs (2026-12-28): la llista de lliçons de cada etapa és un camí. Cada lliçó és una parada que fa una ziga-zaga suau (`wiggle` 26, 42, 54, 42 punts des de l'esquerra), amb el text (objectiu, esforç, estrelles) al costat. El camí fet és del color del nivell; el que falta, de puntets. Parada feta: plena del color del nivell amb ✓. On et toca: el personatge dins un cercle amb vora del color del nivell. Peces: fites daurades (♪, i un trofeu quan són fetes). iPhone: `CourseView.road`, `stopMark`, `lessonRow`; Android: `MapColumn`, `MapRoad`, `LessonRow` a `CourseScreen.kt`. Prova nova `PantallesTest.mapa` (amb `fetes`=5, extra de proves de `MainActivity`): `build/captures/tancat-dret/mapa-1.png` i `mapa-2.png`. Instal·lat a l'iPhone.
- Icona definitiva (2026-12-29): el dibuix d'en Sergi del dinosaure amb auriculars tocant un teclat de colors, amb «PIANO PER A JUGAR» (original a `disseny/icona-definitiva.jpg`, 2000 px). Substitueix la del personatge de l'arc de Sant Martí. iPhone: les cantonades blanques del dibuix s'omplen amb el blau del costat (iOS ja l'arrodoneix). Android: el dibuix encongit al 58 % damunt d'un degradat del mateix blau, perquè el retall rodó no talli el text. Icona de 512 per a Google Play: `botigues/google-play/icona-512.png`. Vista prèvia: `disseny/proposta-icona.jpg`.
- Botigues (2026-12-29): versió 1.0 (Android `versionCode` 100, API 36). Paquet de Google Play: `./gradlew bundleRelease`, signat amb la clau de pujada de `~/.clau` (només al Mac; si es perd, cal demanar-ne una de nova a Google). L'APK de sempre continua amb la clau del repositori. Paquet de l'App Store: `xcodebuild archive` i `-exportArchive` amb `botigues/app-store-export.plist` (no puja res). Textos: `botigues/FITXA.md`; política de privadesa: `botigues/privadesa.html` (falta el correu de contacte i penjar-la). **No s'ha enviat res ni a Apple ni a Google.**
- Compres dels nivells 3, 4 i 5 (2026-12-29, commit 38210a8). Ho van decidir en Sergi i Sabrina: els nivells 1 i 2 són gratuïts, i el 3, el 4 i el 5 costen 2,95 € cadascun, amb compra única. Sabrina porta App Store Connect, i Claude el codi. Tot està explicat a `botigues/COMPRES.md`.
  - Proves fetes a l'iPhone:
    - `ClauTests/CompresTest`: 9 de 9, amb els productes de prova locals i sense cobrar res.
    - `ClauUITests/Compres`: 4 de 4. A la pantalla de compra hi surt «Desbloqueja per 2,95 €», un preu que ve de l'App Store de proves.
    - `prova.sh`: «Tot bé».
    - `proves/iphone.sh 53 dret`: la lliçó 53 (nivell 3) s'ha recorregut sencera, en 73 s i sense problemes als marcs; les proves la poden obrir amb `-tot-obert`.
  - Captures per a la revisió: `botigues/revisio/revisio-nivell-3.png`, `-4` i `-5` (1320 × 2868), i `barrera.png`.
  - Paquet de la build 3: `build/botiga/ipa-3/Clau.ipa`, amb sha256 57d27e31…a405e. Està fet però no s'ha pujat.
  - La build 2, que Sabrina ja va pujar, no té les compres i no s'ha d'enviar a revisió.
  - Queda pendent:
    - Sabrina ha d'afegir cada captura al seu producte, posar la nota per a la revisió que hi ha a `COMPRES.md`, acceptar l'acord de Paid Apps i crear un compte de proves (sandbox).
    - Algú amb l'iPhone ha de fer la compra de proves al sandbox i restaurar-la.
    - La build 3 es puja només quan Sabrina i en Sergi ho hagin verificat. Amb la versió 1.0 s'han d'enviar també els tres productes.
    - Android: hi ha una proposta a `COMPRES.md`. A Google Play no s'ha creat res, i l'APK del Fold continua amb els cinc nivells oberts.
- **Telèfon Android d'en Sergi (2-1-2027):** ara és un Google Pixel 11 Pro Fold (adb `66171FDDJ000RN`, adb a `/opt/homebrew/share/android-commandlinetools/platform-tools/adb`). Quan estigui connectat al Mac, instal·la-hi l'app directament amb `adb install -r`, no pel Drive.
- **Compte:** `assembleRelease` i `bundleRelease` s'han de fer en ordres separades. Si van juntes, l'APK també se signa amb la clau de pujada, i el telèfon no deixa actualitzar l'app.
- **Compres a Android (2-1-2027):** fetes igual que a l'iPhone. Vegeu `botigues/COMPRES.md`. 21 proves d'Android, totes bé. L'AAB nou (versionCode 100, signat amb la clau de pujada) és a `android/app/build/outputs/bundle/release/`. No s'ha pujat res a Google Play ni s'hi ha creat cap producte.
- **Build 3 pujada a App Store Connect (1-1-2027, amb el sí d'en Sergi: «Sí, puja l'app»).** És la 1.0 (3), amb les compres dels nivells 3, 4 i 5. S'ha arxivat de nou a partir del commit 562267d, i no conté cap opció de proves. S'ha pujat amb `xcodebuild -exportArchive` i `botigues/app-store-upload.plist`, i Apple ha respost «Upload succeeded».
  - **NO s'ha enviat a revisió.** Ho farà la Sabrina des d'App Store Connect, un cop hagi revisat els requisits:
    - les captures de revisió de cada compra;
    - la nota per a la revisió;
    - l'acord de les apps de pagament;
    - una prova de compra amb un compte de proves (sandbox);
    - les captures d'iPad.
  - La build 2 no s'ha tocat.
- Web de Clau (31-12, publicat amb el sí d'en Sergi):
  - https://sergicastillo.com/clau és la pàgina d'assistència, amb captures, ajuda i contacte.
  - https://sergicastillo.com/clau/privacitat és la política de privadesa, en català, castellà i anglès, amb el correu de contacte info@sergicastillo.com.
  - Els fitxers són a `~/Projects/web-personal/deploy/clau/`, i n'hi ha una còpia a `botigues/web/`.
  - Es publica des de `~/Projects/web-personal` amb `node ~/Projects/espurneta/node_modules/wrangler/bin/wrangler.js deploy` (Cloudflare). Abans, comprova que el web del Mac sigui igual que el publicat.
- Captures de les botigues (2026-12-29):
  - **Google Play:** n'hi ha 5 a `botigues/google-play/captures/`, de 1233 × 2460 (Google Play no n'accepta de més allargades que 2 a 1). Les fa `PantallesTest.botiga`. També hi ha la imatge destacada de 1024 × 500 (`botigues/google-play/imatge-destacada.png`) i la icona de 512.
  - **App Store:** 5 captures fetes a l'iPhone de debò (1320 × 2868, la mida de 6,9 polzades) a `botigues/app-store/captures/`. Les fa `ClauUITests/Botiga`, amb `-botiga` perquè no hi surti el comptador de proves. L'app continua sent també per a iPad (`TARGETED_DEVICE_FAMILY 1,2`): en Sergi ho va decidir el 30-12 («No, també iPad»). Les captures d'iPad de 13 polzades (2064 × 2752) són a `botigues/app-store/captures-ipad/`. En Sergi no té iPad, i les proves d'interfície d'Apple no funcionen al Mac amb l'app d'iPad. Per això es fan al Mac amb l'app d'iPad oberta en una finestra (3:4), retallada i ampliada (es veuen una mica menys nítides). Les fa `fes.py`, que és a la mateixa carpeta:
    1. Compila per a «My Mac (Designed for iPad)» amb `-derivedDataPath build/ddmac`.
    2. Embolcalla l'app a `build/ipad-captures/ClauiPad.app` (`Wrapper/Clau.app` i l'enllaç `WrappedBundle`).
    3. Executa `python3 botigues/app-store/captures-ipad/fes.py`. Si l'hi copies a `build/ipad-captures/`, fes-lo anar des d'allà.
  Les opcions `-obre N`, `-pas N` i `-etapa N` només existeixen a la versió de proves (DEBUG). `-botiga` amaga el comptador i les lletres del teclat de l'ordinador.
  - **Mòbils petits (arreglat el 30-12):** la lliçó d'Android té dues formes més per als mòbils petits:
    - `small`: dret i amb menys de 760 dp d'alt. El teclat és més baix, la lletra i la partitura són més petites, i els botons de sota van l'un al costat de l'altre.
    - `slim`: menys de 390 dp d'ample. El pols i la velocitat són més petits, perquè «Normal» no es talli.
  `PantallesTest.llicons` fa ara captures a dues mides més: `petit-dret` (360 × 640) i `mitja-dret` (360 × 720). Al Fold no canvia res.
    - L'APK del Fold i l'iPhone d'en Sergi: a l'iPhone hi ha la compilació de la botiga, i per tant els nivells 3, 4 i 5 hi surten tancats. Amb un compte de proves es poden desbloquejar sense pagar.
