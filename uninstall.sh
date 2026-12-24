#!/usr/bin/env bash
set -euo pipefail

LABEL="com.vee1e.ai-usage-bar"
launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
rm -rf "$HOME/Library/LaunchAgents/${LABEL}.plist" "$HOME/.local/bin/ai-usage" "$HOME/.local/bin/ai-usage-bar" "$HOME/Applications/AI Usage.app" "$HOME/.cache/ai-usage"
echo "Removed ai-usage, ai-usage-bar, cache, and LaunchAgent ${LABEL}"
