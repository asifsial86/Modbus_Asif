# Asif Modbus Analyzer — GitHub Android Build

Flutter Android project for Modbus RTU over USB serial, Modbus TCP and RTU-over-TCP diagnostics.

## Build APK on GitHub (phone-friendly)

1. Extract this ZIP on your phone.
2. Open your GitHub repository `Asif-Modbus-Tool`.
3. Upload the **contents** of this ZIP to the repository root. The root must directly contain `pubspec.yaml`, `lib/`, and `.github/` (do not upload only the ZIP and do not leave everything nested in another folder).
4. Open the repository's **Actions** tab.
5. Select **Build Android APK** and press **Run workflow**. A push to `main` or `master` also starts a build.
6. When the run completes successfully, open it and download the artifact **Asif-Modbus-Analyzer-APK**. Extract the downloaded artifact ZIP to obtain `app-release.apk`.

GitHub Actions usage is subject to the repository/account's available minutes and limits.

## Current implementation

- USB serial device discovery and Modbus RTU framing
- Modbus TCP (MBAP) and RTU-over-TCP modes
- FC01/02/03/04 reads and FC05/06/15/16 writes
- RTU CRC check, response validation, timeout and error events
- TX/RX frame log and cumulative frame/byte/error counters
- Register polling controls in the existing UI
- App footer: **Developed by Engineer Asif Sial**

## Important limitations — not yet a validated production release

- This source has not been compiled or tested on physical Android hardware in this workspace. GitHub Actions is configured to generate the Android project and attempt a release build; fix any build errors shown in the Actions log.
- USB OTG compatibility depends on the phone, USB host support, adapter chipset, cable and Android permissions. Test with the actual RS485 adapter and a known Modbus slave.
- Device profile names are starter profiles. Verified vendor/model register maps, scaling, signedness, word order and units must be added before displaying device-specific inverter/analyzer measurements.
- The electrical dashboard currently shows placeholders, not live decoded values. Do not use placeholder values for operational decisions.
- Verify every write register and value against the exact device manual before sending writes.
- Network discovery, persistent logging, CSV export and fully decoded vendor dashboards remain future development tasks.

## Project files

- `lib/main.dart` — Flutter user interface
- `lib/modbus_engine.dart` — Modbus communication engine
- `pubspec.yaml` — Flutter dependencies
- `.github/workflows/build-apk.yml` — GitHub Actions APK build workflow
