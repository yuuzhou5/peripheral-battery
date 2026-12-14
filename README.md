# Peripheral Battery

Check your keyboard and mouse battery levels in the macOS menu bar. This native Swift and AppKit app refreshes every 60 seconds and whenever your Mac wakes up. To refresh manually, click the menu bar icon and choose **Atualizar agora** (Refresh now).

## Tested devices

| Device | Connection | Battery information |
| --- | --- | --- |
| Keychron K17 Max | Bluetooth Low Energy | Battery percentage, even with the USB receiver unplugged |
| Logitech G PRO X Superlight 2 | LIGHTSPEED receiver `046D:C547` | Battery percentage and charging status |

The K17 Max works over Bluetooth with its stock firmware. The app reads the accessory battery level reported by macOS. For the mouse, it queries the [HID++ Unified Battery feature](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-logitech-hidpp.c).

## Build and run

You’ll need macOS 13 or later and the Xcode Command Line Tools. If needed, install them with `xcode-select --install`. The app has no third-party dependencies.

```sh
git clone https://github.com/yuuzhou5/peripheral-battery.git
cd peripheral-battery
zsh build.sh
open "build/Peripheral Battery.app"
```

To install the app, copy **Peripheral Battery.app** from `build` to `~/Applications`. To launch it automatically when you sign in, add that copy to your login items under **System Settings → General → Login Items**.

## Diagnostics

After building the app, run these commands from the project root.

```sh
app="build/Peripheral Battery.app/Contents/MacOS/PeripheralBattery"
"$app" --check      # Show current battery readings
"$app" --self-test  # Test the decoders without connected devices
"$app" --probe      # Query device interfaces for diagnostics
```

- **Keyboard missing** — Wake the keyboard, check its Bluetooth connection, and run `pmset -g accps`. Look for a percentage next to `Keychron K17 Max`. The app hides the keyboard when it can’t get a valid reading.
- **Mouse shows a dash** — Move the mouse and choose **Atualizar agora** (Refresh now). The app discards the previous reading if a query fails.

All queries run locally. The app does not capture keystrokes, change device settings, or install firmware.
