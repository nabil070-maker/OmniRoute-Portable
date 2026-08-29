#!/usr/bin/env bash
set -euo pipefail

# Note: this script lives in scripts/, so root is one level up
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME="$ROOT/runtime/linux"
APP="$ROOT/app"
DATA="$ROOT/data"

export PATH="$RUNTIME/bin:$PATH"
export HOME="$DATA"
export XDG_CONFIG_HOME="$DATA/config"
export XDG_DATA_HOME="$DATA/share"
export XDG_CACHE_HOME="$DATA/cache"
export NPM_CONFIG_CACHE="$DATA/npm-cache"
export NPM_CONFIG_PREFIX="$APP"

# Security: require an API key on /v1/* so a stray device on the
# network can't spend your provider credits
export REQUIRE_API_KEY="true"

mkdir -p "$DATA" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"

NODE_VERSION="24.20.0"   # bump this line manually for a newer LTS

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64) NODE_ARCH="x64" ;;
  aarch64|arm64) NODE_ARCH="arm64" ;;
  *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
esac

if [ ! -x "$RUNTIME/bin/node" ]; then
    echo "[First run] Fetching Node.js v$NODE_VERSION ($NODE_ARCH)..."
    mkdir -p "$RUNTIME"
    curl -fsSL "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-$NODE_ARCH.tar.xz" -o /tmp/node.tar.xz
    tar -xJf /tmp/node.tar.xz -C /tmp
    cp -r "/tmp/node-v$NODE_VERSION-linux-$NODE_ARCH/"* "$RUNTIME/"
    rm -rf /tmp/node.tar.xz "/tmp/node-v$NODE_VERSION-linux-$NODE_ARCH"
fi

if [ ! -d "$APP/node_modules/omniroute" ]; then
    echo "[First run] Installing OmniRoute (pulls ~2GB, a few minutes)..."
    mkdir -p "$APP"
    npm install omniroute --no-audit --no-fund --prefix "$APP"
fi

echo "Starting OmniRoute at http://localhost:20128"
"$RUNTIME/bin/node" "$APP/node_modules/omniroute/bin/omniroute.mjs"