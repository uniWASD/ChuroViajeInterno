#!/usr/bin/env python3
"""Banco de rendimiento del núcleo C++ (T-109, #90, CP-153).

Arranca el ejecutable motor_nucleo con la red vial, como lo hace el wrapper de Java, y le pide por pipe
rutas entre esquinas al azar. Mide cuánto tarda cada respuesta (el tiempo de ida y vuelta por el pipe, que
incluye leer y escribir el JSON) y, en Linux, la memoria del proceso cada 100 rutas.

Uso:
  python3 scripts/banco_rendimiento.py --nucleo build/motor_nucleo --red /ruta/red_vial_tarija.json
  python3 scripts/banco_rendimiento.py --nucleo build/motor_nucleo --red ... --eventos 60 --reporte salida.json

Con --eventos, antes de medir se cargan esos eventos al azar sobre la red (accidentes, controles,
bloqueos y congestiones), para medir con tráfico. Sale con código 1 si alguna ruta tardó 1 segundo o más
(o lo que diga --limite-s), o si el núcleo respondió con un error.
"""
import argparse
import datetime
import json
import os
import random
import statistics
import subprocess
import sys
import time

TIPOS = ["ACCIDENTE", "CONTROL_POLICIAL", "BLOQUEO", "OTRO", "CONGESTION"]


def memoria_kib(pid):
    """VmRSS del proceso en KiB, o None fuera de Linux."""
    try:
        with open(f"/proc/{pid}/status", encoding="ascii") as f:
            for linea in f:
                if linea.startswith("VmRSS:"):
                    return int(linea.split()[1])
    except OSError:
        return None
    return None


class Nucleo:
    def __init__(self, ejecutable, red):
        # Pipes binarios: así Windows no cambia los finales de línea ni la codificación.
        self.proc = subprocess.Popen([ejecutable, "--red", red], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL)
        self.siguiente = 1

    def pedir(self, mensaje):
        mensaje = dict(mensaje, id=self.siguiente)
        self.siguiente += 1
        self.proc.stdin.write((json.dumps(mensaje) + "\n").encode("utf-8"))
        self.proc.stdin.flush()
        linea = self.proc.stdout.readline()
        if not linea:
            raise RuntimeError("el núcleo cerró la salida")
        return json.loads(linea)

    def cerrar(self):
        self.proc.stdin.close()
        return self.proc.wait(timeout=30)


def percentil(ordenados, p):
    return ordenados[min(len(ordenados) - 1, int(len(ordenados) * p))]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--nucleo", required=True, help="ruta del ejecutable motor_nucleo")
    ap.add_argument("--red", required=True, help="red_vial_tarija.json (no está en el repositorio, D-33)")
    ap.add_argument("--consultas", type=int, default=1000)
    ap.add_argument("--eventos", type=int, default=0, help="eventos al azar que se cargan antes de medir")
    ap.add_argument("--semilla", type=int, default=153)
    ap.add_argument("--limite-s", type=float, default=1.0, help="tiempo máximo de una ruta (CP-153: 1 s)")
    ap.add_argument("--reporte", help="archivo JSON donde queda el resumen")
    args = ap.parse_args()

    with open(args.red, encoding="utf-8") as f:
        red = json.load(f)
    nodos = [(n["lat"], n["lon"]) for n in red["nodos"]]
    azar = random.Random(args.semilla)

    inicio_carga = time.perf_counter()
    nucleo = Nucleo(args.nucleo, args.red)
    estado = nucleo.pedir({"operacion": "consultar_estado"})
    carga_s = time.perf_counter() - inicio_carga
    if not estado.get("red_cargada"):
        print(f"el núcleo no cargó la red: {estado}", file=sys.stderr)
        return 1
    mem_inicial = memoria_kib(nucleo.proc.pid)

    vence = (datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=-4)))
             + datetime.timedelta(hours=2)).isoformat(timespec="seconds")
    for i in range(args.eventos):
        tipo = TIPOS[i % len(TIPOS)]
        aviso = {"operacion": "actualizar_trafico", "evento": str(900000 + i), "accion": "nace", "tipo": tipo,
                 "ubicacion": list(azar.choice(nodos)), "vence": vence}
        if tipo == "CONGESTION":
            aviso["nivel"] = "MUY_CONGESTIONADO"
        r = nucleo.pedir(aviso)
        if not r.get("ok"):
            print(f"el núcleo rechazó un evento: {r}", file=sys.stderr)
            return 1

    tiempos = []
    estados = {}
    errores = []
    memoria = []
    for c in range(args.consultas):
        origen, destino = azar.choice(nodos), azar.choice(nodos)
        t0 = time.perf_counter()
        r = nucleo.pedir({"operacion": "calcular_ruta", "origen": list(origen), "destino": list(destino),
                          "paradas": []})
        tiempos.append(time.perf_counter() - t0)
        if not r.get("ok"):
            errores.append(r.get("error"))
        estados[r.get("estado", "ERROR")] = estados.get(r.get("estado", "ERROR"), 0) + 1
        if (c + 1) % 100 == 0:
            memoria.append(memoria_kib(nucleo.proc.pid))
    mem_final = memoria_kib(nucleo.proc.pid)
    codigo_salida = nucleo.cerrar()

    ordenados = sorted(tiempos)
    resumen = {
        "fecha": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
        "maquina": os.uname().nodename if hasattr(os, "uname") else os.environ.get("COMPUTERNAME", ""),
        "red": {"fecha_extracto": estado.get("fecha_extracto"), "nodos": estado.get("nodos"),
                "tramos": estado.get("tramos"), "carga_s": round(carga_s, 2)},
        "eventos_cargados": args.eventos,
        "consultas": args.consultas,
        "estados": estados,
        "errores": len(errores),
        "tiempo_ms": {"promedio": round(statistics.mean(tiempos) * 1000, 2),
                      "mediana": round(percentil(ordenados, 0.50) * 1000, 2),
                      "p95": round(percentil(ordenados, 0.95) * 1000, 2),
                      "p99": round(percentil(ordenados, 0.99) * 1000, 2),
                      "maximo": round(ordenados[-1] * 1000, 2)},
        "limite_ms": args.limite_s * 1000,
        "memoria_kib": {"despues_de_cargar": mem_inicial, "cada_100_rutas": memoria, "al_final": mem_final},
        "codigo_salida_nucleo": codigo_salida,
    }
    resumen["cumple_cp153"] = (ordenados[-1] < args.limite_s and not errores and codigo_salida == 0)
    texto = json.dumps(resumen, ensure_ascii=False, indent=2)
    print(texto)
    if args.reporte:
        with open(args.reporte, "w", encoding="utf-8") as f:
            f.write(texto + "\n")
    return 0 if resumen["cumple_cp153"] else 1


if __name__ == "__main__":
    sys.exit(main())
