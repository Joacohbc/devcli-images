#!/usr/bin/env bash
# En cada inicio: trae la última versión de capy-web (sin red sigue con la instalada) y la levanta.
# La URL con el token queda en este log (~/.post-script-state/custom-capy-web.sh.log).
curl -fsSL https://raw.githubusercontent.com/Joacohbc/capy/main/install.sh | sh -s -- --web \
  || echo "capy-web: no se pudo actualizar; se usa la versión instalada"
exec "${HOME}/.local/bin/capy-web"
