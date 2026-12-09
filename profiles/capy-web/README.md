# Imagen `capy-web` — capy en el navegador

Entorno listo que ejecuta **[capy-web](https://github.com/Joacohbc/capy)**: la interfaz de capy (terminales persistentes, agentes, editor, git, Spaces) servida a un navegador desde el contenedor. No compila nada: **cada vez que inicia el contenedor** busca la **última release** de capy (`capy-web-<versión>-linux-<arch>.tar.gz`, estático), y si es más nueva que la instalada la descarga, verifica su `sha256` e instala `capy-web`, `capyd` y la interfaz en `~/.local`. Después levanta la web sola y deja en el log la URL con el token. Sin red arranca con la versión que ya tenga (la imagen trae una preinstalada en el build).

- **Imagen en GHCR:** `ghcr.io/joacohbc/capy-web:latest`
- **Módulos incluidos:** `github-cli`, `cloudflared`
- **Herramientas preinstaladas:** `capy-web`, `capyd` (en `~/.local/bin`) y la interfaz en `~/.local/share/capy/dist`
- **Puerto:** `7474` (dentro del contenedor, solo en `127.0.0.1`)

---

## Inicio rápido

### 1. Registrar y descargar la imagen

```bash
devcontainer-cli image create capy-web --remote ghcr.io/joacohbc/capy-web:latest
devcontainer-cli image pull capy-web
```

### 2. Iniciar el contenedor

```bash
# Contenedor temporal
devcontainer-cli run --image capy-web

# O en un proyecto (las terminales trabajan sobre el workspace montado)
devcontainer-cli workspace init --mode image --image capy-web
devcontainer-cli workspace up
```

### 3. Abrir la web

1. Reenvía el puerto a tu máquina (escucha en `127.0.0.1:7474` de tu lado):
   ```bash
   devcontainer-cli access forward 7474
   ```
2. Copia la URL con el token y ábrela en el navegador:
   ```bash
   devcontainer-cli agent exec -- cat ~/capy-web.url
   ```

**Quien tenga esa URL controla las terminales del contenedor:** no la compartas y no publiques el puerto en `0.0.0.0` del host sin TLS o túnel.

---

## Logs

El servicio escribe todo en un solo log: la versión instalada, la URL con el token y el log de `capyd` (prefijo `[capyd]`).

```bash
devcontainer-cli agent exec -- tail -f ~/.post-script-state/custom-capy-web.sh.log
```

---

## Configuración

Al primer inicio el servicio `capy-web.sh` crea `~/.config/capy-web/web.env` (`0600`) con un token aleatorio fijo, así una pestaña abierta sobrevive a los reinicios. Para cambiar el puerto, regenerar el token o configurar Cloudflare Tunnel (reiniciar el servicio también trae la última versión de capy):

```bash
devcontainer-cli access ssh
~/post-script/custom-setup-capy-web.sh
```

Variables reconocidas por el servicio (en `web.env` o en el entorno del contenedor):

| Variable | Por defecto | Uso |
|---|---|---|
| `CAPY_WEB_PORT` | `7474` | Puerto de `capy-web` |
| `CAPY_WEB_BIND` | `127.0.0.1` | Dirección; `0.0.0.0` solo si publicas el puerto de otra forma y con TLS o túnel |
| `CAPY_WEB_TOKEN` | generado | Token (al menos 16 caracteres `[A-Za-z0-9_-]`) |
| `CF_TUNNEL_TOKEN` | — | Si está, inicia `cloudflared tunnel run` (ruta del túnel a `http://localhost:7474`) |

Para fijar una versión en lugar de la última, define `CAPY_VERSION=v0.18.0` (y `CAPY_REPO` para un fork) en el entorno del contenedor o en `~/.config/capy-web/web.env`.

---

## Qué incluye `capy-web`

La misma interfaz que la app de escritorio: terminales que sobreviven al cierre del navegador (las guarda `capyd`), detección de agentes, editor, explorador, git, búsqueda, Spaces, plugins y mascotas, y subida de imágenes o archivos para agentes. Lo que depende del escritorio (Spaces SSH, notas, actualizaciones) no aparece. Detalle en la [documentación de capy-web](https://github.com/Joacohbc/capy/blob/main/.docs/web.md).
