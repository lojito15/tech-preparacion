#!/bin/bash
# TECH · abre Jupyter Notebook con el entorno TECH, en la carpeta de trabajo (o en la carpeta indicada).
#   bash abrir_jupyter_tech.sh [carpeta]
# Jupyter y Spark UI escuchan solo en este ordenador (127.0.0.1).
set -u
. "$(dirname "$0")/tech_entorno.sh"
DIR="${1:-$TECH_TALLER}"
[ -d "$DIR" ] || { echo "No existe la carpeta: $DIR"; exit 1; }
DIR="$(cd "$DIR" && pwd)"
[ -x "$TECH_RT/venv/bin/jupyter" ] || { echo "El entorno TECH no está completo. Vuelve a ejecutar el instalador."; exit 1; }
abrir_navegador() {
  if [ "$TECH_MODO" = codespaces ] || [ -n "${TECH_NO_BROWSER:-}" ]; then return 0; fi
  if command -v open >/dev/null 2>&1 && [ "$(uname -s)" = Darwin ]; then open "$1"
  elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$1" >/dev/null 2>&1 &
  fi
}
YA="$("$TECH_RT/venv/bin/python" "$TECH_RT/bin/tech_herramientas.py" url 2>/dev/null || true)"
if [ -n "$YA" ]; then
  echo "Jupyter TECH ya estaba abierto. Dirección:"
  echo "  $YA"
  abrir_navegador "$YA"
  echo "(Esta ventana se puede cerrar: Jupyter sigue abierto en la otra.)"
  exit 0
fi
cat <<MSG

 ================================================================
  TECH · Jupyter con el entorno TECH
  Carpeta: $DIR

  NO cierres esta ventana mientras trabajas.
  Para terminar: guarda tus cuadernos y ejecuta «Cerrar_TECH»
  (o pulsa Ctrl+C dos veces en esta ventana).
 ================================================================

MSG
NB=""
if [ "$TECH_MODO" = codespaces ] || [ -n "${TECH_NO_BROWSER:-}" ]; then NB="--no-browser"; fi
exec "$TECH_RT/venv/bin/jupyter" notebook --ServerApp.ip=127.0.0.1 --ServerApp.root_dir="$DIR" $NB
