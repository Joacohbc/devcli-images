#!/usr/bin/env bash
set -euo pipefail

CHROME_BIN="$(command -v chromium || command -v chromium-browser || command -v google-chrome)"
CDP_PORT="${CDP_PORT:-9222}"

if [ -n "${CHROMIUM_PROFILE_DIR:-}" ]; then
  USER_DATA_DIR="${CHROMIUM_PROFILE_DIR}"
  mkdir -p "${USER_DATA_DIR}"
  rm -f "${USER_DATA_DIR}/SingletonLock" "${USER_DATA_DIR}/SingletonSocket" "${USER_DATA_DIR}/SingletonCookie"
else
  USER_DATA_DIR="$(mktemp -d -t chromium-clean-XXXXXX)"
fi
echo "Chromium profile: ${USER_DATA_DIR}"

"${CHROME_BIN}" \
  --headless=new \
  --remote-debugging-port="${CDP_PORT}" \
  --user-data-dir="${USER_DATA_DIR}" \
  --no-sandbox \
  --disable-gpu \
  --disable-dev-shm-usage \
  --remote-allow-origins="*" &
CHROME_PID=$!

cleanup() {
  kill "${CHROME_PID}" 2>/dev/null || true
  if [ -z "${CHROMIUM_PROFILE_DIR:-}" ]; then rm -rf "${USER_DATA_DIR}"; fi
}
trap cleanup EXIT INT TERM

python3 - "${CDP_PORT}" <<'PY'
import asyncio
import socket
import sys

port = int(sys.argv[1])
bind_ip = socket.gethostbyname(socket.gethostname())

if bind_ip.startswith("127."):
    print(f"Loopback hostname ({bind_ip}); skipping TCP proxy", flush=True)
    sys.exit(0)


async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
    try:
        while chunk := await reader.read(65536):
            writer.write(chunk)
            await writer.drain()
    except Exception:
        pass
    finally:
        writer.close()


async def handle(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
    try:
        upstream_reader, upstream_writer = await asyncio.open_connection("127.0.0.1", port)
    except Exception:
        writer.close()
        return
    await asyncio.gather(
        pipe(reader, upstream_writer),
        pipe(upstream_reader, writer),
    )


async def main() -> None:
    server = await asyncio.start_server(handle, bind_ip, port)
    print(f"CDP proxy listening on {bind_ip}:{port} -> 127.0.0.1:{port}", flush=True)
    async with server:
        await server.serve_forever()


asyncio.run(main())
PY

wait "${CHROME_PID}"
