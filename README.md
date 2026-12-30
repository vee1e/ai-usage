<div align="center">

# ai-usage

**Check every coding-agent quota from one command or one menu bar click.** Track Claude, Devin, Augment Code, Codex (ChatGPT), Antigravity, Grok, OpenCode, and Command Code together in one place.

</div>

## What it does

Coding-agent subscriptions split their limits across half a dozen dashboards, CLIs, and rolling windows. Instead of clicking through browser tabs or running a heavy desktop app, `ai-usage` gives you a native terminal command and a quiet macOS menu bar widget that show every provider at once.

- **Instant answers.** Reads from a fresh local cache when you run it back-to-back, and fetches all providers in parallel when refreshing live.
- **Native macOS menu bar app.** Lives quietly in your menu bar with no Dock icon, refreshes automatically in the background, and stays in sync with the CLI.
- **Zero extra runtimes.** No Node, Bun, Python, or Electron required.

## Quick start

Requires Xcode Command Line Tools (`swiftc`) on macOS (or Swift on Linux for `--cli-only`).

```bash
git clone https://github.com/vee1e/ai-usage.git
cd ai-usage
./install.sh              # installs CLI and macOS menu bar app
```

CLI only:

```bash
./install.sh --cli-only
```

Make sure `~/.local/bin` is on your `PATH`, then run:

```bash
ai-usage                          # uses fresh cache (<60s), or fetches live
ai-usage --fresh                  # force a live refresh
ai-usage --only claude,devin,augment
ai-usage --json
```

If your Augment plan uses a fixed monthly USD budget instead of a credit balance endpoint, set `AUGMENT_MONTHLY_LIMIT_USD` or write `~/.config/ai-usage/config.json`:

```json
{ "augmentMonthlyLimitUsd": 200 }
```

## Output

All providers fetch in parallel with individual timeouts so one slow or unconfigured provider never holds up the rest:

```text
  AI Usage                                                                    490ms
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
| `augment` | `~/.local/share/augment/session.json` (`/subscription-info`), optional Firefox `app.augmentcode.com/api/credits`, and mtime-cached `sessions-v2` logs | Subscription status, credit or USD budget bar, today's spend, tokens, top models |
| `codex` | Firefox `chatgpt.com` cookies (cached JWT from `/api/auth/session` -> `/backend-api/wham/usage`) | Plan tier, 5-hour and weekly Codex/ChatGPT windows, reset times |
| `antigravity` | T3 Code cache (`~/.local/t3/caches/antigravity.json`) when fresh (<20m), fallback to `agy usage --json` | Gemini 5-hour and weekly windows, reset times |
| `grok` | Firefox `grok.com` cookies (`/rest/grok/credits`, cached `/rest/subscriptions`, fallback `/rest/rate-limits`) + unexpired T3 Code cache | Plan tier, unified weekly/monthly multi-color segmented bar (Chat, Build, Grok Bot, etc.), and reset date |
| `opencode` | `~/.local/share/opencode/auth.json` (`opencode-go` API) | Go 5-hour/weekly/monthly quotas if subscribed, or subscription-ended status |
| `commandcode` | `COMMANDCODE_API_KEY` or `~/.config/opencode/opencode.json` (`api.commandcode.ai/alpha/billing/credits`) | Remaining monthly/purchased/free credits, 5-hour and weekly USD window caps, reset times |

## CLI

| Flag / env var | Meaning |
|---|---|
| `--only <list>` | Comma-separated subset of providers (`claude,devin,augment,codex,antigravity,grok,opencode,commandcode`) |
| `--json` | Emit structured JSON (`elapsedMs` + `providers[]`) |
| `--fresh`, `-f` | Bypass the 60s snapshot cache and fetch live from all providers |
| `--ttl <sec>` | Override snapshot cache TTL in seconds (`0` = always live, default `60`) |
| `--no-color` | Strip ANSI colors (also automatic when piped or when `NO_COLOR` is set) |
| `AUGMENT_MONTHLY_LIMIT_USD` | Optional monthly USD cap for Augment's percentage bar (overrides `~/.config/ai-usage/config.json`) |
| `COMMANDCODE_API_KEY` | Optional Command Code API key (overrides `~/.config/opencode/opencode.json` and `auth.json`) |
| `AI_USAGE_TTL` | Default snapshot cache TTL in seconds (default `60`) |

## Menu bar

The menu bar app (`~/.local/bin/ai-usage-bar`) runs natively on macOS with no Dock icon.

- Sits in the top menu bar as a single bar-chart icon, with no percentages cluttering the bar.
- Loads the latest snapshot immediately on open, then refreshes automatically every 5 minutes and whenever the cached data is older than 60 seconds.
- Shares its cache with the terminal command so both stay in sync.

Manage the LaunchAgent:

```bash
launchctl bootout "gui/$(id -u)/com.vee1e.ai-usage-bar"                                   # stop
launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/com.vee1e.ai-usage-bar.plist   # start
./uninstall.sh                                                                           # remove everything
```

## Privacy

Everything runs locally. `ai-usage` reads your existing browser and CLI session files, caches non-public metadata under `~/.cache/ai-usage/` with `0700`/`0600` permissions, opens SQLite databases read-only (falling back to a short-lived temp copy only if locked), and contacts only each provider's own API.

## Limitations

| Limitation | Detail |
|---|---|
| Browser cookies assume Firefox | Web-backed providers (`claude` fallback, `codex`, `grok`, optional `augment` credits) read Firefox's unencrypted `cookies.sqlite`. Chromium browsers encrypt cookies with Keychain Safe Storage and are not read. |
| Augment USD totals are local | When `/api/credits` is unavailable, Augment spend is summed from local `sessions-v2` transcripts (deduplicated by `transaction_id`), so cloud-only web sessions on other machines are not counted. |
| Antigravity CLI fallback is slow | Reading T3 Code's cache takes ~3ms; falling back to `agy usage --json` takes several seconds. |
| macOS menu bar only | The CLI (`Core.swift` + `CLI.swift`) depends only on `Foundation` and `libsqlite3`, while `MenuBar.swift` targets macOS 14+ (`AppKit` + `SwiftUI`). |

Provider brand icons embedded in `src/MenuBar.swift` are trademarks of their respective owners.

## License

MIT
