#!/usr/bin/env bash
# CP-127 (T-101, #77): mide el LLM con la muestra anotada de 05_pro/PruebaAnalisisLLM, en el servidor, donde vive la
# clave de Gemini. La clave y la credencial de servicio no salen del servidor ni aparecen en la línea de comandos.
#
# Uso (como ubuntu, con sudo, con el backend y la rama de #77 desplegados):
#   sudo bash /home/deploy/ChuroViajeInterno/06_proyect/servidor/scripts/medir-llm.sh [--lote 20]
#
# Lee LLM_API_KEY, LLM_MODEL y SERVICE_TOKEN de /etc/churoviaje/whatsapp.env y corre la medición como deploy, con el
# catálogo del backend (GET /monitoreo/surtidores). El reporte (sin textos de mensajes) queda en
# /home/deploy/medicion-llm; después se copia a 05_pro/PruebaAnalisisLLM/resultados.

main() {
  set -euo pipefail
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "Correr con sudo: sudo bash $0 ..." >&2
    exit 1
  fi
  local repo="/home/deploy/ChuroViajeInterno" env="/etc/churoviaje/whatsapp.env"
  LLM_API_KEY="$(grep -E '^LLM_API_KEY=' "$env" | cut -d= -f2-)"
  LLM_MODEL="$(grep -E '^LLM_MODEL=' "$env" | cut -d= -f2- || true)"
  SERVICE_TOKEN="$(grep -E '^SERVICE_TOKEN=' "$env" | cut -d= -f2-)"
  export LLM_API_KEY LLM_MODEL SERVICE_TOKEN
  install -d -o deploy -g deploy -m 750 /home/deploy/medicion-llm
  cd "$repo/05_pro/PruebaAnalisisLLM"
  runuser -u deploy -w LLM_API_KEY,LLM_MODEL,SERVICE_TOKEN -- node medir_precision.mjs \
    --backend http://127.0.0.1:8080 --salida /home/deploy/medicion-llm "$@"
}

main "$@"
