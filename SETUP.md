# ClipVault — setup (Xcode 27, free Personal Team)

Copy → **Back Tap** saves it → paste later from the **ClipVault keyboard**. On-device only, no networking.

| Target | Bundle ID | What it is |
|---|---|---|
| ClipVault | `com.experibuilds.clipvault` | App + "Save Clipboard" App Intent |
| ClipVaultKeyboard | `com.experibuilds.clipvault.keyboard` | Custom keyboard |
| ClipVaultShare | `com.experibuilds.clipvault.share` | Share extension |

All three share App Group **`group.com.experibuilds.clipvault`** (SwiftData store lives there).

---

## 1. Open & sign (once)

1. Double-click **ClipVault.xcodeproj**.
2. **Xcode › Settings › Accounts** → **+** → Apple ID → sign in. You'll get "Your Name (Personal Team)".
3. Click the blue **ClipVault** project icon (left sidebar) → under **TARGETS**, do this for **each** of the 3 targets:
   - **Signing & Capabilities** tab → ✅ *Automatically manage signing*
   - **Team** → *Your Name (Personal Team)*
   - Under **App Groups**, make sure `group.com.experibuilds.clipvault` is **ticked**. If it's red, click the ↻ refresh button next to it.
4. Wait until all 3 show a provisioning profile with no red errors.

**If Xcode says a bundle ID or the group is "not available"** (someone else registered it), pick your own prefix, e.g. `com.sherry.clipvault`:
- Build Settings → *Product Bundle Identifier* on all 3 targets (keep the `.keyboard` / `.share` endings — they must start with the app's ID).
- Replace the group ID in **4 places**: `Config/ClipVault.entitlements`, `Config/ClipVaultKeyboard.entitlements`, `Config/ClipVaultShare.entitlements`, `Shared/AppGroup.swift`.

**If Xcode says "Personal development teams do not support the App Groups capability"**: Apple has changed free-team limits before. Without App Groups the keyboard can't see saved clips — you'd need the paid Developer Program ($99/yr). Tell me and we'll look at options.

## 2. Run on your iPhone

1. Plug in the iPhone (or same Wi-Fi after pairing once). Tap **Trust** on the phone.
2. iPhone: **Settings › Privacy & Security › Developer Mode → On** (it restarts).
3. In Xcode's top bar pick scheme **ClipVault** and your iPhone → **▶ Run** (⌘R).
4. First time, the phone refuses to open it: **Settings › General › VPN & Device Management** → your Apple ID → **Trust**. Run again.

## 3. Turn on the keyboard

1. **Settings › General › Keyboard › Keyboards › Add New Keyboard…** → **ClipVault**.
2. Tap **ClipVault** in that list → **Allow Full Access** → Allow.
   - Why: iOS only lets keyboards read the shared App Group storage with Full Access. ClipVault has no network code and no letter keys (it can't log typing). The in-app *Full Access* screen explains this too.
3. In any text field, tap/hold 🌐 → **ClipVault** → tap a clip to insert it. Images: tap = copied to clipboard, then paste normally.

## 4. Back Tap (save without opening the app)

1. **Shortcuts** app → **+** → add action **Get Clipboard**.
2. Add action **Save Clipboard** (ClipVault). Its *Text* field should show **Clipboard** — if not, tap it and pick *Clipboard*.
3. Rename the shortcut **Save to ClipVault** → Done.
4. **Settings › Accessibility › Touch › Back Tap › Double Tap** → **Save to ClipVault**.
5. **Settings › Apps › Shortcuts › Paste from Other Apps → Allow** (otherwise iOS asks "Allow paste?" each time).

Test: copy text in Safari → double-tap the back of the phone → banner "Saved to ClipVault".

## 5. Free-team limits (good to know)

- Apps signed with a free team **expire after 7 days**. Just plug in and ▶ Run again — your saved clips stay.
- Max **3 apps** sideloaded at once via free team and **10 new App IDs per week** (ClipVault uses 3).

## Debugging the extensions

- **Keyboard**: choose scheme **ClipVaultKeyboard** → ▶ → pick *Notes* as the host app → switch to the ClipVault keyboard. Breakpoints work.
- **Share**: scheme **ClipVaultShare** → ▶ → pick *Safari* → Share → ClipVault (scroll the app row / *More* if hidden).

## Privacy notes

- Items password managers mark as concealed/transient (`org.nspasteboard.ConcealedType` etc.) are skipped. Only the type *names* are checked, never content. Plain text copied from a manager that doesn't mark it can't be detected.
- Optional Face ID lock (Settings in the app), with passcode fallback; the app also hides content in the app switcher when locked.
- Storage: SwiftData in the App Group, `cloudKitDatabase: .none`. No networking APIs anywhere.

## If the project file won't open

Fallback with XcodeGen: `brew install xcodegen && cd clipvault && xcodegen` — regenerates `ClipVault.xcodeproj` from `project.yml`.
