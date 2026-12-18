# TECH · Preparación tecnológica V01 · lógica común de instalación (macOS, Linux y GitHub Codespaces).
# No se ejecuta directamente: la cargan 01_macOS/Instalar_TECH_macOS.command y 02_Linux/instalar_tech_linux.sh.
# Compatible con el bash 3.2 de macOS.
#
# Qué hace (y nada más):
#   · crea una carpeta de ENTORNO propia (por defecto ~/TECH_taller_entorno) con Python 3.13, Java 21, un entorno virtual
#     con las versiones fijadas del taller y el kernel de Jupyter «TECH (Python 3.13 · Spark 4.2.1)» (nombre interno tech-v02);
#   · crea una carpeta de TRABAJO (por defecto ~/TECH_taller) con los lanzadores y el cuaderno de diagnóstico;
#   · ejecuta el cuaderno de diagnóstico para verificar la instalación.
# No usa sudo, no instala nada fuera de esas dos carpetas (en Codespaces, además, registra el kernel en ~/.local/share/jupyter),
# no modifica la configuración del sistema ni otros Python, Java o Jupyter. Volver a ejecutarlo es seguro: reutiliza lo hecho.

TECH_DEP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TECH_PAQUETE_DIR="$(cd "$TECH_DEP_DIR/.." && pwd)"
. "$TECH_DEP_DIR/versiones_tech.sh"

# ---------------------------------------------------------------- mensajes
paso()  { printf '\n==> %s\n' "$*"; }
ok()    { printf '    [OK] %s\n' "$*"; }
info()  { printf '         %s\n' "$*"; }
aviso() { printf '    [AVISO] %s\n' "$*"; }
fallo() {
  printf '\n    [ERROR] %s\n' "$1"; shift
  for l in "$@"; do printf '            %s\n' "$l"; done
  printf '\n    La instalación se ha detenido. Consulta «05_Problemas_frecuentes.pdf».\n'
  printf '    Cuando lo hayas resuelto, vuelve a ejecutar el instalador: continuará donde se quedó.\n'
  [ -n "${TECH_LOG:-}" ] && printf '    Registro completo de la instalación: %s\n' "$TECH_LOG"
  exit 1
}

tech_sha256() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -c1-64
  elif command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -c1-64
  else fallo "No se encuentra shasum ni sha256sum para verificar las descargas."; fi
}

# ---------------------------------------------------------------- plataforma
tech_plataforma() {
  case "$(uname -s)" in
    Darwin) TECH_SO=darwin ;;
    Linux)  TECH_SO=linux ;;
    *) fallo "Sistema operativo no compatible: $(uname -s)." "Usa la modalidad GitHub Codespaces." ;;
  esac
  local m="${TECH_FORZAR_ARQ:-$(uname -m)}"
  if [ "$TECH_SO" = darwin ] && [ -z "${TECH_FORZAR_ARQ:-}" ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = 1 ]; then
    m=arm64
    aviso "El Terminal se está ejecutando con Rosetta: se instalarán las versiones nativas para Apple Silicon."
  fi
  case "$m" in
    arm64|aarch64) TECH_ARQ=aarch64 ;;
    x86_64|amd64)  TECH_ARQ=x86_64 ;;
    *) fallo "Arquitectura no compatible: $m." "Usa la modalidad GitHub Codespaces." ;;
  esac
  if [ "$TECH_SO" = darwin ]; then
    TECH_SO_DESC="macOS $(sw_vers -productVersion 2>/dev/null) ($( [ "$TECH_ARQ" = aarch64 ] && echo 'Apple Silicon' || echo 'Intel'), $TECH_ARQ)"
    local mayor; mayor="$(sw_vers -productVersion 2>/dev/null | cut -d. -f1)"
    if [ -n "$mayor" ] && [ "$mayor" -lt 12 ] 2>/dev/null; then
      fallo "Tu macOS es demasiado antiguo ($(sw_vers -productVersion))." "Se necesita macOS 12 (Monterey) o posterior. Usa la modalidad GitHub Codespaces."
    fi
  else
    local nombre="Linux"
    [ -r /etc/os-release ] && nombre="$(. /etc/os-release; echo "${PRETTY_NAME:-$NAME}")"
    TECH_SO_DESC="$nombre ($TECH_ARQ)"
    if ! ldd --version 2>&1 | head -1 | grep -qiE 'glibc|gnu libc'; then
      fallo "Esta distribución no usa glibc (por ejemplo, Alpine)." "El entorno TECH necesita una distribución con glibc (Ubuntu, Debian, Fedora…). Usa GitHub Codespaces."
    fi
  fi
  TECH_CLAVE="${TECH_ARQ}_${TECH_SO}"
  ok "Sistema: $TECH_SO_DESC"
}

