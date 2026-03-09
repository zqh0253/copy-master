# CopyMaster

A lightweight, native macOS clipboard manager inspired by [Paste](https://pasteapp.io/). Built with Swift + SwiftUI, zero third-party dependencies.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Clipboard History** — Automatically records text, rich text, images, and file URLs
- **Global Hotkey** — Press `⌘⇧V` (customizable) to summon the panel from anywhere
- **Bottom Panel UI** — Full-width horizontal scrolling card layout at the screen bottom
- **Keyboard Navigation** — Arrow keys to browse, Enter to paste, no mouse needed
- **Search & Filter** — Quickly find items by content, filter by type (text/images) or favorites
- **Favorites** — Pin important items so they're never auto-deleted
- **Menu Bar App** — Runs quietly in the background with a menu bar icon, no Dock clutter
- **Privacy First** — All data stored locally, nothing leaves your Mac

## Installation

### Build from Source

Requires **Xcode Command Line Tools** (or Xcode) and **macOS 13+**.

```bash
git clone https://github.com/yourname/CopyMaster.git
cd CopyMaster
bash build_app.sh
```

The built `CopyMaster.app` will appear in the project root. Drag it to `/Applications` to install.

### First Launch

On first launch, CopyMaster will ask for **Accessibility** permission:

1. Go to **System Settings → Privacy & Security → Accessibility**
2. Find **CopyMaster** and toggle it on
3. Restart CopyMaster

This permission is required to simulate `⌘V` paste into the target application.

## Usage

### Basic Workflow

1. Copy anything as you normally would (`⌘C`)
2. Press `⌘⇧V` to open the clipboard panel
3. Use `←` `→` to select an item
4. Press `Enter` to paste — the panel closes and content is pasted into your active app

### Keyboard Shortcuts (in panel)

| Key | Action |
|-----|--------|
| `← →` | Navigate between items |
| `Enter` | Paste selected item |
| `Delete` | Delete selected item |
| `P` | Toggle favorite |
| `F` | Focus search box |
| `I` | Filter images |
| `S` | Filter favorites |
| `Esc` | Exit search / clear filter / close panel |

`Esc` works in layers: exits search first → clears filter → closes panel.

### Menu Bar

Right-click (or click) the clipboard icon in the menu bar to:

- Show clipboard history
- Open preferences
- Clear history
- Quit CopyMaster

### Custom Hotkey

Go to **Preferences → Hotkey** to set your preferred global shortcut. The new hotkey takes effect immediately and persists across restarts.

## Data Storage

All data is stored locally at:

```
~/Library/Application Support/CopyMaster/
├── clipboard_history.json    # Text history
└── Images/                   # Saved image files
```

## Tech Stack

- **Language:** Swift 5.9
- **UI:** SwiftUI + AppKit (NSPanel, NSStatusItem)
- **Global Hotkey:** Carbon Events API
- **Clipboard Monitoring:** NSPasteboard polling
- **Persistence:** JSON + filesystem image storage
- **Build System:** Swift Package Manager
- **Dependencies:** None (zero third-party)

## License

MIT
