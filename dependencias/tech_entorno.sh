# TECH · variables del entorno TECH (lo cargan los lanzadores; no se ejecuta directamente).
# Solo afectan a los programas que se abren desde los lanzadores: no cambian tu sesión ni tu configuración.
TECH_RT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TECH_TALLER="$(cat "$TECH_RT/carpeta_taller.txt" 2>/dev/null)"
TECH_MODO="$(cat "$TECH_RT/modo.txt" 2>/dev/null)"
JAVA_HOME="$(sed -n 's/^JAVA_HOME=//p' "$TECH_RT/java_home.txt" 2>/dev/null)"
export JAVA_HOME TECH_TALLER
export TECH_ENTORNO="$TECH_RT"
export PATH="$JAVA_HOME/bin:$TECH_RT/venv/bin:$PATH"
export SPARK_LOCAL_IP=127.0.0.1
export PYSPARK_PYTHON="$TECH_RT/venv/bin/python" PYSPARK_DRIVER_PYTHON="$TECH_RT/venv/bin/python"
if [ "$TECH_MODO" != codespaces ]; then
  # Jupyter propio del entorno TECH (mismas carpetas que candidate v03): no lee ni escribe tu configuración de Jupyter.
  export JUPYTER_CONFIG_DIR="$TECH_RT/jupyter_config" JUPYTER_DATA_DIR="$TECH_RT/venv/share/jupyter"
  export JUPYTER_RUNTIME_DIR="$TECH_RT/jupyter_runtime" IPYTHONDIR="$TECH_RT/ipython"
fi
