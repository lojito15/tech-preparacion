#!/bin/bash
# TECH · cierra de forma ordenada Jupyter, los kernels y Spark del entorno TECH (y nada más).
set -u
. "$(dirname "$0")/tech_entorno.sh"
"$TECH_RT/venv/bin/python" "$TECH_RT/bin/tech_herramientas.py" cerrar
