# Captures d'iPad: l'app d'iPad oberta al Mac, una finestra per captura.
import subprocess, time, os
from PIL import Image
d = os.path.dirname(os.path.abspath(__file__))
shots = [("ipad-1-curs", []), ("ipad-2-mapa", ["-etapa", "1"]), ("ipad-3-llegir", ["-obre", "24", "-pas", "4"]),
         ("ipad-4-escolta", ["-obre", "40", "-pas", "3"]), ("ipad-5-dues-mans", ["-obre", "64", "-pas", "4"])]
for name, extra in shots:
    subprocess.run(["pkill", "-f", "Wrapper/Clau.app/Clau"]); time.sleep(2)
    subprocess.run(["open", "-n", os.path.join(d, "ClauiPad.app"), "--args", "-prova", "-botiga", "-tot-obert",
                    "-instrument", "screen", "-fetes", "6"] + extra)
    time.sleep(9)
    out = subprocess.run(["swift", os.path.join(d, "finestres.swift")], capture_output=True, text=True).stdout
    wid = [l.split()[0] for l in out.splitlines() if " ClauiPad " in l][0]
    raw = os.path.join(d, name + "-cru.png")
    subprocess.run(["screencapture", "-x", "-o", "-l", wid, raw])
    im = Image.open(raw).convert("RGB")
    im = im.crop((0, 64, im.width, im.height))  # sense la barra de la finestra
    w = round(im.height * 3 / 4); x = (im.width - w) // 2
    im = im.crop((x, 0, x + w, im.height))  # exactament 3:4
    print(name, im.size)
    im.resize((2064, 2752), Image.LANCZOS).save(os.path.join(d, name + ".png"))
subprocess.run(["pkill", "-f", "Wrapper/Clau.app/Clau"])
s = Image.new("RGB", (410 * 5, 547), "white")
for i, (name, _) in enumerate(shots):
    s.paste(Image.open(os.path.join(d, name + ".png")).resize((400, 533)), (i * 410, 0))
s.save(os.path.join(d, "full.jpg"), quality=80)
