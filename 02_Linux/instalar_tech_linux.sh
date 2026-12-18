#!/bin/bash
# TECH · Preparación tecnológica V01 · INSTALADOR PARA LINUX (x86-64 y ARM64; distribuciones con glibc)
#
# Ejecútalo SIN sudo, desde un terminal, en esta carpeta:
#   bash instalar_tech_linux.sh
#
# Instala todo en dos carpetas nuevas de tu carpeta personal: ~/TECH_taller_entorno (programas) y ~/TECH_taller (tu trabajo).
# No usa sudo y no cambia nada más del sistema. Puedes volver a ejecutarlo cuando quieras.
# (GitHub Codespaces lo ejecuta automáticamente con la opción --codespaces al crear el Codespace.)
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
cd "$(dirname "$0")" || exit 1
if [ "$(uname -s)" != Linux ]; then
  echo "Este instalador es para Linux. En macOS usa 01_macOS/Instalar_TECH_macOS.command"; exit 1
fi
MODO=linux
[ "${1:-}" = "--codespaces" ] && MODO=codespaces
if [ "$(id -u)" = 0 ]; then
  echo "No ejecutes el instalador con sudo ni como root: ejecútalo con tu usuario normal:  bash instalar_tech_linux.sh"; exit 1
fi
. ../dependencias/tech_comun.sh
tech_instalar "$MODO"