# ---------------------------------------------------------------- requisitos de la máquina
tech_requisitos() {
  local falta=""
  for c in tar gzip uname mkdir; do command -v "$c" >/dev/null 2>&1 || falta="$falta $c"; done
  command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || falta="$falta curl"
  if [ -n "$falta" ]; then
    if [ "$TECH_SO" = linux ]; then
      fallo "Faltan programas básicos del sistema:$falta" \
        "Instálalos con el gestor de paquetes de tu distribución (requiere tu contraseña de administrador):" \
        "  Ubuntu/Debian:  sudo apt-get update && sudo apt-get install -y$falta" \
        "  Fedora:         sudo dnf install -y$falta" \
        "Después vuelve a ejecutar este instalador (sin sudo)."
    else
      fallo "Faltan programas básicos del sistema:$falta"
    fi
  fi
  local libre_kb
  libre_kb="$(df -Pk "$(dirname "$TECH_RT")" 2>/dev/null | awk 'NR==2{print $4}')"
  if [ -n "$libre_kb" ] && [ "$libre_kb" -lt 3000000 ] 2>/dev/null; then
    fallo "No hay espacio libre suficiente en el disco: $((libre_kb/1024)) MB disponibles." "El entorno necesita unos 2 GB más 1 GB de margen. Libera espacio y vuelve a ejecutar el instalador."
  fi
  ok "Espacio libre en disco: $((libre_kb/1024/1024)) GB"
  if ! tech_url_ok "https://pypi.org/simple/pyspark/"; then
    fallo "No hay conexión con Internet (o un cortafuegos bloquea pypi.org y github.com)." \
      "Comprueba tu conexión. En redes de empresa o con VPN puede estar bloqueada la descarga: prueba desde otra red."
  fi
  ok "Conexión con Internet"
}

tech_url_ok() {
  if command -v curl >/dev/null 2>&1; then curl -fsSIL --connect-timeout 15 -o /dev/null "$1"
  else wget -q --spider --timeout=15 "$1"; fi
}

tech_descargar() {   # url destino sha256
  local url="$1" dest="$2" sha="$3" i got
  if [ -f "$dest" ] && [ "$(tech_sha256 "$dest")" = "$sha" ]; then ok "Ya descargado y verificado: $(basename "$dest")"; return 0; fi
  rm -f "$dest" "$dest.part"
  for i in 1 2 3; do
    info "Descargando $(basename "$dest") (intento $i de 3)…"
    if command -v curl >/dev/null 2>&1; then
      curl -fL --retry 3 --retry-delay 5 --connect-timeout 30 --progress-bar -o "$dest.part" "$url" && break
    else
      wget -q --show-progress -O "$dest.part" "$url" && break
    fi
    rm -f "$dest.part"; sleep 5
  done
  [ -s "$dest.part" ] || fallo "No se ha podido descargar $(basename "$dest")." "Comprueba tu conexión con github.com y vuelve a ejecutar el instalador."
  got="$(tech_sha256 "$dest.part")"
  if [ "$got" != "$sha" ]; then
    rm -f "$dest.part"
    fallo "La huella SHA-256 de $(basename "$dest") no coincide con la esperada." "esperada: $sha" "obtenida: $got" \
      "El fichero está incompleto o alterado y se ha borrado. Vuelve a ejecutar el instalador; si se repite, avisa al profesor."
  fi
  mv "$dest.part" "$dest"
  ok "Descargado y verificado (SHA-256): $(basename "$dest")"
}

# ---------------------------------------------------------------- Python 3.13
tech_version_py() { "$1" -c 'import sys; print("%d.%d.%d" % sys.version_info[:3])' 2>/dev/null; }

