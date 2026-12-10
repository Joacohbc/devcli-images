#!/usr/bin/env bash
set -euo pipefail

uv tool install --python 3.12 --upgrade "browser-harness[mcp]"
browser-harness telemetry disable

for rc in "$HOME/.profile" "$HOME/.zshenv"; do
  grep -qs 'BROWSER_USE_OFFLINE=1' "$rc" || echo 'export BROWSER_USE_OFFLINE=1' >> "$rc"
done
