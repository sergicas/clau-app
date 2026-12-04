#!/bin/bash
# Recorre lliçons de Clau a l'iPhone per cable i en deixa captures i comprovacions a build/iphone/.
#   proves/iphone.sh 51,52 [dret|costat|dret,costat] [toca]
# Fa: comprova el telèfon, passa la prova Recorregut/testLlicons, treu les captures, en fa fulls de contactes,
# torna a instal·lar l'app de debò (Release) i esborra l'app de proves del telèfon. Mai fa servir simuladors.
set -u
cd "$(dirname "$0")/.."
DEVICE=00008140-001154DA2EE3001C
LESSONS=${1:-}
ORIENT=${2:-dret,costat}
OUT=build/iphone
rm -rf "$OUT"; mkdir -p "$OUT/captures"
RESUM="$OUT/resum.txt"
echo "Recorregut a l'iPhone, $(date '+%Y-%m-%d %H:%M'), $(git log --oneline -1), lliçons ${LESSONS:-les dues últimes}, $ORIENT" > "$RESUM"

if ! xcrun devicectl list devices 2>/dev/null | grep "$DEVICE" | grep -qE "[[:space:]](available|connected)([[:space:]]|$)"; then
  echo "TELÈFON NO DISPONIBLE: cal l'iPhone connectat, desbloquejat i amb el Mode de desenvolupador." | tee -a "$RESUM"
  exit 2
fi

TEST_RUNNER_CLAU_LLICONS="$LESSONS" TEST_RUNNER_CLAU_ORIENTACIONS="$ORIENT" TEST_RUNNER_CLAU_TOCA=$([ "${3:-}" = toca ] && echo 1 || echo 0) \
xcodebuild -project Clau.xcodeproj -scheme Clau -destination "id=$DEVICE" -derivedDataPath build/ddtest \
  -resultBundlePath "$OUT/prova.xcresult" -allowProvisioningUpdates test \
  -only-testing:ClauUITests/Recorregut/testLlicons > "$OUT/xcodebuild.txt" 2>&1
STATUS=$?
grep -E "Timed out|automation mode|Unlock|locked|error:" "$OUT/xcodebuild.txt" | sort -u | head -8 | sed 's/^/  /' >> "$RESUM"
grep "INFORME" "$OUT/xcodebuild.txt" | sed 's/.*INFORME /  /' | sort -u >> "$RESUM"
echo "  prova: $([ $STATUS = 0 ] && echo acabada || echo "ha fallat (codi $STATUS), mira $OUT/xcodebuild.txt")" >> "$RESUM"

xcrun xcresulttool export attachments --path "$OUT/prova.xcresult" --output-path "$OUT/captures" > /dev/null 2>&1
# Les captures surten amb noms interns: es reanomenen amb el nom que els dona la prova.
python3 - "$OUT/captures" <<'PY'
import json, os, sys
d = sys.argv[1]
try: items = json.load(open(os.path.join(d, "manifest.json")))
except Exception: items = []
for test in items:
    for a in test.get("attachments", []):
        src = os.path.join(d, a["exportedFileName"]); name = a.get("suggestedHumanReadableName", a["exportedFileName"])
        base = name.split("_0_")[0].split("_1_")[0]
        ext = os.path.splitext(a["exportedFileName"])[1]
        if os.path.exists(src): os.rename(src, os.path.join(d, base + ext))
PY
# Fulls de contactes: sis captures per full, amb el nom a sota, perquè es puguin mirar totes.
python3 - "$OUT/captures" "$OUT" <<'PY'
import glob, os, sys
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
shots = sorted(p for p in glob.glob(os.path.join(d, "l*.png")))
for orient in ("dret", "costat"):
    group = [p for p in shots if orient in os.path.basename(p)]
    for n in range(0, len(group), 6):
        part = group[n:n + 6]
        ims = [Image.open(p) for p in part]
        w = 640 if orient == "dret" else 900
        ims = [im.resize((w, int(im.height * w / im.width))) for im in ims]
        h = max(im.height for im in ims) + 40
        cols = 3 if orient == "dret" else 2
        rows = (len(ims) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * (w + 10), rows * h), "white")
        draw = ImageDraw.Draw(sheet)
        for i, (im, p) in enumerate(zip(ims, part)):
            x, y = (i % cols) * (w + 10), (i // cols) * h
            sheet.paste(im, (x, y))
            draw.text((x + 8, y + im.height + 8), os.path.basename(p), fill="black")
        sheet.save(os.path.join(out, f"full-{orient}-{n // 6 + 1:02d}.jpg"), quality=80)
print(f"{len(shots)} captures")
PY
echo "  $(ls "$OUT"/captures/l*.png 2>/dev/null | wc -l | tr -d ' ') captures, $(ls "$OUT"/full-*.jpg 2>/dev/null | wc -l | tr -d ' ') fulls de contactes" >> "$RESUM"

# El telèfon queda com el fa servir en Sergi: l'app de debò i sense l'app de proves.
xcrun devicectl device uninstall app --device "$DEVICE" cat.sergicastillo.clau.uitests.xctrunner > /dev/null 2>&1
if xcodebuild -project Clau.xcodeproj -scheme Clau -configuration Release -destination "id=$DEVICE" -derivedDataPath build/ddiphone \
     -allowProvisioningUpdates build > "$OUT/release.txt" 2>&1 \
   && xcrun devicectl device install app --device "$DEVICE" build/ddiphone/Build/Products/Release-iphoneos/Clau.app >> "$OUT/release.txt" 2>&1; then
  echo "  app de debò tornada a instal·lar" >> "$RESUM"
else
  echo "  NO s'ha pogut tornar a instal·lar l'app de debò: mira $OUT/release.txt" >> "$RESUM"
fi
cat "$RESUM"
