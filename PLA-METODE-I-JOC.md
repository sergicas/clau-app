# Clau: el mètode i el joc

Un pla per fer de Clau una app per a nens i joves (de 7 a 16 anys, més o menys). Ara mateix l'app ensenya bé, però hi falten tres coses:

1. **Un mètode escrit.** L'hem anat fent lliçó a lliçó, i el mètode hi és, però amagat.
2. **El joc** (la gamificació): motius per tornar-hi cada dia i ganes de passar a la lliçó següent.
3. **Un aspecte per a nens**: colors, lletra, animacions i un personatge.

La idea principal és que **el joc surt del mètode**. Cada cosa del joc premia una cosa del mètode. Si una cosa no ajuda a aprendre piano, no hi entra.

---

## 1. El mètode de Clau

### Les set regles

1. **Una cosa cada vegada.** Cada lliçó ensenya una sola cosa nova. La resta ja se sap.
2. **Primer el so, després el paper.** Primer s'escolta, després es toca i al final es llegeix. Al principi no hi ha pentagrama (etapa 1), i després hi és sempre.
3. **Cada pas fa la mateixa escala:** escolta, toca sense pols, toca a temps, i toca més de pressa. Els passos de cada lliçó segueixen aquest ordre.
4. **A trossos i després sencer.** Una peça es treballa compàs a compàs, després mà a mà, i al final amb les dues mans i sencera.
5. **Cada etapa acaba amb una peça.** És el premi de l'etapa i la prova que ja se sap.
6. **Equivocar-se no castiga.** Una nota falsa no fa perdre res: l'app diu quina tecla tocava i deixa tornar-hi.
7. **Música de debò.** Hi ha cançons populars, clàssics de domini públic (Bach, Mozart, Beethoven, Brahms, Grieg, Satie) i peces pròpies. Res amb drets d'autor.

### Els cinc camins

Tot el que s'aprèn a Clau va per cinc camins alhora. Cada lliçó en fa avançar un o dos:

| Camí | Què vol dir | On comença |
|---|---|---|
| **Teclat** | Trobar les notes i posar-hi els dits | Etapa 1 |
| **Ritme** | Tocar a temps, comptar i callar | Etapa 2 |
| **Lectura** | Llegir el pentagrama, les dues claus i les alteracions | Etapes 3 i 4 |
| **Mans** | L'esquerra, les dues mans juntes, el polze, les escales i els arpegis | Etapes 4, 5, 7 i 17 |
| **Harmonia** | Acords, acompanyar, acords girats, el menor i el major | Etapes 8, 12, 14 i 16 |

**Canvi al codi:** cada lliçó dirà quins camins fa avançar (com ja passa amb l'esforç i l'objectiu), i `prova.sh` comprovarà que cap lliçó en quedi sense.

### El mapa sencer

**5 nivells, 19 etapes i 89 lliçons.**

- Inicial (etapes 1–4)
- Mitjà (5–8)
- Avançat (9–11)
- Concert (12–15)
- Mestre (16–19)

Hi haurà un document a part, `METODE.md`, amb la llista de les 89 lliçons. Per a cada lliçó dirà:

- el camí que fa avançar;
- què és nou i què es repassa;
- l'objectiu i l'esforç.

### El que hi falta: el repàs

Ara, quan una lliçó s'acaba, ja no hi torna mai ningú. Els nens obliden ràpid, i un mètode per a ells ha de fer repassar. Proposta: **el repàs del dia**. Són tres o quatre passos curts, presos de lliçons ja fetes, i surten més sovint els que van costar més. En total, uns tres minuts.

---

## 2. El joc, sortit del mètode

