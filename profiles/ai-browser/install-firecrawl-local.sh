#!/usr/bin/env bash
set -euo pipefail

cargo install --locked firecrawl-local
firecrawl-local --version

for rc in "$HOME/.profile" "$HOME/.zshenv"; do
  grep -qs 'FIRECRAWL_CLOUD=off' "$rc" || echo 'export FIRECRAWL_CLOUD=off' >> "$rc"
done
