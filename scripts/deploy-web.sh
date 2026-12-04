#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEB_DIR="$ROOT_DIR/website"
ASSETS_DIR="$WEB_DIR/public/assets"
DOWNLOADS_DIR="$WEB_DIR/public/downloads"

mkdir -p "$ASSETS_DIR" "$DOWNLOADS_DIR"

if [[ -f "$ROOT_DIR/Resources/AppIcon.png" ]]; then
    cp "$ROOT_DIR/Resources/AppIcon.png" "$ASSETS_DIR/app-icon.png"
    sips -z 64 64 "$ROOT_DIR/Resources/AppIcon.png" --out "$WEB_DIR/public/favicon.png" >/dev/null
fi

if [[ -f "$ROOT_DIR/dist/IdasenDesk.dmg" ]]; then
    cp "$ROOT_DIR/dist/IdasenDesk.dmg" "$DOWNLOADS_DIR/IdasenDesk.dmg"
else
    echo "Warning: dist/IdasenDesk.dmg not found. Build and notarize it before deploying." >&2
    exit 1
fi

echo "Deploying IdasenDesk website to Cloudflare Workers..."
cd "$WEB_DIR"
wrangler deploy
