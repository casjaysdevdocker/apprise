# Idea

Apprise is a self-hosted REST notification gateway built on the upstream
`caronc/apprise-api` Django application. It bundles nginx, gunicorn, Django,
and the Apprise notification library in one Alpine-based container. Clients
send HTTP requests to port 8000 to deliver notifications through Apprise's
supported services.

## Build flow

1. Start from `casjaysdev/alpine:latest` and copy the repository's `rootfs/`.
2. Install nginx, Python, the Alpine Python packages, and image runtime tools.
3. Run the ordered `rootfs/root/docker/setup/` scripts. `03-files.sh` installs
the nginx and Apprise sample configs; `05-custom.sh` keeps the app-specific
install logic.
4. `05-custom.sh` clones the pinned Apprise API release (`v2.4.0` by default),
creates the `webapp` path expected by this image, adjusts the upstream Gunicorn
socket and Python paths, and installs that release's `requirements.txt`.
5. The final image uses the generated entrypoint and shared runtime helpers.
The numbered Apprise init script prepares persistent paths, checks nginx, and
starts Gunicorn and nginx through `start-apprise`.

## Services

| Component | Path | Role |
| --- | --- | --- |
| Tini | `/usr/bin/tini` | PID 1 and child reaper |
| Entrypoint | `/usr/local/bin/entrypoint.sh` | Loads runtime settings and supervises init scripts |
| Apprise init | `/usr/local/etc/docker/init.d/99-apprise.sh` | Prepares config and starts the web service |
| Launcher | `/usr/local/etc/docker/bin/start-apprise` | Starts Gunicorn, waits for its socket, then execs nginx |
| Gunicorn | `/usr/bin/gunicorn` | Runs the Django WSGI application |
| nginx | `/usr/sbin/nginx` | Reverse proxy on port 8000 |

The launcher uses upstream's `gunicorn.conf.py`, with the socket at
`/run/apprise/gunicorn.sock`. nginx proxies API requests to that Unix socket.
The container healthcheck requests `http://127.0.0.1:8000/status`.

## Persistent paths

| Path | Purpose |
| --- | --- |
| `/config/nginx/` | User-editable nginx configuration seeded from `/etc/nginx/` |
| `/config/apprise/` | Application settings, named notification configs, and persistent application secrets |
| `/config/apprise/store/` | Apprise persistent runtime storage and health state |
| `/config/apprise/attach/` | Notification attachments |
| `/config/apprise/plugin/` | Custom Apprise plugins |
| `/config/apprise/conf.d/` | Optional nginx location overrides |
| `/data/logs/apprise/` | nginx and Gunicorn logs |
| `/run/apprise/gunicorn.sock` | nginx to Gunicorn socket |

The application stores named configs and its web-auth secret under
`APPRISE_CONFIG_DIR=/config/apprise`. `APPRISE_STORAGE_DIR=/config/apprise/store`
holds Apprise persistent runtime state. The sample YAML file is copied to
`/config/apprise/apprise.yml.sample` on first start.

## Runtime settings

| Variable | Default | Purpose |
| --- | --- | --- |
| `APPRISE_ENABLED` | `yes` | Enables the Apprise service |
| `APPRISE_CONFIG_DIR` | `/config/apprise` | Application settings, named configs, and persisted web-auth secret |
| `APPRISE_STORAGE_DIR` | `/config/apprise/store` | Persistent runtime storage and health state |
| `APPRISE_ATTACH_DIR` | `/config/apprise/attach` | Notification attachments |
| `APPRISE_PLUGIN_PATHS` | `/config/apprise/plugin` | Custom plugin search path |
| `APPRISE_WORKER_COUNT` | `4` | Gunicorn worker count |
| `APPRISE_WORKER_TIMEOUT` | `300` | Gunicorn request timeout in seconds |
| `APPRISE_STATEFUL_MODE` | `hash` | Persistence mode for named configs |
| `APPRISE_STATELESS_MODE` | `enabled` | Enables one-shot `/notify` requests |
| `TZ` | `America/New_York` | Container and application timezone |

User overrides belong in `/config/env/apprise.sh`.

## Key files

```text
rootfs/root/docker/setup/05-custom.sh
rootfs/tmp/etc/apprise/apprise.yml.sample
rootfs/tmp/etc/nginx/nginx.conf
rootfs/usr/local/bin/entrypoint.sh
rootfs/usr/local/etc/docker/bin/start-apprise
rootfs/usr/local/etc/docker/functions/entrypoint.sh
rootfs/usr/local/etc/docker/init.d/99-apprise.sh
```
