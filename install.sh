#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"
LABEL="com.vee1e.ai-usage-bar"
PLIST="$HOME/Library/LaunchAgents/${LABEL}.plist"

mkdir -p "$BIN_DIR" "$HOME/Library/LaunchAgents"

swiftc -O -parse-as-library -lsqlite3 "$ROOT/src/Core.swift" "$ROOT/src/CLI.swift" -o "$BIN_DIR/ai-usage"
strip -x "$BIN_DIR/ai-usage" 2>/dev/null || true
echo "Compiled CLI -> $BIN_DIR/ai-usage"

[[ "${1:-}" == "--cli-only" || "$(uname -s)" != "Darwin" ]] && exit 0

swiftc -O -parse-as-library -lsqlite3 "$ROOT/src/Core.swift" "$ROOT/src/MenuBar.swift" -o "$BIN_DIR/ai-usage-bar"
strip -x "$BIN_DIR/ai-usage-bar" 2>/dev/null || true
echo "Compiled menu bar -> $BIN_DIR/ai-usage-bar"

ENV_BLOCK=""
if [[ -n "${AUGMENT_MONTHLY_LIMIT_USD:-}" ]]; then
  ENV_BLOCK="    <key>EnvironmentVariables</key><dict><key>AUGMENT_MONTHLY_LIMIT_USD</key><string>${AUGMENT_MONTHLY_LIMIT_USD}</string></dict>"
fi

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>Label</key><string>${LABEL}</string>
    <key>ProgramArguments</key><array><string>${BIN_DIR}/ai-usage-bar</string></array>
${ENV_BLOCK}
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><false/>
    <key>StandardErrorPath</key><string>/tmp/ai-usage-bar.err.log</string>
</dict></plist>
EOF

launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Started LaunchAgent ${LABEL}"
