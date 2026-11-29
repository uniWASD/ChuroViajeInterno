# Prueba del LLM con mensajes reales (T-101, #77)

Mide qué tan bien interpreta el servicio de WhatsApp/LLM los mensajes de los grupos de Tarija, con el mismo prompt, el mismo cliente de Gemini y el mismo validador que usa el servicio (`04_imp/servicio_whatsapp/src`).

## La muestra

`muestra/muestra_anotada.csv` tiene **125 mensajes** tomados al azar (semilla 77) de los chats que ya estaban en `05_pro/PruebaClasificacion/Chats` (`Chat1.txt` y `Chat2.txt`; los dos ZIP que había eran copias de los mismos chats). No se guardó ningún texto nuevo de los grupos monitoreados (RN-06.12).

- Sin remitentes: no tiene el número ni el nombre de quien escribió. Los números de teléfono dentro del texto quedaron como `[número]`.
- Se dejaron afuera los mensajes multimedia, los eliminados, los reenviados y los enlaces sueltos.
- Para que haya de todo, se sacaron 70 mensajes que nombran un surtidor sin preguntar, 15 que nombran un surtidor y preguntan, 20 que hablan de combustible sin nombrar un surtidor y 20 sin nada de eso.

Se abre en Excel (punto y coma, UTF-8). Columnas:

| Columna | Qué es |
| --- | --- |
| `avisos_esperados` | Lo que debería salir del mensaje, como `Surtidor\|Combustible\|ESTADO`, separados por `;`. Vacío si el mensaje se descarta |
| `motivo_descarte` | Si se descarta: `PREGUNTA`, `AMBIGUO`, `SIN_SURTIDOR` o `NO_RELEVANTE` (los del prompt) |
| `duda` | Lo que conviene que el equipo revise primero |
| `revisado_por` | Quién del equipo revisó la fila |

La anotación es un **borrador que tiene que revisar el equipo** (Franz) antes de medir. Hay 33 mensajes con avisos (43 avisos en total) y 92 que se descartan. Se anotó lo que una persona entiende del mensaje solo, sin mirar los mensajes de alrededor (regla 2 del prompt). Decisiones del borrador que conviene confirmar:

- **Etanol** no está en el catálogo, así que va como `Desconocido`. Si el equipo decide que es Gasolina o Gasolina Premium, se cambia en el prompt (regla 9) y en la muestra.
- Un surtidor solo («Vegas», «Tacuarandi»), que casi siempre responde a una pregunta anterior, se descarta como `AMBIGUO`.
- «me dijo», «decían» y «creo» se descartan como `AMBIGUO` (regla 5), aunque el que escribe parezca saberlo.

## El mínimo (fijado el 28/11/2026, antes de medir)

CP-127 pasa si, con la cadena completa (LLM y validador), se cumplen las dos cosas:

- **Precisión de los avisos ≥ 85 %:** de los avisos que el servicio manda al backend, cuántos tienen bien el surtidor, el combustible y el estado.
- **Descartes ≥ 90 %:** de los mensajes inútiles (preguntas, charla, ambiguos), cuántos no producen ningún aviso.

El reporte informa además la **cobertura**: de los 43 avisos anotados, cuántos llegaron al backend. No decide el caso de prueba, por lo que se explica abajo.

## Lo que ya se sabe sin Gemini: el validador es muy conservador

El script se probó con un Gemini falso que contesta exactamente lo anotado, como si el LLM no se equivocara nunca. Con eso:

| | Precisión | Descartes | Cobertura |
| --- | --- | --- | --- |
| Solo el LLM (perfecto) | 100 % | 100 % | 43 de 43 |
| Cadena completa (con el validador de `evidence.js`) | 100 % | 100 % | **19 de 43 (44 %)** |

El validador (RN-06.9) nunca deja pasar un aviso falso, pero descarta más de la mitad de los avisos que una persona sí entendería. Los casos que pierde:

| Lo que no reconoce | Ejemplos | Mensajes |
| --- | --- | --- |
| Verbos de quien cargó o vio descargar | «cargué especial sin fila», «acabo de cargar ahí» | M036, M038, M082 |
| «N hay» por «no hay» | «N hay en el Portillo» | M019 |
| Etanol y «especial+», que no son palabras del catálogo | «Etanol en sointa», «hay la especial+» | M018, M033, M065, M103 |
| Varios surtidores en la misma frase | «En el portillo san Jorge tacuarandi igual hay sin fila» | M051, M062, M072 |
| Solo dice que hay fila, o «había» | «En el portillo pero está larga la fila», «hace rato había» | M027, M064, M081 |
| «terminal» sin «la» o «ex» | «Surtidor terminal hay gasolina etanol» | M065 |

Una prueba rápida, sin guardar el cambio, mostró que solo con los dos primeros ajustes (los verbos y «n hay») la cobertura sube del 44 % al 56 %, y los 92 mensajes inútiles siguen descartados. **No se cambió el validador:** son decisiones sobre RN-06.9 y conviene tomarlas con los resultados de Gemini delante. Además, la misma muestra que se usa para medir no debería ser la única con la que se ajusta. Las propuestas están en el LEEME del sprint.

## Cómo medir

1. **Revisar la muestra:** Franz corrige `muestra/muestra_anotada.csv` en Excel, llena `revisado_por` y la sube a la rama.
2. **Medir en el servidor**, donde está la clave de Gemini, con la rama desplegada:

   ```bash
   sudo bash /home/deploy/ChuroViajeInterno/06_proyect/servidor/scripts/medir-llm.sh
   ```

   Usa el catálogo del backend (`GET /monitoreo/surtidores`) y manda la muestra en lotes de 20 mensajes (7 llamadas a Gemini). Deja un Markdown y un JSON en `/home/deploy/medicion-llm`, sin textos de mensajes ni números, que se copian a `resultados/`. El reporte trae la precisión, los descartes y la cobertura, para la cadena completa y para el LLM solo, más el tiempo y los tokens de cada lote y la lista de mensajes con diferencias.
3. **Ajustar el prompt o los alias** según los errores, y medir otra vez. El prompt está en `04_imp/servicio_whatsapp/src/llm-prompt.js`. Los alias están en el catálogo del backend (una migración nueva, como V2).
4. **Tiempo de punta a punta (RNF-04):** se escribe en el grupo de prueba un aviso como «Las Vegas hay gasolina, fila corta», se anota la hora y, a los 6 minutos, se corre `sudo bash .../verificar-whatsapp.sh 10`. Muestra la hora del mensaje y la hora en que el backend lo guardó, que tienen que estar a menos de 6 minutos. Después se abre la pestaña Surtidores en el teléfono y se saca la captura.

## Archivos

| Archivo | Qué es |
| --- | --- |
| `muestra/muestra_anotada.csv` | La muestra con el borrador de anotación |
| `medir_precision.mjs` | La medición: arma los lotes, llama a Gemini, pasa cada mensaje por el validador y compara |
| `medir_precision.test.mjs` | Pruebas del script sin Gemini: `node --test 05_pro/PruebaAnalisisLLM/medir_precision.test.mjs` |
| `resultados/` | Los reportes de cada medición |
