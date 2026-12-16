#!/usr/bin/env bash
set -euo pipefail

LABEL="com.vee1e.ai-usage-bar"
PLIST="$HOME/Library/LaunchAgents/${LABEL}.plist"

launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
rm -f "$PLIST" "$HOME/.local/bin/ai-usage" "$HOME/.local/bin/ai-usage-bar"
echo "Removed ai-usage, ai-usage-bar, and LaunchAgent ${LABEL}"
