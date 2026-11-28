# Rendimiento del núcleo C++ con la red real de Tarija (T-109, #90)

CP-153: 1000 rutas entre esquinas al azar en la red real, cada una en menos de 1 segundo dentro del núcleo. Además, durante las pruebas de carga del simulador (T-108, #89), el núcleo no se reinicia y su memoria se mantiene estable durante una hora.

La red real (`red_vial_tarija.json`, extracto de OpenStreetMap del 03/11/2026, 8.908 nodos y 23.193 tramos) no está en el repositorio (D-33). Por eso estas mediciones se corren donde está: en el servidor o en una laptop que tenga una copia.

## Herramientas

| Qué | Dónde | Qué mide |
| --- | --- | --- |
| `RutaRendimiento.CP153_…` | `04_imp/motor_cpp/tests/test_ruta.cpp` | 1000 rutas con `calcular_ruta`, dentro del proceso. Corre con `RED_VIAL_REAL` y si no, se salta (la CI no tiene la red) |
| `banco_rendimiento.py` | `04_imp/motor_cpp/scripts` | Lo mismo por el pipe, contra el ejecutable `motor_nucleo` que arranca el backend: tiempos (mediana, p95, p99, máximo), estados y memoria del proceso cada 100 rutas. Con `--eventos 60`, mide con tráfico cargado |
| `vigilar_nucleo.sh` | `04_imp/motor_cpp/scripts` | Cada 30 s, el PID y la memoria del núcleo del backend de pruebas, mientras corre el simulador. Al final: reinicios y la memoria de los primeros contra los últimos 10 minutos |

## Cómo se corre en el servidor

```bash
# 1) CP-153 con el ejecutable desplegado y la red que usa producción (la ruta está en RED_VIAL_PATH de backend.env)
python3 /home/deploy/ChuroViajeInterno/04_imp/motor_cpp/scripts/banco_rendimiento.py \
  --nucleo /opt/churoviaje/actual/motor_nucleo --red <ruta de red_vial_tarija.json> --eventos 60 \
  --reporte ~/banco-cp153.json

# 2) Memoria durante una hora de carga: en una terminal, el simulador (T-108)...
sudo bash /home/deploy/ChuroViajeInterno/06_proyect/servidor/scripts/simular.sh escenarios --escenario todos
# ...y en otra, al mismo tiempo:
bash /home/deploy/ChuroViajeInterno/04_imp/motor_cpp/scripts/vigilar_nucleo.sh churoviaje-backend-pruebas 60 ~/nucleo-memoria.csv
```

En una laptop con la red: `RED_VIAL_REAL=<ruta> ./build/pruebas_nucleo --gtest_filter='RutaRendimiento.*'`.

## Parámetros de tráfico

El issue pide revisar con los resultados los factores de los niveles de tráfico y los umbrales de congestión (P-02, P-23, P-24 y P-25). El criterio para revisarlos:

- Si CP-153 pasa también con `--eventos 60`, los factores no ponen en riesgo el tiempo de las rutas y se quedan como están.
- Si en la carga del simulador (`rachas_lentas` del reporte) las congestiones que crea el motor corresponden a las rachas lentas simuladas y no aparecen otras, P-02, P-24 y P-25 se confirman.
- Cualquier cambio se anota en `08_decisiones_parametros.md`.

## Resultados

| Fecha | Dónde | Rutas | Encontradas | Mediana | p95 | Máximo | Memoria | CP-153 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| | Servidor, red real | 1000 | | | | | | |
| | Servidor, red real, 60 eventos | 1000 | | | | | | |

| Fecha | Carga | Reinicios del núcleo | Memoria mínima y máxima | Primeros 10 min contra últimos 10 min |
| --- | --- | --- | --- | --- |
| | Escenarios del simulador, 1 hora | | | |