tech_python() {
  paso "Python $TECH_PY_VERSION"
  TECH_PY_BASE=""
  local propio="$TECH_RT/python/bin/python3.13"
  if [ -x "$propio" ] && [ "$(tech_version_py "$propio")" = "$TECH_PY_VERSION" ]; then
    TECH_PY_BASE="$propio"; ok "Python $TECH_PY_VERSION ya está en el entorno TECH (se reutiliza)."; return 0
  fi
  if [ "${TECH_PYTHON:-}" != "portable" ]; then
    local c real v
    for c in /Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13 /usr/bin/python3.13 /usr/local/bin/python3.13 "$(command -v python3.13 2>/dev/null)"; do
      [ -n "$c" ] && [ -x "$c" ] || continue
      v="$(tech_version_py "$c")"
      real="$("$c" -c 'import os,sys; print(os.path.realpath(sys.executable))' 2>/dev/null)"
      case "$real" in
        *Cellar*|*homebrew*|*linuxbrew*|*/.pyenv/*|*conda*|*miniforge*|*anaconda*)
          info "Hay un Python $v gestionado por otra herramienta ($real): no se reutiliza para que sus actualizaciones no rompan el entorno TECH."; continue ;;
      esac
      if [ "$v" = "$TECH_PY_VERSION" ] && "$c" -c 'import venv, ensurepip' >/dev/null 2>&1; then
        TECH_PY_BASE="$c"; ok "Se reutiliza el Python $v ya instalado en el sistema: $c"; return 0
      elif [ -n "$v" ]; then
        info "Hay un Python $v en $c, pero el taller usa exactamente $TECH_PY_VERSION: no se reutiliza ni se modifica."
      fi
    done
  fi
  info "Se instalará una copia propia de Python $TECH_PY_VERSION dentro de $TECH_RT (no afecta a otros Python)."
  local f sha
  eval "f=\${TECH_PY_FILE_$TECH_CLAVE}; sha=\${TECH_PY_SHA_$TECH_CLAVE}"
  mkdir -p "$TECH_RT/descargas"
  tech_descargar "$TECH_PY_BASE_URL/$(printf '%s' "$f" | sed 's/+/%2B/g')" "$TECH_RT/descargas/$f" "$sha"
  rm -rf "$TECH_RT/python" "$TECH_RT/python.tmp"; mkdir -p "$TECH_RT/python.tmp"
  tar -xzf "$TECH_RT/descargas/$f" -C "$TECH_RT/python.tmp" || fallo "No se ha podido descomprimir Python."
  mv "$TECH_RT/python.tmp/python" "$TECH_RT/python" && rm -rf "$TECH_RT/python.tmp"
  [ "$(tech_version_py "$propio")" = "$TECH_PY_VERSION" ] || fallo "La copia de Python no funciona en este equipo." "Usa la modalidad GitHub Codespaces y avisa al profesor."
  TECH_PY_BASE="$propio"; ok "Python $TECH_PY_VERSION instalado en $TECH_RT/python"
}

# ---------------------------------------------------------------- Java 21
tech_java_ok() { [ -n "$1" ] && [ -x "$1/bin/java" ] && "$1/bin/java" -version 2>&1 | head -1 | grep -qE 'version "21[."]'; }

tech_java() {
  paso "Java 21 (Spark 4.2.1 lo necesita)"
  TECH_JH=""
  local d propio=""
  for d in "$TECH_RT"/jdk-21*/Contents/Home "$TECH_RT"/jdk-21*; do
    [ -x "$d/bin/java" ] && tech_java_ok "$d" && { propio="$d"; break; }
  done
  if [ -n "$propio" ]; then TECH_JH="$propio"; ok "Java 21 ya está en el entorno TECH (se reutiliza): $TECH_JH"; return 0; fi
  if [ "${TECH_JAVA:-}" != "portable" ]; then
    local cands="${JAVA_HOME:-}"
    if [ "$TECH_SO" = darwin ]; then
      cands="$cands
$(/usr/libexec/java_home -v 21 2>/dev/null || true)"
    else
      local j; j="$(command -v java 2>/dev/null || true)"
      [ -n "$j" ] && cands="$cands
$(dirname "$(dirname "$(readlink -f "$j")")")"
      for d in /usr/lib/jvm/*21*; do cands="$cands
$d"; done
    fi
    local IFS='
'
    for d in $cands; do
      if tech_java_ok "$d"; then
        TECH_JH="$d"; ok "Se reutiliza el Java 21 ya instalado: $TECH_JH"
        info "$("$d/bin/java" -version 2>&1 | head -1)"; return 0
      fi
    done
    unset IFS
    if [ "$TECH_SO" = darwin ]; then
      local otros; otros="$(/usr/libexec/java_home -V 2>&1 | grep -E '^\s+[0-9]' | sed 's/^ *//' | cut -d'"' -f1 | tr '\n' ' ')"
      [ -n "$otros" ] && info "Java ya instalado en este Mac: $otros(no es la versión 21; no se modifica)."
    fi
  fi
  info "Se instalará una copia propia de Java (Eclipse Temurin $TECH_JDK_VERSION) dentro de $TECH_RT."
  info "No cambia el Java del sistema ni la variable JAVA_HOME de tu sesión."
  local f sha
  eval "f=\${TECH_JDK_FILE_$TECH_CLAVE}; sha=\${TECH_JDK_SHA_$TECH_CLAVE}"
  mkdir -p "$TECH_RT/descargas"
  tech_descargar "$TECH_JDK_BASE_URL/$f" "$TECH_RT/descargas/$f" "$sha"
  rm -rf "$TECH_RT/jdk.tmp"; mkdir -p "$TECH_RT/jdk.tmp"
  tar -xzf "$TECH_RT/descargas/$f" -C "$TECH_RT/jdk.tmp" || fallo "No se ha podido descomprimir Java."
  local top; top="$(ls "$TECH_RT/jdk.tmp" | head -1)"
  rm -rf "${TECH_RT:?}/$top"; mv "$TECH_RT/jdk.tmp/$top" "$TECH_RT/$top" && rm -rf "$TECH_RT/jdk.tmp"
  if [ -d "$TECH_RT/$top/Contents/Home" ]; then TECH_JH="$TECH_RT/$top/Contents/Home"; else TECH_JH="$TECH_RT/$top"; fi
  tech_java_ok "$TECH_JH" || fallo "La copia de Java no funciona en este equipo." "Usa la modalidad GitHub Codespaces y avisa al profesor."
  ok "Java instalado: $("$TECH_JH/bin/java" -version 2>&1 | head -1)"
}

