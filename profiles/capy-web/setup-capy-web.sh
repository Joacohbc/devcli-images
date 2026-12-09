#!/usr/bin/env bash
# Asistente manual: muestra la URL, permite regenerar el token, cambiar el puerto, actualizar a la
# última versión y configurar Cloudflare Tunnel; después reinicia el servicio.
set -euo pipefail

CONF_DIR="${HOME}/.config/capy-web"
ENV_FILE="${CONF_DIR}/web.env"
umask 077
mkdir -p "${CONF_DIR}"
if [ -f "${ENV_FILE}" ]; then
  set -a
  # shellcheck disable=SC1090
  . "${ENV_FILE}"
  set +a
fi

echo "=== capy-web ==="
echo "Versión instalada: $(cat "${HOME}/.local/share/capy/capy-web.version" 2>/dev/null || echo 'ninguna')"
[ -f "${HOME}/capy-web.url" ] && echo "URL actual: $(cat "${HOME}/capy-web.url")"
echo ""

read -r -p "Puerto [${CAPY_WEB_PORT:-7474}]: " input_port || true
PORT="${input_port:-${CAPY_WEB_PORT:-7474}}"
read -r -p "¿Regenerar el token? (las pestañas abiertas pierden acceso) [y/N]: " regen || true
TOKEN="${CAPY_WEB_TOKEN:-}"
case "${regen}" in y|Y|yes|YES) TOKEN="" ;; esac
read -r -p "Token de Cloudflare Tunnel (CF_TUNNEL_TOKEN, opcional, ruta a http://localhost:${PORT}): " input_cf || true
CF_TOKEN="${input_cf:-${CF_TUNNEL_TOKEN:-}}"
read -r -p "¿Actualizar capy-web a la última versión? [y/N]: " upgrade || true

{
  printf '# Generado por setup-capy-web.sh. Tratar como secreto (0600).\n'
  printf 'CAPY_WEB_PORT=%s\n' "${PORT}"
  [ -n "${TOKEN}" ] && printf 'CAPY_WEB_TOKEN=%s\n' "${TOKEN}"
  [ -n "${CF_TOKEN}" ] && printf 'CF_TUNNEL_TOKEN=%s\n' "${CF_TOKEN}"
} > "${ENV_FILE}"
chmod 600 "${ENV_FILE}"

case "${upgrade}" in
  y|Y|yes|YES) bash "${HOME}/post-script/custom-install-capy-web.sh" ;;
esac

# Reiniciar el servicio: capy-web limpia al recibir SIGTERM (subidas y estado del navegador).
STATE_DIR="${HOME}/.post-script-state"
mkdir -p "${STATE_DIR}"
pkill -x capy-web 2>/dev/null || true
pkill -x cloudflared 2>/dev/null || true
sleep 1
SERVICE_SCRIPT="${HOME}/post-script/services.d/custom-capy-web.sh"
if [ -x "${SERVICE_SCRIPT}" ]; then
  nohup bash -l "${SERVICE_SCRIPT}" > "${STATE_DIR}/custom-capy-web.sh.log" 2>&1 &
  sleep 2
  echo "==> capy-web reiniciado (log: ${STATE_DIR}/custom-capy-web.sh.log)"
fi
[ -f "${HOME}/capy-web.url" ] && echo "URL: $(cat "${HOME}/capy-web.url")"
