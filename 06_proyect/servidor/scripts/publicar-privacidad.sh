#!/usr/bin/env bash
# Publica la política de privacidad (T-104, #81) en https://churoviaje.orelqu.com/privacidad.
#
# Uso (como ubuntu, con sudo, después de desplegar la rama que la trae):
#   sudo bash /home/deploy/ChuroViajeInterno/06_proyect/servidor/scripts/publicar-privacidad.sh
#
# Qué hace:
#   1. Copia web/privacidad/index.html del clon de deploy a /var/www/churoviaje/privacidad/.
#   2. Si el sitio de Nginx todavía no la sirve, agrega el bloque «location = /privacidad»
#      antes del «location /» del servidor HTTPS. Antes guarda una copia del sitio.
#   3. Comprueba la configuración con nginx -t y recarga Nginx. Si nginx -t falla, deja el sitio como estaba.
#
# La página es estática: Nginx la entrega sin pasar por el backend. Correrlo otra vez solo actualiza la página.
set -euo pipefail

REPO="${REPO:-/home/deploy/ChuroViajeInterno}"
ORIGEN="$REPO/06_proyect/servidor/web/privacidad/index.html"
DESTINO="${DESTINO:-/var/www/churoviaje/privacidad}"
SITIO="${SITIO:-/etc/nginx/sites-available/churoviaje}"
MARCA="# T-104 (#81): política de privacidad"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Correr con sudo: sudo bash $0" >&2
  exit 1
fi
[[ -f "$ORIGEN" ]] || { echo "No está $ORIGEN: ¿se desplegó la rama de #81?" >&2; exit 1; }

install -d -o root -g root -m 755 "$DESTINO"
install -o root -g root -m 644 "$ORIGEN" "$DESTINO/index.html"
echo "Página copiada a $DESTINO/index.html"

if grep -qF "$MARCA" "$SITIO"; then
  echo "El sitio de Nginx ya sirve /privacidad"
else
  copia="$SITIO.antes-privacidad.$(date +%Y%m%d%H%M%S)"
  cp -p "$SITIO" "$copia"
  # El bloque va antes del primer «location /» (el del servidor HTTPS, que pasa todo al backend).
  python3 - "$SITIO" "$MARCA" "$DESTINO/index.html" <<'EOF'
import sys
sitio, marca, archivo = sys.argv[1:]
texto = open(sitio, encoding="utf-8").read()
bloque = (f"    {marca}, una página estática que no pasa por el backend.\n"
          "    location = /privacidad {\n"
          f"        alias {archivo};\n"
          "        default_type text/html;\n"
          "        charset utf-8;\n"
          "        add_header Cache-Control \"public, max-age=3600\";\n"
          "    }\n\n")
i = texto.find("    location / {")
if i < 0:
    sys.exit("No encontré «location /» en el sitio: agrega el bloque a mano (ver nginx/churoviaje.conf)")
open(sitio, "w", encoding="utf-8").write(texto[:i] + bloque + texto[i:])
EOF
  if ! nginx -t; then
    cp -p "$copia" "$SITIO"
    echo "nginx -t falló: el sitio quedó como estaba ($copia)" >&2
    exit 1
  fi
  echo "Bloque /privacidad agregado al sitio (copia anterior en $copia)"
fi

nginx -t
systemctl reload nginx
echo "Listo: https://churoviaje.orelqu.com/privacidad"
