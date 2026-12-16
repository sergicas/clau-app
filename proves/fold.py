#!/usr/bin/env python3
"""Recorre lliçons de Clau al Galaxy Z Fold d'en Sergi, connectat al Mac per cable (adb), i en deixa el resultat
a build/fold/. L'app toca sola (Provador.kt); aquest script en fa les captures i en desa el registre.

    proves/fold.sh 64,65                 # dret i de costat, l'app toca la pantalla, amb so de debò
    proves/fold.sh 64 costat             # només de costat
    proves/fold.sh 8,26 dret micro       # prova el micròfon: el Mac fa sonar cada nota pels altaveus

Amb «micro», el Fold ha de ser a prop dels altaveus del Mac i amb la sala en silenci. Els passos de ritme se salten.
En acabar, el Fold queda com estava: l'app de debò (la mateixa), el gir automàtic com abans i el progrés d'en Sergi
intacte (les proves desen a part).
"""
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "fold")
PACKAGE = "cat.sergicastillo.clau"
APK = os.path.join(ROOT, "android", "app", "build", "outputs", "apk", "release", "app-release.apk")
LESSON_LIMIT = 20 * 60  # segons com a molt per lliçó


def find_adb():
    candidates = [shutil.which("adb")]
    for home in (os.environ.get("ANDROID_HOME"), "/opt/android-sdk", os.path.expanduser("~/Library/Android/sdk"),
                 "/opt/homebrew/share/android-commandlinetools"):
        if home:
            candidates.append(os.path.join(home, "platform-tools", "adb"))
    candidates.append("/opt/homebrew/bin/adb")
    return next((c for c in candidates if c and os.path.exists(c)), None)


ADB = find_adb()
resum_lines = []


def say(text):
    print(text, flush=True)
    resum_lines.append(text)
    with open(os.path.join(OUT, "resum.txt"), "a", encoding="utf-8") as f:
        f.write(text + "\n")


def adb(*args, check=False, capture=True):
    return subprocess.run([ADB, *args], capture_output=capture, text=True, check=check)


def shell(command):
    return adb("shell", command).stdout.strip()


def screenshot(path):
    # El Fold té dues pantalles: screencap hi escriu un avís («Multiple displays were found…») davant del PNG.
    # Es treu tot el que va abans de la signatura del PNG.
    data = subprocess.run([ADB, "exec-out", "screencap", "-p"], capture_output=True).stdout
    start = data.find(b"\x89PNG")
    with open(path, "wb") as f:
        f.write(data[start:] if start >= 0 else data)


# El so que fa el Mac per al micròfon: una nota de piano senzilla (harmònics que s'apaguen).
def note_wav(midi, folder):
    path = os.path.join(folder, f"{midi}.wav")
    if os.path.exists(path):
        return path
    rate, seconds = 44100, 0.9
    freq = 440 * 2 ** ((midi - 69) / 12)
    frames = bytearray()
    for i in range(int(rate * seconds)):
        t = i / rate
        attack = min(1.0, t / 0.008)
        value = sum(a * math.sin(2 * math.pi * freq * k * t) * math.exp(-t * (2.2 + k)) for k, a in ((1, 1.0), (2, 0.45), (3, 0.25), (4, 0.12)))
        frames += struct.pack("<h", int(max(-1, min(1, 0.45 * attack * value)) * 32767))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(bytes(frames))
    return path


