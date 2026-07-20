#!/bin/zsh

AMPS_DIR="$HOME/Music/NAM_Rig/Amps"

# Ensure the destination directory exists
mkdir -p "$AMPS_DIR"

echo "Starting dynamic extraction..."

# Loop through every .zip file in the current directory
for zip_file in *.zip; do
    # Skip if the directory happens to have no zip files
    [ -e "$zip_file" ] || continue
    
    # Grab the filename and chop off the '.zip' to use as the new folder name
    folder_name="${zip_file%.zip}"
    
    echo "Extracting: $zip_file"
    # Unzip into a dynamically named folder inside your NAM_Rig
    unzip -q "$zip_file" -d "$AMPS_DIR/$folder_name"
done

echo "Extraction complete."

# Remove the # below if you want to automatically trash the original zips
# rm *.zip

echo "All files successfully sorted into $AMPS_DIR!"