# Android build and USB OTG setup

The source archive initially contains no generated `android/` platform folder. On a computer with Flutter SDK installed, run from the project root:

```bash
flutter create --platforms=android --org com.asifsial.modbus .
flutter pub get
```

In `android/app/src/main/AndroidManifest.xml`, inside the root `<manifest>` element, ensure these declarations exist:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-feature android:name="android.hardware.usb.host" android:required="false" />
```

Do not remove Flutter's generated `<application>` or `<activity>` configuration.

Build:

```bash
flutter analyze
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`

## USB serial

- Use an Android phone that supports USB host / OTG.
- Connect a supported USB-to-RS485 adapter.
- Android should show a USB permission prompt when the app opens the device.
- Some phones cannot provide enough current to power an adapter; use a powered OTG hub if necessary.
- Verify the adapter chipset is supported by the `usb_serial_next` plugin version resolved by `flutter pub get`.

## Modbus wiring and configuration

- Confirm RS485 A/B naming with the hardware manual; manufacturers sometimes reverse labels.
- Match baud rate, parity, data bits and stop bits.
- Use the correct slave ID and register address base.
- Use Modbus TCP (usually port 502) only when the gateway is configured for MBAP framing.
- Select RTU-over-TCP only when the gateway documentation explicitly says it forwards RTU frames over a TCP socket.

## Caution

Read operations are appropriate for initial validation. Write functions 05, 06, 15 and 16 can change equipment state or configuration. Use only documented, safe registers and test on a non-critical device first.
