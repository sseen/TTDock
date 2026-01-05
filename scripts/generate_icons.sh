#!/bin/bash

# =============================================================================
# Universal App Icon Generator
# 
# Usage:
#   generate_icons.sh <source_image_path> [--output <target_appiconset_dir>]
#
# If --output is not specified, the script will:
#   1. Try to find AppIcon.appiconset in the same directory as the source image
#   2. Or search upward for an Assets.xcassets/AppIcon.appiconset folder

# 方式1：自动检测项目目录（源图片需放在项目中或 appiconset 中）
# ./scripts/generate_icons.sh /path/to/source_icon.png

# 方式2：指定输出目录
# ./scripts/generate_icons.sh /path/to/source_icon.png --output /path/to/AppIcon.appiconset
# =============================================================================

show_usage() {
    echo "Usage: $0 <source_image_path> [--output <target_appiconset_dir>]"
    echo ""
    echo "Examples:"
    echo "  $0 /path/to/icon.png"
    echo "  $0 /path/to/icon.png --output /path/to/Project/Assets.xcassets/AppIcon.appiconset"
    exit 1
}

# Check arguments
if [ -z "$1" ]; then
    show_usage
fi

SOURCE_IMG="$1"
OUTPUT_DIR=""

# Parse optional --output argument
if [ "$2" == "--output" ] && [ -n "$3" ]; then
    OUTPUT_DIR="$3"
fi

# Ensure source image exists
if [ ! -f "$SOURCE_IMG" ]; then
    echo "Error: Source image not found at $SOURCE_IMG"
    exit 1
fi

# If no output dir specified, try to find AppIcon.appiconset
if [ -z "$OUTPUT_DIR" ]; then
    SOURCE_DIR="$(dirname "$SOURCE_IMG")"
    
    # Check if source is already in an appiconset folder
    if [[ "$SOURCE_DIR" == *".appiconset" ]]; then
        OUTPUT_DIR="$SOURCE_DIR"
    else
        # Search upward for Assets.xcassets/AppIcon.appiconset
        SEARCH_DIR="$SOURCE_DIR"
        while [ "$SEARCH_DIR" != "/" ]; do
            # Try common patterns
            if [ -d "$SEARCH_DIR/Assets.xcassets/AppIcon.appiconset" ]; then
                OUTPUT_DIR="$SEARCH_DIR/Assets.xcassets/AppIcon.appiconset"
                break
            fi
            # Check for project subdirectory pattern (e.g., TTDock/TTDock/Assets.xcassets)
            for subdir in "$SEARCH_DIR"/*/Assets.xcassets/AppIcon.appiconset; do
                if [ -d "$subdir" ]; then
                    OUTPUT_DIR="$subdir"
                    break 2
                fi
            done
            SEARCH_DIR="$(dirname "$SEARCH_DIR")"
        done
    fi
fi

if [ -z "$OUTPUT_DIR" ] || [ ! -d "$OUTPUT_DIR" ]; then
    echo "Error: Could not find AppIcon.appiconset directory."
    echo "Please specify output with --output <path>"
    exit 1
fi

echo "========================================"
echo "Generating App Icons"
echo "========================================"
echo "Source:  $SOURCE_IMG"
echo "Output:  $OUTPUT_DIR"
echo "========================================"

# Define sizes and filenames for macOS app icons
# Format: "pixel_size filename"
declare -a icons=(
    "16 icon_16x16.png"
    "32 icon_16x16@2x.png"
    "32 icon_32x32.png"
    "64 icon_32x32@2x.png"
    "128 icon_128x128.png"
    "256 icon_128x128@2x.png"
    "256 icon_256x256.png"
    "512 icon_256x256@2x.png"
    "512 icon_512x512.png"
    "1024 icon_512x512@2x.png"
)

# Generate each size
for icon in "${icons[@]}"; do
    read -r size filename <<< "$icon"
    target_path="$OUTPUT_DIR/$filename"
    
    echo "  ${size}x${size} -> $filename"
    sips -z "$size" "$size" "$SOURCE_IMG" --out "$target_path" > /dev/null 2>&1
done

# Generate Contents.json if it doesn't exist or update it
CONTENTS_JSON="$OUTPUT_DIR/Contents.json"
cat > "$CONTENTS_JSON" << 'EOF'
{
  "images" : [
    { "filename" : "icon_16x16.png", "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
    { "filename" : "icon_16x16@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
    { "filename" : "icon_32x32.png", "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
    { "filename" : "icon_32x32@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
    { "filename" : "icon_128x128.png", "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
    { "filename" : "icon_128x128@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "128x128" },
    { "filename" : "icon_256x256.png", "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
    { "filename" : "icon_256x256@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "256x256" },
    { "filename" : "icon_512x512.png", "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
    { "filename" : "icon_512x512@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
EOF

echo "========================================"
echo "✅ Icon generation complete!"
echo "========================================"
