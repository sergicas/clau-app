# Missatge per a la Sabrina (1 de gener de 2027)

Hola, Sabrina:

La **versió 1.0 (build 3)** de Clau ja és a App Store Connect. Porta les tres compres dels nivells 3, 4 i 5. **No l'he enviada a revisió.** T'ho deixo a tu, quan hagis revisat això. La build 2 no l'he tocada. Es pot descartar.

Tots els fitxers que esmento són al repositori: https://github.com/sergicas/clau-app/tree/main/botigues

## 0. La build

- [ ] A la versió 1.0, a «Compilació», tria la **build 3**, no la 2. La icona de l'app (el dinosaure amb auriculars) la posa App Store Connect a partir de la build triada. La build 3 porta la icona. Si encara no surt, és perquè Apple encara està processant la build 3: pot trigar una estona.

## 1. Les tres compres

Els identificadors són aquests:
- `cat.sergicastillo.clau.level3`
- `cat.sergicastillo.clau.level4`
- `cat.sergicastillo.clau.level5`

Tots tres són no consumibles, a 2,95 € (preu d'Espanya).

- [ ] Cada producte té nom, descripció i preu.
- [ ] Cada producte té la seva **captura de revisió**, feta a l'iPhone amb la pantalla de compra i el preu. Són a `botigues/revisio/`:
  - `revisio-nivell-3.png`
  - `revisio-nivell-4.png`
  - `revisio-nivell-5.png`
- [ ] A la pàgina de la versió 1.0, a «Compres dins l'app», hi ha afegides les tres compres, perquè vagin a revisió amb l'app.
- [ ] L'acord de **Paid Apps** està acceptat i actiu, amb les dades bancàries i d'impostos completes. Ho trobaràs a Acords, impostos i banca. Sense aquest acord, les compres no surten ni al sandbox.

## 2. Prova de compra sense cobrar (sandbox)

- [ ] Crea un compte de proves sandbox a Usuaris i accés → Sandbox. Passa el correu i la contrasenya al Sergi en privat.
- [ ] Amb aquest compte, el Sergi i jo farem la prova a l'iPhone:
  1. comprar cada nivell;
  2. comprovar que s'obre només aquell nivell;
  3. esborrar l'app i restaurar les compres.

  No es cobra res.

## 3. Nota per a la revisió

A la versió 1.0 → App Review Information → Notes, posa-hi aquest text sencer:

> Clau is a beginner piano course in Catalan. No account is needed.
>
> The microphone is used only to hear which note the student plays on a real piano; the sound is processed on the device and is never recorded or sent anywhere. To test without a piano, choose "La pantalla" on the first screen and play on the on-screen keyboard.
>
> Levels 1 and 2 are free. Levels 3, 4 and 5 are unlocked with one non-consumable in-app purchase each. Because the app is also for children, a parental gate comes before any purchase or restore: it asks a multiplication written in Catalan words (for example, "Quant fa sis per vuit?" means "What is six times eight?"; type 48). To reach a purchase, scroll down to "Nivell 3" and tap "Desbloqueja el nivell 3", or tap any lesson with a lock. "Restaura les compres" is at the bottom of the course list.

No cal compte de demostració.

## 4. Captures de l'app

- [ ] **iPhone de 6,9 polzades** (1320 × 2868): n'hi ha 5 a `botigues/app-store/captures/`.
- [ ] **iPad de 13 polzades** (2064 × 2752): n'hi ha 5 a `botigues/app-store/captures-ipad/`. Cal posar-les perquè l'app també és per a iPad. Com que el Sergi no té iPad, les he fet al Mac amb l'app d'iPad.

## 5. La fitxa

Tots els textos són a `botigues/FITXA.md`: subtítol, text promocional, paraules clau, descripció i novetats.

- [ ] **URL de la política de privadesa:** https://sergicastillo.com/clau/privacitat
- [ ] **URL d'assistència:** https://sergicastillo.com/clau
- [ ] **Privadesa de l'app (App Privacy):** «No, no recollim dades».
- [ ] **Xifratge:** no en fa servir (ja ho diu l'app).
- [ ] **Edat:** 4+. No la posem a la categoria Nens.
- [ ] **Contingut de tercers:** no. Totes les peces són de domini públic o originals.

## 6. Quan tot estigui llest

Envia la versió 1.0 (build 3) a revisió, amb les tres compres. **Abans d'enviar-la, digues-ho al Sergi**, perquè ell ha de donar el sí final.

**Google Play:** de moment no cal crear-hi cap producte. Primer l'hem d'acordar.

Gràcies!
