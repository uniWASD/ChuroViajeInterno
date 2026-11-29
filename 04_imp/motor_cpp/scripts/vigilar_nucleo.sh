#!/usr/bin/env bash
# T-109 (#90): vigila el núcleo C++ de un backend mientras corren las pruebas de carga del simulador.
#
# Cada 30 segundos anota el PID y la memoria (VmRSS) del motor_nucleo hijo del backend. Si el PID cambia,
# el núcleo se reinició. Al terminar muestra el resumen: reinicios, memoria mínima y máxima, y la diferencia
# entre los primeros y los últimos 10 minutos, para ver si la memoria quedó estable.
#
# Uso (en el servidor, con el backend de pruebas encendido):
#   bash vigilar_nucleo.sh [unidad] [minutos] [archivo.csv]
#   bash vigilar_nucleo.sh churoviaje-backend-pruebas 60 ~/nucleo-memoria.csv
#
# No necesita sudo: solo lee /proc. No imprime nada de la configuración ni de los secretos del backend.
set -euo pipefail

UNIDAD="${1:-churoviaje-backend-pruebas}"
MINUTOS="${2:-60}"
SALIDA="${3:-nucleo-memoria-$(date +%Y%m%d-%H%M).csv}"
INTERVALO="${INTERVALO_S:-30}"

pid_nucleo() {
  local principal
  principal="$(systemctl show -p MainPID --value "$UNIDAD" 2>/dev/null || echo 0)"
  [[ "$principal" =~ ^[0-9]+$ && "$principal" != 0 ]] || return 0
  pgrep -P "$principal" -x motor_nucleo | head -n 1 || true
}

echo "momento,pid,rss_kib" > "$SALIDA"
fin=$(( $(date +%s) + MINUTOS * 60 ))
echo "Vigilando el núcleo de $UNIDAD durante $MINUTOS minutos, cada $INTERVALO s; se anota en $SALIDA"
while (( $(date +%s) < fin )); do
  pid="$(pid_nucleo)"
  rss=""
  if [[ -n "$pid" ]]; then
    rss="$(awk '/^VmRSS:/ {print $2}' "/proc/$pid/status" 2>/dev/null || true)"
  fi
  echo "$(date --iso-8601=seconds),${pid:-sin_nucleo},${rss:-}" >> "$SALIDA"
  sleep "$INTERVALO"
done

python3 - "$SALIDA" "$INTERVALO" <<'EOF'
import csv, sys
filas = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
intervalo = int(sys.argv[2])
con_nucleo = [f for f in filas if f["rss_kib"]]
pids = []
for f in filas:
    if f["pid"] != "sin_nucleo" and (not pids or pids[-1] != f["pid"]):
        pids.append(f["pid"])
sin = sum(1 for f in filas if f["pid"] == "sin_nucleo")
print(f"Lecturas: {len(filas)} (cada {intervalo} s); sin núcleo: {sin}")
print(f"Reinicios del núcleo: {max(0, len(pids) - 1)}")
if con_nucleo:
    rss = [int(f["rss_kib"]) for f in con_nucleo]
    n = max(1, 600 // intervalo)
    primeros = sum(rss[:n]) / len(rss[:n])
    ultimos = sum(rss[-n:]) / len(rss[-n:])
    print(f"Memoria: mínima {min(rss) / 1024:.1f} MiB, máxima {max(rss) / 1024:.1f} MiB")
    print(f"Promedio de los primeros 10 min: {primeros / 1024:.1f} MiB; de los últimos 10 min: {ultimos / 1024:.1f} MiB"
          f" ({(ultimos - primeros) / primeros * 100:+.1f} %)")
EOF
