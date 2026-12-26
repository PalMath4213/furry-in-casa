#!/usr/bin/env bash
# Crea app/pronti/FurryInCasa-VERSIONE.flatpak: una finestra (Electron) che apre il gioco online.
# Va rifatto solo se cambia qualcosa in questa cartella: il gioco si aggiorna da solo.
# Servono: curl, unzip e flatpak con org.freedesktop.Platform 25.08.
set -euo pipefail
ID=org.palmath.FurryInCasa
RUNTIME=25.08
ELECTRON=45.8.2
SHA=fac4e412c83c71d4fe78c098aba46486db84e76e7511bce28dfe914ee2c737a3
qui="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
VERSIONE="$(sed -n 's/.*"version": "\(.*\)".*/\1/p' "$qui/package.json")"
[ -n "$VERSIONE" ]
cache="${XDG_CACHE_HOME:-$HOME/.cache}"
zip="$(find "$cache/electron" -name "electron-v$ELECTRON-linux-x64.zip" -print -quit 2>/dev/null || true)"
if [ -z "$zip" ]; then
  zip="$cache/electron/electron-v$ELECTRON-linux-x64.zip"
  mkdir -p "$cache/electron"
  curl -fL --retry 3 -sS -o "$zip" "https://github.com/electron/electron/releases/download/v$ELECTRON/electron-v$ELECTRON-linux-x64.zip"
fi
echo "$SHA  $zip" | sha256sum -c --quiet
work="$(mktemp -d -p "$cache")"
trap 'rm -rf -- "${work:?}"' EXIT
mkdir -p "$qui/pronti"

d="$work/flatpak"
flatpak build-init "$d" $ID org.freedesktop.Platform org.freedesktop.Platform $RUNTIME
f="$d/files"
mkdir -p "$f"/{bin,electron,share/applications,share/icons/hicolor/{192x192,512x512}/apps,share/licenses/$ID}
unzip -q "$zip" -d "$f/electron"
find "$f/electron/locales" -type f ! -name it.pak ! -name en-US.pak -delete
rm -f "$f/electron/resources/default_app.asar" "$f/electron/chrome-sandbox"
mv "$f"/electron/LICENSE* "$f/share/licenses/$ID/"
mkdir "$f/electron/resources/app"
cp "$qui"/{main.js,package.json,senza-rete.html} "$f/electron/resources/app/"
cp "$qui/../icon-192.png" "$f/electron/resources/app/icona.png"
for n in 192 512; do cp "$qui/../icon-$n.png" "$f/share/icons/hicolor/${n}x$n/apps/$ID.png"; done
cp "$qui/$ID.desktop" "$f/share/applications/"
# Dentro Flatpak la sandbox di Chromium non può partire: isola Flatpak, che non dà accesso a nessun file.
cat > "$f/bin/furry-in-casa" <<'S'
#!/bin/sh
export TMPDIR="$XDG_RUNTIME_DIR/app/$FLATPAK_ID"
exec /app/electron/electron --no-sandbox "$@"
S
chmod 755 "$f/bin/furry-in-casa"
flatpak build-finish "$d" --command=furry-in-casa --share=network --share=ipc --socket=wayland --socket=fallback-x11 \
  --socket=pulseaudio --device=dri
flatpak build-export "$work/repo" "$d" stable >/dev/null
flatpak build-bundle "$work/repo" "$qui/pronti/FurryInCasa-$VERSIONE.flatpak" $ID stable \
  --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo
ls -lh "$qui/pronti"