def play_on_mac(path):
    player = shutil.which("afplay") or shutil.which("paplay") or shutil.which("aplay")
    if player:
        subprocess.Popen([player, path], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return True
    return False


def run_lesson(number, orient, mode, notes_dir):
    adb("logcat", "-c")
    instrument = "piano" if mode == "micro" else "pantalla"
    adb("shell", "am", "start", "-S", "-W", "-n", f"{PACKAGE}/.MainActivity", "--ez", "prova", "true",
        "--ei", "llico", str(number), "--es", "instrument", instrument, "--es", "toca", mode)
    log = subprocess.Popen([ADB, "logcat", "-v", "tag", "-s", "Clau-prova:I", "Clau:I", "AndroidRuntime:E"],
                           stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
    start = time.time()
    finished = False
    raw = open(os.path.join(OUT, f"registre-l{number:02d}-{orient}-{mode}.txt"), "w", encoding="utf-8")
    try:
        for line in log.stdout:
            raw.write(line)
            if time.time() - start > LESSON_LIMIT:
                say(f"  L{number} {orient}: no s'ha acabat en {LESSON_LIMIT // 60} minuts")
                break
            tag, _, text = line.partition(": ")
            text = text.strip()
            if tag.startswith("E/AndroidRuntime"):
                say(f"  L{number} {orient}: L'APP S'HA TANCAT: {text}")
                if "FATAL" in text:
                    break
                continue
            if tag.startswith("I/Clau:"):
                continue  # l'informe del jutge del ritme: queda al registre
            if text.startswith("PAS "):
                name = text.split()[1]
                time.sleep(0.4)
                screenshot(os.path.join(OUT, "captures", f"{name}-{orient}.png"))
            elif text.startswith("SONANT "):
                screenshot(os.path.join(OUT, "captures", f"{text.split()[1]}-{orient}-sonant.png"))
            elif text.startswith("SONA "):
                midi = int(text.split()[1])
                if not play_on_mac(note_wav(midi, notes_dir)):
                    say("  no hi ha cap programa per fer sonar notes en aquest ordinador (afplay)")
            elif text.startswith(("MAL ", "SALTA ")):
                say(f"  {text}")
            elif text.startswith("FI "):
                say(f"  {orient}: {text}")
                finished = True
                break
    finally:
        log.kill()
        raw.close()
    if not finished:
        say(f"  L{number} {orient}: la prova no ha arribat al final")
    adb("shell", "am", "force-stop", PACKAGE)


def contact_sheets():
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        say("  (sense PIL: no hi ha fulls de contactes)")
        return
    folder = os.path.join(OUT, "captures")
    shots = sorted(f for f in os.listdir(folder) if f.endswith(".png"))
    for orient in ("dret", "costat"):
        group = [f for f in shots if f"-{orient}" in f]
        for n in range(0, len(group), 6):
            part = group[n:n + 6]
            ims = []
            for f in part:
                try:
                    ims.append(Image.open(os.path.join(folder, f)).convert("RGB"))
                except Exception:
                    ims.append(Image.new("RGB", (400, 400), "gray"))
            land = ims[0].width > ims[0].height
            w = 900 if land else 520
            ims = [im.resize((w, int(im.height * w / im.width))) for im in ims]
            h = max(im.height for im in ims) + 34
            cols = 2 if land else 3
            rows = (len(ims) + cols - 1) // cols
            sheet = Image.new("RGB", (cols * (w + 10), rows * h), "white")
            draw = ImageDraw.Draw(sheet)
            for i, (im, f) in enumerate(zip(ims, part)):
                x, y = (i % cols) * (w + 10), (i // cols) * h
                sheet.paste(im, (x, y))
                draw.text((x + 8, y + im.height + 8), f, fill="black")
            sheet.save(os.path.join(OUT, f"full-{orient}-{n // 6 + 1:03d}.jpg"), quality=80)


def main():
    lessons = [int(x) for x in sys.argv[1].split(",")] if len(sys.argv) > 1 and sys.argv[1] else []
    orients = (sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else "dret,costat").split(",")
    mode = sys.argv[3] if len(sys.argv) > 3 else "pantalla"
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(os.path.join(OUT, "captures"))
    commit = subprocess.run(["git", "log", "--oneline", "-1"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    say(f"Recorregut al Fold, {time.strftime('%Y-%m-%d %H:%M')}, {commit}, lliçons {lessons}, {','.join(orients)}, {mode}")

    if not ADB:
        say("FALTA ADB en aquest ordinador: cal instal·lar-lo (mira TRASPAS.md, «Clau per a Android»).")
        return 2
    devices = [l.split()[0] for l in adb("devices").stdout.splitlines()[1:] if l.strip().endswith("device")]
    if not devices:
        state = adb("devices").stdout.strip().replace("\n", " | ")
        say(f"FOLD NO DISPONIBLE ({state}). Cal el Fold connectat per cable, desbloquejat, amb la depuració USB "
            "activada i l'avís «Permetre la depuració USB?» acceptat.")
        return 2
    if not lessons:
        say("Digues quines lliçons: proves/fold.sh 64,65")
        return 1
    model = shell("getprop ro.product.model")
    size = shell("wm size")
    say(f"  telèfon: {model}, pantalla {size.split(':')[-1].strip()} "
        "(si fa uns 1080 d'ample és tancat; si en fa uns 1900 o més, obert)")

    if not os.path.exists(APK):
        say(f"  FALTA L'APK ({APK}): primer proves/android.sh, o ./gradlew assembleRelease a android/")
        return 2
    install = adb("install", "-r", APK)
    say("  app instal·lada (la mateixa signatura: el progrés d'en Sergi es conserva)" if "Success" in install.stdout
        else f"  NO s'ha pogut instal·lar: {install.stdout.strip()} {install.stderr.strip()}")
    adb("shell", "pm", "grant", PACKAGE, "android.permission.RECORD_AUDIO")

    auto_before = shell("settings get system accelerometer_rotation")
    user_before = shell("settings get system user_rotation")
    shell("svc power stayon usb")
    notes_dir = tempfile.mkdtemp(prefix="clau-notes-")
    try:
        for orient in orients:
            shell("settings put system accelerometer_rotation 0")
            shell(f"settings put system user_rotation {1 if orient == 'costat' else 0}")
            time.sleep(1.5)
            for number in lessons:
                say(f"L{number}, {orient}:")
                run_lesson(number, orient, mode, notes_dir)
    finally:
        shell(f"settings put system accelerometer_rotation {auto_before if auto_before in ('0', '1') else 1}")
        if user_before.isdigit():
            shell(f"settings put system user_rotation {user_before}")
        shell("svc power stayon false")
        adb("shell", "am", "force-stop", PACKAGE)
        shutil.rmtree(notes_dir, ignore_errors=True)
    contact_sheets()
    count = len(os.listdir(os.path.join(OUT, "captures")))
    say(f"  {count} captures a build/fold/captures, fulls de contactes a build/fold/full-*.jpg, registres a build/fold/registre-*.txt")
    say("  el Fold ha quedat com estava (gir automàtic restaurat, app de debò, progrés d'en Sergi intacte)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