# ---------------------------------------------------------------- entorno virtual y paquetes
tech_venv() {
  paso "Entorno Python aislado y paquetes del taller (la primera vez tarda entre 3 y 15 minutos)"
  local venv="$TECH_RT/venv"
  if [ -x "$venv/bin/python" ]; then
    local home_cfg; home_cfg="$(sed -n 's/^home *= *//p' "$venv/pyvenv.cfg" 2>/dev/null)"
    if [ "$(tech_version_py "$venv/bin/python")" != "$TECH_PY_VERSION" ] || [ "$home_cfg" != "$(dirname "$TECH_PY_BASE")" ]; then
      aviso "El entorno virtual existente no corresponde a Python $TECH_PY_VERSION de $(dirname "$TECH_PY_BASE"): se vuelve a crear."
      rm -rf "$venv"
    else
      ok "El entorno virtual ya existe (se reutiliza): $venv"
    fi
  fi
  if [ ! -x "$venv/bin/python" ]; then
    "$TECH_PY_BASE" -m venv "$venv" || fallo "No se ha podido crear el entorno virtual en $venv."
    ok "Entorno virtual creado: $venv"
  fi
  TECH_LOCK="requirements-tech.lock.txt"
  [ "$TECH_CLAVE" = x86_64_darwin ] && TECH_LOCK="requirements-tech-macos-intel.lock.txt"   # dos ruedas sin versión Intel
  info "Instalando las versiones fijadas ($TECH_LOCK)…"
  "$venv/bin/python" -m pip install --disable-pip-version-check --no-input --retries 5 --timeout 60 \
      -r "$TECH_DEP_DIR/$TECH_LOCK" 2>&1 \
    | grep -vE '^(Requirement already satisfied|  Using cached|  Downloading .*metadata)' \
    || true
  "$venv/bin/python" - "$TECH_DEP_DIR/$TECH_LOCK" <<'PY' || fallo "Faltan paquetes o sus versiones no son las fijadas (véase arriba)." \
      "Suele deberse a una descarga interrumpida. Vuelve a ejecutar el instalador." \
      "Si se repite, guarda el registro de la instalación y avisa al profesor."
import importlib.metadata as md, sys
mal = []
for line in open(sys.argv[1]):
    line = line.strip()
    if line and not line.startswith("#") and "==" in line:
        n, v = line.split("==", 1)
        try:
            have = md.version(n)
        except md.PackageNotFoundError:
            have = None
        if have != v:
            mal.append(f"{n}: instalado {have}, esperado {v}")
for m in mal:
    print("    [FALTA]", m)
clave = {n: md.version(n) for n in ("pyspark", "polars", "pyarrow", "notebook", "ipykernel") if not any(x.startswith(n + ":") for x in mal)}
print("    [OK] Paquetes del taller: " + " · ".join(f"{k} {v}" for k, v in clave.items()))
sys.exit(1 if mal else 0)
PY
}

