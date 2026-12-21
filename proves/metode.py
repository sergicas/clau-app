#!/usr/bin/env python3
"""Escriu METODE.md a partir del curs (android/app/src/main/assets/curs.json, que fa proves/exporta.sh).

Ús: proves/exporta.sh && python3 proves/metode.py
Cal tornar-ho a fer cada vegada que canvia una lliçó, perquè el mètode escrit i l'app diguin sempre el mateix.
"""
import json, os, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
course = json.load(open(os.path.join(ROOT, "android/app/src/main/assets/curs.json"), encoding="utf-8"))

PATHS = ["Teclat", "Ritme", "Lectura", "Mans", "Harmonia"]
EFFORT = {1: "●○○ petit", 2: "●●○ mitjà", 3: "●●● gran"}

lessons = [l for s in course["stages"] for l in s["lessons"]]
count = collections.Counter(p for l in lessons for p in l["paths"])
main = collections.Counter(l["paths"][0] for l in lessons)

out = []
w = out.append
w("# El mètode de Clau\n")
w("Aquest document diu què s'aprèn a Clau, en quin ordre i com es practica. La llista de lliçons d'aquí sota "
  "surt del mateix curs que fa servir l'app (`proves/metode.py` l'escriu), i per això sempre hi coincideix.\n")
w(f"**{len(course['levels'])} nivells, {len(course['stages'])} etapes, {len(lessons)} lliçons, "
  f"{sum(1 for l in lessons if l['isPiece'])} peces.**\n")

w("## Les set regles\n")
for rule in [
    "**Una cosa cada vegada.** Cada lliçó ensenya una sola cosa nova; la resta ja se sap.",
    "**Primer el so, després el paper.** S'escolta, es toca i després es llegeix. A l'etapa 1 no hi ha pentagrama; després, sempre.",
    "**Cada pas té la mateixa escala:** escolta, toca sense pols, toca a temps, toca més de pressa.",
    "**A trossos i després sencer.** Una peça es fa compàs a compàs, mà a mà, i al final sencera amb les dues mans.",
    "**Cada etapa acaba amb una peça.** És el premi de l'etapa i la prova que ja se sap.",
    "**Equivocar-se no castiga.** Una nota falsa no fa perdre res: l'app diu quina tecla era i deixa tornar-hi.",
    "**Música de debò.** Cançons populars, clàssics de domini públic i peces pròpies. Res amb drets d'autor.",
]:
    w(f"1. {rule}")
w("")

w("## Els cinc camins\n")
w("Tot el que s'aprèn va per cinc camins alhora. Cada lliçó en fa avançar un o dos; el primer és el principal.\n")
w("| Camí | Què vol dir | Lliçons (principal) |")
w("|---|---|---|")
what = {
    "Teclat": "Trobar les notes i posar-hi els dits; tecles negres i tonalitats noves",
    "Ritme": "Tocar a temps, comptar, callar, el tres per quatre i la síncopa",
    "Lectura": "El pentagrama, les dues claus i les alteracions",
    "Mans": "L'esquerra, les dues mans juntes, el pas del polze, escales i arpegis",
    "Harmonia": "Acords, acompanyar, el baix d'Alberti, el menor, acords girats",
}
for p in PATHS:
    w(f"| **{p}** | {what[p]} | {count[p]} ({main[p]}) |")
w("")

w("## Com és una lliçó\n")
w("1. **Pantalla d'inici:** l'objectiu, l'esforç i la durada.")
w("2. **Mira:** què és nou, amb un dibuix o el teclat.")
w("3. **Escolta:** l'app ho toca i el pentagrama ho segueix.")
w("4. **Toca sense pols:** les notes, al teu ritme.")
w("5. **Toca a temps:** amb el metrònom, a «Molt lent», «Lent» o «Normal».")
w("6. **Més de pressa:** l'últim pas, a la velocitat de debò.")
w("7. **Final:** què ve després i quant costarà.\n")

w("## Les lliçons\n")
for level in course["levels"]:
    w(f"### Nivell {level['number']} · {level['title']}\n")
    w(f"_{level['summary']}_\n")
    for stage in course["stages"]:
        if not level["first"] <= stage["id"] <= level["last"]:
            continue
        w(f"#### Etapa {stage['id']} · {stage['title']}\n")
        w(f"{stage['summary']}.\n")
        w("| Nº | Lliçó | Camins | Esforç | Objectiu |")
        w("|---|---|---|---|---|")
        for l in stage["lessons"]:
            title = l["title"] + (" 🎵" if l["isPiece"] else "")
            w(f"| {l['number']} | {title} | {', '.join(l['paths'])} | {EFFORT[l['effort']]} | {l['goal']} |")
        w("")

w("🎵 = la peça de l'etapa.\n")
w("## El que encara hi falta\n")
w("- **El repàs del dia:** tres o quatre passos curts de lliçons ja fetes, més sovint els que van costar. És al pla "
  "(`PLA-METODE-I-JOC.md`, fase 8).\n")

open(os.path.join(ROOT, "METODE.md"), "w", encoding="utf-8").write("\n".join(out))
print(f"METODE.md: {len(lessons)} lliçons; camins {dict(count)}")
