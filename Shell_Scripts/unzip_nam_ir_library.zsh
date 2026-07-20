#!/bin/zsh
# Ferrett NAM IR Auto Unzipper
# Watches ~/Downloads for .zip, extracts to ~/Music/NAM_Rig/Amps and IRs
set -e
SRC="$HOME/Downloads"
DEST_AMP="$HOME/Music/NAM_Rig/Amps"
DEST_IR="$HOME/Music/NAM_Rig/IRs"
mkdir -p "$DEST_AMP" "$DEST_IR"
for zip in "$SRC"/*.zip; do
  [ -e "$zip" ] || continue
  base=$(basename "$zip" .zip)
  # detect amp vs ir by name
  if echo "$base" | grep -iq "cab\|ir\|impulse"; then
    dest="$DEST_IR/$base"
  else
    dest="$DEST_AMP/$base"
  fi
  mkdir -p "$dest"
  echo "Extracting $base -> $dest"
  unzip -o -q "$zip" -d "$dest"
  # macOS duplicate handling already via (1) but clean up __MACOSX
  rm -rf "$dest/__MACOSX"
done
echo "Done. Cleaned."
