"""Lo que mide el simulador: cuántas peticiones envió por operación, cuántas fallaron y cuánto tardaron. Se comparte
entre los hilos de los usuarios fantasma."""

import threading
from collections import Counter, defaultdict

#: RNF-02 y RNF-03: la ruta y la lista de surtidores deben responder en menos de 3 segundos.
LIMITE_RESPUESTA_MS = 3000


def percentil(valores: list[float], p: float) -> float:
    if not valores:
        return 0.0
    ordenados = sorted(valores)
    k = min(len(ordenados) - 1, max(0, round(p / 100 * (len(ordenados) - 1))))
    return ordenados[k]


class VisibilidadEventos:
    """RNF-01: cuánto tarda un evento reportado por un usuario fantasma en aparecer en la consulta de los demás. Cada
    usuario consulta GET /eventos cada 5 s, como la app, así que la demora incluye la espera hasta su consulta."""

    def __init__(self):
        self._candado = threading.Lock()
        self._reportados: dict[int, tuple[float, int]] = {}
        self._vistos: set[tuple[int, int]] = set()
        self.demoras_s: list[float] = []

    def reportado(self, evento: int, autor: int, momento_s: float) -> None:
        with self._candado:
            self._reportados.setdefault(evento, (momento_s, autor))

    def visto(self, evento: int, observador: int, momento_s: float) -> None:
        with self._candado:
            r = self._reportados.get(evento)
            if r is None or r[1] == observador or (evento, observador) in self._vistos:
                return
            self._vistos.add((evento, observador))
            self.demoras_s.append(max(0.0, momento_s - r[0]))

    def resumen(self) -> dict:
        with self._candado:
            vistos = {e for e, _ in self._vistos}
            d = self.demoras_s
            return {
                "eventos_reportados": len(self._reportados),
                "eventos_sin_ver": len(set(self._reportados) - vistos),
                "vistas": len(d),
                "promedio_s": round(sum(d) / len(d), 1) if d else 0,
                "p95_s": round(percentil(d, 95), 1),
                "maximo_s": round(max(d), 1) if d else 0,
                "hasta_10s_pct": round(100 * sum(1 for x in d if x <= 10) / len(d), 1) if d else 0,
            }


class Metricas:
    def __init__(self):
        self._candado = threading.Lock()
        self.peticiones: Counter = Counter()
        self.estados: dict[str, Counter] = defaultdict(Counter)
        self.tiempos: dict[str, list[float]] = defaultdict(list)
        self.notas: Counter = Counter()
        self.eventos = VisibilidadEventos()

    def anotar(self, operacion: str, estado: int, ms: float) -> None:
        with self._candado:
            self.peticiones[operacion] += 1
            self.estados[operacion][estado] += 1
            self.tiempos[operacion].append(ms)

    def contar(self, nota: str, cuanto: int = 1) -> None:
        """Algo que no es una petición: eventos aceptados, congestiones forzadas, alternativas…"""
        with self._candado:
            self.notas[nota] += cuanto

    def errores(self) -> int:
        """Sin respuesta o con un 5xx: lo que cuenta como fallo del backend."""
        with self._candado:
            return sum(n for c in self.estados.values() for estado, n in c.items() if estado == 0 or estado >= 500)

    def rechazos(self) -> int:
        """4xx: el backend aplicó una regla (duplicado, límite de reportes…), no es un fallo."""
        with self._candado:
            return sum(n for c in self.estados.values() for estado, n in c.items() if 400 <= estado < 500)

    def resumen(self) -> dict:
        with self._candado:
            operaciones = {}
            for op in sorted(self.peticiones):
                t = self.tiempos[op]
                operaciones[op] = {
                    "peticiones": self.peticiones[op],
                    "estados": {str(k): v for k, v in sorted(self.estados[op].items())},
                    "promedio_ms": round(sum(t) / len(t), 1) if t else 0,
                    "p95_ms": round(percentil(t, 95), 1),
                    "maximo_ms": round(max(t), 1) if t else 0,
                    "bajo_3s_pct": round(100 * sum(1 for x in t if x < LIMITE_RESPUESTA_MS) / len(t), 1) if t else 0,
                }
            todos = [x for t in self.tiempos.values() for x in t]
            total = sum(self.peticiones.values())
        return {
            "peticiones": total,
            "errores": self.errores(),
            "rechazos": self.rechazos(),
            "promedio_ms": round(sum(todos) / len(todos), 1) if todos else 0,
            "p95_ms": round(percentil(todos, 95), 1),
            "maximo_ms": round(max(todos), 1) if todos else 0,
            "operaciones": operaciones,
            "notas": dict(self.notas),
            "visibilidad_eventos": self.eventos.resumen(),
        }


def texto_resumen(r: dict, prueba: str, interrumpida: bool) -> str:
    filas = [f"Resumen de la prueba {prueba}{' (interrumpida)' if interrumpida else ''}:",
             f"  peticiones enviadas  {r['peticiones']}",
             f"  errores              {r['errores']} (sin respuesta o 5xx)",
             f"  rechazos             {r['rechazos']} (4xx: reglas del backend, no son fallos)",
             f"  tiempo de respuesta  promedio {r['promedio_ms']} ms · p95 {r['p95_ms']} ms · máximo {r['maximo_ms']} ms",
             "  por operación:"]
    for op, d in r["operaciones"].items():
        estados = ", ".join(f"{k}: {v}" for k, v in d["estados"].items())
        filas.append(f"    {op:<20} {d['peticiones']:>6}  p95 {d['p95_ms']:>7} ms  ({estados})")
    v = r.get("visibilidad_eventos")
    if v and v["vistas"]:
        filas.append(f"  eventos vistos por otros  p95 {v['p95_s']} s · máximo {v['maximo_s']} s · "
                     f"{v['hasta_10s_pct']} % en 10 s o menos (RNF-01) · sin ver {v['eventos_sin_ver']}")
    for nota, n in sorted(r["notas"].items()):
        filas.append(f"  {nota:<20} {n}")
    return "\n".join(filas)
