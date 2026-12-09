#!/usr/bin/env bash
# Instala capy-web (con capyd y la interfaz) con el instalador oficial de capy.
set -euo pipefail
curl -fsSL https://raw.githubusercontent.com/Joacohbc/capy/main/install.sh | sh -s -- --web
