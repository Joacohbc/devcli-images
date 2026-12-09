#!/usr/bin/env bash
# Instala capy-web + capyd desde la última release de capy (o CAPY_VERSION) en ~/.local:
# binarios en ~/.local/bin y la interfaz en ~/.local/share/capy/dist, donde capy-web la busca.
# Reutiliza el build publicado (tarball estático musl); no compila nada.
#
# - Si ya está instalada esa versión, no hace nada (el servicio lo llama en cada inicio).
# - En el build (DC_SCRIPT_PHASE=build) un fallo no rompe la imagen: el primer inicio la instala.
set -euo pipefail

REPO="${CAPY_REPO:-Joacohbc/capy}"
VERSION="${CAPY_VERSION:-latest}"
BIN_DIR="${HOME}/.local/bin"
SHARE_DIR="${HOME}/.local/share/capy"
DIST_DIR="${SHARE_DIR}/dist"
VERSION_FILE="${SHARE_DIR}/capy-web.version"

# En el build este script corre desde /tmp y no queda en la imagen: se guarda en ~/post-script
# para que el servicio lo use en cada inicio y el asistente pueda forzar una versión.
KEEP="${HOME}/post-script/custom-install-capy-web.sh"
if [ -d "${HOME}/post-script" ] && [ "$(readlink -f "$0")" != "$(readlink -f "${KEEP}" 2>/dev/null || true)" ]; then
  install -m 755 "$0" "${KEEP}"
fi

install_capy_web() {
  local arch api tag name url tmp
  case "$(uname -m)" in
    x86_64 | amd64) arch=x86_64 ;;
    aarch64 | arm64) arch=aarch64 ;;
    *) echo "capy-web: arquitectura no soportada: $(uname -m)" >&2; return 1 ;;
  esac
  if [ "${VERSION}" = "latest" ]; then
    api="https://api.github.com/repos/${REPO}/releases/latest"
  else
    api="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
  fi
  tag=$(curl -fsSL --max-time 20 -H "Accept: application/vnd.github+json" "${api}" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1) || true
  [ -n "${tag}" ] || { echo "capy-web: no se pudo consultar la release ${VERSION} de ${REPO}" >&2; return 1; }

  if [ "$(cat "${VERSION_FILE}" 2>/dev/null || true)" = "${tag}" ] && [ -x "${BIN_DIR}/capy-web" ] && [ -f "${DIST_DIR}/index.html" ]; then
    echo "==> capy-web ${tag} ya es la versión instalada"
    return 0
  fi

  name="capy-web-${tag#v}-linux-${arch}"
  url="https://github.com/${REPO}/releases/download/${tag}/${name}.tar.gz"
  tmp=$(mktemp -d)
  trap 'rm -rf "${tmp}"' RETURN
  echo "==> Descargando ${name} (${tag})"
  curl -fsSL --max-time 300 -o "${tmp}/${name}.tar.gz" "${url}" || { echo "capy-web: ${tag} no publica ${name}.tar.gz" >&2; return 1; }
  curl -fsSL --max-time 60 -o "${tmp}/${name}.tar.gz.sha256" "${url}.sha256"
  (cd "${tmp}" && sha256sum -c "${name}.tar.gz.sha256" >/dev/null) || { echo "capy-web: el checksum no coincide" >&2; return 1; }
  tar -xzf "${tmp}/${name}.tar.gz" -C "${tmp}"

  mkdir -p "${BIN_DIR}" "${SHARE_DIR}"
  for bin in capy-web capyd; do
    install -m 755 "${tmp}/${name}/${bin}" "${BIN_DIR}/.${bin}.new"
    mv -f "${BIN_DIR}/.${bin}.new" "${BIN_DIR}/${bin}"
  done
  rm -rf "${DIST_DIR}.new"
  cp -r "${tmp}/${name}/dist" "${DIST_DIR}.new"
  rm -rf "${DIST_DIR}"
  mv "${DIST_DIR}.new" "${DIST_DIR}"
  printf '%s\n' "${tag}" > "${VERSION_FILE}"
  echo "==> capy-web ${tag} instalado en ${BIN_DIR}"
}

if [ "${DC_SCRIPT_PHASE:-}" = "build" ]; then
  install_capy_web || echo "capy-web: no se instaló en el build; el primer inicio del contenedor la descarga" >&2
else
  install_capy_web
fi
