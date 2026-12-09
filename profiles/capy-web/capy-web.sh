#!/usr/bin/env bash
# Servicio: levanta capy-web al iniciar el contenedor y deja todo en el log del servicio
# (~/.post-script-state/custom-capy-web.sh.log): la URL con el token y el log de capyd.
set -euo pipefail

export PATH="${HOME}/.local/bin:${PATH}"
CONF_DIR="${HOME}/.config/capy-web"
ENV_FILE="${CONF_DIR}/web.env"
URL_FILE="${HOME}/capy-web.url"

umask 077
mkdir -p "${CONF_DIR}"
if [ -f "${ENV_FILE}" ]; then
  set -a
  # shellcheck disable=SC1090
  . "${ENV_FILE}"
  set +a
fi

# En cada inicio: la última release de capy (o CAPY_VERSION), si no es la instalada. Sin red o
# si GitHub falla se arranca con la versión que haya; solo sin ninguna instalada no hay web.
if ! bash "${HOME}/post-script/custom-install-capy-web.sh"; then
  if command -v capy-web >/dev/null 2>&1 && [ -f "${HOME}/.local/share/capy/dist/index.html" ]; then
    echo "==> No se pudo actualizar; se usa la versión instalada"
  else
    echo "capy-web: no hay ninguna versión instalada y no se pudo descargar" >&2
    exit 1
  fi
fi

# Token fijo y persistente (así una pestaña abierta sobrevive a reinicios); se genera una vez.
if [ -z "${CAPY_WEB_TOKEN:-}" ]; then
  CAPY_WEB_TOKEN="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"
  printf 'CAPY_WEB_TOKEN=%s\n' "${CAPY_WEB_TOKEN}" >> "${ENV_FILE}"
  chmod 600 "${ENV_FILE}"
  echo "==> Token generado en ${ENV_FILE}"
fi
export CAPY_WEB_TOKEN
# Dentro del contenedor alcanza con loopback: `devcontainer-cli access forward` llega por SSH.
# CAPY_WEB_BIND=0.0.0.0 solo si se publica el puerto de otra forma (y nunca sin TLS o túnel).
BIND="${CAPY_WEB_BIND:-127.0.0.1}"
PORT="${CAPY_WEB_PORT:-7474}"

printf 'http://127.0.0.1:%s/#token=%s\n' "${PORT}" "${CAPY_WEB_TOKEN}" > "${URL_FILE}"
chmod 600 "${URL_FILE}"

# El log de capyd (lo arranca capy-web) también al log del servicio.
CAPYD_LOG="${XDG_STATE_HOME:-${HOME}/.local/state}/capy/capyd.log"
mkdir -p "$(dirname "${CAPYD_LOG}")"
touch "${CAPYD_LOG}"
tail -n0 -F "${CAPYD_LOG}" 2>/dev/null | sed -u 's/^/[capyd] /' &

# Cloudflare Tunnel opcional (CF_TUNNEL_TOKEN), apuntando a http://localhost:${PORT}.
if [ -n "${CF_TUNNEL_TOKEN:-}" ] && command -v cloudflared >/dev/null 2>&1; then
  STATE_DIR="${HOME}/.post-script-state"
  mkdir -p "${STATE_DIR}"
  pkill -x cloudflared 2>/dev/null || true
  nohup cloudflared tunnel run --token "${CF_TUNNEL_TOKEN}" > "${STATE_DIR}/cloudflared-capy-web.log" 2>&1 &
  echo "==> Cloudflare Tunnel iniciado (log: ${STATE_DIR}/cloudflared-capy-web.log)"
fi

echo "==> capy-web $(cat "${HOME}/.local/share/capy/capy-web.version" 2>/dev/null || echo '?') en ${BIND}:${PORT}"
echo "==> URL (también en ${URL_FILE}): $(cat "${URL_FILE}")"
cd "${HOME}"
exec capy-web --bind "${BIND}" --port "${PORT}"
