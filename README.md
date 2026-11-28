<p align="center">
  <img src="docs/icon.png" width="120" alt="ClipVault icon">
</p>

<h1 align="center">ClipVault</h1>

<p align="center">
  <b>Clipboard history for iPhone — saved with a tap on the back of your phone, pasted from a keyboard in any app.</b><br>
  SwiftUI · SwiftData · App Intents · iOS 17+ · 100% on-device, zero networking
</p>

<p align="center">
  <img src="docs/app-history.png" width="240" alt="ClipVault app history">
  &nbsp;
  <img src="docs/keyboard.png" width="240" alt="ClipVault keyboard">
</p>

---

## How it works

1. **Copy** text in any app.
2. **Double-tap the back of your iPhone** (Back Tap) — a Shortcut runs ClipVault's *Save Clipboard* App Intent silently, without opening the app.
3. **Paste later** — switch to the ClipVault keyboard (🌐) in any app and tap a saved clip to insert it.

Other ways in: the **Share sheet** (text, links, images), the **Save** button on the keyboard, or the **Paste** button inside the app.

## Features

| | |
|---|---|
| ⚡️ **Save Clipboard App Intent** | Works from Shortcuts and Back Tap, runs in the background, no app launch |
| ⌨️ **Custom keyboard** | Recent / Pinned clips, tap to insert, Save button, space · delete · return · 🌐 |
| 📤 **Share extension** | Save selected text, links and images from any app |
| 📋 **In-app capture** | System `PasteButton` — no paste-permission prompt |
| 📌 **Organize** | Pin, search, swipe to delete, Clear All (keep pinned or everything) |
| 🗑 **You decide cleanup** | No history limit; optional auto-delete after 1 / 7 / 30 days (default: never) |
| 🔒 **Privacy** | Skips items password managers mark as concealed · optional Face ID lock · no network code at all |

## Setup on iPhone

<p>
  <img src="docs/shortcut.png" width="220" alt="Shortcut: Get Clipboard → Save to ClipVault">
  &nbsp;
  <img src="docs/back-tap.png" width="220" alt="Back Tap settings">
</p>

**Shortcut** — Shortcuts app → **+** → *Get Clipboard* → *Save Clipboard* (ClipVault, Text = Clipboard) → rename **Save to ClipVault**.
**Back Tap** — Settings → Accessibility → Touch → Back Tap → Double Tap → **Save to ClipVault**.
**No paste prompts** — Settings → Apps → Shortcuts → Paste from Other Apps → **Allow**.
**Keyboard** — Settings → General → Keyboard → Keyboards → Add New Keyboard → **ClipVault** → **Allow Full Access**.

### Why Full Access?

iOS only lets a keyboard read the App Group container it shares with its app when Full Access is on. ClipVault uses it **only** to read your saved clips (and to copy an image to the clipboard, since keyboards can't type images). There are no letter keys, nothing typed is ever read, and the project contains no networking code.

## Build it yourself

Requirements: Xcode 16+ (built on Xcode 27.2), an iPhone on iOS 17+, a free Apple ID works.

```bash
git clone https://github.com/experibuilds/clipvault.git
open clipvault/ClipVault.xcodeproj
```

1. For each target (**ClipVault**, **ClipVaultKeyboard**, **ClipVaultShare**) → *Signing & Capabilities* → tick *Automatically manage signing* → pick your Team.
2. If a bundle ID or the App Group is taken, change the `com.experibuilds` prefix in all three targets and replace `group.com.experibuilds.clipvault` in `Config/*.entitlements` and `Shared/AppGroup.swift`.
3. Select your iPhone → ▶ Run. First time: Settings → General → VPN & Device Management → Trust.

Full step-by-step guide: [SETUP.md](SETUP.md). Free-team builds expire after 7 days — just run again; your clips stay.

## Project structure

```
ClipVault/            App: SwiftUI views, onboarding, settings, Face ID lock
  Intents/            SaveClipboardIntent + AppShortcutsProvider
ClipVaultKeyboard/    UIInputViewController hosting a SwiftUI keyboard
ClipVaultShare/       Share extension (text, links, images)
Shared/               SwiftData model + store (App Group), item loading, password guard
Config/               Info.plists for extensions, entitlements
project.yml           XcodeGen fallback for regenerating the .xcodeproj
```

**Storage** — SwiftData `ModelContainer` in App Group `group.com.experibuilds.clipvault`, `cloudKitDatabase: .none`. Duplicate text is bumped to the top instead of stored twice. Images are stored downscaled (1600 px) with a 240 px thumbnail so the keyboard stays inside its memory limit.

**Password guard** — before saving, ClipVault checks the pasteboard *type names* (never the content) for markers like `org.nspasteboard.ConcealedType` and skips the item.

---

<p align="center">Part of <a href="https://github.com/experibuilds">experibuilds</a> — ideas shipped from A to Z.</p>