# ---------------------------------------------------------------- kernel, lanzadores y carpeta de trabajo
tech_kernel() {
  paso "Kernel de Jupyter «${TECH_KERNEL_TITULO}»"
  local alcance="--sys-prefix"
  [ "$TECH_MODO" = codespaces ] && alcance="--user"
  "$TECH_RT/venv/bin/python" -m ipykernel install $alcance --name "$TECH_KERNEL_NOMBRE" --display-name "$TECH_KERNEL_TITULO" \
     --env JAVA_HOME "$TECH_JH" --env SPARK_LOCAL_IP 127.0.0.1 \
     --env PYSPARK_PYTHON "$TECH_RT/venv/bin/python" --env PYSPARK_DRIVER_PYTHON "$TECH_RT/venv/bin/python" \
     --env TECH_ENTORNO "$TECH_RT" \
     --env PATH "$TECH_JH/bin:$TECH_RT/venv/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" >/dev/null \
    || fallo "No se ha podido registrar el kernel de Jupyter."
  if [ "$TECH_MODO" = codespaces ]; then ok "Kernel registrado para tu usuario del Codespace (nombre interno $TECH_KERNEL_NOMBRE)."
  else ok "Kernel registrado DENTRO del entorno TECH (nombre interno $TECH_KERNEL_NOMBRE); tu Jupyter personal no cambia."; fi
}

