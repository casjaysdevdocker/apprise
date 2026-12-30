#!/usr/bin/env bash
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# casjaysdevdocker/apprise - 05-custom.sh
#   1. Wipe distro defaults under /etc/{nginx,apprise}/* and install our configs.
#   2. Clone the pinned upstream apprise-api Django release.
#   3. Install the release's Python requirements.
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
set -e -o pipefail
[ "$DEBUGGER" = "on" ] && echo "Enabling debugging" && set -x$DEBUGGER_OPTIONS

exitCode=0

APPRISE_API_VERSION="${APPRISE_API_VERSION:-v2.4.0}"
APPRISE_API_REPO="${APPRISE_API_REPO:-https://github.com/caronc/apprise-api}"
APPRISE_API_INSTALL_DIR="/usr/local/share/apprise-api"

echo "Wiping distro defaults and installing optimized configs"
for svc in nginx apprise; do
  src="/tmp/etc/$svc"
  dst="/etc/$svc"
  [ -d "$src" ] || continue
  if [ "$svc" = "nginx" ]; then
    # Preserve mime.types + fastcgi_params from the package; we don't ship them.
    [ -f "$dst/mime.types" ] && cp -f "$dst/mime.types" "/tmp/${svc}_mime.types.preserve" || true
    [ -f "$dst/fastcgi_params" ] && cp -f "$dst/fastcgi_params" "/tmp/${svc}_fastcgi_params.preserve" || true
    [ -f "$dst/scgi_params" ] && cp -f "$dst/scgi_params" "/tmp/${svc}_scgi_params.preserve" || true
    [ -f "$dst/uwsgi_params" ] && cp -f "$dst/uwsgi_params" "/tmp/${svc}_uwsgi_params.preserve" || true
    [ -d "$dst/modules" ] && cp -Rf "$dst/modules" "/tmp/${svc}_modules.preserve" || true
  fi
  rm -Rf "$dst"/*
  mkdir -p "$dst"
  cp -Rf "$src/." "$dst/"
  if [ "$svc" = "nginx" ]; then
    [ -f "/tmp/${svc}_mime.types.preserve" ] && mv -f "/tmp/${svc}_mime.types.preserve" "$dst/mime.types"
    [ -f "/tmp/${svc}_fastcgi_params.preserve" ] && mv -f "/tmp/${svc}_fastcgi_params.preserve" "$dst/fastcgi_params"
    [ -f "/tmp/${svc}_scgi_params.preserve" ] && mv -f "/tmp/${svc}_scgi_params.preserve" "$dst/scgi_params"
    [ -f "/tmp/${svc}_uwsgi_params.preserve" ] && mv -f "/tmp/${svc}_uwsgi_params.preserve" "$dst/uwsgi_params"
    [ -d "/tmp/${svc}_modules.preserve" ] && cp -Rf "/tmp/${svc}_modules.preserve" "$dst/modules" && rm -Rf "/tmp/${svc}_modules.preserve"
  fi
done

echo "Installing apprise-api ${APPRISE_API_VERSION}"
mkdir -p "$(dirname "$APPRISE_API_INSTALL_DIR")"
rm -Rf "$APPRISE_API_INSTALL_DIR"
git clone --depth 1 --branch "$APPRISE_API_VERSION" "$APPRISE_API_REPO" "$APPRISE_API_INSTALL_DIR"
rm -Rf "$APPRISE_API_INSTALL_DIR/.git"

# Upstream keeps the Django app in apprise_api/; expose it at webapp/ for this image.
if [ -d "$APPRISE_API_INSTALL_DIR/apprise_api" ] && [ ! -e "$APPRISE_API_INSTALL_DIR/webapp" ]; then
  ln -sf "apprise_api" "$APPRISE_API_INSTALL_DIR/webapp"
fi

# Sanity check
if [ ! -f "$APPRISE_API_INSTALL_DIR/webapp/manage.py" ] || [ ! -f "$APPRISE_API_INSTALL_DIR/webapp/gunicorn.conf.py" ]; then
  echo "Apprise-API layout unexpected: webapp manage.py or gunicorn.conf.py missing" >&2
  ls -la "$APPRISE_API_INSTALL_DIR" "$APPRISE_API_INSTALL_DIR/webapp" 2>&1 | head -40 >&2
  exit 11
fi

# Patch the upstream paths for this image's runtime layout.
GUNICORN_CONF="$APPRISE_API_INSTALL_DIR/webapp/gunicorn.conf.py"
if [ -f "$GUNICORN_CONF" ]; then
  sed -i 's|/tmp/apprise/gunicorn.sock|/run/apprise/gunicorn.sock|g' "$GUNICORN_CONF"
  sed -i 's|/opt/apprise/webapp|/usr/local/share/apprise-api/webapp|g' "$GUNICORN_CONF"
  echo "Patched gunicorn.conf.py: $GUNICORN_CONF"
fi

echo "Installing temporary build tools for the pinned Python requirements"
pkmgr install build-base python3-dev libstdc++
pip3 install --no-cache-dir --break-system-packages \
  -r "$APPRISE_API_INSTALL_DIR/requirements.txt"
apk del build-base python3-dev

mkdir -p /run/apprise /tmp/apprise
chmod 1777 /tmp/apprise

exit $exitCode
