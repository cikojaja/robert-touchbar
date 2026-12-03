# Robert TouchBar (Robert Live)

A sleek, native macOS **MacBook Pro Touch Bar** companion built in pure Objective-C / AppKit — zero Electron, zero heavy dependencies, ~10 MB RAM, and **100% customizable via one JSON file**.

## Features

Swipe **left or right** anywhere on your Touch Bar (or tap the `● ○ ○` dots) across 3 OLED-native pages:

1. **Live AI Status HUD + Animated Waveform**
   - Animated smooth robot mascot that reacts in real time (0.5s sync) to active **Antigravity** and **Claude Code** sessions (or any custom script via `~/.robert-touchbar/state.json`).
   - 4 live moods: **Working** (blinking/glancing eyes + dancing waveform), **Done** (happy `^ ^` eyes + emerald glow), **Needs you** (alert `!` badge), and **Idle** (sleepy `z z` eyes).
   - Customizable rotating verbs — tap Robert anytime to shuffle.
2. **1-Tap App Launcher (Real macOS Icons)**
   - Launch any 4 macOS apps or web URLs with their real native macOS icons.
3. **Live Weather + Dual Clocks + Battery**
   - Live city temperature & conditions via free Open-Meteo (no API key required), two timezones side-by-side, and live Mac battery %.
4. **Instant Native Typing / Autocorrect Bar (`⌨`)**
   - Tap **`⌨`** on the far right (or swipe left past Page 3) to drop straight into macOS’s native predictive typing & autocorrect Touch Bar. Tap Robert in your Control Strip anytime to pop right back.

## Requirements

- MacBook Pro with Touch Bar (Apple Silicon or Intel)
- macOS with Xcode Command Line Tools (`xcode-select --install`)

## Quick Install (10 seconds)

```bash
git clone https://github.com/cikojaja/robert-touchbar.git
cd robert-touchbar
chmod +x install.sh
./install.sh
```

This compiles `~/Applications/Robert Live.app`, creates `~/.robert-touchbar/config.json`, and launches it directly onto your Touch Bar.

## Customize Everything (`~/.robert-touchbar/config.json`)

Click the **Robert icon in your top Mac menu bar → Edit Config (config.json)…**, change anything you want, then click **Reload Config** (no rebuild needed!).

```json
{
  "subtitle": "Robert Live",
  "accentColor": "#C9923E",
  "workingVerbs": ["Cooking…", "Pondering…", "Forging…", "Building…"],
  "doneVerbs": ["All set!", "Ready for you", "Done. Go build."],
  "needsVerbs": ["Your turn", "Quick check"],
  "idleVerbs": ["Standing by", "Chilling…"],
  "apps": [
    { "label": "Telegram", "path": "/Applications/Telegram.app" },
    { "label": "Chrome",   "path": "/Applications/Google Chrome.app" },
    { "label": "Notion",   "path": "/Applications/Notion.app", "url": "https://www.notion.so" },
    { "label": "Terminal", "path": "/System/Applications/Utilities/Terminal.app" }
  ],
  "weather": {
    "city": "Hamburg",
    "lat": 53.5511,
    "lon": 9.9937,
    "unit": "C"
  },
  "clocks": {
    "localLabel": "🇩🇪",
    "localTz": "Europe/Berlin",
    "secondLabel": "🇮🇩",
    "secondTz": "Asia/Jakarta"
  }
}
```

### Config options

| Key | Description |
| --- | --- |
| `subtitle` | Clean label shown under the live status verb |
| `accentColor` | Hex color (e.g. `#C9923E`, `#38BDF8`, `#A855F7`) for Robert’s rim, timer, waveform, and dots |
| `workingVerbs` / `doneVerbs` / `needsVerbs` / `idleVerbs` | Custom rotating status words for each state |
| `apps` | Up to 4 apps (`label`, `path`, optional `url` fallback if app isn’t installed, optional `iconPath`) |
| `weather` | `city` name, `lat`/`lon` coordinates, `unit` (`"C"` or `"F"`) |
| `clocks` | Any two emoji/text labels + [IANA timezones](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones) |

## Optional: Custom State Hook (`~/.robert-touchbar/state.json`)

Want to drive Robert’s mood from your own scripts, CI, or AI hooks? Write a tiny JSON file:

```bash
echo '{"state":"needs"}' > ~/.robert-touchbar/state.json
```

Supported states: `"working"`, `"done"`, `"needs"`, `"idle"`.

## Menu Bar Controls

Click the mini Robert icon in your top macOS menu bar to:
- **Show / Hide** from Touch Bar *(if hidden, tap Robert in your Control Strip anytime to bring it back)*
- **Preview** all 4 moods (**Working / Done / Needs you / Idle**) or return to **Auto (Live)**
- **Edit Config** & **Reload Config** live

## License

MIT