tech_lanzadores() {
  paso "Lanzadores y carpeta de trabajo"
  mkdir -p "$TECH_RT/bin" "$TECH_RT/jupyter_config/labconfig" "$TECH_RT/jupyter_runtime" "$TECH_RT/ipython" "$TECH_TALLER" \
    || fallo "No se ha podido crear la carpeta de trabajo $TECH_TALLER."
  cp "$TECH_DEP_DIR/tech_entorno.sh" "$TECH_DEP_DIR/abrir_jupyter_tech.sh" "$TECH_DEP_DIR/cerrar_tech.sh" "$TECH_DEP_DIR/tech_herramientas.py" "$TECH_RT/bin/"
  printf 'JAVA_HOME=%s\n' "$TECH_JH" > "$TECH_RT/java_home.txt"          # mismo formato que candidate v03
  printf '%s\n' "$TECH_TALLER" > "$TECH_RT/carpeta_taller.txt"
  printf '%s\n' "$TECH_MODO" > "$TECH_RT/modo.txt"
  # Jupyter Notebook: sin el aviso de «noticias» en la primera apertura (solo en la configuración propia del entorno TECH)
  printf '{\n  "disabledExtensions": {"@jupyterlab/apputils-extension:announcements": true}\n}\n' > "$TECH_RT/jupyter_config/labconfig/page_config.json"
  local q_rt; q_rt="$(printf '%q' "$TECH_RT")"
  if [ "$TECH_MODO" = macos ]; then
    printf '#!/bin/bash\n# TECH · abre Jupyter con el entorno TECH (creado por el instalador; doble clic).\nexec /bin/bash %s/bin/abrir_jupyter_tech.sh "$@"\n' "$q_rt" > "$TECH_TALLER/Abrir_Jupyter_TECH.command"
    printf '#!/bin/bash\n# TECH · cierra Jupyter y Spark del entorno TECH (creado por el instalador; doble clic).\nexec /bin/bash %s/bin/cerrar_tech.sh "$@"\n' "$q_rt" > "$TECH_TALLER/Cerrar_TECH.command"
    chmod 755 "$TECH_TALLER/Abrir_Jupyter_TECH.command" "$TECH_TALLER/Cerrar_TECH.command"
    ok "Lanzadores: Abrir_Jupyter_TECH.command y Cerrar_TECH.command (en tu carpeta de trabajo)"
  else
    printf '#!/bin/bash\n# TECH · abre Jupyter con el entorno TECH (creado por el instalador).\nexec /bin/bash %s/bin/abrir_jupyter_tech.sh "$@"\n' "$q_rt" > "$TECH_TALLER/abrir_jupyter_tech.sh"
    printf '#!/bin/bash\n# TECH · cierra Jupyter y Spark del entorno TECH (creado por el instalador).\nexec /bin/bash %s/bin/cerrar_tech.sh "$@"\n' "$q_rt" > "$TECH_TALLER/cerrar_tech.sh"
    chmod 755 "$TECH_TALLER/abrir_jupyter_tech.sh" "$TECH_TALLER/cerrar_tech.sh"
    ok "Lanzadores: abrir_jupyter_tech.sh y cerrar_tech.sh (en tu carpeta de trabajo)"
  fi
  local nb="00_Comprobar_entorno_TECH.ipynb" src="$TECH_PAQUETE_DIR/04_Comprobar_entorno/00_Comprobar_entorno_TECH.ipynb"
  if [ ! -f "$TECH_TALLER/$nb" ]; then
    cp "$src" "$TECH_TALLER/$nb"; ok "Cuaderno de diagnóstico copiado a la carpeta de trabajo."
  elif ! cmp -s "$src" "$TECH_TALLER/$nb"; then
    cp "$src" "$TECH_TALLER/00_Comprobar_entorno_TECH_original.ipynb"
    ok "Tu cuaderno de diagnóstico se conserva; el original está en 00_Comprobar_entorno_TECH_original.ipynb"
  fi
  cp "$TECH_DEP_DIR/LEEME_carpeta_de_trabajo.txt" "$TECH_TALLER/LEEME_TECH_taller.txt"
  ok "Carpeta de trabajo: $TECH_TALLER"
  info "Aquí pondrás los materiales que te entregue el profesor el día de clase."
}

# ---------------------------------------------------------------- verificación final
tech_verificar() {
  paso "Verificación: se ejecuta el cuaderno de diagnóstico sin abrir el navegador (1–2 minutos)"
  local tmp; tmp="$(mktemp -d 2>/dev/null || mktemp -d -t tech)"
  cp "$TECH_PAQUETE_DIR/04_Comprobar_entorno/00_Comprobar_entorno_TECH.ipynb" "$tmp/diag.ipynb"
  ( . "$TECH_RT/bin/tech_entorno.sh"; cd "$tmp" && \
    "$TECH_RT/venv/bin/jupyter" nbconvert --to notebook --execute --ExecutePreprocessor.kernel_name="$TECH_KERNEL_NOMBRE" \
      --ExecutePreprocessor.timeout=600 --output diag_ejecutado.ipynb diag.ipynb >/dev/null 2>"$tmp/nbconvert.log" )
  local rc=$?
  if [ ! -f "$tmp/diagnostico_TECH.json" ]; then
    tail -20 "$tmp/nbconvert.log" 2>/dev/null
    rm -rf "$tmp"
    fallo "El cuaderno de diagnóstico no ha podido ejecutarse (código $rc)." "Revisa los mensajes anteriores y «05_Problemas_frecuentes.pdf»."
  fi
  "$TECH_RT/venv/bin/python" - "$tmp/diagnostico_TECH.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for r in d["resultados"]:
    et = {"PASS": "PASS", "FAIL": "FAIL", "PENDIENTE": "PENDIENTE"}[r["estado"]]
    print(f"    [{et}] {r['comprobacion']}" + (f": {r['detalle']}" if r["detalle"] else ""))
PY
  TECH_VEREDICTO="$("$TECH_RT/venv/bin/python" -c 'import json,sys; print(json.load(open(sys.argv[1]))["veredicto"])' "$tmp/diagnostico_TECH.json")"
  rm -rf "$tmp"
}

