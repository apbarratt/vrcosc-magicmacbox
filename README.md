# MagicMacBox

MagicMacBox is a native macOS companion for sending messages to a VRChat chatbox running on another device on your local network.

## Development setup

The project targets Apple silicon Macs running macOS 14 or later. It is intentionally dependency-free.

1. Install the current stable version of Xcode from the Mac App Store.
2. Open `MagicMacBox.xcodeproj` in Xcode.
3. Select the **MagicMacBox** scheme and **My Mac** destination, then press Run.

## Send your first message

1. Connect the Mac and the device running VRChat to the same local network. Start VRChat and enable **OSC → Enabled** in its Action Menu.
2. Find the VRChat device's IPv4 address in that device's network settings. VRChat normally receives OSC on port 9000, although its actual port can differ; use the configured incoming port if changed.
3. In MagicMacBox, open **MagicMacBox → Settings** (⌘,), enter the device's IPv4 address and OSC port, and choose **Save Destination**.
4. Enter a message in the main window and press **Send** (or ⌘ Return). Look for the message in VRChat. **Clear VRChat Chatbox** sends a request to remove it.

The counter uses UTF-16 code units, up to 144; some emoji count as two or more units. A local UDP send does not confirm that VRChat received it. If no message appears, check the device address, incoming port, OSC setting, local network and any firewall. VRChat's OSC Debug view can help determine whether messages are arriving. See the [VRChat OSC guide](https://docs.vrchat.com/docs/osc-overview).

To reuse a message, enter it and choose **Save New**. Select a saved status to load it into the editor; edit and choose **Update** to replace that saved status, or **Delete** to remove it. Selecting a status does not send it: use **Send** when ready.

### Command-line verification

With Xcode selected as the active developer directory, run:

```sh
swift build
swift test
xcodebuild -project MagicMacBox.xcodeproj -scheme MagicMacBox -configuration Debug build
```

The checked-in Xcode project contains no signing team. Xcode can build a local development app; use a local development team if Xcode asks for one. This build is not a notarised release and is not intended for distribution. Signing, notarisation and updates are planned separately.
