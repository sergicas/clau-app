#!/bin/bash
# Recorre lliçons de Clau al Galaxy Z Fold connectat per cable (adb). Vegeu proves/fold.py.
#   proves/fold.sh 64,65 [dret|costat|dret,costat] [pantalla|micro]
exec python3 "$(dirname "$0")/fold.py" "$@"
