# Imagen `capy-web` — capy en el navegador

Entorno listo que ejecuta **[capy-web](https://github.com/Joacohbc/capy)**: la interfaz de capy (terminales persistentes, agentes, editor, git, Spaces) servida a un navegador desde el contenedor. Usa el instalador oficial de capy (`install.sh --web`): en el build y en cada inicio trae la última release, y después levanta `capy-web`.

- **Imagen en GHCR:** `ghcr.io/joacohbc/capy-web:latest`
- **Módulos incluidos:** `github-cli`
- **Puerto:** `7474` (dentro del contenedor, en `127.0.0.1`)

---

## Inicio rápido

```bash
# Registrar y descargar la imagen
devcontainer-cli image create capy-web --remote ghcr.io/joacohbc/capy-web:latest
devcontainer-cli image pull capy-web

# Iniciar un contenedor (o: workspace init --mode image --image capy-web && workspace up)
devcontainer-cli run --image capy-web

# Reenviar el puerto a tu máquina (127.0.0.1:7474 de tu lado)
devcontainer-cli access forward 7474

# La URL con el token, en el log del servicio
devcontainer-cli agent exec -- grep token= ~/.post-script-state/custom-capy-web.sh.log
```

Abre esa URL en el navegador. **Quien la tenga controla las terminales del contenedor:** no la compartas. El token cambia en cada inicio del servicio.

## Logs

```bash
devcontainer-cli agent exec -- tail -f ~/.post-script-state/custom-capy-web.sh.log
```

Las opciones de `capy-web` (puerto, token fijo con `CAPY_WEB_TOKEN`, etc.) están en `capy-web --help`; las de `install.sh` (por ejemplo `CAPY_VERSION` para fijar una versión), en el [instalador de capy](https://github.com/Joacohbc/capy/blob/main/install.sh).
