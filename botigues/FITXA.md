# Clau a les botigues: textos de la fitxa

Tot en català, que és la llengua de l'app. Les dues botigues accepten el català com a llengua de la fitxa.
Els números entre parèntesis són el límit de caràcters de cada camp.

## Comú a les dues botigues

- **Nom de l'app** (30): Clau
- **Categoria principal:** Educació. **Segona categoria (App Store):** Música.
- **Preu:** descàrrega gratuïta, sense anuncis. Els nivells 1 (Inicial) i 2 (Mitjà) són gratuïts. Els nivells 3 (Avançat),
  4 (Concert) i 5 (Mestre) es desbloquegen cadascun per sempre amb una compra única de 2,95 € (preu d'Espanya), sense
  subscripció. Detalls: `botigues/COMPRES.md`.
- **Edat (App Store):** 4+. Totes les respostes del qüestionari d'edat són «No» o «Cap».
- **Classificació de contingut (Google Play):** qüestionari IARC: app d'educació, sense violència, sense
  llenguatge groller, amb compres dins l'app (s'ha de dir que sí), sense xat entre usuaris, sense ubicació. Hauria de sortir «Per a tothom» / PEGI 3.
- **Política de privadesa:** https://sergicastillo.com/clau/privacitat (en català, castellà i anglès; còpia a `botigues/web/`).
- **Web d'assistència (Support URL):** https://sergicastillo.com/clau
- **Correu de contacte:** info@sergicastillo.com (el de la política de privadesa i el de les fitxes).
- **Copyright (App Store):** 2026 Sergi Castillo

## App Store

**Subtítol** (30):
> Aprèn piano des de zero

**Text promocional** (170):
> Un curs de piano pas a pas: l'app toca, tu toques i t'escolta. Amb estrelles, un camí per etapes i un personatge que balla quan acabes una peça.

**Paraules clau** (100, separades per comes, sense espais):
> piano,teclat,música,curs,lliçons,partitura,nens,principiants,aprendre,notes,cançons,solfeig

**Descripció** (4000):

> Clau és un curs per aprendre a tocar el piano des de zero, amb un piano o teclat de debò al davant, o amb el teclat de la pantalla.
>
> Posa el telèfon al faristol. Clau t'ensenya una sola cosa cada vegada, te la toca perquè la sentis i t'escolta mentre la toques tu. Sap quina nota has tocat i si l'has tocada a temps.
>
> COM ÉS UNA LLIÇÓ
> • Mira: una sola idea, amb un dibuix del teclat o de la mà.
> • Escolta: l'app ho toca.
> • Toca: ho toques tu, i l'app marca cada nota encertada.
> • Cada lliçó diu el seu objectiu i quant d'esforç demana, i dura pocs minuts.
>
> UN CURS LLARG, PER ETAPES
> 89 lliçons en 19 etapes: el teclat, el pols, llegir partitura, la mà esquerra, les dues mans, els acords, les escales, la música en menor, a dues veus… Cada etapa acaba amb una peça sencera: l'Oda a l'alegria, Au clair de la lune, Per a Elisa, el Minuet en sol, Greensleeves, la Gimnopèdia i moltes més.
>
> PENSAT PER A NENS (I PER A GRANS)
> • Un camí que es va pintant a mesura que avances.
> • Estrelles a cada lliçó, i un personatge que t'acompanya i balla quan acabes.
> • Animacions alegres al teclat quan l'encertes.
>
> TRES MANERES DE TOCAR
> • Amb un piano acústic: l'app t'escolta pel micròfon.
> • Amb un teclat digital connectat per cable (MIDI).
> • Amb el teclat de la pantalla, si encara no tens piano.
>
> GRATIS PER COMENÇAR
> Els dos primers nivells, Inicial i Mitjà (52 lliçons), són gratuïts. Els nivells Avançat, Concert i Mestre es desbloquegen cadascun amb una compra única, per sempre: sense subscripció. Comprar ho ha de fer un adult: abans de cada compra, l'app fa una pregunta per a adults.
>
> SENSE ANUNCIS I SENSE DADES
> Clau no té anuncis ni comptes. El so del micròfon només serveix per saber quina nota toques: no es grava i no surt mai del telèfon. El teu progrés es desa només al teu aparell.
>
> Totes les peces són de domini públic o originals.

**Novetats d'aquesta versió** (primera versió):
> Primera versió de Clau.

**Nota per a la revisió d'Apple** (App Review Information → Notes):
> Clau és un curs de piano. No cal cap compte per fer-la servir. El micròfon serveix per sentir quina nota toca l'alumne en un piano de debò; el so es processa a l'aparell i no es grava ni s'envia enlloc. Per provar-la sense piano, a la primera pantalla trieu «La pantalla»: es toca al teclat de la pantalla.

### Privadesa a App Store Connect («App Privacy»)

- «Recolliu dades d'aquesta app?» → **No, no recollim dades.**
- (El fitxer `Clau/PrivacyInfo.xcprivacy` ja diu el mateix: cap dada recollida, cap seguiment.)

### Altres respostes d'App Store Connect

- **Xifratge:** no en fa servir (ja ho diu l'Info.plist: `ITSAppUsesNonExemptEncryption` = NO).
- **Drets de contingut de tercers:** No. Les peces són de domini públic o originals, i les lletres tipogràfiques tenen llicència OFL.
- **Categoria «Nens» (Kids):** no. Posar-la a Nens demana revisions més estrictes; amb 4+ ja la pot fer servir tothom.

## Google Play

**Títol** (30):
> Clau: aprèn piano des de zero

**Descripció breu** (80):
> Curs de piano pas a pas: l'app toca, tu toques i t'escolta. 52 lliçons gratis.

**Descripció completa** (4000): la mateixa que la de l'App Store, de dalt.

### Seguretat de les dades («Data safety») a Play Console

- «La teva app recull o comparteix algun tipus de dades d'usuari?» → **No.**
- Motiu: el so del micròfon es processa a l'aparell en temps real i no surt mai de l'aparell. Segons les normes de
  Google, les dades que no surten de l'aparell no compten com a «recollides».
- «Les dades s'encripten en trànsit?» → no s'apliquen (no n'envia cap).
- «Es poden demanar que s'esborrin les dades?» → no s'apliquen (no en desa cap fora de l'aparell; esborrar l'app ho esborra tot).

### Altres respostes de Play Console

- **Anuncis:** No, l'app no té anuncis.
- **Accés a l'app:** tota l'app és accessible sense cap restricció (no hi ha comptes).
- **Públic objectiu:** vegeu la pregunta pendent a `PUJAR.md` (si s'hi inclouen nens de menys de 13 anys, l'app entra
  al programa de Famílies de Google; Clau ja compleix: sense anuncis, sense dades, sense enllaços de fora, i les compres darrere d'una pregunta per a adults).
- **App de notícies / de salut / de govern:** No.
- **Permís de micròfon** (`RECORD_AUDIO`): «per sentir quina nota toca l'alumne en un piano de debò».
