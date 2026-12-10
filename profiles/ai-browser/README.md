# Imagen `ai-browser` — Python + Chromium + Browser Harness MCP + Firecrawl Local

Entorno de desarrollo precompilado con **Chromium headless** y **[Browser Harness](https://pypi.org/project/browser-harness/)** preinstalado y configurado como servidor MCP (`stdio`) para agentes de IA (Claude Code, Antigravity y Cursor), más **[Firecrawl Local](https://github.com/firecrawl/firecrawl/tree/main/apps/local)** sirviendo la API v2 de Firecrawl en el puerto `3002`.

- **Imagen en GHCR:** `ghcr.io/joacohbc/ai-browser:latest`
- **Módulos incluidos:** `github-cli`, `nodejs`, `pnpm`, `python` (`uv`), `chrome` (Chromium multi-arquitectura en `/usr/bin/chromium`), `rust`, `c-cpp`
- **Herramientas preinstaladas:** `browser-harness[mcp]` (instalado vía `uv tool` con Python 3.12) y `firecrawl-local` (instalado vía `cargo install` desde crates.io)

---

## Inicio rápido

### 1. Registrar y descargar la imagen

```bash
devcontainer-cli image create ai-browser --remote ghcr.io/joacohbc/ai-browser:latest
devcontainer-cli image pull ai-browser
```

### 2. Iniciar el contenedor

**Opción A — Contenedor temporal desechable:**

```bash
# Uso interactivo
devcontainer-cli run --image ai-browser

# Uso desde un agente autónomo
devcontainer-cli agent run --image ai-browser
```

**Opción B — Inicializar en un proyecto existente:**

```bash
devcontainer-cli workspace init --mode image --image ai-browser
devcontainer-cli workspace up
```

---

## Solo local: nada sale a la nube

La imagen fija estas variables (`env` del profile y `~/.profile` / `~/.zshenv`):

| Variable | Efecto |
|---|---|
| `FIRECRAWL_CLOUD=off` | Firecrawl Local no deriva búsquedas ni páginas bloqueadas a Firecrawl Cloud; una página bloqueada vuelve con `"blocked": true` |
| `BROWSER_USE_OFFLINE=1` | browser-harness no envía telemetría, feedback ni reportes a Browser Use (además de `browser-harness telemetry disable` en el build) |

No uses `firecrawl-local login`, `browser-harness auth login` ni navegadores cloud.

---

## ¿Qué configura automáticamente al iniciar?

Al arrancar el contenedor por primera vez, el script de inicio (`setup-browser-harness-mcp.sh`) verifica la instalación de `browser-harness`, desactiva la telemetría y genera automáticamente los archivos de configuración MCP en el directorio del workspace:

| Cliente / Agente | Archivo generado | Transporte |
|---|---|---|
| **Claude Code** | `.mcp.json` | `stdio` (`uvx --from browser-harness[mcp] browser-harness-mcp`) |
| **Antigravity** | `.agent/mcp.json` | `stdio` (`uvx --from browser-harness[mcp] browser-harness-mcp`) |
| **Cursor** | `.cursor/mcp.json` | `stdio` (`uvx --from browser-harness[mcp] browser-harness-mcp`) |

De esta manera, cualquier agente que se ejecute dentro del proyecto detecta y utiliza las herramientas de navegación de `browser-harness` sin configuración manual adicional.

### Servicio automático de Chromium CDP (`9222`)

En cada arranque del contenedor, el servicio `chromium-cdp.sh` (`when: service`) levanta:
- `/usr/bin/chromium` en modo `--headless=new` escuchando CDP en `127.0.0.1:9222`.
  - **Por defecto, sesión limpia:** perfil temporal nuevo en cada arranque (sin cookies ni logins), borrado al detenerse.
  - **Perfil fijo:** agregá `export CHROMIUM_PROFILE_DIR=<dir>` (por ejemplo `/home/devuser/.config/chromium`) a `~/.profile` del contenedor y reiniciá con `devcontainer-cli workspace restart`. Va en `~/.profile` porque los scripts `service` arrancan con un login shell limpio y no heredan el `env` del compose.
  - Los agentes deben preguntar sesión limpia vs. perfil determinado antes de lanzar o reconfigurar un Chromium con CDP.
- Un puente TCP liviano en la IP interna (`eth0`) del contenedor (`<IP>:9222` → `127.0.0.1:9222`), permitiendo conectarse tanto vía `devcontainer-cli agent forward 9222` como mediante `compose.ports` (por ejemplo, `"100.x.y.z:9222:9222"` en Tailscale).

### Servicio automático de Firecrawl Local (`3002`)

En cada arranque del contenedor, el servicio `firecrawl-serve.sh` (`when: service`) ejecuta `firecrawl-local serve --port 3002` en `127.0.0.1` con `FIRECRAWL_CLOUD=off`, usando el Chromium del sistema (`FIRECRAWL_CHROME_PATH`) para renderizar páginas con JavaScript.

```bash
# Exponer la API en el host
devcontainer-cli agent forward 3002

curl -s http://localhost:3002/v2/scrape \
  -H 'Content-Type: application/json' \
  -d '{"url": "https://example.com", "formats": ["markdown"]}'
```

También se puede usar como CLI dentro del contenedor:

```bash
devcontainer-cli agent exec -- firecrawl-local scrape https://example.com --markdown
devcontainer-cli agent exec -- firecrawl-local map https://firecrawl.dev
```

Solo responden scrape, crawl, map y batch scrape; el resto de rutas (por ejemplo `/v2/search`) responden `"code": "CLOUD_ONLY"` y nunca se reenvían a Firecrawl Cloud.

---

## Uso dentro del contenedor

### Uso desde CLI

Puedes invocar `browser-harness` directamente dentro del contenedor:

```bash
# Desde una sesión interactiva (devcontainer-cli ssh)
browser-harness --help

# O ejecutando un comando puntual desde el host
devcontainer-cli agent exec -w -- browser-harness --help
```

### Uso de Chromium headless con otras librerías (Playwright / Puppeteer / Selenium)

El binario del sistema se encuentra en `/usr/bin/chromium`. Al no existir servidor gráfico en el contenedor, siempre debe ejecutarse en modo headless (`--headless=new --no-sandbox`).

Si utilizas Playwright, Puppeteer o Selenium en tu propio código, apunta al binario del sistema en lugar de descargar un navegador adicional:

```python
# Ejemplo en Python con Playwright
browser = p.chromium.launch(
    executable_path="/usr/bin/chromium",
     headless=True,
    args=["--no-sandbox"],
)
```

---

## Diagnóstico

Si necesitas verificar el log del script de configuración inicial o del servicio CDP:

```bash
devcontainer-cli agent exec -- cat ~/.post-script-state/90-custom-setup-browser-harness-mcp.sh.log
devcontainer-cli agent exec -- cat ~/.post-script-state/custom-chromium-cdp.sh.log
devcontainer-cli agent exec -- cat ~/.post-script-state/custom-firecrawl-serve.sh.log
```
