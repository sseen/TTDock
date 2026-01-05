#!/bin/bash

# =============================================================================
# Auto Increment Build Number Script
# 
# Add this script to Xcode: 
#   Target > Build Phases > + > New Run Script Phase
# 
# Place it BEFORE "Compile Sources" phase
# =============================================================================

# Get current build number
buildNumber=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "${TARGET_BUILD_DIR}/${INFOPLIST_PATH}" 2>/dev/null)

# If not found in built product, try source Info.plist
if [ -z "$buildNumber" ]; then
    buildNumber=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "${SRCROOT}/${INFOPLIST_FILE}" 2>/dev/null)
fi

# If still not found, use project setting
if [ -z "$buildNumber" ]; then
    buildNumber=${CURRENT_PROJECT_VERSION}
fi

# Default to 0 if empty
if [ -z "$buildNumber" ]; then
    buildNumber=0
fi

# Increment build number
buildNumber=$((buildNumber + 1))

echo "Build number: $buildNumber"

# For projects using GENERATE_INFOPLIST_FILE = YES (no manual Info.plist):
# Update via agvtool or project settings
# This is handled by setting CURRENT_PROJECT_VERSION in Build Settings

# Alternative: Use agvtool (requires versioning system to be set)
# agvtool new-version -all $buildNumber
