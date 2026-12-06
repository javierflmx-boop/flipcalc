# Flip for iPhone (Xcode)

A native SwiftUI version of FlipCalc, with the same four tabs and the same math as the website
(Flip 70%, By House Price, Sell Price, Repair Budget). The website files at the top of this repo are not changed.

## Run it on your iPhone

1. On your Mac, get this branch: on GitHub open the repo, switch to the `xcode-ios-app` branch, then **Code > Download ZIP**
   (or in Xcode: **Integrate > Clone**, paste the repo address, pick the `xcode-ios-app` branch).
   Put the folder in "Apps for Apple" if you like.
2. Double-click `ios/Flip.xcodeproj` to open it in Xcode (Xcode 15 or newer).
3. Click **Flip** at the top of the left sidebar, then the **Flip** target, then **Signing & Capabilities**.
   Leave **Automatically manage signing** on and pick your team under **Team**.
   If Xcode says the bundle ID is taken, change `com.lumilaholdings.flip` to anything unique, like `com.lumilaholdings.flipcalc`.
4. Plug in your iPhone (or use Wi-Fi pairing), pick it in the device menu at the top of Xcode, and press **Run** (▶).
5. First time only, on the iPhone: **Settings > Privacy & Security > Developer Mode** on (it restarts), and if asked,
   **Settings > General > VPN & Device Management** and trust your developer certificate.

You can also press ▶ with an iPhone simulator selected to try it on the Mac.

## What's inside

| File | What it does |
|---|---|
| `Flip/FlipMath.swift` | The flip math, copied one-to-one from the website's CALC block |
| `Flip/Format.swift` | Money formatting ($165K, $165,000) matching the website |
| `Flip/FlipModel.swift` | Screen state: typing, tabs carrying numbers over, Calculate, saved deals |
| `Flip/ContentView.swift` | Main screen: header, tabs, big number, fields, Calculate |
| `Flip/ResultsView.swift` | Results per tab: deal check, damage options, "how it adds up" |
| `Flip/KeypadAndStrips.swift` | The custom keypad (× 1,000 key) and the right-hand summary column |
| `Flip/SavedDealsView.swift` | Saved deals list (kept on the phone) |
| `Flip/Content.swift`, `Flip/Theme.swift` | Labels, help texts and the calm light colors |

If you change the math on the website, change `FlipMath.swift` the same way so both agree.

## Before the App Store

- App icon is a simple placeholder (house with an up arrow). Swap `Flip/Assets.xcassets/AppIcon.appiconset/AppIcon.png` for a final 1024×1024 icon if you want.
- Saved deals from the website don't move over; the app keeps its own list on the phone.
- Version 1.0 (build 1), iPhone only, portrait, no tracking, no network use.
