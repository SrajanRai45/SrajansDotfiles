import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts
import "theme"

ShellRoot {
    id: shell

    // ───────────── config ─────────────
    readonly property int barHeight: 38         // height of the top tabs
    readonly property int edge: 4               // gap between capsules and the screen edge
    readonly property int gap: 6                // gap between capsules
    readonly property int flyoutSpace: 52       // transparent room under the bar for hover labels
    readonly property int workspaceCount: 10    // total workspaces you use
    readonly property int visibleWorkspaces: 5  // how many are shown in the bar at once
    readonly property var launcherCommand: []   // clicking the top icon runs this, e.g. ["fuzzel"]

    readonly property var powerActions: [
        {
            icon: "lock",
            tip: "Lock",
            color: Theme.blue,
            lock: true
        },
        {
            icon: "logout",
            tip: "Log out",
            color: Theme.yellow,
            cmd: ["hyprctl", "dispatch", "exit"]
        },
        {
            icon: "restart_alt",
            tip: "Restart",
            color: Theme.orange,
            cmd: ["systemctl", "reboot"]
        },
        {
            icon: "power_off",
            tip: "Shut down",
            color: Theme.red,
            cmd: ["systemctl", "poweroff"]
        }
    ]

    // lockscreen (also once for the whole shell, it covers every monitor itself)
    LockScreen {
        id: lockScreen
    }

    // dynamic island (top centre). false = keep the old top-right popup cards
    readonly property bool islandNotifications: true

    // screen border (declared first so it sits underneath the bar)
    Frame {
        thickness: shell.edge + 2
        barHeight: shell.barHeight
    }

    // date on the wallpaper, bottom-right (click-through)
    DateWidget {}

    Island {
        server: notifications.server
        showNotifications: shell.islandNotifications
    }

    // notifications live once for the whole shell (not per monitor)
    Notifications {
        id: notifications
        popups: !shell.islandNotifications
        topMargin: 48

        bgColor: Theme.bgDark
        fgColor: Theme.fg
        dimColor: Theme.comment
        surfaceColor: Theme.bgHighlight
        accentColor: Theme.magenta
        accent2Color: Theme.blue
        lowColor: Theme.cyan
        criticalColor: Theme.red
        critical2Color: Theme.orange
    }

    // ───────────── shared state ─────────────
    // audio
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: shell.sink ? [shell.sink] : []
    }
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true
    readonly property string volumeIcon: {
        if (muted || volume === 0)
            return "volume_off";
        if (volume < 0.34)
            return "volume_mute";
        if (volume < 0.67)
            return "volume_down";
        return "volume_up";
    }

    function setVolume(v) {
        if (sink && sink.audio)
            sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    // hyprland
    function hasWorkspace(id) {
        const all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++)
            if (all[i].id === id)
                return true;
        return false;
    }

    readonly property string activeTitle: ToplevelManager.activeToplevel ? ToplevelManager.activeToplevel.title : ""

    Scope {
        id: bluetoothChecker

        property bool isAdapterEnabled: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false

        // Filter the devices list to find ones where connected is true
        property var activeDevices: {
            if (!isAdapterEnabled || !Bluetooth.devices)
                return [];

            let connectedList = [];
            for (let i = 0; i < Bluetooth.devices.values.length; i++) {
                let dev = Bluetooth.devices.values[i];
                // Check if the device is actively connected
                if (dev.connected) {
                    connectedList.push(dev);
                }
            }
            return connectedList;
        }

        property bool hasConnectedDevices: activeDevices.length > 0

        property string primaryDeviceName: {
            if (!isAdapterEnabled)
                return "Off";
            if (!hasConnectedDevices)
                return "Nill";

            // Safely grab the name of the first truly connected device
            return activeDevices[0].name;
        }
    }

    Scope {
        id: wifiChecker

        // Find the wifi device and check if any network attached to it is connected
        property var activeWifiNetwork: {
            // Networking.devices contains all available network interfaces
            for (let i = 0; i < Networking.devices.values.length; i++) {
                let device = Networking.devices.values[i];
                // Check if it's a WiFi device and has networks
                if (device.type === DeviceType.Wifi && device.networks) {
                    for (let j = 0; j < device.networks.values.length; j++) {
                        let net = device.networks.values[j];
                        if (net.connected) {
                            return net; // Returns the connected WifiNetwork object
                        }
                    }
                }
            }
            return null;
        }

        // Convenience properties you can bind to your UI components
        property bool isConnected: activeWifiNetwork !== null
        property string networkName: isConnected ? activeWifiNetwork.name : "Disconnected"
    }

    Scope {
        id: iconProcessingForBattery
        property int batteryPercentage: Math.round(UPower.displayDevice.percentage * 100)
        property string icon: {
            if (UPower.onBattery) {
                if (batteryPercentage === 100) {
                    return "battery_android_full";
                } else if (batteryPercentage >= 70) {
                    return "battery_android_5";
                } else if (batteryPercentage >= 40) {
                    return "battery_android_4";
                } else if (batteryPercentage >= 20) {
                    return "battery_android_3";
                } else if (batteryPercentage > 10) {
                    return "battery_android_1";
                } else {
                    return "battery_android_alert";
                }
            } else {
                if (batteryPercentage === 100) {
                    return "battery_android_frame_bolt";
                } else if (batteryPercentage >= 70) {
                    return "battery_charging_80";
                } else if (batteryPercentage >= 40) {
                    return "battery_charging_60";
                } else if (batteryPercentage >= 20) {
                    return "battery_charging_30";
                } else {
                    return "battery_charging_full";
                }
            }
        }
    }

    readonly property color batteryColor: {
        const p = iconProcessingForBattery.batteryPercentage;
        if (!UPower.onBattery)
            return Theme.green;
        if (p <= 15)
            return Theme.red;
        if (p <= 30)
            return Theme.orange;
        return Theme.green;
    }

    // ───────────── the top bar (one per monitor), the island sits in its middle ─────────────
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar

            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: shell.barHeight + shell.flyoutSpace
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore   // Frame reserves the space
            WlrLayershell.namespace: "qs-bar"

            // only the capsules take input; everything else clicks through
            mask: Region {
                item: leftRow
                Region {
                    item: rightRow
                }
            }

            Notch {
                corner: true
                body: leftRow.width + 12
                bodyHeight: shell.barHeight
                Behavior on body { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
            Notch {
                anchors.right: parent.right
                corner: true
                mirrored: true
                body: rightRow.width + 12
                bodyHeight: shell.barHeight
            }

            // ── left: workspaces, window title ──
            RowLayout {
                id: leftRow
                x: 8
                y: 2
                height: 34
                spacing: shell.gap

                // app launcher: click opens fuzzel, click again closes it
                Pill {
                    id: launcherPill

                    BarIcon {
                        icon: "apps"
                        iconColor: Theme.blue
                        tip: "Apps"
                        onClicked: mouse => Quickshell.execDetached(["sh", "-c", "pkill -x fuzzel || exec fuzzel"])
                    }
                }

                Pill {
                    id: wsPill

                    Item {
                        id: wsBox

                        readonly property int cell: 28
                        readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
                        property int firstId: 1
                        readonly property int maxFirst: Math.max(1, shell.workspaceCount - shell.visibleWorkspaces + 1)

                        // scroll the window only when the active workspace leaves it
                        function followActive() {
                            const a = activeId;
                            if (a < 1 || a > shell.workspaceCount)
                                return;
                            let f = firstId;
                            if (a < f)
                                f = a;
                            else if (a > f + shell.visibleWorkspaces - 1)
                                f = a - shell.visibleWorkspaces + 1;
                            firstId = Math.max(1, Math.min(maxFirst, f));
                        }

                        onActiveIdChanged: followActive()
                        Component.onCompleted: followActive()

                        implicitWidth: Math.min(shell.visibleWorkspaces, shell.workspaceCount) * cell
                        implicitHeight: 26
                        clip: true

                        // sliding highlight
                        Rectangle {
                            visible: wsBox.activeId >= 1 && wsBox.activeId <= shell.workspaceCount
                            x: (wsBox.activeId - wsBox.firstId) * wsBox.cell + 1
                            width: 26
                            height: 26
                            radius: 13
                            color: Theme.magenta
                            Behavior on x {
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }
                        }

                        Row {
                            x: -(wsBox.firstId - 1) * wsBox.cell
                            Behavior on x {
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }

                            Repeater {
                                model: shell.workspaceCount

                                delegate: Text {
                                    required property int index
                                    readonly property int wsId: index + 1
                                    readonly property bool active: wsBox.activeId === wsId

                                    width: wsBox.cell
                                    height: 26
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: wsId
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    font.bold: active
                                    color: active ? Theme.bgDark : shell.hasWorkspace(wsId) ? Theme.fg : Theme.comment
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: mouse => {
                                const id = Math.floor(mouse.x / wsBox.cell) + wsBox.firstId;
                                if (id >= 1 && id <= shell.workspaceCount)
                                    Hyprland.dispatch("workspace " + id);
                            }
                            onWheel: wheel => Hyprland.dispatch(wheel.angleDelta.y > 0 ? "workspace e-1" : "workspace e+1")
                        }
                    }
                }

                Pill {
                    id: winPill
                    // stop before the widest island state (420px, centred)
                    readonly property real room: bar.width / 2 - 260 - launcherPill.width - wsPill.width - shell.gap * 2
                    visible: shell.activeTitle !== "" && room > 80

                    Item {
                        implicitWidth: Math.max(0, Math.min(titleText.implicitWidth + 16, winPill.room - winPill.padding * 2))
                        implicitHeight: 26

                        Text {
                            id: titleText
                            anchors.centerIn: parent
                            width: parent.width - 16
                            text: shell.activeTitle
                            elide: Text.ElideRight
                            color: Theme.fgDark
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                    }
                }
            }

            // ── right: tray, status, power ──
            RowLayout {
                id: rightRow
                anchors.right: parent.right
                anchors.rightMargin: 8
                y: 2
                height: 34
                spacing: shell.gap

                Pill {
                    visible: SystemTray.items.values.length > 0

                    Repeater {
                        model: SystemTray.items

                        delegate: BarIcon {
                            id: trayItem
                            required property var modelData

                            tip: modelData.tooltipTitle || modelData.title || modelData.id

                            IconImage {
                                anchors.centerIn: parent
                                width: 18
                                height: 18
                                source: trayItem.modelData.icon
                            }

                            onClicked: mouse => {
                                const it = trayItem.modelData;
                                if (mouse.button === Qt.MiddleButton) {
                                    it.secondaryActivate();
                                } else if (mouse.button === Qt.LeftButton && !it.onlyMenu) {
                                    it.activate();
                                } else if (it.hasMenu) {
                                    const p = trayItem.mapToItem(null, 0, trayItem.height + 6);
                                    it.display(bar, p.x, p.y);
                                }
                            }
                        }
                    }
                }

                Pill {
                    BarIcon {
                        icon: wifiChecker.isConnected ? "wifi" : "wifi_off"
                        iconColor: wifiChecker.isConnected ? Theme.blue : Theme.comment
                        tip: wifiChecker.networkName
                    }
                    BarIcon {
                        icon: bluetoothChecker.isAdapterEnabled ? "bluetooth" : "bluetooth_disabled"
                        iconColor: bluetoothChecker.isAdapterEnabled ? Theme.cyan : Theme.comment
                        tip: bluetoothChecker.primaryDeviceName
                    }
                    BarIcon {
                        icon: shell.volumeIcon
                        iconColor: shell.muted ? Theme.comment : Theme.magenta
                        tip: shell.muted ? "Muted" : Math.round(shell.volume * 100) + "%"
                        onClicked: mouse => {
                            if (shell.sink && shell.sink.audio)
                                shell.sink.audio.muted = !shell.sink.audio.muted;
                        }
                        onScrolled: event => shell.setVolume(shell.volume + (event.angleDelta.y > 0 ? 0.02 : -0.02))
                    }
                    BarIcon {
                        icon: iconProcessingForBattery.icon
                        iconColor: shell.batteryColor
                        tip: iconProcessingForBattery.batteryPercentage + "%  " + (UPower.onBattery ? "On battery" : "Plugged in")
                    }
                }

                // power: click to expand leftwards, collapses when you leave it
                Pill {
                    id: powerPill
                    property bool open: false

                    HoverHandler {
                        id: powerHover
                    }
                    Timer {
                        interval: 1200
                        running: powerPill.open && !powerHover.hovered
                        onTriggered: powerPill.open = false
                    }

                    Item {
                        readonly property real target: powerPill.open ? shell.powerActions.length * 30 : 0

                        implicitWidth: target
                        implicitHeight: 28
                        visible: implicitWidth > 0.5
                        // only clip while animating, so hover labels still show once settled
                        clip: implicitWidth !== target

                        Behavior on implicitWidth {
                            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                        }

                        Row {
                            anchors.right: parent.right

                            Repeater {
                                model: shell.powerActions

                                delegate: BarIcon {
                                    id: powerOption
                                    required property var modelData

                                    icon: modelData.icon
                                    iconColor: modelData.color
                                    tip: modelData.tip
                                    onClicked: mouse => {
                                        if (powerOption.modelData.lock)
                                            lockScreen.lock();
                                        else
                                            Quickshell.execDetached(powerOption.modelData.cmd);
                                        powerPill.open = false;
                                    }
                                }
                            }
                        }
                    }

                    BarIcon {
                        icon: "power_settings_new"
                        iconColor: Theme.red
                        tip: powerPill.open ? "" : "Power"
                        onClicked: mouse => powerPill.open = !powerPill.open
                    }
                }
            }
        }
    }
}
