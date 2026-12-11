#!/bin/bash
clear
echo '===================================='
echo '🚀 Booting UVR Master Pipeline (311)...'
echo '===================================='

# ---------------------------------------------------------------------------
# REQUIRES: UVR5 separation models via the `audio-separator` Python package,
# installed into a virtualenv. This will NOT run out of the box — edit the three
# paths below to match your own machine.
#   PYTHON       your virtualenv's python, the one with audio-separator installed
#   SCRIPT       auto_uvr.py (defaults to the copy sitting next to this file)
#   PROJECTS_DIR where the file picker opens
# ---------------------------------------------------------------------------
PYTHON=""
for cand in \
    "$HOME/uvr-env-311/bin/python" \
    "$HOME/StemStudio/.venv/bin/python" \
    "$HOME/VoiceStudio/.venv/bin/python" \
    "$(command -v python3 2>/dev/null)"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
        PYTHON="$cand"
        break
    fi
done

SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/auto_uvr.py"
PROJECTS_DIR="$HOME/Documents/Music Projects"

if [ -z "$PYTHON" ]; then
    echo "No Python interpreter found (checked uvr-env-311, StemStudio/.venv, VoiceStudio/.venv, python3)."
    read -n 1; exit 1
fi

# If you drag a file onto the .command, $1 will be that file
if [ -n "$1" ]; then
    INPUT="$1"
else
    echo "No file dropped - pick your song's master WAV..."
    INPUT=$(osascript -e "POSIX path of (choose file with prompt \"Select master WAV\" default location (POSIX file \"$PROJECTS_DIR\"))" 2>/dev/null)
    if [ -z "$INPUT" ]; then
        echo "No file selected. Exiting."
        exit 1
    fi
fi

"$PYTHON" "$SCRIPT" "$INPUT"

echo ""
echo "Done - press any key to close"
read -n 1