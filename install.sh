#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/Applications/AI Usage.app"
APP_BIN="$APP_DIR/Contents/MacOS/ai-usage-bar"
LABEL="com.vee1e.ai-usage-bar"
PLIST="$HOME/Library/LaunchAgents/${LABEL}.plist"

mkdir -p "$BIN_DIR" "$HOME/Library/LaunchAgents"

swiftc -O -parse-as-library -lsqlite3 "$ROOT/src/Core.swift" "$ROOT/src/CLI.swift" -o "$BIN_DIR/ai-usage"
strip -x "$BIN_DIR/ai-usage" 2>/dev/null || true
echo "Compiled CLI -> $BIN_DIR/ai-usage"

[[ "${1:-}" == "--cli-only" || "$(uname -s)" != "Darwin" ]] && exit 0

mkdir -p "$APP_DIR/Contents/MacOS"
swiftc -O -parse-as-library -lsqlite3 "$ROOT/src/Core.swift" "$ROOT/src/MenuBar.swift" -o "$APP_BIN"
strip -x "$APP_BIN" 2>/dev/null || true
ln -sf "$APP_BIN" "$BIN_DIR/ai-usage-bar"
echo "Compiled menu bar -> $APP_BIN"

cat > "$APP_DIR/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleName</key><string>AI Usage</string>
    <key>CFBundleDisplayName</key><string>AI Usage</string>
    <key>CFBundleIdentifier</key><string>${LABEL}</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>ai-usage-bar</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSUIElement</key><true/>
    <key>CFBundleURLTypes</key><array><dict>
        <key>CFBundleURLName</key><string>${LABEL}</string>
        <key>CFBundleURLSchemes</key><array><string>ai-usage</string></array>
    </dict></array>
</dict></plist>
EOF

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_DIR" 2>/dev/null || true

ENV_BLOCK=""
if [[ -n "${AUGMENT_MONTHLY_LIMIT_USD:-}" ]]; then
  ENV_BLOCK="    <key>EnvironmentVariables</key><dict><key>AUGMENT_MONTHLY_LIMIT_USD</key><string>${AUGMENT_MONTHLY_LIMIT_USD}</string></dict>"
fi

cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>Label</key><string>${LABEL}</string>
    <key>ProgramArguments</key><array><string>${APP_BIN}</string><string>--background</string></array>
${ENV_BLOCK}
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><false/>
    <key>ProcessType</key><string>Interactive</string>
    <key>StandardErrorPath</key><string>/tmp/ai-usage-bar.err.log</string>
</dict></plist>
EOF

launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
sleep 0.5
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Started LaunchAgent ${LABEL}"
