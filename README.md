# Asif Modbus Analyzer

Flutter Android application starter for Modbus RTU over USB serial, Modbus TCP and RTU-over-TCP diagnostics.

## GitHub APK build

See `README_GITHUB.md`. Upload the contents of this project ZIP to the root of your GitHub repository, then open **Actions → Build Android APK → Run workflow**. Download the `Asif-Modbus-Analyzer-APK` artifact after a successful run and extract `app-release.apk`.

## Features currently implemented

- USB serial device discovery and Modbus RTU communication
- Modbus TCP (MBAP) and RTU-over-TCP
- FC01/02/03/04 read functions and FC05/06/15/16 write functions
- RTU CRC checking, response validation, timeouts and error events
- TX/RX communication log with cumulative frame and byte counters
- Register read/write screen and polling controls
- Footer branding: **Developed by Engineer Asif Sial**

## Not yet production-complete

The code has not been compiled or hardware-tested in this workspace. Device profile names are not equivalent to verified vendor register maps. The dashboard still uses placeholders; live voltage/current/power/frequency/energy values require exact model register maps and correct scaling/data formats. USB OTG support must be tested with the actual phone and adapter. Persistent logs, CSV export, network discovery and complete vendor-specific dashboards are not implemented yet. Always verify write addresses and values against the device's exact manual.
