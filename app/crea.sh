#!/usr/bin/env bash
# Crea in app/pronti una finestra (Electron) che apre il gioco online.
#   ./app/crea.sh              tutti
#   ./app/crea.sh flatpak exe  solo alcuni
# Va rifatto solo se cambia qualcosa in questa cartella: il gioco si aggiorna da solo.
# Servono: curl, unzip, flatpak con org.freedesktop.Platform 25.08; per exe anche podman, python3 con PIL,
# il Flatpak org.winehq.Wine e l'immagine palvideo-attrezzi (makensis e mingw), fatta da PalVideo.
set -euo pipefail
ID=org.palmath.FurryInCasa
RUNTIME=25.08
ELECTRON=45.8.2
SHA_LINUX=fac4e412c83c71d4fe78c098aba46486db84e76e7511bce28dfe914ee2c737a3
SHA_WIN=995589212d0daceb6e37e828dcc565765c343aba9bf2b7acbc4f912c8b1be3b3
qui="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
VERSIONE="$(sed -n 's/.*"version": "\(.*\)".*/\1/p' "$qui/package.json")"
[ -n "$VERSIONE" ]
cache="${XDG_CACHE_HOME:-$HOME/.cache}"
electron() {  # linux|win32, impronta, destinazione
  local nome="electron-v$ELECTRON-$1-x64.zip" zip
  zip="$(find "$cache/electron" -name "$nome" -print -quit 2>/dev/null || true)"
  if [ -z "$zip" ]; then
    zip="$cache/electron/$nome"
    mkdir -p "$cache/electron"
    curl -fL --retry 3 -sS -o "$zip" "https://github.com/electron/electron/releases/download/v$ELECTRON/$nome"
  fi
  echo "$2  $zip" | sha256sum -c --quiet
  mkdir -p "$3"
  unzip -q "$zip" -d "$3"
  find "$3/locales" -type f ! -name it.pak ! -name en-US.pak -delete
  rm -f "$3/resources/default_app.asar"
  mkdir "$3/resources/app"
  cp "$qui"/{main.js,package.json,senza-rete.html} "$3/resources/app/"
  cp "$qui/../icon-192.png" "$3/resources/app/icona.png"
}

work="$(mktemp -d -p "$cache")"
trap 'rm -rf -- "${work:?}"' EXIT
mkdir -p "$qui/pronti"
[ $# -gt 0 ] || set -- flatpak exe

crea_flatpak() {
local d f n
d="$work/flatpak"
flatpak build-init "$d" $ID org.freedesktop.Platform org.freedesktop.Platform $RUNTIME
f="$d/files"
mkdir -p "$f"/{bin,share/applications,share/icons/hicolor/{192x192,512x512}/apps,share/licenses/$ID}
electron linux $SHA_LINUX "$f/electron"
rm -f "$f/electron/chrome-sandbox"
mv "$f"/electron/LICENSE* "$f/share/licenses/$ID/"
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
}

crea_exe() {
  local d="$work/win"
  electron win32 $SHA_WIN "$d"
  mv "$d/electron.exe" "$d/furry-in-casa.exe"
  # nome e icona del gioco al posto di quelli di Electron
  python3 -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).convert("RGBA").save(sys.argv[2], sizes=[(n, n) for n in (16, 24, 32, 48, 64, 128, 256)])' "$qui/../icon-512.png" "$work/icona.ico"
  cp "$qui"/windows/* "$work/"
  attrezzi sh -c "cd /work && x86_64-w64-mingw32-windres -DV=${VERSIONE//./,},0 -DVT='\\\"$VERSIONE\\\"' marchio.rc marchio.o \
    && x86_64-w64-mingw32-gcc -shared -nostdlib -Wl,--no-insert-timestamp -o marchio.dll marchio.o && x86_64-w64-mingw32-gcc -O1 -municode -o marchia.exe marchia.c"
  flatpak run --command=wine --filesystem="$work" --env=WINEPREFIX="$work/wine" --env=WINEDEBUG=-all --env=DISPLAY= --nosocket=wayland --nosocket=x11 --nosocket=fallback-x11 \
    --cwd="$work" org.winehq.Wine marchia.exe win/furry-in-casa.exe marchio.dll 2>/dev/null
  attrezzi makensis -V2 -INPUTCHARSET UTF8 -DVERSION="$VERSIONE" -DSRC=/work/win -DICON=/work/icona.ico \
    "-DOUT=/work/setup.exe" /work/gioco.nsi
  mv "$work/setup.exe" "$qui/pronti/FurryInCasa-$VERSIONE-setup.exe"
}
attrezzi() { podman run --rm --security-opt label=disable -v "$work:/work" localhost/palvideo-attrezzi "$@"; }

for t in "$@"; do echo "== $t"; "crea_$t"; done
ls -lh "$qui/pronti"
