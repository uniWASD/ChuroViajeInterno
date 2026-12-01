#!/usr/bin/env bash
# T-110 (#91): revisa en el servidor lo que pide 03_des/02_Arquitectura/07_seguridad_privacidad.md, punto por punto.
#
# Uso (como ubuntu):  sudo bash revisar-seguridad.sh [dominio]      (por omisión churoviaje.orelqu.com)
#
# Solo lee: no cambia nada. Cada línea dice OK o REVISAR. No imprime secretos, IPs ni textos de mensajes: de los
# archivos de secretos solo muestra permisos y dueño, y de las variables solo si están o no.
# La salida es la evidencia que va en la lista de comprobación (LISTA_SEGURIDAD.md).

DOMINIO="${1:-churoviaje.orelqu.com}"
REVISAR=0

ok() { echo "   OK       $*"; }
mal() { echo "   REVISAR  $*"; REVISAR=$((REVISAR + 1)); }
si() { if eval "$1"; then ok "$2"; else mal "$2"; fi; }

main() {
  set -uo pipefail
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "Correr con sudo: sudo bash $0 [dominio]" >&2
    exit 1
  fi
  echo "Revisión de seguridad de ChuroViaje · $(date '+%Y-%m-%d %H:%M %Z') · $DOMINIO"

  echo "== 1. Puertos que escuchan fuera de la máquina (solo 22, 80 y 443)"
  local externos
  externos="$(ss -ltnH | awk '{print $4}' | grep -v -E '^(127\.|\[::1\]|\[::ffff:127\.)' | sed -E 's/.*:([0-9]+)$/\1/' | sort -un | tr '\n' ' ')"
  echo "   escuchan: ${externos:-ninguno}"
  local p
  for p in $externos; do
    [[ "$p" == 22 || "$p" == 80 || "$p" == 443 ]] || mal "el puerto $p escucha fuera de 127.0.0.1 ($(ss -ltnpH "sport = :$p" | grep -o 'users:(("[^"]*"' | head -1 | cut -d'"' -f2))"
  done
  [[ -n "$externos" ]] && ok "puertos revisados"
  echo "== 2. Firewall del servidor (iptables): puertos que acepta desde afuera"
  local abiertos
  abiertos="$(iptables -S INPUT 2> /dev/null | grep -- '-j ACCEPT' | grep -o -- '--dport [0-9:]*' | awk '{print $2}' | sort -un | tr '\n' ' ')"
  echo "   acepta: ${abiertos:-ninguno}"
  si "[[ \"${abiertos% }\" == '22 80 443' ]]" "solo 22, 80 y 443"
  si "iptables -S INPUT | tail -n 1 | grep -q -- '-j REJECT'" "la última regla rechaza el resto"

  echo "== 3. SSH solo con llave"
  local sshd
  sshd="$(sshd -T 2> /dev/null)"
  si "grep -qx 'passwordauthentication no' <<< \"\$sshd\"" "sin contraseña"
  si "grep -qx 'kbdinteractiveauthentication no' <<< \"\$sshd\"" "sin teclado interactivo"
  si "grep -qx 'permitrootlogin no' <<< \"\$sshd\"" "root no entra"

  echo "== 4. Base de datos"
  local escucha
  escucha="$(runuser -u postgres -- psql -tAc 'SHOW listen_addresses' 2> /dev/null)"
  si "[[ \"\$escucha\" == localhost || \"\$escucha\" == 127.0.0.1 ]]" "PostgreSQL solo escucha en la máquina ($escucha)"
  local filas
  filas="$(runuser -u postgres -- psql -d churoviaje -tAc "
    SELECT (SELECT count(*) FROM conductor WHERE simulado) + (SELECT count(*) FROM evento_vial WHERE simulado)
         + (SELECT count(*) FROM voto WHERE simulado)" 2> /dev/null)"
  si "[[ \"\$filas\" == 0 ]]" "producción no tiene filas simuladas (${filas:-sin respuesta})"

  echo "== 5. Secretos: solo los lee su servicio"
  local f
  for f in /etc/churoviaje/*.env; do
    [[ -e "$f" ]] || continue
    local modo
    modo="$(stat -c '%a' "$f")"
    si "[[ \"\$modo\" == 600 || \"\$modo\" == 640 || \"\$modo\" == 400 ]]" "$(stat -c '%A %U:%G' "$f") $f"
  done
  si "grep -qx 'SPRING_PROFILES_ACTIVE=prod' /etc/churoviaje/backend.env" "el backend de producción usa el perfil prod"
  si "! grep -q '^SIMULACION_CREDENCIAL=.' /etc/churoviaje/backend.env" "producción no tiene credencial de prueba"
  si "[[ \"\$(readlink -f /home/deploy/ChuroViajeInterno)\" != /etc/* ]] && ! find /home/deploy/ChuroViajeInterno -name '*.env' -not -name '*.example' 2> /dev/null | grep -q ." \
    "el clon del repositorio no tiene archivos .env"

  echo "== 6. Lo que responde desde internet"
  local c
  c="$(curl -s -o /dev/null -w '%{http_code}' "http://$DOMINIO/")"
  si "[[ \$c == 301 ]]" "el 80 solo redirige a HTTPS ($c)"
  # Con una credencial inventada: en prod responde 403 siempre; en un ambiente que las habilita sería 401 (D-48).
  c="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' \
    -d '{"credencial":"revision-de-seguridad-no-es-una-credencial","pruebaId":"revision","usuario":1}' \
    "https://$DOMINIO/sesion/prueba")"
  si "[[ \$c == 403 ]]" "sin sesiones de prueba en producción ($c)"
  c="$(curl -s -o /dev/null -w '%{http_code}' "https://$DOMINIO/v3/api-docs")"
  si "[[ \$c != 200 ]]" "sin documentación OpenAPI pública ($c)"
  c="$(curl -s -o /dev/null -w '%{http_code}' "https://$DOMINIO/catalogos")"
  si "[[ \$c == 401 ]]" "la API pide sesión ($c)"
  c="$(curl -s -o /dev/null -w '%{http_code}' "https://$DOMINIO/privacidad")"
  si "[[ \$c == 200 ]]" "la política de privacidad está publicada ($c)"
  si "curl -sI https://$DOMINIO/ | tr -d '\\r' | grep -qix 'server: nginx'" "Nginx no dice su versión"

  echo "== 7. Servicios"
  si "[[ \$(systemctl is-active churoviaje-backend) == active ]]" "backend activo"
  si "[[ \$(systemctl is-active churoviaje-whatsapp) == active ]]" "servicio de WhatsApp/LLM activo"
  local pid
  pid="$(systemctl show -p MainPID --value churoviaje-whatsapp)"
  si "! ss -ltnupH | grep -q \"pid=\$pid,\"" "el servicio de WhatsApp/LLM no abre puertos"
  echo "   ambiente de pruebas: $(systemctl is-active churoviaje-backend-pruebas) (se enciende solo para las pruebas de carga)"
  si "systemctl is-active --quiet churoviaje-respaldo.timer" "respaldos diarios activos"
  si "systemctl is-active --quiet apt-daily-upgrade.timer" "actualizaciones automáticas de seguridad"
  [[ -e /var/run/reboot-required ]] && mal "hay actualizaciones que piden reiniciar la máquina" || ok "no hay reinicios pendientes"

  echo "== 8. Versión desplegada"
  local actual principal
  actual="$(basename "$(readlink -f /opt/churoviaje/actual)")"
  principal="$(runuser -u deploy -- git -C /home/deploy/ChuroViajeInterno rev-parse --short=7 origin/main 2> /dev/null)"
  echo "   desplegada: $actual · main: ${principal:-sin dato}"
  si "[[ -n \"\$principal\" && \"\$actual\" == *\"\$principal\"* ]]" "la versión desplegada es la de main"

  echo
  if (( REVISAR == 0 )); then
    echo "Resultado: todo OK"
  else
    echo "Resultado: $REVISAR punto(s) para revisar"
  fi
  return $(( REVISAR == 0 ? 0 : 1 ))
}

main "$@"
