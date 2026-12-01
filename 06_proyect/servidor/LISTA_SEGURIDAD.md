# Lista de comprobación de seguridad (T-110, #91)

Revisión de cierre de la Construcción contra [07_seguridad_privacidad.md](../../03_des/02_Arquitectura/07_seguridad_privacidad.md). Se llena en el servidor con la versión de `main` desplegada, y la firma quien la revisó.

Los resultados de la columna «Resultado» salen de:

- **A:** `sudo bash 06_proyect/servidor/scripts/revisar-seguridad.sh`, en el servidor. Solo lee y no imprime secretos ni IPs.
- **B:** `escanear-puertos.ps1` (Windows) o `escanear-puertos.sh`, desde una laptop **fuera** del servidor (CP-154).
- **C:** `python3 06_proyect/servidor/scripts/buscar-secretos.py`, en un clon con todas las ramas.

## Despliegue final

1. Fusionar `develop` en `main` con un PR, con la CI en verde.
2. En el servidor: `sudo -iu deploy bash /home/deploy/ChuroViajeInterno/06_proyect/servidor/scripts/desplegar.sh main`.
3. Publicar la política de privacidad, si todavía no está: `sudo bash .../publicar-privacidad.sh` (T-104).
4. Compilar la app de demostración apuntando a producción:
   `flutter build apk --release --dart-define=APP_ENV=production --dart-define=API_URL_PROD=https://churoviaje.orelqu.com --dart-define=MAPBOX_ACCESS_TOKEN=<pk...> --dart-define=GOOGLE_SERVER_CLIENT_ID=<...>`.
5. Correr A, B y C, y llenar la tabla.

## Lista

| # | Qué se comprueba | Cómo | Resultado |
| --- | --- | --- | --- |
| 1 | La versión desplegada es la de `main` | A, sección 8 | **OK:** corre la versión `20261201-011329-a464a8a`, el merge del PR #209 (`main` en `a464a8a`) |
| 2 | La app de demostración apunta a `https://churoviaje.orelqu.com` | Se abre la app y se inicia sesión | **OK:** la APK de demostración se compiló contra producción; se probó en el teléfono, inicia sesión y funciona |
| 3 | Desde afuera solo responden el 22, el 80 (que redirige) y el 443; el ambiente de pruebas (8090, 8091) y la base (5432) no responden | B (CP-154) | **OK (CP-154):** desde la red de datos del celular solo responden el 22, el 80 (301) y el 443; el 25, el 5432, el 8080, el 8081, el 8090 y el 8091 salen `filtered`. Ver la nota 3 |
| 4 | Dentro de la máquina, solo SSH y Nginx escuchan hacia afuera; el backend, la salud, el ambiente de pruebas y PostgreSQL escuchan en `127.0.0.1` | A, secciones 1 y 4 | **OK:** escuchan hacia afuera solo el 22, el 80 y el 443; PostgreSQL escucha en `localhost` |
| 5 | El firewall del servidor acepta solo 22, 80 y 443 y rechaza el resto | A, sección 2 | **OK:** acepta 22, 80 y 443, y la última regla rechaza el resto |
| 6 | SSH solo con llave, sin contraseña y sin root | A, sección 3 | **OK:** sin contraseña, sin teclado interactivo y sin root |
| 7 | En producción no hay sesiones de prueba ni modo demostración (D-48): `POST /sesion/prueba` responde 403 y `backend.env` no tiene `SIMULACION_CREDENCIAL` | A, secciones 5 y 6 | **OK:** `POST /sesion/prueba` responde 403; producción usa el perfil `prod` y no tiene `SIMULACION_CREDENCIAL` |
| 8 | Swagger y `/v3/api-docs` no responden en producción | A, sección 6 | **OK:** `/v3/api-docs` responde 404 |
| 9 | La base de producción no tiene ninguna fila marcada como simulada | A, sección 4 | **OK:** 0 filas simuladas |
| 10 | Los archivos de secretos (`/etc/churoviaje/*.env`) solo los lee su servicio | A, sección 5 | **OK:** los cuatro `.env` tienen permisos `600`, y cada uno es de su servicio (o de root, el de los respaldos) |
| 11 | El servicio de WhatsApp/LLM no abre puertos | A, sección 7 | **OK:** activo y sin puertos abiertos |
| 12 | Ningún secreto en el repositorio, en todo el historial | C | **OK el 30/11/2026:** 414 commits de 118 ramas, ningún hallazgo (la revisión del 28/11 había dado 377 commits de 98 ramas). Ver la nota 1 |
| 13 | El repositorio no expone datos personales | Revisión de `05_pro` | **PENDIENTE (decisión del equipo, 30/11/2026):** los chats ya no tienen datos personales en `develop` ni en `main`, pero siguen en el historial de git. Ver la nota 2 |
| 14 | La política de privacidad está publicada en el dominio | A, sección 6 | **OK:** `https://churoviaje.orelqu.com/privacidad` responde 200 |
| 15 | Respaldos diarios y actualizaciones automáticas de seguridad activos | A, sección 7 | **OK:** el timer de respaldos y el de actualizaciones están activos. El reinicio del 01/12 aplicó el kernel `linux-image-7.0.0-1017-oracle` y `linux-base` |
| 16 | Los registros no guardan ubicaciones, consultas de URL ni textos de mensajes | `configurar-registros.sh` (T-103) ya aplicado; revisar las últimas líneas de `/var/log/nginx/access.log` | **OK:** en las 122 líneas de `/var/log/nginx/access.log`, 0 tienen la consulta de la URL y 0 tienen la IP completa |

