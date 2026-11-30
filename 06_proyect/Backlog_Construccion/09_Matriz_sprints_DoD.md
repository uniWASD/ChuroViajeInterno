# Matriz de desarrollo y pruebas por sprint

Qué se entrega en cada sprint de la Construcción (4 a 7), quién lo hace, qué criterios debe cumplir y qué evidencia se espera de cada caso de prueba. Sale de `MatrizSprint_DoD.xlsx`. La columna «Validación» se llena a mano en la copia impresa, cuando el caso de prueba pasa con su evidencia.

La evidencia esperada de cada caso de prueba también está anotada en su issue, junto al caso.

## Definition of Done

Un issue está terminado cuando cumple las tres condiciones:

1. Criterios de aceptación: todos están marcados en GitHub. Si uno no se cumple, se aclara en el issue. Nunca se marca a medias.
2. Casos de prueba: cada CP pasa y tiene su evidencia esperada adjunta en el PR o en un comentario, según el tipo:
   - salida de la CI para C++ y Java;
   - video o captura para Flutter;
   - salida del comando para el servidor.
3. Código integrado:
   - el trabajo está en su rama feature/…, con un PR hacia develop;
   - la CI está en verde;
   - Marcelo revisó el PR.

## Sprint 4 (05/11 – 11/11)

