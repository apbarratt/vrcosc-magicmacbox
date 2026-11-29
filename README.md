# MagicMacBox

MagicMacBox is a native macOS companion for sending messages to a VRChat chatbox running on another device on your local network.

## Development setup

The project targets Apple silicon Macs running macOS 14 or later. It is intentionally dependency-free.

1. Install the current stable version of Xcode from the Mac App Store.
2. Open `MagicMacBox.xcodeproj` in Xcode.
3. Select the **MagicMacBox** scheme and **My Mac** destination, then press Run.

The initial shell opens a normal macOS window and provides the standard application menus and a Settings window. OSC configuration and message sending are subsequent MVP tasks.

### Command-line verification

With Xcode selected as the active developer directory, run:

```sh
swift build
swift test
xcodebuild -project MagicMacBox.xcodeproj -scheme MagicMacBox -configuration Debug build
```

The checked-in Xcode project contains no signing team. Use a local development team in Xcode if your installation asks for one; signing, notarisation, and distribution are deliberately outside this initial shell.