**Nota 1.** `buscar-secretos.py` revisa cada línea agregada en la historia de todas las ramas. Busca claves de Google y Gemini, llaves privadas, tokens de GitHub, JWT firmados, tokens secretos de Mapbox y credenciales asignadas con un valor que parece aleatorio. También se buscaron archivos `.env`, `creds.json`, llaves, almacenes de certificados y `google-services.json`: solo hay `.env.example`, con valores vacíos o de ejemplo. En el PR #173, Franz pidió rotar «credenciales previamente expuestas». No están en el historial de git, así que se expusieron por otro lado (un chat o un ZIP), y rotarlas sigue siendo lo correcto.

**Nota 2.** **Decisión del 30/11/2026: queda pendiente.** El equipo decidió no reescribir el historial ni cambiar la visibilidad del repositorio en este cierre. El repositorio es público, y `05_pro/PruebaClasificacion/Chats` tenía los chats exportados tal cual: unas 4.700 líneas con el número de teléfono de cada remitente (cerca de 540 remitentes distintos), nombres en los avisos del grupo y, dentro de un ZIP, la tarjeta de contacto de una persona. La rama de #91 los reemplaza por copias sin datos personales: cada remitente es «Persona N», los teléfonos son `[número]` y no cambia ninguna línea, porque `V2__surtidores_tarija.sql` cita líneas de `Chat1.txt`. También borra los dos ZIP, que eran copias de los mismos chats. **Los datos siguen en el historial de git.** Para sacarlos de ahí hay que reescribir el historial (por ejemplo con `git filter-repo`) y hacer un push forzado de todas las ramas, o dejar el repositorio privado. Cuando el equipo lo retome, las dos salidas siguen siendo esas.

**Nota 3.** En el primer escaneo, desde la red de la casa, el puerto 25 salió `open`. Nmap identificó al que respondía como `smtp-proxy ISP SMTP block`. En esa red, `Test-NetConnection 1.1.1.1 -Port 25` también da `True`, aunque esa IP no tiene correo. Es el proveedor de internet, que intercepta el puerto 25 a la salida, no el servidor: adentro nada escucha en el 25 y el firewall no lo acepta (puntos 4 y 5). Desde los datos del celular, el 25 sale `filtered`.

**Antes de firmar:** la revisión A se corrió dos veces el 01/12/2026. La primera dio un solo punto para revisar: actualizaciones que pedían reiniciar la máquina. Se reinició, y la segunda dio «Resultado: todo OK».

## Firma

| | |
| --- | --- |
| Revisó |Marcelo Quiroga|
| Fecha | 30/11/2026 (01/12/2026 01:16 UTC en el servidor) |
| Versión de `main` revisada | `a464a8a` (merge del PR #209), desplegada como `20261201-011329-a464a8a` |
| Puntos pendientes | Punto 13: los chats con datos personales siguen en el historial de git (nota 2) |
