#!/usr/bin/env bash
set -euo pipefail

export FIRECRAWL_CLOUD=off

chrome_path="$(command -v chromium || command -v chromium-browser || command -v google-chrome || true)"
[ -n "$chrome_path" ] && export FIRECRAWL_CHROME_PATH="$chrome_path"

exec firecrawl-local serve --port 3002
