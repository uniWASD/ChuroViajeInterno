# Resultados de las pruebas de carga (T-108, #89)

Aquí quedan los reportes de `python -m simulador.escenarios` (ver `04_imp/simulador/README.md`, sección «Pruebas de carga del sprint 7»). Cada corrida deja un Markdown y un JSON con el mismo nombre.

| Archivo | Dónde se corrió | Para qué sirve |
| --- | --- | --- |
| `ensayo-local-20261128.md` | En local, con el backend en el perfil `pruebas`, PostGIS en Docker, el núcleo real y la **red irregular de prueba** (8 esquinas). Cada escalón duró 1 minuto | Comprobar que los escenarios, la medición y el borrado funcionan de punta a punta. **No es la evidencia de CP-151 ni de CP-152**: la red es muy chica y la máquina no es el servidor |
| `carga-AAAAMMDD-todos.md` | En el servidor, contra el ambiente de pruebas, con la red real de Tarija | La evidencia de CP-151 y CP-152. Va aquí cuando se corra |

En el ensayo local los 6 escalones respondieron sin errores, y las rutas tuvieron un p95 de 130 ms o menos. Los eventos de un usuario fantasma aparecieron en la consulta de los demás en 5 s o menos, lo que ya incluye la espera entre consultas. Con 200 usuarios el backend no se saturó, y al terminar se borraron 51 eventos y 351 usuarios fantasma.

## Cómo leer el reporte

- **Rutas < 3 s:** qué parte de las `POST /rutas` respondió en menos de 3 segundos. CP-151 pide el 95 % o más con la carga normal.
- **Surtidores p95:** el tiempo de `GET /surtidores` (RNF-03).
- **Eventos vistos:** cuánto tardó un evento reportado por un usuario fantasma en llegar en la consulta de otro. Cada uno consulta cada 5 segundos, como la app, así que ya incluye esa espera (RNF-01: 5 a 10 s).
- **Saturado:** algún 503, más del 1 % de errores o el p95 de las rutas en 3 s o más. CP-152 pide que, con la carga creciente, el backend no se caiga y que la saturación quede en su registro (las líneas `[prueba-carga]` del backend de pruebas, RN-07.10 y RN-07.11).

## P-18

P-18 sigue como «Propuesta» en `08_decisiones_parametros.md` hasta que se corra en el servidor. Si el servidor tampoco se satura con 200 usuarios, se confirma tal como está. Si se satura antes, el máximo de usuarios baja al último escalón que no se saturó.
