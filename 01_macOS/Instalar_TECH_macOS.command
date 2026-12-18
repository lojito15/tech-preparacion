#!/bin/bash
# TECH · Preparación tecnológica V01 · INSTALADOR PARA macOS (Apple Silicon e Intel)
#
# Forma recomendada de ejecutarlo:
#   1. Abre la aplicación Terminal (Cmd + Espacio, escribe «Terminal» y pulsa Intro).
#   2. Escribe  bash  seguido de un espacio.
#   3. Arrastra este fichero a la ventana del Terminal y pulsa Intro.
#
# Instala todo en dos carpetas nuevas de tu carpeta personal: TECH_taller_entorno (programas) y TECH_taller (tu trabajo).
# No pide contraseña de administrador y no cambia nada más del sistema. Puedes volver a ejecutarlo cuando quieras.
if [ -z "${BASH_VERSION:-}" ] || shopt -qo posix 2>/dev/null; then exec /bin/bash "$0" "$@"; fi
cd "$(dirname "$0")" || exit 1
if [ "$(uname -s)" != Darwin ]; then
  echo "Este instalador es para macOS. En Linux usa 02_Linux/instalar_tech_linux.sh"; exit 1
fi
if [ "$(id -u)" = 0 ]; then
  echo "No ejecutes el instalador con sudo ni como administrador: escribe solo  bash  y arrastra el fichero."; exit 1
fi
. ../dependencias/tech_comun.sh
tech_instalar macos
