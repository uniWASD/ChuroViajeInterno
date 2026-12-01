# Pruebas de carga ensayo-local

- Fecha: 2026-11-28T03:17:09-04:00
- Backend: http://127.0.0.1:8090
- Backend al terminar: responde
- Datos simulados borrados: 0 votos, 51 eventos y 351 usuarios fantasma

| Escenario | Usuarios | Navegando | Eventos/min | Min | Peticiones | Errores | Rutas p95 | Rutas < 3 s | Surtidores p95 | Eventos vistos p95 | Eventos ≤ 10 s | Saturado |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| normal | 50 | 10 | 6 | 1 | 821 | 0 | 64.0 ms | 100.0 % | 929.7 ms | 1.4 s | 100.0 % | no |
| doble | 100 | 20 | 12 | 1 | 1701 | 0 | 133.9 ms | 100.0 % | 250.8 ms | 5.0 s | 100.0 % | no |
| creciente | 50 | 10 | 6 | 1 | 921 | 0 | 28.6 ms | 100.0 % | 83.8 ms | 4.5 s | 100.0 % | no |
| creciente | 100 | 20 | 12 | 1 | 1837 | 0 | 65.6 ms | 100.0 % | 79.6 ms | 5.0 s | 100.0 % | no |
| creciente | 150 | 30 | 18 | 1 | 2683 | 0 | 83.3 ms | 100.0 % | 90.7 ms | 4.9 s | 100.0 % | no |
| creciente | 200 | 40 | 24 | 1 | 3475 | 0 | 130.6 ms | 100.0 % | 234.6 ms | 5.0 s | 100.0 % | no |

## Casos de prueba

- **CP-151**: pasa. 100.0 % de 16 rutas en menos de 3 s (p95 64.0 ms).
- **CP-152**: pasa. no se saturó hasta 200 usuarios, el máximo de P-18; al terminar el backend responde. La saturación queda en el registro del backend (líneas [prueba-carga]).

Los tiempos son los que ve el simulador en el servidor, sin la red del teléfono. «Eventos vistos» es la demora entre el reporte de un usuario fantasma y la consulta de otro que lo trae; incluye la espera de hasta 5 s entre consultas, como en la app (RNF-01: 5 a 10 s).
