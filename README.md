## Welcome to apprise

REST API gateway for the [apprise](https://github.com/caronc/apprise)
notification library. POST a notification to `http://<host>:8000/notify` (or
`/notify/<key>` for stateful configs) and apprise fans it out to dozens of
notification services (Discord, Slack, Telegram, Pushover, email, MQTT, ...).

This image bundles **nginx + gunicorn + Django + apprise-api** on top of Alpine.

### Ports

| Port | Purpose |
|------|---------|
| 8000 | Apprise REST API + web UI |

### Volumes

| Path | Purpose |
|------|---------|
| `/config` | Apprise settings, named configs and secrets (`/config/apprise/`), runtime storage (`/config/apprise/store/`), nginx config and service overrides |
| `/data`   | nginx and Gunicorn logs (`/data/logs/apprise/`), app data |

## Install my system scripts

```shell
 sudo bash -c "$(curl -q -LSsf "https://github.com/systemmgr/installer/raw/main/install.sh")"
 sudo systemmgr --config && sudo systemmgr install scripts
```

## Automatic install/update

```shell
dockermgr update apprise
```

## Install and run container

```shell
mkdir -p "$HOME/docker/apprise/config" "$HOME/docker/apprise/data"
docker run -d \
  --restart unless-stopped \
  --privileged \
  --name apprise \
  --hostname apprise \
  -e TZ="${TZ:-America/New_York}" \
  -v "$HOME/docker/apprise/config:/config" \
  -v "$HOME/docker/apprise/data:/data" \
  -p 8000:8000 \
  casjaysdevdocker/apprise:latest
```

## via docker-compose

```yaml
services:
  apprise:
    image: casjaysdevdocker/apprise:latest
    container_name: apprise
    hostname: apprise
    environment:
      TZ: America/New_York
    volumes:
      - ./config:/config
      - ./data:/data
    ports:
      - "8000:8000"
    restart: unless-stopped
    privileged: true
```

## First-run usage

1. Visit `http://localhost:8000/` to see the apprise-api welcome UI.
2. Save a stateful config (a named bundle of notification URLs):
   ```shell
   curl -X POST http://localhost:8000/add/mykey -d 'urls=mailto://user:pass@gmail.com'
   ```
3. Send a notification through it:
   ```shell
   curl -X POST http://localhost:8000/notify/mykey -d 'body=hello&title=test'
   ```
4. One-shot stateless notify (no saved config):
   ```shell
   curl -X POST http://localhost:8000/notify -d 'urls=json://localhost&body=hi&title=test'
   ```

## Useful environment variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `TZ` | `America/New_York` | Timezone for log timestamps |
| `APPRISE_ENABLED` | `yes` | Enables the Apprise service |
| `APPRISE_CONFIG_DIR` | `/config/apprise` | Application settings, named configs and persisted web-auth secret |
| `APPRISE_STORAGE_DIR` | `/config/apprise/store` | Persistent runtime storage and health state |
| `APPRISE_ATTACH_DIR` | `/config/apprise/attach` | Notification attachments |
| `APPRISE_PLUGIN_PATHS` | `/config/apprise/plugin` | Custom plugin search path |
| `APPRISE_WORKER_COUNT` | `4` | Gunicorn worker count |
| `APPRISE_WORKER_TIMEOUT` | `300` | Gunicorn worker timeout in seconds |
| `APPRISE_STATEFUL_MODE` | `hash` | Persistence mode for named configs (`hash`, `simple`, or `disabled`) |
| `APPRISE_STATELESS_MODE` | `enabled` | Enables one-shot `/notify` requests |
  
## Get source files  
  
```shell
dockermgr download src casjaysdevdocker/apprise
```
  
OR
  
```shell
git clone "https://github.com/casjaysdevdocker/apprise" "$HOME/Projects/github/casjaysdevdocker/apprise"
```
  
## Build container

```shell
docker build --platform linux/amd64 --tag local/apprise:latest .
```
  
## Authors  
  
🤖 casjay: [Github](https://github.com/casjay) 🤖  
⛵ casjaysdevdocker: [Github](https://github.com/casjaysdevdocker) [Docker](https://hub.docker.com/u/casjaysdevdocker) ⛵  
