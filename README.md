# Claude Legacy

> Run [Claude](https://claude.ai) on older iOS versions — no iOS 18 required.

The official Claude app from Anthropic requires **iOS 18**. The claude.ai website works starting from **iOS 16.4**. This project goes further, bringing Claude to **iOS 15** and potentially earlier.

<p align="center">
  <img src="assets/screenshot_1.PNG" width="300" alt="Claude running on iOS 15"/>
</p>

## How It Works

Claude Legacy is a lightweight native iOS app that wraps claude.ai in a `WKWebView` and injects a JavaScript patch at page load. The patch rewrites incompatible ES2022+ syntax (like class static initialization blocks) that older Safari versions can't parse, allowing the site to load and run normally.

## Dependencies
- [legacy-transpiler](https://github.com/mgefimov/legacy-transpiler) - Fast runtime transpiler for unsupported JS syntax
- [Polyfills](https://github.com/PoomSmart/Polyfills) - Polyfills for unsupported JS api

## Installation

1. Download the latest `.ipa` from [Releases](https://github.com/mgefimov/claude-legacy-ios/releases)
2. Install using [TrollStore](https://github.com/opa334/TrollStore) or any other sideloading method (e.g. [AltStore](https://altstore.io), [Sideloadly](https://sideloadly.io))

## Compatibility

The app target and native UIKit fallbacks are configured for **iOS 12.0 and later**. The bundled JavaScript transpiler applies syntax rewrites for class fields, private fields, static blocks, logical assignment, and BigInt on older WebKit versions. It does **not yet lower every modern JavaScript construct**; notably optional chaining (`?.`) and nullish coalescing (`??`) can remain in the emitted source. If a remotely served Claude module uses syntax unsupported by the device's WebKit, it can still fail to parse. The Claude web client is remotely served and changes independently, so iOS 12–17.0 remains a compatibility target, not a verified guarantee.

| Device | iOS Version | Status |
|--------|-------------|--------|
| iPhone 13 | 15.5 | ✅ Verified by the original project |
| iPad 7 | 13.5.1 | ⚠️ UI issues, a bit slow (original project) |
| iOS 12.0–17.0 | — | 🎯 Compatibility target; requires device testing |

## Performance notes

- Polyfill files are read on a background queue; WebKit user scripts are installed on the main thread before navigation.
- Startup and module processing no longer emit a success log for every transpiled module by default.
- The ready check reads `textContent` rather than `innerText` to avoid forcing layout during repeated checks.
- The transpiler's existing cache remains enabled when the WebKit Cache API is available.

This app wraps the Claude website; it does not construct Claude API requests or control the model's prompt, conversation context, or server-side token accounting. These client-side changes can reduce local startup/UI overhead, but cannot promise fewer billed/input/output tokens without changing the conversation content or model behavior.

## Alternatives

- [reynard-browser](https://github.com/minh-ton/reynard-browser) — a Gecko-based web browser for iOS 13+. It uses Firefox's engine instead of the outdated WebKit bundled with older iOS, so modern sites like claude.ai load again.
