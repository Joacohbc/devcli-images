#!/usr/bin/env bash
set -euo pipefail

cargo install --locked firecrawl-local
firecrawl-local --version
