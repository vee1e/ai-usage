<div align="center">

# ai-usage

**Check every coding-agent quota from one command or one menu bar click.** Fetches Claude, Devin, Augment Code, Codex (ChatGPT), Antigravity, Grok, and OpenCode concurrently in under a second, with zero external dependencies and no Electron wrapper.

</div>

## Why

Coding-agent subscriptions split their limits across half a dozen dashboards, CLIs, and rolling windows. Most IDE shells only expose one provider at a time, and checking the rest means clicking through browser tabs or installing a heavy background app.

`ai-usage` reuses the sessions already on your Mac (local CLI credentials, local session logs, and Firefox's unencrypted cookie store) so it runs in parallel with no extra login step and no Keychain prompts. The optional macOS menu bar helper compiles to a single ~300 KiB native Swift binary that sits quietly as one bar-chart icon and opens a non-scrolling popover on click.

## Quick start

Requires [Bun](https://bun.sh) for the CLI, plus Xcode Command Line Tools (`swiftc`) on macOS for the menu bar helper.

```bash
git clone https://github.com/vee1e/ai-usage.git
cd ai-usage
./install.sh              # installs CLI + compiles and starts the macOS menu bar helper
```

CLI only:

```bash
./install.sh --cli-only
```

Make sure `~/.local/bin` is on your `PATH`, then run:

```bash
ai-usage
ai-usage --only claude,devin,augment
ai-usage --json
```

If your Augment plan uses a fixed monthly USD budget instead of a credit balance endpoint, pass it via `AUGMENT_MONTHLY_LIMIT_USD`:

```bash
AUGMENT_MONTHLY_LIMIT_USD=200 ./install.sh
```

## Output

All providers run in parallel (`Promise.all`) with per-provider timeouts so one slow or unconfigured provider never stalls the rest:

```text
  AI Usage                                                                    680ms
  ─────────────────────────────────────────────────────────────────────────────────
  ● Claude  Pro
    5h window   ━━━━────────────────   21.0%  21% used           resets in 3h 12m
    7d window   ━━━━━━━━────────────   42.0%  42% used           resets Dec 22 (6d)

  ● Devin  Team
    Cycle ACUs  ━━──────────────────   11.2%  28.00 / 250 ACUs   resets Jan 1 (15d)

  ● Augment  Plan  active
    Monthly     ━━━━━━━─────────────   34.5%  $69.00 / $200.00   monthly cycle
    $8.40 today  ·  142.3M tokens  ·  model-a $54.10  ·  model-b $14.90

  ● Codex  ChatGPT · Plus
    5h window   ────────────────────    0.0%  0% used            resets in 4h 58m
    Weekly      ╸───────────────────    2.0%  2% used            resets Dec 21 (4d)

  ● Antigravity  Google account
    Gemini 5h   ────────────────────    0.0%  0.0% used          resets in 4h 50m
    Gemini 7d   ╸───────────────────    0.4%  0.4% used          resets Dec 22 (6d)
    3P 5h       ────────────────────    0.0%  0.0% used
    3P 7d       ────────────────────    0.0%  0.0% used

  ● Grok  SuperGrok
    2h window   ━───────────────────    5.7%  4 / 70 queries     rolling 2h

  ● OpenCode  Local
    $0.00 this month  ·  48.2K tokens  ·  19 turns
    local-model-a (31.0K)  ·  local-model-b (17.2K)
  ─────────────────────────────────────────────────────────────────────────────────
```

## Providers

| Provider | Data source | What it reports |
|---|---|---|
| `claude` | Keychain OAuth (`Claude Code-credentials`) if unexpired, then Firefox `claude.ai` cookies | 5-hour, 7-day, per-model weekly windows, and monthly extra-usage spend |
| `devin` | `~/.local/share/devin/credentials.toml` -> `SeatManagementService/GetUserStatus` | Cycle ACUs used and limit, daily/weekly quota percentages, reset date |
| `augment` | `~/.local/share/augment/session.json` (`/subscription-info`), optional Firefox `app.augmentcode.com/api/credits`, and local `sessions-v2` logs | Subscription status, credit or USD budget bar, today's spend, tokens, top models |
| `codex` | Firefox `chatgpt.com` cookies (`/api/auth/session` -> `/backend-api/wham/usage`) | Plan tier, 5-hour and weekly Codex/ChatGPT windows, reset times |
| `antigravity` | T3 Code cache (`~/.local/t3/caches/antigravity.json`) when fresh (<20m), fallback to `agy usage --json` | Gemini and 3P 5-hour and weekly windows, reset times |
| `grok` | Firefox `grok.com` cookies (`/rest/rate-limits`, `/rest/subscriptions`) + unexpired T3 Code weekly cache | Subscription tier, rolling 2-hour query count, weekly quota if cached |
| `opencode` | `~/.local/share/opencode/auth.json` (`opencode-go` API if active) + `~/.local/share/opencode/opencode.db` | Go 5-hour/weekly quotas if subscribed, or monthly local cost, tokens, turns, and top models |

## CLI

| Flag / env var | Meaning |
|---|---|
| `--only <list>` | Comma-separated subset of providers (`claude,devin,augment,codex,antigravity,grok,opencode`) |
| `--json` | Emit structured JSON (`elapsedMs` + `providers[]`) for scripting or other launchers |
| `--no-color` | Strip ANSI colors (also automatic when piped or when `NO_COLOR` is set) |
| `AUGMENT_MONTHLY_LIMIT_USD` | Optional monthly USD budget cap for Augment's percentage bar when credit balance API is unavailable |

## Menu bar

`menubar/main.swift` and `menubar/Icons.swift` compile into `~/.local/bin/ai-usage-bar`, a native AppKit + SwiftUI accessory process (`NSApp.setActivationPolicy(.accessory)`, no Dock icon).

- Sits in the top menu bar as a single template bar-chart icon; no percentages clutter the bar.
- Clicking opens a single fixed-height popover showing all providers with aligned progress bars, amounts, and reset times, with no scrolling.
- Runs `~/.local/bin/ai-usage --json` asynchronously on a background queue on launch, every 5 minutes, and when opened if the last snapshot is older than 60 seconds.

Manage the LaunchAgent:

```bash
launchctl bootout "gui/$(id -u)/com.vee1e.ai-usage-bar"                     # stop
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.vee1e.ai-usage-bar.plist  # start
./uninstall.sh                                                             # remove everything
```

## Privacy

Everything runs locally. `ai-usage` reads your existing browser and CLI session files, copies SQLite databases (`cookies.sqlite`, `opencode.db`) to a temporary directory before opening them read-only, deletes the temp copy in a `finally` block, and contacts only each provider's own API. No credentials are stored, logged, or sent anywhere else.

## Limitations

| Limitation | Detail |
|---|---|
| Browser cookies assume Firefox | Web-backed providers (`claude` fallback, `codex`, `grok`, optional `augment` credits) read Firefox's unencrypted `cookies.sqlite`. Chromium browsers encrypt cookies with Keychain Safe Storage and are not read. |
| Augment USD totals are local | When `/api/credits` is unavailable, Augment spend is summed from local `sessions-v2` transcripts (deduplicated by `transaction_id`), so cloud-only web sessions on other machines are not counted. |
| Antigravity CLI fallback is slow | Reading T3 Code's cache takes ~4ms; falling back to `agy usage --json` takes several seconds. |
| macOS menu bar only | The CLI runs wherever Bun runs, while `menubar/` targets macOS 14+ (`AppKit` + `SwiftUI`). |

Provider brand icons embedded in `menubar/Icons.swift` are trademarks of their respective owners.

## License

MIT
