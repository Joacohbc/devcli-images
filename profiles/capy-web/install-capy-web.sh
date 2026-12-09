#!/usr/bin/env bash
# Instala capy-web + capyd desde la última release de capy (o CAPY_VERSION) en ~/.local:
# binarios en ~/.local/bin y la interfaz en ~/.local/share/capy/dist, donde capy-web la busca.
# Reutiliza el build publicado (tarball estático musl); no compila nada.
set -euo pipefail

REPO="${CAPY_REPO:-Joacohbc/capy}"
VERSION="${CAPY_VERSION:-latest}"
BIN_DIR="${HOME}/.local/bin"
DIST_DIR="${HOME}/.local/share/capy/dist"

case "$(uname -m)" in
  x86_64 | amd64) ARCH=x86_64 ;;
  aarch64 | arm64) ARCH=aarch64 ;;
  *) echo "capy-web: arquitectura no soportada: $(uname -m)" >&2; exit 1 ;;
esac

if [ "${VERSION}" = "latest" ]; then
  API="https://api.github.com/repos/${REPO}/releases/latest"
else
  API="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
fi
TAG=$(curl -fsSL -H "Accept: application/vnd.github+json" "${API}" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1)
[ -n "${TAG}" ] || { echo "capy-web: no se encontró la release ${VERSION} de ${REPO}" >&2; exit 1; }
NAME="capy-web-${TAG#v}-linux-${ARCH}"
URL="https://github.com/${REPO}/releases/download/${TAG}/${NAME}.tar.gz"

TMP=$(mktemp -d)
trap 'rm -rf "${TMP}"' EXIT
echo "==> Descargando ${NAME} (${TAG})"
curl -fsSL -o "${TMP}/${NAME}.tar.gz" "${URL}"
curl -fsSL -o "${TMP}/${NAME}.tar.gz.sha256" "${URL}.sha256"
(cd "${TMP}" && sha256sum -c "${NAME}.tar.gz.sha256" >/dev/null) || { echo "capy-web: el checksum no coincide" >&2; exit 1; }
tar -xzf "${TMP}/${NAME}.tar.gz" -C "${TMP}"

mkdir -p "${BIN_DIR}" "$(dirname "${DIST_DIR}")"
for bin in capy-web capyd; do
  install -m 755 "${TMP}/${NAME}/${bin}" "${BIN_DIR}/.${bin}.new"
  mv -f "${BIN_DIR}/.${bin}.new" "${BIN_DIR}/${bin}"
done
rm -rf "${DIST_DIR}.new"
cp -r "${TMP}/${NAME}/dist" "${DIST_DIR}.new"
rm -rf "${DIST_DIR}"
mv "${DIST_DIR}.new" "${DIST_DIR}"
printf '%s\n' "${TAG}" > "${HOME}/.local/share/capy/capy-web.version"
echo "==> capy-web ${TAG} instalado en ${BIN_DIR}"

# En el build este script corre desde /tmp y no queda en la imagen: se guarda en ~/post-script
# para que el servicio reinstale si ~/.local llega vacío (volumen) y el asistente pueda actualizar.
KEEP="${HOME}/post-script/custom-install-capy-web.sh"
if [ "$(readlink -f "$0")" != "$(readlink -f "${KEEP}" 2>/dev/null || true)" ] && [ -d "${HOME}/post-script" ]; then
  install -m 755 "$0" "${KEEP}"
fi
