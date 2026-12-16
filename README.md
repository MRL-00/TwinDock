<p align="center">
  <img width="132" src="Assets/TwinDock.png" alt="Two glass Docks, each with three matching icons">
</p>

<h1 align="center">TwinDock</h1>
<p align="center">Keep a Dock on every Mac display.</p>
<p align="center">
  <a href="https://github.com/MRL-00/TwinDock/releases/latest"><strong>Download for Mac</strong></a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="LICENSE">MIT license</a>
</p>

TwinDock leaves Apple's Dock where it is and adds a matching launcher to the bottom of each other display. Move the system Dock or unplug a monitor and TwinDock adjusts automatically.

It's a free Swift and AppKit menu bar app. It reads your Dock preferences locally, makes no network requests, and needs neither Accessibility nor Screen Recording permission.

## Install

Requires macOS 26 or later. The universal download includes Apple silicon and Intel builds.

1. Download the ZIP from [Releases](https://github.com/MRL-00/TwinDock/releases/latest), unzip it and move **TwinDock.app** into Applications.
2. Open TwinDock. Check the release notes for signing details and [Apple's guidance on opening downloaded apps](https://support.apple.com/en-us/102445) if macOS displays a warning.
3. Look for the two displays in the menu bar. Use that menu to refresh the launchers, hide them, enable **Open at Login**, or quit.

For the closest match, keep Apple's Dock at the bottom with automatic hiding off. TwinDock uses the space macOS reserves for the Dock to find its screen. When that space disappears, TwinDock remembers the last screen or defaults to the primary display.

## Everyday use

| Action | Result |
| --- | --- |
| Click an app | Launch it or bring it forward |
| Command-click an app or folder | Reveal it in Finder |
| Right-click a running app | Show, hide or quit it |
| Hold Shift over a launcher | Reach the window underneath until the pointer moves away |
| Change pins or icon size in Apple's Dock | See the changes on the other screens within a few seconds |

TwinDock shows Finder, pinned and running apps, pinned files and folders, and a Trash shortcut. Folders open in Finder. The extra launchers float over windows and leave window placement up to macOS. They omit minimized window thumbnails, badges, recent apps, magnification, and drag-and-drop. The Trash icon is static.

## Build from source

Use the Swift compiler and macOS 26 or newer SDK from Xcode or the Command Line Tools. No third-party packages are required.

```sh
git clone https://github.com/MRL-00/TwinDock.git
cd TwinDock
sh build.sh
open build/TwinDock.app
```

The build script creates a locally signed universal app. You can pass a different destination as the first argument to `sh build.sh`.

Run the display placement checks with the following commands.

```sh
mkdir -p build
swiftc -target "$(uname -m)-apple-macos26.0" Dock.swift Tests.swift -o build/TwinDockChecks
./build/TwinDockChecks
```

## Uninstall

Turn off **Open at Login** if enabled, quit TwinDock from the menu bar and move the app to Trash. TwinDock leaves your system Dock settings intact.

## License

Free to use, modify and distribute under the [MIT license](LICENSE).
