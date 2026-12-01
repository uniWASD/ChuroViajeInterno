"""Pruebas de carga del sprint 7 (T-108, #89): los tres escenarios, el reporte y el borrado final.

    python -m simulador.escenarios --escenario normal
    python -m simulador.escenarios --escenario doble
    python -m simulador.escenarios --escenario creciente
    python -m simulador.escenarios --escenario todos --carpeta resultados

- normal: la carga normal de P-18 (50 usuarios, 10 navegando, 6 eventos por minuto, 15 minutos).
- doble: el doble (100, 20, 12, 15 minutos).
- creciente: escalones de 3 minutos con 50, 100, 150 y 200 usuarios (el máximo de P-18), hasta que el backend se
  sature. Un escalón está saturado si responde algún 503, si más del 1 % de las peticiones falla (sin respuesta o
  5xx) o si el p95 de las rutas pasa de 3 segundos. La saturación se hace fuera de los horarios de demostración,
  porque el ambiente de pruebas comparte la máquina con producción.

Usa la misma credencial y el mismo backend que el simulador (SIMULACION_CREDENCIAL, --backend, --ambiente-remoto).
Al terminar comprueba que el backend sigue respondiendo, borra los datos simulados (RN-07.8) y deja en --carpeta un
JSON y un Markdown con los resultados y los casos de prueba CP-151 y CP-152.
"""

import argparse
import json
import os
import sys
from dataclasses import replace
from datetime import datetime
from pathlib import Path

from simulador.cliente import Cliente
from simulador.cli import PATRON_PRUEBA, VARIABLE_CREDENCIAL
from simulador.fantasma import UsuarioFantasma
from simulador.metricas import LIMITE_RESPUESTA_MS, Metricas
from simulador.parametros import BACKEND_POR_DEFECTO, ParametrosInvalidos, validar
from simulador.simulacion import Reloj, Simulacion, borrar_datos_simulados

