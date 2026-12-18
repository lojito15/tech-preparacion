"""TECH · utilidades de los lanzadores (las usan abrir_jupyter_tech.sh y cerrar_tech.sh; no hace falta ejecutarlo a mano).

    python tech_herramientas.py url       dirección del Jupyter TECH que ya esté abierto (si hay alguno)
    python tech_herramientas.py estado    servidores Jupyter y procesos del entorno TECH en marcha
    python tech_herramientas.py cerrar    cierra Jupyter, kernels y Spark del entorno TECH (solo los de este entorno)
"""
from __future__ import annotations

import json
import os
import sys
import time
import urllib.request
from pathlib import Path

RT = Path(__file__).resolve().parent.parent          # carpeta del entorno TECH


def servidores() -> list[dict]:
    """Servidores Jupyter del entorno TECH que responden (lee la carpeta de ejecución propia del entorno)."""
    try:
        from jupyter_server.serverapp import list_running_servers
    except Exception:  # noqa: BLE001
        return []
    vivos = []
    for s in list_running_servers(os.environ.get("JUPYTER_RUNTIME_DIR")):
        try:
            req = urllib.request.Request(s["url"].rstrip("/") + "/api/status", headers={"Authorization": f"token {s.get('token', '')}"})
            urllib.request.urlopen(req, timeout=3)
            vivos.append(s)
        except Exception:  # noqa: BLE001
            pass
    return vivos


def url_de(s: dict) -> str:
    base = s["url"].rstrip("/") + "/tree"
    return base + (f"?token={s['token']}" if s.get("token") else "")


def procesos_tech():
    """Procesos del usuario cuya orden incluye la carpeta del entorno TECH (Jupyter, kernels, Spark), salvo este y sus padres."""
    import psutil
    yo = psutil.Process()
    excluir = {yo.pid} | {p.pid for p in yo.parents()}
    marca = str(RT)
    usuario = yo.username()
    out = []
    for p in psutil.process_iter(["pid", "cmdline", "username", "name"]):
        try:
            if p.info["pid"] in excluir or p.info["username"] != usuario:
                continue
            cmd = " ".join(p.info["cmdline"] or [])
            if marca in cmd:
                out.append(p)
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue
    return out


def describir(p) -> str:
    cmd = " ".join(p.cmdline())
    if "java" in p.name().lower() and ("org.apache.spark" in cmd or "pyspark" in cmd):
        return "Spark (Java)"
    if "ipykernel" in cmd:
        return "kernel de Jupyter"
    if "jupyter" in cmd:
        return "servidor Jupyter"
    return p.name()


def cerrar() -> int:
    import psutil
    print("Cerrando el entorno TECH (Jupyter, kernels y Spark)…")
    for s in servidores():
        try:
            req = urllib.request.Request(s["url"].rstrip("/") + "/api/shutdown", method="POST",
                                         headers={"Authorization": f"token {s.get('token', '')}"})
            urllib.request.urlopen(req, timeout=10)
            print(f"  · Jupyter en el puerto {s['port']}: cierre ordenado solicitado (los kernels y Spark se cierran con él).")
        except Exception as e:  # noqa: BLE001
            print(f"  · Jupyter en el puerto {s['port']}: no responde a la petición de cierre ({e}).")
    fin = time.time() + 15
    while time.time() < fin and procesos_tech():
        time.sleep(0.5)
    restos = procesos_tech()
    for p in restos:
        try:
            print(f"  · Se termina {describir(p)} (PID {p.pid}).")
            p.terminate()
        except psutil.NoSuchProcess:
            pass
    _, vivos = psutil.wait_procs(restos, timeout=8)
    for p in vivos:
        try:
            p.kill()
        except psutil.NoSuchProcess:
            pass
    psutil.wait_procs(vivos, timeout=5)
    quedan = procesos_tech()
    if quedan:
        print("  [AVISO] Siguen abiertos:", ", ".join(f"{describir(p)} (PID {p.pid})" for p in quedan))
        print("  Reinicia el ordenador si no se cierran.")
        return 1
    print("Listo: no queda nada del entorno TECH en marcha. Puedes cerrar esta ventana.")
    return 0


def estado() -> int:
    ss = servidores()
    for s in ss:
        print(f"Jupyter TECH abierto: {url_de(s)}  (carpeta {s.get('root_dir')})")
    ps = procesos_tech()
    for p in ps:
        print(f"  proceso: {describir(p)} (PID {p.pid})")
    if not ss and not ps:
        print("No hay nada del entorno TECH en marcha.")
    return 0


if __name__ == "__main__":
    orden = sys.argv[1] if len(sys.argv) > 1 else ""
    if orden == "url":
        ss = servidores()
        if ss:
            print(url_de(ss[0]))
            sys.exit(0)
        sys.exit(1)
    elif orden == "cerrar":
        sys.exit(cerrar())
    elif orden == "estado":
        sys.exit(estado())
    sys.exit(__doc__)
