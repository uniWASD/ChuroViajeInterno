#!/usr/bin/env bash
# CP-154 (T-110, #91): escaneo de puertos de churoviaje-server DESDE AFUERA, con Nmap (Linux, WSL o macOS).
# Se espera que respondan solo el 22, el 80 (que redirige) y el 443. La salida tapa las direcciones IP.
#
# Uso:  bash escanear-puertos.sh [dominio]       (en Windows, escanear-puertos.ps1)
set -euo pipefail
DOMINIO="${1:-churoviaje.orelqu.com}"
tapar() { sed -E 's/\b[0-9]{1,3}(\.[0-9]{1,3}){3}\b/<IP>/g; s/\b[0-9a-fA-F]{1,4}(:{1,2}[0-9a-fA-F]{0,4}){2,7}/<IP>/g'; }
command -v nmap > /dev/null || { echo "Falta nmap (sudo apt install nmap)" >&2; exit 2; }
echo "Escaneo de puertos de $DOMINIO desde afuera · $(date '+%Y-%m-%d %H:%M')"
salida="$(nmap -Pn -p- -T4 --open "$DOMINIO" 2>&1)"
tapar <<< "$salida"
abiertos="$(grep -oE '^[0-9]+/tcp +open' <<< "$salida" | cut -d/ -f1 | tr '\n' ' ')"
redirige="$(curl -s -o /dev/null -w '%{http_code}' "http://$DOMINIO/")"
echo
echo "Responden: ${abiertos:-ninguno}· el 80 responde $redirige (debe ser 301)"
sobran="$(tr ' ' '\n' <<< "$abiertos" | grep -vxE '22|80|443|' || true)"
if [[ -n "$sobran" ]]; then echo "CP-154 NO pasa: también responden $(tr '\n' ' ' <<< "$sobran")"; exit 1; fi
[[ "$redirige" == 301 ]] && echo "CP-154 pasa: solo 22, 80 (redirige) y 443" || { echo "CP-154 NO pasa: el 80 no redirige"; exit 1; }