# ---------------------------------------------------------------- programa principal
tech_instalar() {   # modo: macos | linux | codespaces
  TECH_MODO="$1"
  TECH_RT="${TECH_RUNTIME:-$HOME/TECH_taller_entorno}"
  if [ "$TECH_MODO" = codespaces ]; then
    TECH_TALLER="${TECH_TALLER:-$TECH_PAQUETE_DIR/TECH_taller}"
  else
    TECH_TALLER="${TECH_TALLER:-$HOME/TECH_taller}"
  fi
  mkdir -p "$TECH_RT" || { echo "No se puede crear $TECH_RT"; exit 1; }
  TECH_LOG="$TECH_RT/instalacion.log"
  exec > >(tee -a "$TECH_LOG") 2>&1
  printf '\n================================================================\n'
  printf ' TECH · Preparación tecnológica %s · instalación (%s)\n' "$TECH_VERSION_PREPARACION" "$TECH_MODO"
  printf ' %s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
  printf '================================================================\n'
  printf ' Entorno (programas):      %s\n' "$TECH_RT"
  printf ' Carpeta de trabajo:       %s\n' "$TECH_TALLER"
  paso "Comprobaciones previas"
  tech_plataforma
  tech_requisitos
  tech_python
  tech_java
  tech_venv
  tech_kernel
  tech_lanzadores
  tech_verificar
  {
    echo "preparacion=$TECH_VERSION_PREPARACION"; echo "modo=$TECH_MODO"; echo "sistema=$TECH_SO_DESC"
    echo "python_base=$TECH_PY_BASE"; echo "java_home=$TECH_JH"; echo "kernel=$TECH_KERNEL_NOMBRE"
    echo "carpeta_trabajo=$TECH_TALLER"; echo "instalado=$(date '+%Y-%m-%d %H:%M:%S')"; echo "veredicto=$TECH_VEREDICTO"
    echo "dependencias=$TECH_LOCK"
  } > "$TECH_RT/TECH_ENTORNO_INFO.txt"
  # las descargas ya instaladas y verificadas no hacen falta: se borran para ahorrar espacio (unos 200–300 MB)
  case "$TECH_VEREDICTO" in PREPARADO|CASI) rm -rf "$TECH_RT/descargas" ;; esac
  printf '\n================================================================\n'
  case "$TECH_VEREDICTO" in
    PREPARADO|CASI)
      printf ' INSTALACIÓN COMPLETADA. Todas las comprobaciones automáticas: PASS.\n'
      printf ' Falta un último paso tuyo: abrir Jupyter, ejecutar el cuaderno\n'
      printf ' 00_Comprobar_entorno_TECH.ipynb y mirar Spark UI (guía, paso final).\n' ;;
    *)
      printf ' LA INSTALACIÓN HA TERMINADO CON ERRORES (FAIL arriba).\n'
      printf ' Consulta «05_Problemas_frecuentes.pdf» y vuelve a ejecutar el instalador.\n' ;;
  esac
  printf '================================================================\n'
  if [ "$TECH_MODO" = macos ]; then
    printf ' Para abrir Jupyter: doble clic en «Abrir_Jupyter_TECH.command»\n en la carpeta TECH_taller que se abre ahora en el Finder.\n'
    [ -z "${TECH_SIN_FINDER:-}" ] && open "$TECH_TALLER" 2>/dev/null || true
  elif [ "$TECH_MODO" = linux ]; then
    printf ' Para abrir Jupyter:  bash %s/abrir_jupyter_tech.sh\n' "$TECH_TALLER"
  else
    printf ' Abre TECH_taller/00_Comprobar_entorno_TECH.ipynb y elige el kernel\n «%s».\n' "$TECH_KERNEL_TITULO"
  fi
  printf ' Registro de esta instalación: %s\n\n' "$TECH_LOG"
  case "$TECH_VEREDICTO" in PREPARADO|CASI) return 0 ;; *) return 1 ;; esac
}
