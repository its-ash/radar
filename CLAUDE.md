# Radar (store id: radar / package: com.itsash.airscope)

Unified Wi-Fi analyzer and LAN device scanner (merges former `airscope` and `netlook`). Keeps Android `applicationId` `com.itsash.airscope` so existing installs update seamlessly.

## Layout

- `lib/core/`: Wi-Fi math, security, scan throttle + subnet math, SSDP, NetBIOS, device classifier, Wake-on-LAN, port specs, map layout.
- `lib/platform/`: `WifiSource`/`WifiChannel` (`com.itsash.airscope/wifi`, `/scan`, `/connection`) and `NetPlatform`/`NetChannel` (`com.itsash.airscope/net`).
- `lib/scan/`, `lib/state/`, `lib/store/`: `NetScanner`, `PortScanner`, `WifiController`, `DeviceStore`.
- `lib/screens/`: 4-tab `UiShell` (`Networks`, `Channels`, `Signal` [Live + Walk test], `Devices`), `DeviceScreen`, `PortScanScreen`, `MapScreen`, `SettingsScreen`.
- `android/.../`: `MainActivity.kt`, `WifiStreams.kt`, `NetInfoReader.kt`, `NsdBrowser.kt`, `NetWatch.kt` (keep `proguard-rules.pro` for WorkManager Room).

## Commands

- `make run`, `make test`, `make build`, `make clean`, `make deploy` (via `store.mk`).