| Joc | Quina regla del mètode premia | Com funciona |
|---|---|---|
| **Estrelles** (1, 2 o 3 per pas) | Tocar bé i a temps (regles 3 i 4) | 1 estrella per acabar el pas, 2 per pocs errors i 3 per tocar-lo net a velocitat normal. Es pot tornar a un pas per guanyar-ne més. |
| **El camí del mapa** | Una cosa cada vegada (regla 1) | El curs és un camí dibuixat amb 19 parades, una per etapa. La teva figura avança a cada lliçó. |
| **Els concerts** | Cada etapa acaba amb una peça (regla 5) | La peça de l'etapa és un «concert»: teló, aplaudiments i la peça guardada a l'àlbum. |
| **L'àlbum de peces** | Música de debò (regla 7) | Totes les peces ja apreses, per tornar-les a tocar quan vulguis. Com una col·lecció de cromos. |
| **Insígnies dels cinc camins** | Els cinc camins | Per exemple: «Lectora de clau de fa», «Rellotge» (ritme), «Dues mans» i «Arpegi». N'hi ha unes vint, i es guanyen aprenent, no jugant. |
| **Ratxa amable** | El repàs del dia | Dies seguits fent el repàs. Si falles un dia no perds res: la ratxa només s'atura. |
| **Personatge guia** | Equivocar-se no castiga (regla 6) | Una clau de sol amb ulls (nom per decidir) que et saluda, celebra quan ho fas bé i t'anima quan t'equivoques. És un personatge propi. |

### El que no hi posarem mai

- Vides que s'acaben, ni rellotges que pressionen.
- Rànquings amb desconeguts.
- Compres dins l'app, anuncis o monedes.
- Dades que surtin del telèfon. Tot es desa a l'aparell, com ara.

Això, a més, és el que Apple i Google demanen a les apps per a nens.

---

## 3. Aspecte i animacions

### Estil

- **Colors:** es manté el fons crema, però cada nivell té el seu color viu: verd, taronja, blau, lila i vermell. Els botons i el camí del mapa prenen el color del nivell.
- **Lletra:** una lletra arrodonida i grossa (SF Rounded a l'iPhone i Nunito a l'Android, que és lliure).
- **Textos curts:** frases de 15 paraules com a màxim, i una sola idea per frase. `prova.sh` ho comprovarà.
- **Botons grossos**, de 56 punts d'alt, i bones vores per als dits petits.

### Animacions

| On | Què fa |
|---|---|
| Tecla encertada | La tecla s'il·lumina i fa un petit bot; la nota del pentagrama es torna verda. |
| Nota falsa | La tecla tremola una mica (sense so de «malament»), i el personatge fa cara de «gairebé!». |
| Pas acabat | Les estrelles cauen una a una, amb un so curt per a cada una. |
| Lliçó acabada | Confeti i el personatge balla. |
| Concert (peça de l'etapa) | S'obre un teló, sonen aplaudiments i la peça vola cap a l'àlbum. |
| Mapa | La figura salta a la parada següent, i el camí s'omple de color. |
| Metrònom | El personatge mou el cap al pols, i així els nens veuen el ritme. |

Si el telèfon té posat «Reduir el moviment», les animacions són més suaus.

---

## 4. Què canvia a l'app

**Pantalles**
- **Curs → Mapa.** El mapa de 19 parades substitueix la llista. La llista actual queda com a «Índex».
- **Inici de la lliçó:** el personatge presenta l'objectiu, i surten les estrelles que ja tens.
- **Lliçó:** estrelles a cada pas, animacions a les tecles i el personatge al costat.
- **Final:** estrelles, confeti i «La següent».
- **Noves pantalles:** Repàs del dia, Àlbum i Insígnies.

**Codi**
- `LessonProgress` desa estrelles per pas, dates i ratxa (ara només desa «feta»).
- `Course` diu quins camins fa avançar cada lliçó.
- Un mòdul nou fa les animacions, compartit per totes les pantalles.
- Tot es fa igual a l'iPhone i a l'Android.

**Lliçons**
- Es reescriuen els textos llargs perquè siguin curts i per a nens. És el canvi més gran de les 89 lliçons.
- No canvien les notes ni l'ordre.

---

## 5. Ordre de feina

Cada fase s'acaba provant-la a l'iPhone i al Fold, i en Sergi la mira abans de passar a la següent.

1. **El mètode escrit:** `METODE.md` i els cinc camins a cada lliçó.
2. **Les estrelles:** desar-les, mostrar-les a cada pas i a la llista.
3. **L'estil nou:** colors de nivell, lletra arrodonida i botons grossos.
4. **Les animacions:** tecles, estrelles i confeti.
5. **El personatge:** dibuix propi i reaccions.
6. **El mapa del curs.**
7. **Concerts, àlbum i insígnies.**
8. **El repàs del dia i la ratxa.**
9. **Textos per a nens,** etapa per etapa.

Les fases 1 i 2 són la base: sense elles, el joc no té res a premiar.
