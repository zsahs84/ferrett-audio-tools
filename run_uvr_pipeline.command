#!/bin/bash
clear
echo '===================================='
echo '🚀 Booting UVR Master Pipeline (311)...'
echo '===================================='

PYTHON="/Users/zsahs/uvr-env-311/bin/python"
SCRIPT="/Users/zsahs/Documents/Music Scripts and Tools/auto_uvr.py"
PROJECTS_DIR="/Users/zsahs/Documents/Music Projects"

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