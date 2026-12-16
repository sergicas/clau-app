#!/bin/bash
# Prova l'app d'Android sense telèfon (al núvol o al Mac) i en deixa el resultat a build/android/.
#   proves/android.sh 64,65     # proves del motor, alumne simulat i una captura de cada pas d'aquestes lliçons
#   proves/android.sh totes     # el mateix, totes les lliçons (uns 40 minuts)
#   proves/android.sh           # només proves del motor i alumne simulat
# Les captures surten a les quatre mides del Galaxy Z Fold 7: tancat i obert, dret i de costat.
set -u
cd "$(dirname "$0")/.."
LESSONS=${1:-}
OUT=build/android
rm -rf "$OUT" android/app/build/captures/llicons; mkdir -p "$OUT"
RESUM="$OUT/resum.txt"
echo "Proves d'Android, $(date '+%Y-%m-%d %H:%M'), $(git log --oneline -1), lliçons ${LESSONS:-cap}" > "$RESUM"

# Java 17 o més: el del sistema o el de Homebrew (proves/android-sdk.sh).
if ! java -version > /dev/null 2>&1 && [ -d /opt/homebrew/opt/openjdk@17 ]; then
  export JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home
fi
# L'SDK d'Android: on sigui que hi hagi.
for dir in "${ANDROID_HOME:-}" /opt/android-sdk "$HOME/Library/Android/sdk" "$HOME/android-sdk" /opt/homebrew/share/android-commandlinetools; do
  if [ -n "$dir" ] && [ -d "$dir/platforms/android-35" ]; then export ANDROID_HOME="$dir"; break; fi
done
if [ -z "${ANDROID_HOME:-}" ] || [ ! -d "$ANDROID_HOME/platforms/android-35" ]; then
  echo "FALTA L'SDK D'ANDROID (platforms;android-35 i build-tools;35.0.0). Mira TRASPAS.md, «Clau per a Android»." | tee -a "$RESUM"
  exit 2
fi
echo "sdk.dir=$ANDROID_HOME" > android/local.properties

cd android
TESTS=(--tests '*MotorTest' --tests '*AlumneTest' --tests '*ProvadorTest')
[ -n "$LESSONS" ] && TESTS+=(--tests '*PantallesTest.llicons')
./gradlew --no-daemon -q testDebugUnitTest "${TESTS[@]}" -Pllicons="$LESSONS" > "../$OUT/gradle.txt" 2>&1
STATUS=$?
# L'APK de debò, el que fa servir proves/fold.sh per instal·lar-lo al Fold.
./gradlew --no-daemon -q assembleRelease >> "../$OUT/gradle.txt" 2>&1 || STATUS=1
cd ..

# Què diu cada prova: les línies «MAL» i el recompte de l'alumne.
python3 - android/app/build/test-results/testDebugUnitTest "$RESUM" <<'PY'
import glob, os, re, sys
d, resum = sys.argv[1], sys.argv[2]
out = open(resum, "a")
for f in sorted(glob.glob(os.path.join(d, "TEST-*.xml"))):
    s = open(f, encoding="utf-8").read()
    name = os.path.basename(f)[5:-4].split(".")[-1]
    tests = re.search(r'tests="(\d+)"', s).group(1)
    bad = int(re.search(r'failures="(\d+)"', s).group(1)) + int(re.search(r'errors="(\d+)"', s).group(1))
    skipped = re.search(r'skipped="(\d+)"', s).group(1)
    out.write(f"  {name}: {tests} proves, {bad} fallades, {skipped} saltades\n")
    for line in sorted(set(re.findall(r"(MAL  .*|\d+ voltes de ritme.*)", s))):
        out.write(f"    {line.strip()}\n")
    for m in re.findall(r'<failure message="([^"]{0,300})', s):
        out.write(f"    FALLADA: {m}\n")
PY
echo "  gradle: $([ $STATUS = 0 ] && echo bé || echo "ha fallat (codi $STATUS), mira $OUT/gradle.txt")" >> "$RESUM"
[ -f android/app/build/outputs/apk/release/app-release.apk ] && echo "  APK: android/app/build/outputs/apk/release/app-release.apk" >> "$RESUM"

# Fulls de contactes: sis captures per full, amb el nom a sota.
if [ -n "$LESSONS" ]; then
python3 - android/app/build/captures/llicons "$OUT" <<'PY'
import glob, os, sys
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
total = 0
for size in ("tancat-dret", "tancat-costat", "obert-dret", "obert-costat"):
    shots = sorted(glob.glob(os.path.join(d, size, "l*.png")))
    total += len(shots)
    for n in range(0, len(shots), 6):
        part = shots[n:n + 6]
        ims = [Image.open(p).convert("RGB") for p in part]
        land = ims[0].width > ims[0].height
        w = 900 if land else 520
        ims = [im.resize((w, int(im.height * w / im.width))) for im in ims]
        h = max(im.height for im in ims) + 34
        cols = 2 if land else 3
        rows = (len(ims) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * (w + 10), rows * h), "white")
        draw = ImageDraw.Draw(sheet)
        for i, (im, p) in enumerate(zip(ims, part)):
            x, y = (i % cols) * (w + 10), (i // cols) * h
            sheet.paste(im, (x, y))
            draw.text((x + 8, y + im.height + 8), f"{size}/{os.path.basename(p)}", fill="black")
        sheet.save(os.path.join(out, f"full-{size}-{n // 6 + 1:03d}.jpg"), quality=80)
print(total)
PY
  echo "  $(ls android/app/build/captures/llicons/*/l*.png 2>/dev/null | wc -l | tr -d ' ') captures (android/app/build/captures/llicons/), $(ls "$OUT"/full-*.jpg 2>/dev/null | wc -l | tr -d ' ') fulls de contactes" >> "$RESUM"
fi
cat "$RESUM"
