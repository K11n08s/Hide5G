# Hide5G

Hides the 5G options in Settings for all carriers. With Turkish carriers, Settings looks like it did before iOS 16.4.

iOS 16.4 enabled 5G support in Turkey, which made the 5G options appear in the cellular settings there. Hide5G removes these options from the interface, whichever carrier you use.

> **Hide5G does not turn 5G off.** It only hides the options. If your iPhone is in a 5G mode, Settings will show LTE, but the phone can still use 5G. To actually stop using 5G, select LTE in Voice & Data **before** installing.

## What it hides

- **Voice & Data:** the 5G Auto and 5G On rows. LTE and the other modes stay, including LTE labelled "4.5G".
- **5G Standalone** and **VoNR** switches.
- **Data Mode:** "Allow More Data on 5G". The plain Low Data Mode switch is shown instead.
- Footer texts on the Voice & Data screen that mention 5G.

## Compatibility

- Rootless jailbreaks only.
- Made for iOS 16.4 and later. The hooks were written against iOS 16.0 and 17 headers.
- If a class or method is missing on your iOS version, that hook is skipped and the option stays visible.
- Works with all carriers. The tweak does not check which SIM is installed.

## Installation

1. Download the `.deb` from Releases.
2. Install it with Sileo or Zebra.
3. Close Settings in the app switcher and open it again.

To bring the options back, uninstall the package and reopen Settings.

## Building

Requires [Theos](https://theos.dev) and an iOS 16.5 SDK.

```sh
make package FINALPACKAGE=1
```

Build on macOS with a current Xcode. The default Theos toolchain on Linux produces the old arm64e ABI, which can crash Settings on iPhone 12 and later.

## How it works

Hide5G is loaded only into the Settings app and hooks the classes in `SettingsCellularUI.framework` that create the 5G options. It does not touch CommCenter, carrier bundles or any system file.

## License

[MIT](LICENSE)
