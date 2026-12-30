# Apprise image plan

This file records the image's current layout and runtime contract.

## Service intent

Run the upstream `caronc/apprise-api` Django application as a self-hosted REST
notification gateway. nginx listens on port 8000 and proxies to Gunicorn over
a Unix socket. The image bundles Python, Django, Gunicorn, nginx, and Apprise's
notification backends.

## Upstream source and Python dependencies

`rootfs/root/docker/setup/05-custom.sh` installs the upstream `v2.4.0` release
from `https://github.com/caronc/apprise-api` by default. The build argument
`APPRISE_API_VERSION` can select another tag. The source checkout is stored at
`/usr/local/share/apprise-api`; `webapp` points to its `apprise_api/` directory.

The build installs the release's `requirements.txt` with pip. The requirements
pin Apprise to 2.4.0 and declare the Django, Gunicorn, gevent, provider, and
notification-service dependencies. A dependency install failure fails the
image build.

## Runtime paths

| Path | Owner or use |
| --- | --- |
| `/etc/nginx/` | Packaged nginx configuration |
| `/config/nginx/` | Persistent, user-editable nginx configuration |
| `/config/apprise/` | Persistent Apprise settings, named configs, and application secrets (`APPRISE_CONFIG_DIR`) |
| `/config/apprise/store/` | Persistent runtime storage and health state (`APPRISE_STORAGE_DIR`) |
| `/config/apprise/attach/` | Notification attachments (`APPRISE_ATTACH_DIR`) |
| `/config/apprise/plugin/` | Custom plugins (`APPRISE_PLUGIN_PATHS`) |
| `/config/apprise/conf.d/` | Optional nginx location overrides |
| `/data/apprise/` | Application data path |
| `/data/logs/apprise/` | nginx and Gunicorn logs |
| `/run/apprise/gunicorn.sock` | Private nginx to Gunicorn socket |
| `/tmp/apprise/` | nginx temporary files |

`APPRISE_CONFIG_DIR` defaults to `/config/apprise` and holds named configs and
the persistent web-auth secret. `APPRISE_STORAGE_DIR` defaults to
`/config/apprise/store` for persistent runtime state. The sample config is
copied from `/etc/apprise/apprise.yml.sample` into the config directory on
first start.

## Service script

`rootfs/usr/local/etc/docker/init.d/99-apprise.sh` is generated from the
current `other/start-service` template and then customized for this app. It
sets `SERVICE_NAME=apprise`, `SERVICE_STOP_SIGNAL=TERM`, port 8000, and the
`start-apprise` command. Its local hooks prepare persistent directories, export
Apprise paths, and run `nginx -t` before service startup. It does not load
`/root/env.sh` or `/usr/local/etc/docker/env/`.

The launcher starts Gunicorn using the upstream config file, waits up to 30
seconds for `/run/apprise/gunicorn.sock`, sets socket access for nginx, and
execs nginx in the foreground. Gunicorn worker settings come from
`APPRISE_WORKER_COUNT` and `APPRISE_WORKER_TIMEOUT`.

## Configuration files

- `rootfs/tmp/etc/nginx/nginx.conf` defines the nginx reverse proxy on port
  8000, `/status` health routing, static assets, and optional location
  overrides from `/config/apprise/conf.d/`.
- `rootfs/tmp/etc/apprise/apprise.yml.sample` is copied to the persistent
  config directory on first start.
- `rootfs/root/docker/setup/05-custom.sh` preserves packaged nginx support
  files, installs the pinned upstream source, and installs its Python
  requirements.

## Image build settings

`.env.scripts` sets `SERVICE_PORT` and `EXPOSE_PORTS` to `8000`, uses the Alpine
image template, and records `APPRISE_API_VERSION=v2.4.0`. `Dockerfile` is
regenerated with `gen-dockerfile --update` in a temporary project copy; the
app-specific `APPRISE_API_VERSION` build argument and source-install logic stay
in this repository.

## Verification

- Built `linux/amd64` and `linux/arm64` images from the pinned upstream release.
- Started the amd64 image; the container became healthy, and `/` and `/status`
  returned HTTP 200.
- Confirmed nginx config validation, Django system checks, runtime imports, and
  the four Gunicorn workers.
- Saved a named config through `/add`, rebuilt and restarted the container,
  `/cfg/apprise-codex` returned HTTP 200; a named notification reached the
  saved config and returned HTTP 424 from the dummy `json://localhost` target.
- Stateless notification requests also returned HTTP 424 because the dummy
  target has no receiver; the API handled both request modes.