ESCENARIOS = {
    "normal": [{"usuarios": 50, "navegando": 10, "eventos_por_minuto": 6, "duracion_minutos": 15}],
    "doble": [{"usuarios": 100, "navegando": 20, "eventos_por_minuto": 12, "duracion_minutos": 15}],
    "creciente": [{"usuarios": u, "navegando": u // 5, "eventos_por_minuto": u * 12 // 100, "duracion_minutos": 3}
                  for u in (50, 100, 150, 200)],
}
#: Un escalón con más errores que esto (sin respuesta o 5xx), en proporción, cuenta como saturado.
ERRORES_SATURACION = 0.01


def saturado(r: dict) -> list[str]:
    """Por qué un escalón está saturado; vacío si no lo está."""
    motivos = []
    con_503 = sum(op["estados"].get("503", 0) for op in r["operaciones"].values())
    if con_503:
        motivos.append(f"{con_503} respuestas 503")
    if r["peticiones"] and r["errores"] / r["peticiones"] > ERRORES_SATURACION:
        motivos.append(f"{r['errores']} errores de {r['peticiones']} peticiones")
    rutas = r["operaciones"].get("rutas")
    if rutas and rutas["p95_ms"] >= LIMITE_RESPUESTA_MS:
        motivos.append(f"p95 de las rutas en {rutas['p95_ms']} ms")
    return motivos


def backend_responde(backend: str, credencial: str, prueba: str) -> bool:
    """Después de la carga, una sesión de prueba y GET /catalogos deben responder 200: el backend no se cayó."""
    f = UsuarioFantasma(1, Cliente(backend, Metricas()), credencial, prueba, [], False, Reloj(), None)
    return f.iniciar_sesion() and f.pedir("catalogos", "GET", "/catalogos").ok


def correr_escenario(nombre: str, base: dict, credencial: str, prueba: str, escribir, minutos: float | None,
                     reloj_factor: float) -> dict:
    escalones = []
    for i, valores in enumerate(ESCENARIOS[nombre], start=1):
        datos = dict(base, **valores)
        if minutos is not None:
            datos["duracion_minutos"] = max(1, round(minutos))
        par = validar(datos)
        if minutos is not None and minutos < 1:
            par = replace(par, duracion_minutos=minutos)
        escribir(f"[{nombre}] escalón {i}: {par.usuarios} usuarios, {par.navegando} navegando, "
                 f"{par.eventos_por_minuto} eventos por minuto, {par.duracion_minutos} min")
        # Cada escenario con su propio identificador: sus usuarios fantasma son otros conductores y no arrastran el
        # límite de reportes ni los duplicados del escenario anterior (RN-01.8, RN-01.9).
        sim = Simulacion(par, credencial, f"{prueba}-{nombre}", reloj=Reloj(reloj_factor), escribir=escribir)
        res = sim.ejecutar()
        motivos = saturado(res.resumen)
        escalones.append({"usuarios": par.usuarios, "navegando": par.navegando,
                          "eventos_por_minuto": par.eventos_por_minuto, "duracion_minutos": par.duracion_minutos,
                          "usuarios_con_sesion": res.usuarios_con_sesion, "interrumpido": res.interrumpida,
                          "saturado": motivos, "resumen": res.resumen})
        if res.interrumpida or res.usuarios_con_sesion == 0:
            break
        if nombre == "creciente" and motivos:
            escribir(f"[{nombre}] saturado con {par.usuarios} usuarios: {', '.join(motivos)}")
            break
    return {"escenario": nombre, "escalones": escalones}


def evaluar(resultados: list[dict], responde: bool) -> dict:
    """CP-151 y CP-152, con lo que se midió."""
    casos = {}
    normal = next((r for r in resultados if r["escenario"] == "normal"), None)
    if normal and normal["escalones"]:
        rutas = normal["escalones"][0]["resumen"]["operaciones"].get("rutas", {})
        pct = rutas.get("bajo_3s_pct", 0)
        casos["CP-151"] = {"cumple": pct >= 95,
                           "detalle": f"{pct} % de {rutas.get('peticiones', 0)} rutas en menos de 3 s "
                                      f"(p95 {rutas.get('p95_ms', 0)} ms)"}
    creciente = next((r for r in resultados if r["escenario"] == "creciente"), None)
    if creciente and creciente["escalones"]:
        ultimo = creciente["escalones"][-1]
        if ultimo["saturado"]:
            sat = f"se saturó con {ultimo['usuarios']} usuarios ({', '.join(ultimo['saturado'])})"
        else:
            sat = f"no se saturó hasta {ultimo['usuarios']} usuarios" + (", el máximo de P-18"
                                                                       if ultimo["usuarios"] == 200 else "")
        casos["CP-152"] = {"cumple": responde,
                           "detalle": f"{sat}; al terminar el backend {'responde' if responde else 'NO responde'}. "
                                      "La saturación queda en el registro del backend (líneas [prueba-carga])"}
    return casos


def markdown(datos: dict) -> str:
    filas = [f"# Pruebas de carga {datos['prueba']}", "",
             f"- Fecha: {datos['fecha']}", f"- Backend: {datos['backend']}",
             f"- Backend al terminar: {'responde' if datos['backend_responde'] else 'no responde'}",
             f"- Datos simulados borrados: {datos['borrado']}", "",
             "| Escenario | Usuarios | Navegando | Eventos/min | Min | Peticiones | Errores | Rutas p95 | "
             "Rutas < 3 s | Surtidores p95 | Eventos vistos p95 | Eventos ≤ 10 s | Saturado |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in datos["escenarios"]:
        for e in r["escalones"]:
            s = e["resumen"]
            ops = s["operaciones"]
            rutas, surt = ops.get("rutas", {}), ops.get("surtidores", {})
            v = s.get("visibilidad_eventos") or {}
            visto = (f"{v['p95_s']} s | {v['hasta_10s_pct']} %" if v.get("vistas") else "- | -")
            filas.append(f"| {r['escenario']} | {e['usuarios']} | {e['navegando']} | {e['eventos_por_minuto']} | "
                         f"{e['duracion_minutos']} | {s['peticiones']} | {s['errores']} | "
                         f"{rutas.get('p95_ms', '-')} ms | {rutas.get('bajo_3s_pct', '-')} % | "
                         f"{surt.get('p95_ms', '-')} ms | {visto} | "
                         f"{'; '.join(e['saturado']) or 'no'} |")
    filas += ["", "## Casos de prueba", ""]
    for cp, c in datos["casos"].items():
        filas.append(f"- **{cp}**: {'pasa' if c['cumple'] else 'NO pasa'}. {c['detalle']}.")
    filas += ["", "Los tiempos son los que ve el simulador en el servidor, sin la red del teléfono. «Eventos vistos» "
              "es la demora entre el reporte de un usuario fantasma y la consulta de otro que lo trae; incluye la "
              "espera de hasta 5 s entre consultas, como en la app (RNF-01: 5 a 10 s).", ""]
    return "\n".join(filas)


def main(argv: list[str] | None = None, salida=sys.stdout, errores=sys.stderr) -> int:
    p = argparse.ArgumentParser(prog="python -m simulador.escenarios", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--escenario", choices=["normal", "doble", "creciente", "todos"], required=True)
    p.add_argument("--backend", default=BACKEND_POR_DEFECTO)
    p.add_argument("--ambiente-remoto", dest="ambiente_remoto", action="store_true")
    p.add_argument("--rutas", help="archivo JSON con la lista «viajes»")
    p.add_argument("--semilla", type=int, default=89)
    p.add_argument("--prueba", default=datetime.now().strftime("carga-%Y%m%d-%H%M"),
                   help="identificador base; cada escenario usa <prueba>-<escenario> (máximo 54 caracteres)")
    p.add_argument("--carpeta", default="resultados", help="dónde dejar el JSON y el Markdown")
    p.add_argument("--minutos", type=float, help="cambia la duración de cada escalón (para ensayar en local)")
    p.add_argument("--no-borrar", dest="borrar", action="store_false", help="no borrar los datos simulados al final")
    p.add_argument("--reloj", type=float, default=1.0, help=argparse.SUPPRESS)  # solo para las pruebas automáticas
    args = p.parse_args(argv)

    credencial = os.environ.get(VARIABLE_CREDENCIAL, "")
    if not credencial:
        print(f"Falta la credencial de prueba en la variable {VARIABLE_CREDENCIAL} (RN-07.5).", file=errores)
        return 2
    if not PATRON_PRUEBA.fullmatch(args.prueba) or len(args.prueba) > 54:
        print("prueba: solo letras, números, punto, guion y guion bajo, hasta 64", file=errores)
        return 2
    base = {"backend": args.backend, "semilla": args.semilla}
    if args.ambiente_remoto:
        base["ambiente_remoto"] = True
    if args.rutas:
        base["rutas"] = args.rutas
    nombres = ["normal", "doble", "creciente"] if args.escenario == "todos" else [args.escenario]

    def escribir(t):
        print(t, file=salida, flush=True)

    resultados = []
    try:
        for nombre in nombres:
            resultados.append(correr_escenario(nombre, base, credencial, args.prueba, escribir, args.minutos,
                                               args.reloj))
    except ParametrosInvalidos as e:
        print("Los parámetros no son válidos:", *e.errores, sep="\n  - ", file=errores)
        return 2
    except KeyboardInterrupt:
        escribir("Interrumpido: se guarda lo medido hasta ahora.")

    responde = backend_responde(args.backend, credencial, f"{args.prueba}-fin")
    borrado = "no se pidió"
    if args.borrar:
        ok, r = borrar_datos_simulados(args.backend, credencial)
        borrado = (f"{r.get('votos', 0)} votos, {r.get('eventos', 0)} eventos y {r.get('conductores', 0)} usuarios "
                   "fantasma") if ok else f"falló: {r}"
    datos = {"prueba": args.prueba, "fecha": datetime.now().astimezone().isoformat(timespec="seconds"),
             "backend": args.backend, "backend_responde": responde, "borrado": borrado, "escenarios": resultados,
             "casos": evaluar(resultados, responde)}
    carpeta = Path(args.carpeta)
    carpeta.mkdir(parents=True, exist_ok=True)
    nombre = f"{args.prueba}-{args.escenario}"
    (carpeta / f"{nombre}.json").write_text(json.dumps(datos, ensure_ascii=False, indent=2), encoding="utf-8")
    (carpeta / f"{nombre}.md").write_text(markdown(datos), encoding="utf-8")
    escribir(markdown(datos))
    escribir(f"Reporte en {carpeta / nombre}.md y .json")
    return 0 if responde and all(c["cumple"] for c in datos["casos"].values()) else 1


if __name__ == "__main__":
    sys.exit(main())