10 issues · 35 puntos.

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [HU-01][CU-01][Java] Registrar reportes de eventos viales ([#53](https://github.com/uniWASD/ChuroViajeInterno/issues/53)) | Jorge | CP-52, CP-53, CP-54, CP-55, CP-56 |
| [HU-01][CU-01][Flutter] Reportar un evento vial ([#54](https://github.com/uniWASD/ChuroViajeInterno/issues/54)) | Franz | CP-57, CP-58, CP-59, CP-60 |
| [HU-02][CU-01][Flutter] Guardar y reintentar reportes sin conexión ([#61](https://github.com/uniWASD/ChuroViajeInterno/issues/61)) | Franz | CP-81, CP-82, CP-83 |
| [HU-03][CU-02][Java] Consultar eventos vigentes y vencerlos ([#55](https://github.com/uniWASD/ChuroViajeInterno/issues/55)) | Antonio | CP-61, CP-62, CP-63, CP-64 |
| [HU-03][CU-02][Flutter] Ver los eventos en el mapa ([#56](https://github.com/uniWASD/ChuroViajeInterno/issues/56)) | Alex | CP-65, CP-66, CP-67 |
| [T-099][Java] Mantener al día el tráfico del motor ([#67](https://github.com/uniWASD/ChuroViajeInterno/issues/67)) | Jorge | CP-99, CP-100 |
| [HU-10][CU-08][Flutter] Iniciar sesión con Google ([#48](https://github.com/uniWASD/ChuroViajeInterno/issues/48)) | Alex | CP-37, CP-38, CP-39, CP-40 |
| [HU-11][CU-02][Java] Votar eventos ([#63](https://github.com/uniWASD/ChuroViajeInterno/issues/63)) | Antonio | CP-86, CP-87, CP-88, CP-89 |
| [T-098][Servidor] Desplegar el backend con el núcleo C++ ([#60](https://github.com/uniWASD/ChuroViajeInterno/issues/60)) | Marcelo | CP-79, CP-80 |
| [T-097][Servidor] Dominio, Nginx y HTTPS ([#52](https://github.com/uniWASD/ChuroViajeInterno/issues/52)) | Marcelo | CP-51 |

### [HU-01][CU-01][Java] Registrar reportes de eventos viales · [#53](https://github.com/uniWASD/ChuroViajeInterno/issues/53)

**Responsable:** Jorge · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-01: Como conductor de la app, quiero reportar un evento vial desde el mapa, para que otros conductores lo vean y puedan evitarlo.
- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-06: Reportar un evento deberá tomar como máximo 3 toques desde el mapa.
- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.

**Criterios de aceptación**

- Registra el evento con tipo, ubicación y hace cuánto ocurrió (5 minutos si no se indica)
- Rechaza datos incompletos, congestión, puntos fuera de Tarija y eventos ya vencidos
- Rechaza duplicados (mismo tipo, a menos de 100 m, en 10 min) y más de 5 reportes en 10 min
- El evento nace Activo y nunca muestra quién lo reportó

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-52** un accidente «hace 5 minutos» dentro de Tarija se registra Activo y el momento en que ocurrió es 5 minutos antes de la confirmación | Prueba automatizada y su salida en la CI |  |
| **CP-53** un reporte sin ubicación responde 400 y no se guarda nada | Prueba automatizada y su salida en la CI |  |
| **CP-54** el mismo conductor reporta dos controles policiales a 50 m en 3 minutos; el segundo responde 409 | Prueba automatizada y su salida en la CI |  |
| **CP-55** el sexto reporte en 10 minutos responde 429 | Prueba automatizada y su salida en la CI |  |
| **CP-56** un reporte de «congestión» responde 422 | Prueba automatizada y su salida en la CI |  |

### [HU-01][CU-01][Flutter] Reportar un evento vial · [#54](https://github.com/uniWASD/ChuroViajeInterno/issues/54)

**Responsable:** Franz · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-01: Como conductor de la app, quiero reportar un evento vial desde el mapa, para que otros conductores lo vean y puedan evitarlo.
- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-06: Reportar un evento deberá tomar como máximo 3 toques desde el mapa.
- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.

**Criterios de aceptación**

- Se reporta en 3 toques desde el mapa: accidente, control, bloqueo u otro
- Toma la ubicación del GPS o deja ajustarla en el mapa
- Muestra la confirmación o el motivo del rechazo
- Si la sesión venció, la renueva sola y reintenta sin perder el reporte

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-57** reportar un control policial con «Hace 5 minutos» toma 3 toques y aparece en el mapa de otro teléfono | Video corto de los teléfonos que participan |  |
| **CP-58** con el GPS apagado, el conductor ajusta el punto en el mapa y el reporte se envía con ese punto | Video corto de la pantalla |  |
| **CP-59** con el JWT vencido y el token de renovación vigente, el reporte se envía sin pedir iniciar sesión | Video corto de la pantalla |  |
| **CP-60** con el token de renovación también vencido, la app pide iniciar sesión y el reporte se envía después sin volver a llenarlo | Video corto de la pantalla |  |

### [HU-02][CU-01][Flutter] Guardar y reintentar reportes sin conexión · [#61](https://github.com/uniWASD/ChuroViajeInterno/issues/61)

**Responsable:** Franz · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-02: Como conductor de la app, quiero que mi reporte se guarde localmente cuando no tengo conexión a internet, para no perder la información y que se envíe automáticamente al recuperar la conexión.

**Criterios de aceptación**

- Sin conexión, el reporte se guarda en el teléfono y sobrevive a cerrar la app
- Al volver la red se envía solo y avisa al conductor
- Si perdió vigencia no se envía y se avisa; si falla varias veces queda pendiente

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-81** en modo avión se reporta un accidente; al quitar el modo avión se envía solo y aparece el aviso | Video corto de la pantalla |  |
| **CP-82** un control policial guardado hace 70 minutos no se envía y se avisa que perdió vigencia | Video corto de la pantalla |  |
| **CP-83** con el backend caído, el reporte queda como pendiente después de varios intentos | Video corto de la pantalla |  |

### [HU-03][CU-02][Java] Consultar eventos vigentes y vencerlos · [#55](https://github.com/uniWASD/ChuroViajeInterno/issues/55)

**Responsable:** Antonio · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-03: Como conductor de la app, quiero ver en el mapa los eventos viales activos reportados por otros conductores, para anticiparme a choques, controles o congestiones en mi ruta.
- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-19: El mapa deberá mostrar la atribución de Mapbox y OpenStreetMap que piden sus licencias.

**Criterios de aceptación**

- GET /eventos devuelve solo eventos activos y confirmados, sin datos de quién reportó
- Los eventos vencen solos (30 min congestión, 60 min los demás)
- Devuelve solo los cambios desde la última consulta
- Responde en menos de 1 segundo con 500 eventos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-61** un control policial de hace 61 minutos ya no sale en GET /eventos y queda Vencido | Prueba automatizada y su salida en la CI |  |
| **CP-62** con la marca de una consulta anterior solo llegan los eventos nuevos, los que se confirmaron y los que dejaron de estar vigentes | Prueba automatizada y su salida en la CI |  |
| **CP-63** un evento que vence entre dos consultas llega como vencido en la segunda, aunque la tarea periódica no haya corrido todavía | Prueba automatizada y su salida en la CI |  |
| **CP-64** la respuesta no contiene ningún identificador de conductor | Prueba automatizada y su salida en la CI |  |

### [HU-03][CU-02][Flutter] Ver los eventos en el mapa · [#56](https://github.com/uniWASD/ChuroViajeInterno/issues/56)

**Responsable:** Alex · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-03: Como conductor de la app, quiero ver en el mapa los eventos viales activos reportados por otros conductores, para anticiparme a choques, controles o congestiones en mi ruta.
- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-19: El mapa deberá mostrar la atribución de Mapbox y OpenStreetMap que piden sus licencias.

**Criterios de aceptación**

- El mapa se actualiza cada 5 segundos pidiendo solo los cambios
- Cada evento tiene el color de su tipo y, al tocarlo, dice hace cuánto ocurrió
- Los vencidos o retirados desaparecen; si el backend falla, conserva lo último y avisa
- No consulta con la app en segundo plano

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-65** un evento reportado desde otro teléfono aparece en el mapa en menos de 10 segundos (RNF-01) | Video corto de los teléfonos que participan |  |
| **CP-66** con el backend apagado, el mapa conserva los eventos y muestra «No se pudo actualizar eventos» | Captura de pantalla |  |
| **CP-67** un evento que vence mientras se mira desaparece en la siguiente actualización | Video corto de la pantalla |  |

### [T-099][Java] Mantener al día el tráfico del motor · [#67](https://github.com/uniWASD/ChuroViajeInterno/issues/67)

**Responsable:** Jorge · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-05: Como conductor de la app, quiero calcular la ruta vehicular óptima hacia mi destino, para llegar por el camino más eficiente considerando datos viales vigentes.
- HU-06: Como conductor navegando una ruta activa, quiero que el sistema me proponga una ruta alternativa cuando un evento vial afecte mi camino, para evitar demoras sin tener que buscarla yo.

**Criterios de aceptación**

- El motor recibe cada evento nuevo, cambio de vencimiento, retiro o vencimiento
- Al arrancar, el núcleo recibe todos los eventos vigentes
- Si el aviso al motor falla, se reintenta y nunca se pierde

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-99** un bloqueo reportado sobre la única calle entre dos puntos hace que la ruta entre ellos responda «sin ruta»; al retirarlo por votos, la ruta vuelve a existir | Prueba automatizada y su salida en la CI |  |
| **CP-100** se reinicia el núcleo con 3 eventos vigentes y, antes de la primera ruta, el núcleo ya recibió los 3 | Prueba automatizada y su salida en la CI |  |

### [HU-10][CU-08][Flutter] Iniciar sesión con Google · [#48](https://github.com/uniWASD/ChuroViajeInterno/issues/48)

**Responsable:** Alex · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-10: Como conductor de la app, quiero iniciar sesión con mi cuenta de Google, para acceder de forma rápida y segura sin gestionar una contraseña adicional.
- RNF-05: El inicio de sesión con Google deberá tardar menos de 3 segundos.
- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-14: Todo lo que viaja entre la app y el servidor deberá ir cifrado.
- RNF-16: La app deberá tener una política de privacidad que explique qué datos se recogen, cuánto tiempo se guardan y que los mensajes de los grupos de WhatsApp se envían a un servicio de análisis externo.

**Criterios de aceptación**

- Sin sesión solo se ve «Iniciar sesión con Google»; entra al mapa en menos de 3 segundos
- Si cancela o falla, vuelve al inicio y deja reintentar
- Guarda la sesión de forma segura y la renueva sola; puede entrar sin conexión
- «Cerrar sesión» borra del teléfono la sesión y los datos guardados

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-37** inicio de sesión con una cuenta de Google real abre el mapa en menos de 3 segundos | Video corto de la pantalla donde se vea el tiempo de respuesta |  |
| **CP-38** cancelar el selector de cuentas deja al conductor en la vista de inicio | Captura de pantalla |  |
| **CP-39** con sesión vigente y el teléfono en modo avión, la app abre directo en el mapa | Captura de pantalla |  |
| **CP-40** después de cerrar sesión, la app vuelve a Inicio de sesión y no queda ningún token guardado | Video corto de la pantalla |  |

### [HU-11][CU-02][Java] Votar eventos · [#63](https://github.com/uniWASD/ChuroViajeInterno/issues/63)

**Responsable:** Antonio · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- HU-11: Como conductor de la app, quiero ver la lista de eventos activos y votar si cada uno es real o falso, para que el mapa muestre solo eventos confiables.
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.

**Criterios de aceptación**

- Se vota «real» o «falso» un evento activo reportado por otro conductor
- Un voto por conductor y evento; no se vota el propio ni la congestión
- 3 votos «falso» lo retiran; 3 «real» lo confirman
- No muestra quién votó

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-86** tres conductores votan «falso» un accidente; queda Retirado y no sale en la siguiente GET /eventos | Prueba automatizada y su salida en la CI |  |
| **CP-87** un evento con 3 votos «real» recibe después 3 «falso» y sigue Confirmado | Prueba automatizada y su salida en la CI |  |
| **CP-88** el mismo conductor vota dos veces; el segundo voto responde 409 | Prueba automatizada y su salida en la CI |  |
| **CP-89** el reportante intenta votar su evento y recibe 422 | Prueba automatizada y su salida en la CI |  |

### [T-098][Servidor] Desplegar el backend con el núcleo C++ · [#60](https://github.com/uniWASD/ChuroViajeInterno/issues/60)

**Responsable:** Marcelo · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- RNF-02: El cálculo de una ruta deberá tardar menos de 3 segundos.
- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.

**Criterios de aceptación**

- El backend corre como servicio, arranca solo y se reinicia si se cae
- El núcleo se compila en el servidor y no abre puertos
- Los secretos están fuera del repositorio y las credenciales de prueba están desactivadas
- Hay una guía para desplegar una versión nueva y volver a la anterior

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-79** tras reiniciar la instancia, el backend y el núcleo vuelven solos y el inicio de sesión funciona desde la app | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |
| **CP-80** al matar el proceso del núcleo, el backend lo vuelve a arrancar | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

### [T-097][Servidor] Dominio, Nginx y HTTPS · [#52](https://github.com/uniWASD/ChuroViajeInterno/issues/52)

**Responsable:** Marcelo · **Fechas:** 05/11 – 11/11

**Historia de usuario y requisitos**

- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-14: Todo lo que viaja entre la app y el servidor deberá ir cifrado.

**Criterios de aceptación**

- Dominio propio con HTTPS de Let's Encrypt que se renueva solo
- HTTP redirige a HTTPS y no se abren otros puertos
- Nginx pasa las peticiones al backend, que no es accesible desde fuera
- Nota A o mejor en SSL Labs

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-51** http://dominio redirige a https://dominio, y el certificado es válido en un teléfono | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

## Sprint 5 (12/11 – 18/11)

12 issues · 37 puntos.

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [HU-05][CU-03][Flutter] Navegación activa ([#94](https://github.com/uniWASD/ChuroViajeInterno/issues/94)) | Alex | CP-107, CP-155 |
| [HU-06][CU-04][C++] Revisar la ruta activa ([#76](https://github.com/uniWASD/ChuroViajeInterno/issues/76)) | Marcelo | CP-124, CP-125, CP-126 |
| [HU-06][CU-04][Java] Revisar la ruta activa ([#82](https://github.com/uniWASD/ChuroViajeInterno/issues/82)) | Jorge | CP-134, CP-135, CP-136, CP-137 |
| [HU-06][CU-04][Flutter] Aviso de ruta alternativa ([#83](https://github.com/uniWASD/ChuroViajeInterno/issues/83)) | Alex | CP-138, CP-139, CP-140 |
| [HU-07][CU-05][Java] Consultar surtidores cercanos ([#69](https://github.com/uniWASD/ChuroViajeInterno/issues/69)) | Antonio | CP-102, CP-103, CP-104 |
| [HU-08][CU-06][Java] Recibir el análisis de WhatsApp ([#57](https://github.com/uniWASD/ChuroViajeInterno/issues/57)) | Antonio | CP-68, CP-69, CP-70 |
| [HU-08][CU-06][WhatsApp/LLM] Analizar los mensajes por lotes y enviar el resultado ([#59](https://github.com/uniWASD/ChuroViajeInterno/issues/59)) | Franz | CP-74, CP-75, CP-76, CP-77, CP-78 |
| [T-102][Simulador] Estructura y parámetros del simulador ([#78](https://github.com/uniWASD/ChuroViajeInterno/issues/78)) | Antonio | CP-128 |
| [HU-11][CU-02][Flutter] Lista de eventos y votos ([#64](https://github.com/uniWASD/ChuroViajeInterno/issues/64)) | Alex | CP-90, CP-91 |
| [HU-13][CU-04][C++] Detectar congestión con la telemetría ([#73](https://github.com/uniWASD/ChuroViajeInterno/issues/73)) | Marcelo | CP-114, CP-115, CP-116, CP-117, CP-118 |
| [HU-13][CU-04][Java] Recibir telemetría y registrar congestión ([#74](https://github.com/uniWASD/ChuroViajeInterno/issues/74)) | Jorge | CP-119, CP-120, CP-121 |
| [HU-13][CU-04][Flutter] Enviar telemetría con la app abierta ([#75](https://github.com/uniWASD/ChuroViajeInterno/issues/75)) | Franz | CP-122, CP-123 |

### [HU-05][CU-03][Flutter] Navegación activa · [#94](https://github.com/uniWASD/ChuroViajeInterno/issues/94)

**Responsable:** Alex · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-05: Como conductor de la app, quiero calcular la ruta vehicular óptima hacia mi destino, para llegar por el camino más eficiente considerando datos viales vigentes.
- RNF-02: El cálculo de una ruta deberá tardar menos de 3 segundos.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.

**Criterios de aceptación**

- Muestra la posición, la calle que sigue con el sentido del giro y lo que falta
- Al llegar o cancelar, la ruta termina y se borra del teléfono

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-107** al tocar «Iniciar», la vista Navegación activa sigue la posición del conductor | Video corto de la pantalla |  |
| **CP-155** al acercarse a una esquina de la ruta, la vista muestra la calle que sigue y el sentido del giro; a menos de 30 m del destino, la navegación termina | Video corto de la pantalla |  |

### [HU-06][CU-04][C++] Revisar la ruta activa · [#76](https://github.com/uniWASD/ChuroViajeInterno/issues/76)

**Responsable:** Marcelo · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-06: Como conductor navegando una ruta activa, quiero que el sistema me proponga una ruta alternativa cuando un evento vial afecte mi camino, para evitar demoras sin tener que buscarla yo.

**Criterios de aceptación**

- Revisa si un evento nuevo afecta los tramos que faltan
- Propone una alternativa solo si cuesta menos que seguir por la ruta actual
- Indica qué evento la provocó, para no avisarlo de nuevo
- Si la red cambió, responde «ruta desactualizada»

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-124** un accidente sobre un tramo que falta produce una alternativa más barata | Prueba automatizada y su salida en la CI |  |
| **CP-125** un control policial (×1,5) sobre un tramo cuya alternativa cuesta más produce «sin alternativa» | Prueba automatizada y su salida en la CI |  |
| **CP-126** el mismo evento, enviado como ya avisado, produce «sin cambios» | Prueba automatizada y su salida en la CI |  |

### [HU-06][CU-04][Java] Revisar la ruta activa · [#82](https://github.com/uniWASD/ChuroViajeInterno/issues/82)

**Responsable:** Jorge · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-06: Como conductor navegando una ruta activa, quiero que el sistema me proponga una ruta alternativa cuando un evento vial afecte mi camino, para evitar demoras sin tener que buscarla yo.

**Criterios de aceptación**

- POST /rutas/revision responde «sin cambios», «sin alternativa» o una alternativa
- La alternativa parte de la posición actual y solo se propone si es mejor
- Un evento ya avisado no vuelve a provocar una propuesta
- No guarda la ruta y responde en menos de 3 segundos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-134** con un accidente nuevo sobre un tramo que falta, la respuesta trae una alternativa más barata | Prueba automatizada y su salida en la CI |  |
| **CP-135** si no hay camino mejor, la respuesta es «sin alternativa», con el evento que la provocó | Prueba automatizada y su salida en la CI |  |
| **CP-136** el mismo evento, enviado como ya avisado, devuelve «sin cambios» | Prueba automatizada y su salida en la CI |  |
| **CP-137** con tramos que no existen, la respuesta es «ruta desactualizada» | Prueba automatizada y su salida en la CI |  |

### [HU-06][CU-04][Flutter] Aviso de ruta alternativa · [#83](https://github.com/uniWASD/ChuroViajeInterno/issues/83)

**Responsable:** Alex · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-06: Como conductor navegando una ruta activa, quiero que el sistema me proponga una ruta alternativa cuando un evento vial afecte mi camino, para evitar demoras sin tener que buscarla yo.

**Criterios de aceptación**

- Durante la navegación, revisa la ruta cada 5 segundos
- La alternativa se muestra sin interrumpir, con «Aceptar» y «Rechazar»
- Sin respuesta en 15 segundos se cierra y sigue la ruta original
- Cada evento se avisa una sola vez; si la revisión falla, sigue sin error

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-138** durante una navegación, se reporta un accidente desde otro teléfono sobre la ruta y aparece el aviso de alternativa | Video corto de los teléfonos que participan |  |
| **CP-139** al rechazar la alternativa, la ruta sigue igual, con el evento a la vista, y el aviso no vuelve | Video corto de la pantalla |  |
| **CP-140** si el conductor no toca el aviso, a los 15 segundos se cierra, la ruta sigue igual y el aviso no vuelve | Video corto de la pantalla donde se vea el tiempo de respuesta |  |

### [HU-07][CU-05][Java] Consultar surtidores cercanos · [#69](https://github.com/uniWASD/ChuroViajeInterno/issues/69)

**Responsable:** Antonio · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-07: Como conductor de la app, quiero consultar el estado de disponibilidad de combustible en surtidores cercanos, para evitar dirigirme a uno que esté agotado.
- RNF-03: La lista de surtidores cercanos deberá mostrarse en menos de 3 segundos.
- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-07: La app deberá mostrar claramente de dónde viene el dato de cada surtidor (grupos de WhatsApp o conductores).

**Criterios de aceptación**

- GET /surtidores devuelve los surtidores del más cercano al más lejano
- Por cada combustible sale el dato más reciente, con su origen (WhatsApp, Conductores o ANH)
- Un dato de más de 6 horas no cuenta: sale «sin información reciente»
- No muestra quién aportó el dato y responde en menos de 3 segundos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-102** un surtidor con Gasolina «agotado» por WhatsApp a las 10:00 y «disponible» por Conductores a las 10:30 muestra disponible, origen Conductores, 10:30 | Prueba automatizada y su salida en la CI |  |
| **CP-103** un surtidor cuyo último dato es de hace 7 horas sale como «sin información reciente» | Prueba automatizada y su salida en la CI |  |
| **CP-104** desde la Plaza, el primer surtidor de la lista es el más cercano | Prueba automatizada y su salida en la CI |  |

### [HU-08][CU-06][Java] Recibir el análisis de WhatsApp · [#57](https://github.com/uniWASD/ChuroViajeInterno/issues/57)

**Responsable:** Antonio · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-08: Como sistema, quiero extraer los mensajes de los grupos de WhatsApp monitoreados e interpretarlos por lotes, para mantener actualizado el estado de los surtidores sin depender de reportes manuales.
- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.
- RNF-16: La app deberá tener una política de privacidad que explique qué datos se recogen, cuánto tiempo se guardan y que los mensajes de los grupos de WhatsApp se envían a un servicio de análisis externo.

**Criterios de aceptación**

- Los endpoints de monitoreo solo aceptan la credencial del servicio
- Cada aviso se valida por separado; los inválidos se descartan con su motivo
- Un aviso válido se guarda con origen WhatsApp y la fecha del mensaje
- Un dato más viejo no reemplaza a uno más reciente

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-68** un lote con un aviso de «Las Vegas» válido y otro de un surtidor que no existe actualiza solo el primero y reporta el segundo como descartado | Prueba automatizada y su salida en la CI |  |
| **CP-69** un aviso de las 15:00 no reemplaza un dato del mismo surtidor y tipo de las 15:10 | Prueba automatizada y su salida en la CI |  |
| **CP-70** una petición con el JWT de un conductor responde 403 | Prueba automatizada y su salida en la CI |  |

### [HU-08][CU-06][WhatsApp/LLM] Analizar los mensajes por lotes y enviar el resultado · [#59](https://github.com/uniWASD/ChuroViajeInterno/issues/59)

**Responsable:** Franz · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-08: Como sistema, quiero extraer los mensajes de los grupos de WhatsApp monitoreados e interpretarlos por lotes, para mantener actualizado el estado de los surtidores sin depender de reportes manuales.
- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.
- RNF-16: La app deberá tener una política de privacidad que explique qué datos se recogen, cuánto tiempo se guardan y que los mensajes de los grupos de WhatsApp se envían a un servicio de análisis externo.

**Criterios de aceptación**

- Cada 5 minutos envía los mensajes pendientes al LLM en un solo lote
- Al LLM solo van texto y fecha, con los teléfonos ocultos
- Descarta preguntas y mensajes ambiguos; si el LLM falla, reintenta en el siguiente ciclo
- Envía el resultado al backend y borra el texto de los mensajes

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-74** «ya hay gasolina en Las Vegas, fila corta» produce un aviso de Las Vegas, Gasolina, disponible, fila corta | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |
| **CP-75** «¿alguien sabe si hay diésel en El Portillo?» se descarta | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |
| **CP-76** con el LLM caído, los mensajes siguen pendientes y se analizan en el ciclo siguiente | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |
| **CP-77** un mensaje válido en el grupo de prueba queda en la tabla estado_combustible del backend en menos de 6 minutos (RNF-04) | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |
| **CP-78** un mensaje con «llamen al 71234567» llega al LLM con el número enmascarado | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |

### [T-102][Simulador] Estructura y parámetros del simulador · [#78](https://github.com/uniWASD/ChuroViajeInterno/issues/78)

**Responsable:** Antonio · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-09: Como desarrollador del equipo, quiero ejecutar un simulador que genere "usuarios fantasma" con eventos y telemetría, para validar el rendimiento y la estabilidad del sistema bajo carga antes de un despliegue.
- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- Los parámetros se configuran por comando o archivo y se validan antes de correr
- Queda definida la carga normal y la decisión entre Locust o simulador propio
- Por defecto apunta al ambiente de pruebas, nunca a producción

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-128** con −5 usuarios fantasma, el simulador no arranca y muestra los límites permitidos | Reporte de la ejecución del simulador |  |

### [HU-11][CU-02][Flutter] Lista de eventos y votos · [#64](https://github.com/uniWASD/ChuroViajeInterno/issues/64)

**Responsable:** Alex · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-11: Como conductor de la app, quiero ver la lista de eventos activos y votar si cada uno es real o falso, para que el mapa muestre solo eventos confiables.
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.

**Criterios de aceptación**

- La pestaña Eventos muestra los vigentes con su tipo y hace cuánto ocurrieron
- Votar toma un toque; después los botones se desactivan
- La congestión aparece sin botones de voto
- Los retirados desaparecen y los confirmados llevan su marca

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-90** tres teléfonos votan «falso» el mismo evento y desaparece de la lista y del mapa de un cuarto | Video corto de los teléfonos que participan |  |
| **CP-91** un segundo voto sobre el mismo evento muestra el mensaje del backend y no cambia nada | Captura de pantalla |  |

### [HU-13][CU-04][C++] Detectar congestión con la telemetría · [#73](https://github.com/uniWASD/ChuroViajeInterno/issues/73)

**Responsable:** Marcelo · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-13: Como sistema, quiero recibir la posición de los conductores mientras tienen la app abierta, para calcular su velocidad y detectar congestión sin depender solo de los reportes manuales.
- RNF-13: La app deberá obtener la ubicación del conductor solo mientras está abierta, nunca en segundo plano, y el conductor podrá quitar el permiso cuando quiera.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.
- RNF-18: Usar la app no deberá gastar más batería que una app de navegación común.

**Criterios de aceptación**

- Calcula la velocidad entre lecturas y descarta las imprecisas o imposibles
- Asigna cada lectura a su tramo y sentido
- Hay congestión si un recorrido sigue lento 2 minutos en un tramo
- Separa lo simulado de lo real y olvida los recorridos a los 5 minutos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-114** un recorrido a 8 km/h durante 2 minutos en una avenida principal produce congestión; durante 1 minuto, no | Prueba automatizada y su salida en la CI |  |
| **CP-115** un vehículo que frena para doblar una esquina no produce congestión | Prueba automatizada y su salida en la CI |  |
| **CP-116** una lectura con precisión de 80 m se descarta | Prueba automatizada y su salida en la CI |  |
| **CP-117** un recorrido lento en un sentido de una calle de doble sentido congestiona ese tramo y no el del sentido contrario | Prueba automatizada y su salida en la CI |  |
| **CP-118** un recorrido simulado lento produce una congestión informada como simulada | Prueba automatizada y su salida en la CI |  |

### [HU-13][CU-04][Java] Recibir telemetría y registrar congestión · [#74](https://github.com/uniWASD/ChuroViajeInterno/issues/74)

**Responsable:** Jorge · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-13: Como sistema, quiero recibir la posición de los conductores mientras tienen la app abierta, para calcular su velocidad y detectar congestión sin depender solo de los reportes manuales.
- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-13: La app deberá obtener la ubicación del conductor solo mientras está abierta, nunca en segundo plano, y el conductor podrá quitar el permiso cuando quiera.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.
- RNF-18: Usar la app no deberá gastar más batería que una app de navegación común.

**Criterios de aceptación**

- Recibe la telemetría de conductores con sesión y no la guarda
- El recorrido no se puede relacionar con el conductor (identificador que cambia cada día)
- Registra la congestión que detecta el motor, o la extiende si ya existe
- Responde «recibido» en menos de 300 ms

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-119** cuando el motor informa congestión en un tramo, aparece un evento Congestión con origen Telemetría en GET /eventos | Prueba automatizada y su salida en la CI |  |
| **CP-120** una segunda congestión en el mismo tramo no crea otro evento; mueve el momento del existente | Prueba automatizada y su salida en la CI |  |
| **CP-121** después de procesar las lecturas, la base no tiene ninguna fila de telemetría | Prueba automatizada y su salida en la CI |  |

### [HU-13][CU-04][Flutter] Enviar telemetría con la app abierta · [#75](https://github.com/uniWASD/ChuroViajeInterno/issues/75)

**Responsable:** Franz · **Fechas:** 12/11 – 18/11

**Historia de usuario y requisitos**

- HU-13: Como sistema, quiero recibir la posición de los conductores mientras tienen la app abierta, para calcular su velocidad y detectar congestión sin depender solo de los reportes manuales.
- RNF-13: La app deberá obtener la ubicación del conductor solo mientras está abierta, nunca en segundo plano, y el conductor podrá quitar el permiso cuando quiera.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.
- RNF-18: Usar la app no deberá gastar más batería que una app de navegación común.

**Criterios de aceptación**

- Con la app abierta, lee el GPS cada 3 s y envía cada 15 s
- En segundo plano o sin permiso no envía nada
- En 30 minutos gasta menos batería que Google Maps navegando

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-122** con la app abierta 1 minuto llegan 4 envíos al backend; con la app minimizada, ninguno | Video corto de la pantalla y registro del backend con los envíos recibidos |  |
| **CP-123** al revocar el permiso de ubicación, la telemetría se detiene y el mapa sigue funcionando | Video corto de la pantalla |  |

## Sprint 5.5 (19/11 – 21/11)

1 issue. Corrige lo que salió al probar la app y acerca su aspecto al diseño de pantallas.

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [T-123][Sprint 5.5] Ajustes de mapa, navegación y tráfico ([#172](https://github.com/uniWASD/ChuroViajeInterno/issues/172)) | Marcelo | CP-171 a CP-191 |

### [T-123][Sprint 5.5] Ajustes de mapa, navegación y tráfico · [#172](https://github.com/uniWASD/ChuroViajeInterno/issues/172)

**Responsable:** Marcelo · **Fechas:** 19/11 – 21/11

**Reglas y decisiones**

- RN-04.22 a RN-04.25, D-44, D-45, P-36 a P-38 ([CU-04](../../03_des/02_Arquitectura/04_reglas/CU-04_RecalcularRuta.md)); RN-02.17 y D-46 ([CU-02](../../03_des/02_Arquitectura/04_reglas/CU-02_VisualizarEventosViales.md)); RN-03.19, RN-03.20, D-47 y P-19 ([CU-03](../../03_des/02_Arquitectura/04_reglas/CU-03_CalcularRutaOptima.md)).

**Criterios de aceptación**

- Un teléfono quieto o alguien que no venía manejando no marca congestión
- La racha lenta sigue en la cuadra siguiente de la misma calle
- La congestión se ve a lo largo de la calle, con el color de su nivel
- Al navegar desaparece lo ya recorrido
- El gesto de atrás no saca de la app de golpe
- El mapa se parece a Google Maps y las pantallas siguen el diseño
- Eventos es una hoja a media pantalla sobre el mapa; al tocar un evento el mapa va hasta él y el detalle muestra «Real», «Falso» y cuántos votaron cada cosa
- Arriba del mapa hay una barra de búsqueda en lugar del encabezado, sin micrófono: encuentra calles, lugares conocidos y surtidores, y el lugar elegido queda listo para «Cómo llegar»

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-171** un teléfono que manejó y después queda quieto 2 minutos junto a la avenida no produce congestión | Prueba automatizada y su salida en la CI |  |
| **CP-172** un recorrido lento que nunca superó 15 km/h no produce congestión; si antes manejó 15 s a 40 km/h, sí | Prueba automatizada y su salida en la CI |  |
| **CP-173** después de manejar, una fila que avanza a tirones durante 2 minutos produce congestión | Prueba automatizada y su salida en la CI |  |
| **CP-174** una racha lenta que cruza a la cuadra siguiente de la misma calle congestiona las dos cuadras; si dobla, se corta | Prueba automatizada y su salida en la CI |  |
| **CP-175** cada congestión trae exactamente tramo, punto, nivel, simulado y trazado | Prueba automatizada y su salida en la CI |  |
| **CP-176** la congestión con trazado se guarda con él y `GET /eventos` lo devuelve; sin trazado sale como antes | Prueba automatizada y su salida en la CI |  |
| **CP-177** la congestión con trazado se ve como línea naranja o roja y al tocarla se abre la ficha | Prueba de widget y captura o video en el teléfono |  |
| **CP-178** al avanzar por la ruta desaparece lo ya recorrido, también después de recalcular o aceptar una alternativa | Pruebas de la función de recorte y video en el teléfono |  |
| **CP-179** el gesto de atrás cierra la hoja abierta, vuelve a Mapa y solo sale si se repite en 2 segundos | Pruebas de widget y video en un teléfono con Android 14 o superior |  |
| **CP-180** el mapa se parece a Google Maps en colores, calles, etiquetas y lugares | Capturas de antes y después |  |
| **CP-182** `GET /eventos` y la respuesta del voto traen cuántos votos «real» y «falso» lleva cada evento de conductores; la congestión no los trae | Prueba automatizada y su salida en la CI |  |
| **CP-183** Eventos abre a media pantalla sobre el mapa y se desliza hacia abajo hasta dejar solo el asa | Prueba de widget y video en el teléfono |  |
| **CP-184** al tocar un evento el mapa va hasta él y se abre el detalle con «Real», «Falso» y el conteo de votos | Prueba de widget y video en el teléfono |  |
| **CP-181** las pantallas que ya existen (Mapa con la ficha, Eventos, Reportar evento, Cómo llegar y Navegación) siguen el aspecto del diseño | Capturas junto al frame del Figma |  |
| **CP-185** `preparar_lugares.py` pone cada lugar de OSM en su categoría y deja fuera las estaciones de servicio | Prueba automatizada (unittest) |  |
| **CP-186** las calles salen una vez por calle, recortadas a la mancha urbana, y los lugares repetidos se juntan; del extracto sale el JSON | Prueba automatizada (unittest) |  |
| **CP-187** el backend carga los lugares una vez por extracto, descarta los que están fuera o mal formados y, si el archivo no sirve, conserva los de antes | Prueba automatizada y su salida en la CI |  |
| **CP-188** `GET /lugares` encuentra sin tildes, por comienzo de palabra y con abreviaturas, incluye surtidores y ordena por coincidencia y cercanía | Prueba automatizada y su salida en la CI |  |
| **CP-189** `GET /lugares` pide sesión, al menos 2 letras y la ubicación completa | Prueba automatizada y su salida en la CI |  |
| **CP-190** la app espera a que el conductor termine de escribir, busca una vez y descarta las respuestas que llegan tarde | Prueba unitaria |  |
| **CP-191** la barra reemplaza al encabezado; al elegir un resultado el mapa va hasta él con su nombre, y el gesto de atrás cierra primero la lista | Prueba de widget, capturas y video en el teléfono |  |

## Sprint 6 (19/11 – 25/11)

10 issues · 29 puntos.

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [HU-04][CU-02][Flutter] Ver eventos guardados sin conexión ([#62](https://github.com/uniWASD/ChuroViajeInterno/issues/62)) | Alex | CP-84, CP-85 |
| [HU-07][CU-05][Flutter] Consultar surtidores cercanos ([#71](https://github.com/uniWASD/ChuroViajeInterno/issues/71)) | Franz | CP-108, CP-109, CP-110 |
| [HU-09][CU-07][Java] Soporte para el simulador ([#84](https://github.com/uniWASD/ChuroViajeInterno/issues/84)) | Jorge | CP-141, CP-142, CP-143 |
| [HU-09][CU-07][Simulador] Usuarios fantasma que envían eventos y telemetría ([#87](https://github.com/uniWASD/ChuroViajeInterno/issues/87)) | Antonio | CP-146, CP-147, CP-148 |
| [HU-12][CU-05][Java] Registrar confirmaciones de recarga ([#72](https://github.com/uniWASD/ChuroViajeInterno/issues/72)) | Jorge | CP-111, CP-112, CP-113 |
| [HU-12][CU-05][Flutter] Preguntar por la recarga ([#80](https://github.com/uniWASD/ChuroViajeInterno/issues/80)) | Alex | CP-130, CP-131, CP-132 |
| [T-100][Servidor] Desplegar el servicio de WhatsApp/LLM ([#68](https://github.com/uniWASD/ChuroViajeInterno/issues/68)) | Marcelo | CP-101 |
| [T-103][Servidor] Respaldos de la base de datos y registros ([#79](https://github.com/uniWASD/ChuroViajeInterno/issues/79)) | Marcelo | CP-129 |
| [T-105][Java] Limpieza de datos vencidos ([#85](https://github.com/uniWASD/ChuroViajeInterno/issues/85)) | Antonio | CP-144 |
| [T-106][Servidor] Ambiente de pruebas para el simulador ([#86](https://github.com/uniWASD/ChuroViajeInterno/issues/86)) | Marcelo | CP-145 |

### [HU-04][CU-02][Flutter] Ver eventos guardados sin conexión · [#62](https://github.com/uniWASD/ChuroViajeInterno/issues/62)

**Responsable:** Alex · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-04: Como conductor de la app, quiero seguir viendo los últimos eventos conocidos cuando no tengo conexión a internet, para no quedarme sin información aunque esté desactualizada.

**Criterios de aceptación**

- Sin conexión, el mapa y la lista muestran los últimos eventos guardados
- Una marca visible avisa que pueden estar desactualizados
- Al volver la red, se reemplazan por los eventos vigentes

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-84** se cierra la app con 3 eventos en el mapa, se abre en modo avión y se ven los 3 con la marca de desactualizados | Video corto de la pantalla |  |
| **CP-85** al volver la red, la marca desaparece y el mapa muestra los vigentes | Video corto de la pantalla |  |

### [HU-07][CU-05][Flutter] Consultar surtidores cercanos · [#71](https://github.com/uniWASD/ChuroViajeInterno/issues/71)

**Responsable:** Franz · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-07: Como conductor de la app, quiero consultar el estado de disponibilidad de combustible en surtidores cercanos, para evitar dirigirme a uno que esté agotado.
- RNF-03: La lista de surtidores cercanos deberá mostrarse en menos de 3 segundos.
- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-07: La app deberá mostrar claramente de dónde viene el dato de cada surtidor (grupos de WhatsApp o conductores).

**Criterios de aceptación**

- La lista y los marcadores del mapa se actualizan cada 60 segundos
- Cada surtidor muestra estado por combustible, fila, origen y fecha
- Desde un surtidor se puede abrir «Cómo llegar»
- La lista aparece en menos de 3 segundos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-108** un surtidor con un aviso de WhatsApp de hace 10 minutos muestra el estado, el origen WhatsApp y la hora | Captura de pantalla |  |
| **CP-109** un surtidor sin datos muestra «sin información reciente» | Captura de pantalla |  |
| **CP-110** con el mapa abierto, un dato nuevo de un surtidor cambia su marcador en menos de 2 minutos, sin tocar la pantalla | Video corto de la pantalla donde se vea el tiempo de respuesta |  |

### [HU-09][CU-07][Java] Soporte para el simulador · [#84](https://github.com/uniWASD/ChuroViajeInterno/issues/84)

**Responsable:** Jorge · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-09: Como desarrollador del equipo, quiero ejecutar un simulador que genere "usuarios fantasma" con eventos y telemetría, para validar el rendimiento y la estabilidad del sistema bajo carga antes de un despliegue.
- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- Da sesiones de conductor simulado solo en el ambiente de pruebas
- Todo lo simulado queda marcado y pasa por las mismas reglas que lo real
- Un comando borra los datos simulados sin tocar los reales
- Cada prueba de carga queda en los registros

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-141** en el perfil prod, POST /sesion/prueba responde 403 | Prueba automatizada y su salida en la CI |  |
| **CP-142** un evento simulado no aparece a un conductor real fuera del modo demostración | Prueba automatizada y su salida en la CI |  |
| **CP-143** después del borrado no queda ninguna fila simulada y las reales siguen intactas | Prueba automatizada y su salida en la CI |  |

### [HU-09][CU-07][Simulador] Usuarios fantasma que envían eventos y telemetría · [#87](https://github.com/uniWASD/ChuroViajeInterno/issues/87)

**Responsable:** Antonio · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-09: Como desarrollador del equipo, quiero ejecutar un simulador que genere "usuarios fantasma" con eventos y telemetría, para validar el rendimiento y la estabilidad del sistema bajo carga antes de un despliegue.
- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- Cada usuario fantasma recorre Tarija y envía eventos y telemetría por la API
- Nunca toca la base de datos ni altera datos reales, aunque se interrumpa
- Al terminar muestra un resumen de peticiones, errores y tiempos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-146** 10 usuarios fantasma durante 5 minutos generan eventos y congestiones simuladas visibles en modo demostración | Reporte de la ejecución del simulador |  |
| **CP-147** se interrumpe la simulación a la mitad y los datos reales siguen iguales | Reporte de la ejecución del simulador |  |
| **CP-148** después del borrado no queda ningún dato simulado | Reporte de la ejecución del simulador |  |

### [HU-12][CU-05][Java] Registrar confirmaciones de recarga · [#72](https://github.com/uniWASD/ChuroViajeInterno/issues/72)

**Responsable:** Jorge · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-12: Como conductor de la app, quiero indicar que acabo de recargar combustible y de qué tipo, para que los demás conductores sepan que ese surtidor tiene ese combustible.
- RNF-07: La app deberá mostrar claramente de dónde viene el dato de cada surtidor (grupos de WhatsApp o conductores).
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.

**Criterios de aceptación**

- Acepta la confirmación solo a menos de 50 m del surtidor y con un tipo conocido
- No repite la misma confirmación del conductor en 60 minutos
- Marca el combustible como disponible (origen Conductores), nunca como agotado

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-111** un conductor a 20 m del surtidor confirma Diesel y el surtidor queda con Diesel disponible, origen Conductores | Prueba automatizada y su salida en la CI |  |
| **CP-112** la misma confirmación 10 minutos después responde 409 | Prueba automatizada y su salida en la CI |  |
| **CP-113** una confirmación desde 500 m responde 422 | Prueba automatizada y su salida en la CI |  |

### [HU-12][CU-05][Flutter] Preguntar por la recarga · [#80](https://github.com/uniWASD/ChuroViajeInterno/issues/80)

**Responsable:** Alex · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- HU-12: Como conductor de la app, quiero indicar que acabo de recargar combustible y de qué tipo, para que los demás conductores sepan que ese surtidor tiene ese combustible.
- RNF-07: La app deberá mostrar claramente de dónde viene el dato de cada surtidor (grupos de WhatsApp o conductores).
- RNF-09: El sistema deberá evitar que un mismo usuario envíe reportes, votos o confirmaciones repetidos o abusivos.

**Criterios de aceptación**

- Tras 3 minutos detenido junto a un surtidor, pregunta «¿Acabas de recargar combustible?»
- Con «Sí» se elige el tipo; con «No» no se envía nada
- Responder toma 2 toques y no tapa la navegación
- No vuelve a preguntar por ese surtidor en 60 minutos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-130** con una ubicación simulada detenida 3 minutos junto a un surtidor, aparece la pregunta; al elegir Diesel, el surtidor muestra Diesel disponible con origen Conductores | Video corto de la pantalla |  |
| **CP-131** al responder «No», no se envía nada al backend y la pregunta no reaparece mientras el conductor siga detenido allí | Video corto de la pantalla |  |
| **CP-132** 10 minutos después, en el mismo surtidor, la pregunta no vuelve a aparecer | Video corto de la pantalla |  |

### [T-100][Servidor] Desplegar el servicio de WhatsApp/LLM · [#68](https://github.com/uniWASD/ChuroViajeInterno/issues/68)

**Responsable:** Marcelo · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.

**Criterios de aceptación**

- El servicio corre solo, se reinicia si se cae y no abre puertos hacia fuera
- Sus credenciales solo las lee el usuario del servicio
- La guía explica cómo volver a vincular el número

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-101** un mensaje en el grupo de prueba queda en la tabla estado_combustible en menos de 6 minutos (RNF-04). La comprobación en la app se hace con «[HU-07][CU-05][Flutter] Consultar surtidores cercanos», del mismo sprint | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

### [T-103][Servidor] Respaldos de la base de datos y registros · [#79](https://github.com/uniWASD/ChuroViajeInterno/issues/79)

**Responsable:** Marcelo · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.

**Criterios de aceptación**

- Respaldo diario fuera de la instancia, guardando los últimos 7
- Al menos una restauración probada, con su guía
- Los registros se borran a los 14 días y no guardan ubicaciones ni mensajes

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-129** el respaldo de ayer se restaura en una base aparte y tiene los mismos eventos y surtidores | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

### [T-105][Java] Limpieza de datos vencidos · [#85](https://github.com/uniWASD/ChuroViajeInterno/issues/85)

**Responsable:** Antonio · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.

**Criterios de aceptación**

- Una tarea diaria borra eventos, votos y confirmaciones de más de 30 días
- También borra los tokens de renovación vencidos o cerrados
- Nada vigente se borra

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-144** un evento vencido hace 31 días y sus votos se borran; uno vencido hace 29 días se conserva | Prueba automatizada y su salida en la CI |  |

### [T-106][Servidor] Ambiente de pruebas para el simulador · [#86](https://github.com/uniWASD/ChuroViajeInterno/issues/86)

**Responsable:** Marcelo · **Fechas:** 19/11 – 25/11

**Historia de usuario y requisitos**

- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- Base y backend de pruebas separados, con su propio núcleo y subdominio
- Solo ahí están habilitadas las credenciales de prueba
- Se enciende y apaga sin afectar a producción y tiene la CPU limitada

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-145** POST /sesion/prueba funciona en pruebas.dominio y responde 403 en el dominio de producción | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

## Sprint 6.5 (24/11 – 25/11)

2 issues. Corrige la interfaz después de revisarla con el diseño y optimiza la app y la telemetría.

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [T-124][Sprint 6.5] Correcciones de interfaz ([#191](https://github.com/uniWASD/ChuroViajeInterno/issues/191)) | Marcelo | CP-192 a CP-201 |
| [T-125][Sprint 6.5] Optimización de la app y de la telemetría ([#193](https://github.com/uniWASD/ChuroViajeInterno/issues/193)) | Marcelo | CP-202 a CP-208 |

### [T-124][Sprint 6.5] Correcciones de interfaz: hoja del lugar, Cómo llegar en el mapa, tráfico y reporte a 1 km · [#191](https://github.com/uniWASD/ChuroViajeInterno/issues/191)

**Responsable:** Marcelo · **Fechas:** 24/11 – 25/11

**Reglas y decisiones**

- RN-01.5 y P-39 ([CU-01](../../03_des/02_Arquitectura/04_reglas/CU-01_ReportarEventoVial.md)); D-49 y P-06 ([decisiones](../../03_des/02_Arquitectura/08_decisiones_parametros.md)); RN-04.25 ([CU-04](../../03_des/02_Arquitectura/04_reglas/CU-04_RecalcularRuta.md)); RN-05.4 ([CU-05](../../03_des/02_Arquitectura/04_reglas/CU-05_ConsultarDisponibilidadCombustible.md)).

**Criterios de aceptación**

- En el mapa solo queda la campana, y reportar en la posición sigue tomando 3 toques
- Al tocar un lugar se abre su hoja con la distancia, el tiempo, «Notificar», «Ir» y «Cómo llegar»
- «Cómo llegar» se ve en el mismo mapa con «Iniciar» y «Otra parada»
- La ruta se pinta de amarillo o rojo donde hay congestión, y la congestión se ve de donde empieza a donde acaba
- Se puede notificar un evento a 1 km o menos de la posición, en la hoja del diseño, sin imagen ni comentario
- Los surtidores ya no muestran el ícono junto a (i), la hora exacta ni el estado de ANH
- Al iniciar la navegación, la cámara se centra en el conductor

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-192** un reporte a 1 km o menos de la posición se acepta, más lejos se rechaza con `UBICACION_LEJANA` y sin la posición se acepta como antes | Prueba automatizada y su salida en la CI |  |
| **CP-193** `GET /catalogos` trae el radio del reporte (1000 m) | Prueba automatizada y su salida en la CI |  |
| **CP-194** la app no envía un reporte a más de 1 km y lo avisa; a 1 km o menos lo envía con el punto y la posición | Prueba unitaria |  |
| **CP-195** en el mapa solo queda la campana; al tocar un punto o un lugar se abre su hoja con la distancia, el tiempo, «Notificar», «Ir» y «Cómo llegar» | Prueba de widget y video en el teléfono |  |
| **CP-196** «Ir» abre la navegación; «Cómo llegar» dibuja la ruta en el mapa con «Iniciar» y «Otra parada», y una parada nueva recalcula | Prueba de widget y video en el teléfono |  |
| **CP-197** la ruta se pinta de amarillo o rojo donde pasa por una congestión de su mismo sentido | Pruebas de la función y captura en el teléfono |  |
| **CP-198** las cuadras congestionadas seguidas del mismo sentido y nivel se unen en una línea | Pruebas de la función y captura en el teléfono |  |
| **CP-199** la campana abre «Notificar evento» y el reporte se completa en 3 toques, sin imagen ni comentario | Prueba de widget y captura en el teléfono |  |
| **CP-200** los surtidores no muestran el ícono junto a (i), la hora exacta ni el estado de ANH; la distancia lleva el auto y los litros van entre paréntesis | Prueba de widget y captura en el teléfono |  |
| **CP-201** al iniciar la navegación la cámara se centra en el conductor sobre la ruta | Video en el teléfono |  |

### [T-125][Sprint 6.5] Optimización de la app y de la telemetría · [#193](https://github.com/uniWASD/ChuroViajeInterno/issues/193)

**Responsable:** Marcelo · **Fechas:** 25/11

**Reglas y decisiones**

- RN-04.26 y P-40 ([CU-04](../../03_des/02_Arquitectura/04_reglas/CU-04_RecalcularRuta.md)); P-13 ([decisiones](../../03_des/02_Arquitectura/08_decisiones_parametros.md)).

**Criterios de aceptación**

- Al cambiar de pestaña no queda abierto nada de la anterior; el lugar elegido y su ruta se conservan
- En Eventos y Surtidores, tocar el mapa de fondo no elige un punto, y un marcador lleva a la pestaña de su detalle
- La lista de Surtidores se desplaza sin trabarse mientras el GPS cambia
- No quedan marcadores ni líneas de la ruta repetidos en el mapa
- Con el auto quieto y la app abierta siguen llegando lecturas de telemetría
- Los marcadores se ven del mismo tamaño y color que antes
- Acercarse despacio y estacionar no marca congestión; una fila que avanza a tirones sí

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-202** al cambiar de pestaña se cierran la búsqueda, los detalles de evento y surtidor, el surtidor desplegado, «Notificar evento» y la elección de parada; el lugar elegido y su ruta se conservan | Prueba de widget y video en el teléfono |  |
| **CP-203** en Eventos y Surtidores, tocar el mapa de fondo no elige un punto; el marcador de un surtidor lleva a Surtidores y el de un evento, a Eventos | Prueba de widget y video en el teléfono |  |
| **CP-204** la pantalla principal y la lista de Surtidores no se reconstruyen con cada posición del GPS, y la lista se desplaza sin trabarse | Prueba de widget y video en el teléfono |  |
| **CP-205** cada capa del mapa se dibuja de a una vez: al navegar no queda un pedazo de ruta repetido | Prueba unitaria y video en el teléfono |  |
| **CP-206** el mapa y la telemetría comparten una sola lectura del GPS; con el auto quieto llegan lecturas a `POST /telemetria` | Prueba unitaria y salida del registro del servidor |  |
| **CP-207** cada imagen de marcador se registra una sola vez en el mapa y los marcadores se ven igual que antes | Prueba unitaria y captura en el teléfono |  |
| **CP-208** acercarse despacio unos 30 m y estacionar no es congestión; una fila a tirones sí lo es (RN-04.26) | Prueba automatizada y su salida en la CI |  |

## Sprint 7 (26/11 – 30/11)

9 issues · 21 puntos. T-126 y T-127 son correcciones que salieron al revisar los datos de ANH y al probar la congestión en la calle, y no suman puntos. T-128 se agregó el 30/11 (3 puntos).

| Issue | Responsable | Casos de prueba |
| --- | --- | --- |
| [T-101][WhatsApp/LLM] Prueba con mensajes reales ([#77](https://github.com/uniWASD/ChuroViajeInterno/issues/77)) | Franz | CP-127 |
| [T-107][Java] Pruebas de punta a punta ([#88](https://github.com/uniWASD/ChuroViajeInterno/issues/88)) | Jorge y Antonio | CP-149, CP-150, CP-166 |
| [T-108][Simulador] Pruebas de carga y reporte ([#89](https://github.com/uniWASD/ChuroViajeInterno/issues/89)) | Antonio | CP-151, CP-152 |
| [T-109][C++] Rendimiento con la red real de Tarija ([#90](https://github.com/uniWASD/ChuroViajeInterno/issues/90)) | Marcelo | CP-153 |
| [T-110][Servidor] Despliegue final y revisión de seguridad ([#91](https://github.com/uniWASD/ChuroViajeInterno/issues/91)) | Marcelo | CP-154 |
| [T-104][Flutter] Política de privacidad ([#81](https://github.com/uniWASD/ChuroViajeInterno/issues/81)) | Franz | CP-133 |
| [T-126][Java] La fecha de un dato de ANH es desde cuándo dice lo mismo ([#195](https://github.com/uniWASD/ChuroViajeInterno/issues/195)) | Marcelo | CP-209 a CP-212 |
| [T-127][C++] Al pasar una esquina, la lectura se queda en la calle por la que avanza ([#197](https://github.com/uniWASD/ChuroViajeInterno/issues/197)) | Marcelo | CP-213 a CP-215 |
| [T-128][Flutter] Guía por voz en la navegación ([#207](https://github.com/uniWASD/ChuroViajeInterno/issues/207)) | Alex | CP-216 a CP-223 |

### [T-101][WhatsApp/LLM] Prueba con mensajes reales · [#77](https://github.com/uniWASD/ChuroViajeInterno/issues/77)

**Responsable:** Franz · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- HU-08: Como sistema, quiero extraer los mensajes de los grupos de WhatsApp monitoreados e interpretarlos por lotes, para mantener actualizado el estado de los surtidores sin depender de reportes manuales.
- RNF-04: El estado de un surtidor deberá actualizarse en la app en menos de 6 minutos desde que llega el mensaje de WhatsApp.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.

**Criterios de aceptación**

- Muestra de al menos 100 mensajes con la respuesta correcta anotada a mano
- Se mide la precisión del LLM contra un mínimo fijado antes
- Un mensaje llega a la app en menos de 6 minutos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-127** la precisión sobre la muestra anotada alcanza el mínimo que fijó el equipo | Registro de la ejecución del servicio, sin números de teléfono ni nombres |  |

### [T-107][Java] Pruebas de punta a punta · [#88](https://github.com/uniWASD/ChuroViajeInterno/issues/88)

**Responsable:** Jorge y Antonio · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-02: El cálculo de una ruta deberá tardar menos de 3 segundos.
- RNF-03: La lista de surtidores cercanos deberá mostrarse en menos de 3 segundos.

**Criterios de aceptación**

- Una prueba de integración por caso de uso, con la base y el núcleo reales
- Todas las pruebas pasan en GitHub
- Cada fallo encontrado tiene su issue de bug

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-149** un evento reportado por un conductor llega a otro en su siguiente consulta, en menos de 10 segundos (RNF-01) | Prueba automatizada con la medición de tiempos y su salida |  |
| **CP-150** un bloqueo reportado cambia la ruta calculada después entre los mismos puntos | Prueba automatizada y su salida en la CI |  |
| **CP-166** con un ANH falso que informa 0 litros de Gasolina en un surtidor vinculado, GET /surtidores lo muestra agotado con origen ANH; si después ANH responde 503, el dato anterior sigue ahí | Prueba automatizada y su salida en la CI |  |

### [T-108][Simulador] Pruebas de carga y reporte · [#89](https://github.com/uniWASD/ChuroViajeInterno/issues/89)

**Responsable:** Antonio · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- RNF-01: Los eventos reportados deberán aparecer en el mapa de los demás conductores en 5 a 10 segundos como máximo.
- RNF-02: El cálculo de una ruta deberá tardar menos de 3 segundos.
- RNF-03: La lista de surtidores cercanos deberá mostrarse en menos de 3 segundos.
- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- Tres escenarios: carga normal, el doble y creciente hasta saturar
- Se miden los tiempos de eventos (5–10 s), rutas y surtidores (menos de 3 s)
- Si se satura, el backend no se cae; el reporte queda en el repositorio
- Al terminar se borran los datos simulados

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-151** con la carga normal, el 95 % de las rutas responde en menos de 3 segundos | Reporte de la ejecución del simulador |  |
| **CP-152** con la carga creciente, el backend no se cae y la saturación queda registrada | Reporte de la ejecución del simulador |  |

### [T-109][C++] Rendimiento con la red real de Tarija · [#90](https://github.com/uniWASD/ChuroViajeInterno/issues/90)

**Responsable:** Marcelo · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- RNF-02: El cálculo de una ruta deberá tardar menos de 3 segundos.

**Criterios de aceptación**

- La ruta más lenta de 1000 consultas tarda menos de 1 segundo
- En las pruebas de carga el núcleo no se reinicia y su memoria se mantiene estable
- Los parámetros de tráfico quedan revisados con los resultados

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-153** 1000 rutas al azar en la red real, en el servidor, cada una en menos de 1 segundo | Salida de la prueba ejecutada en local con la red real (la red no está en el repositorio) |  |

### [T-110][Servidor] Despliegue final y revisión de seguridad · [#91](https://github.com/uniWASD/ChuroViajeInterno/issues/91)

**Responsable:** Marcelo · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- RNF-08: Solo los conductores que iniciaron sesión con su cuenta de Google podrán usar la app. El simulador y el servicio de WhatsApp entran con credenciales propias.
- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.
- RNF-12: El simulador no deberá dañar los datos reales del sistema.

**Criterios de aceptación**

- La versión de main está desplegada y la app de demostración apunta a ella
- Desde fuera solo responden los puertos 443, 22 y 80
- Sin credenciales de prueba, datos simulados ni secretos en el repositorio
- Política de privacidad publicada y lista de seguridad firmada

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-154** un escaneo de puertos desde fuera solo encuentra el 22 y el 443 (y el 80, que redirige) | Salida del comando de comprobación, sin IPs internas, llaves ni contraseñas |  |

### [T-104][Flutter] Política de privacidad · [#81](https://github.com/uniWASD/ChuroViajeInterno/issues/81)

**Responsable:** Franz · **Fechas:** 26/11 – 30/11

**Historia de usuario y requisitos**

- RNF-10: El sistema no deberá mostrar datos personales, rutas ni ubicaciones de otros usuarios.
- RNF-11: Los mensajes de WhatsApp deberán guardarse sin datos de quien los envió y borrarse después de analizarlos. Al servicio de análisis solo se enviarán el texto y la fecha, con los números de teléfono ocultos.
- RNF-13: La app deberá obtener la ubicación del conductor solo mientras está abierta, nunca en segundo plano, y el conductor podrá quitar el permiso cuando quiera.
- RNF-16: La app deberá tener una política de privacidad que explique qué datos se recogen, cuánto tiempo se guardan y que los mensajes de los grupos de WhatsApp se envían a un servicio de análisis externo.
- RNF-17: El sistema deberá guardar los datos solo el tiempo necesario y no conservar el historial de rutas de los conductores.

**Criterios de aceptación**

- Explica qué datos se recogen, para qué y cuánto tiempo se guardan
- Aclara que los mensajes de los grupos se envían a Gemini y que parte de los datos viene de ANH
- Está publicada en el dominio y se abre desde el inicio de sesión
- Escrita en español claro

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-133** desde la vista Inicio de sesión, sin cuenta, se abre la política y menciona al proveedor del LLM y a ANH | Captura de pantalla |  |

### [T-126][Java] La fecha de un dato de ANH es desde cuándo dice lo mismo · [#195](https://github.com/uniWASD/ChuroViajeInterno/issues/195)

**Responsable:** Marcelo · **Fechas:** 26/11

**Historia de usuario y requisitos**

- HU-07: Como conductor de la app, quiero consultar el estado de disponibilidad de combustible en surtidores cercanos, para evitar dirigirme a uno que esté agotado.
- HU-14: Como sistema, quiero consultar periódicamente la API de ANH Abastecimiento, para mantener actualizado el estado de los surtidores con el saldo y el estado que informa ANH, además de los mensajes de WhatsApp.

**Reglas y decisiones**

- RN-09.13, RN-09.14 y RN-09.17 ([CU-09](../../03_des/02_Arquitectura/04_reglas/CU-09_ConsultarEstadoANH.md)); RN-05.3 ([CU-05](../../03_des/02_Arquitectura/04_reglas/CU-05_ConsultarDisponibilidadCombustible.md)); D-50 ([decisiones](../../03_des/02_Arquitectura/08_decisiones_parametros.md)).

**Criterios de aceptación**

- Si ANH sigue diciendo lo mismo con un `updated_at` nuevo, un aviso de WhatsApp o una confirmación más reciente que el último cambio de ANH es el dato que se muestra
- Si ANH pasa de agotado a disponible (o al revés) o suben sus litros, su dato vuelve a ser el más reciente
- Los litros y el estado de ANH se guardan en cada lectura nueva, aunque la fecha del dato no cambie
- Una lectura con un `updated_at` más viejo que el último aceptado no cambia nada
- La vigencia de 6 horas se sigue contando desde la última lectura

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-209** ANH sigue en 0 litros con un `updated_at` nuevo: la fecha del dato se queda y GET /surtidores muestra el aviso de WhatsApp | Prueba automatizada y su salida en la CI |  |
| **CP-210** ANH pasa de 0 litros a tener saldo: la fecha del dato pasa a su `updated_at` y GET /surtidores muestra el dato de ANH | Prueba automatizada y su salida en la CI |  |
| **CP-211** suben los litros de ANH sin cambiar la disponibilidad: la fecha del dato pasa a su `updated_at` y gana sobre un «se acabó» de WhatsApp anterior | Prueba automatizada y su salida en la CI |  |
| **CP-212** bajan los litros de ANH sin agotarse: se guardan los litros nuevos y la fecha del dato se queda | Prueba automatizada y su salida en la CI |  |

### [T-127][C++] Al pasar una esquina, la lectura se queda en la calle por la que avanza · [#197](https://github.com/uniWASD/ChuroViajeInterno/issues/197)

**Responsable:** Marcelo · **Fechas:** 26/11

**Historia de usuario y requisitos**

- HU-13: Como sistema, quiero recibir la posición de los conductores mientras tienen la app abierta, para calcular su velocidad y detectar congestión sin depender solo de los reportes manuales.

**Reglas y decisiones**

- RN-04.8, RN-04.10 y RN-04.24 ([CU-04](../../03_des/02_Arquitectura/04_reglas/CU-04_RecalcularRuta.md)); P-41 ([parámetros](../../03_des/02_Arquitectura/08_decisiones_parametros.md)).

**Criterios de aceptación**

- A 10 km/h durante 2 minutos por una avenida con cruces cada 85 m, a 4 m del eje, se informa congestión
- Con rumbo, una lectura a 30 m o menos de un tramo alineado con el avance (diferencia de 45° o menos) se asigna a ese tramo, aunque un tramo cruzado esté más cerca
- Doblar a la calle que cruza sigue cortando la racha lenta
- Sin rumbo, la lectura va al tramo más cercano, como antes
- Pasan las pruebas del núcleo que ya existían y la CI está en verde

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-213** a 10 km/h por la avenida, a 0, 2, 4 y 6 m del eje y con cruces cada 85 m, hay congestión en las cuadras recorridas y en ninguna calle que cruza | Prueba automatizada y su salida en la CI |  |
| **CP-214** con el auto a 4 m del eje y 2 m después de la esquina, la lectura va a la avenida; sin rumbo, a la calle que cruza; y hacia el sur, a la calle que cruza | Prueba automatizada y su salida en la CI |  |
| **CP-215** lento a 4 m del eje hasta la esquina y doblando hacia la calle que cruza, la racha se corta y no hay congestión | Prueba automatizada y su salida en la CI |  |

### [T-128][Flutter] Guía por voz en la navegación · [#207](https://github.com/uniWASD/ChuroViajeInterno/issues/207)

**Responsable:** Alex · **Fechas:** 30/11

**Historia de usuario y requisitos**

- HU-05: Como conductor de la app, quiero calcular la ruta vehicular óptima hacia mi destino, para llegar por el camino más eficiente considerando datos viales vigentes.
- HU-06: Como conductor navegando una ruta activa, quiero que el sistema me proponga una ruta alternativa cuando un evento vial afecte mi camino, para evitar demoras sin tener que buscarla yo.
- RNF-13: La app deberá obtener la ubicación del conductor solo mientras está abierta, nunca en segundo plano, y el conductor podrá quitar el permiso cuando quiera.
- RNF-15: Toda la app deberá estar en español.

**Reglas y decisiones**

- RN-03.21 y RN-03.22 ([CU-03](../../03_des/02_Arquitectura/04_reglas/CU-03_CalcularRutaOptima.md)); RN-04.27 ([CU-04](../../03_des/02_Arquitectura/04_reglas/CU-04_RecalcularRuta.md)); D-22, D-51 y P-42 a P-45 ([decisiones y parámetros](../../03_des/02_Arquitectura/08_decisiones_parametros.md)).

**Criterios de aceptación**

- Al empezar, la voz da la primera indicación, y antes de cada giro avisa a unos 200 m y a unos 50 m («Ahora, …»)
- Las distancias van redondeadas y sin decimales, y una calle sin nombre se dice solo con el giro, en la voz y en la pantalla
- Donde se sigue de frente no dice nada, salvo que cambie el nombre de la calle; sin más giros, «Sigue hasta el destino»; al llegar, «Llegaste a tu destino»
- Los avisos de la revisión de la ruta van en una frase corta y una sola vez
- Si el conductor se sale de la ruta, la voz lo dice una vez y no anuncia esquinas hasta que vuelve
- Un botón silencia o activa la voz, y la elección se recuerda
- Solo habla con la app en la pantalla, y funciona sin conexión con la voz en español del teléfono; sin ella, la app lo avisa y navega sin voz
- Las pruebas que ya existían pasan y `flutter analyze` no suma avisos nuevos

| Caso de prueba | Evidencia esperada | Validación |
| --- | --- | --- |
| **CP-216** en una ruta con giros a los dos lados, la primera indicación y, en cada giro, el aviso a 200 m y el de «Ahora», una vez cada uno | Salida de `flutter test` y video con sonido de una navegación en Tarija |  |
| **CP-217** «Sigue derecho por …» donde solo cambia el nombre, «Sigue hasta el destino» y «Llegaste a tu destino» | Salida de `flutter test` y el final del video |  |
| **CP-218** en una calle sin nombre, la voz y la pantalla dicen solo el giro, y las distancias van sin decimales | Salida de `flutter test` |  |
| **CP-219** un accidente reportado desde otro teléfono sobre la ruta se dice en una frase corta, una sola vez | Salida de `flutter test` y video con sonido |  |
| **CP-220** silenciar calla la voz al instante, y sigue silenciada en otra navegación y al reabrir la app | Salida de `flutter test` y video |  |
| **CP-221** en segundo plano no habla, y al volver no repite lo ya dicho | Salida de `flutter test` y video con sonido |  |
| **CP-222** en modo avión, después de iniciar la ruta, la voz sigue guiando; sin voz en español, la app lo avisa y navega sin voz | Video con sonido que muestre el modo avión y salida de `flutter test` |  |
| **CP-223** al pasarse de una esquina y alejarse de la ruta, «Te saliste de la ruta» una vez, y calla hasta volver | Salida de `flutter test` y video con sonido |  |
