// Island.qml: a dynamic island for Hyprland + Quickshell.
// Idle: date. Playing: cover + bars. Hover: player, clock, volume.
// Also shows notifications, volume changes and charger events.
// Keybind:  qs ipc call island toggle

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import "theme"

Scope {
    id: root

    // ───────────── config ─────────────
    property var server: null               // your NotificationServer
    property bool showNotifications: true
    property int topMargin: 0
    property int defaultTimeout: 6000

    // ───────────── media ─────────────
    readonly property var player: {
        const all = Mpris.players.values;
        return all.find(p => p.isPlaying) ?? all.find(p => p.trackTitle) ?? null;
    }
    readonly property bool playing: player !== null && player.isPlaying

    // ───────────── notifications (newest first, older ones follow) ─────────────
    readonly property var note: {
        if (!showNotifications || !server)
            return null;
        const all = server.trackedNotifications.values;
        return all.length ? all[all.length - 1] : null;
    }
    readonly property int noteTimeout: {
        if (!note)
            return 0;
        if (note.expireTimeout > 0)
            return note.expireTimeout * 1000;
        return note.urgency === NotificationUrgency.Critical ? 0 : defaultTimeout;
    }
    property bool held: false               // pointer is over the island
    // restart the countdown for each new or updated notification; hovering pauses it
    function arm() {
        if (noteTimeout > 0 && !held)
            life.restart();
        else
            life.stop();
    }
    onNoteChanged: Qt.callLater(arm)
    onHeldChanged: arm()
    Connections {
        target: root.note
        function onSummaryChanged() {
            root.arm();
        }
        function onBodyChanged() {
            root.arm();
        }
    }
    Timer {
        id: life
        interval: Math.max(1, root.noteTimeout)
        onTriggered: if (root.note)
            root.note.expire()
    }

    // ───────────── volume + charger pop-ups ─────────────
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool unplugged: UPower.onBattery
    readonly property int battery: Math.round(UPower.displayDevice.percentage * 100)
    property string osdKind: "volume"

    function flash(kind) {
        if (!startup.running) {
            osdKind = kind;
            osd.restart();
        }
    }
    function setVolume(v) {
        if (sink && sink.audio)
            sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    onVolumeChanged: flash("volume")
    onMutedChanged: flash("volume")
    onUnpluggedChanged: flash("power")

    Timer {
        id: startup
        interval: 1500
        running: true
    }
    Timer {
        id: osd
        interval: 1600
    }

    property bool pinned: false
    IpcHandler {
        target: "island"
        function toggle(): void {
            root.pinned = !root.pinned;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    component Label: Text {
        color: Theme.fg
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
        elide: Text.ElideRight
    }
    component Icon: Text {
        color: Theme.fg
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
    }
    component Btn: Icon {
        signal clicked
        font.pixelSize: 26
        opacity: enabled ? 1 : 0.35
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
    component Art: ClippingRectangle {
        id: art
        property string source: ""
        property string fallback: "music_note"
        radius: width / 4
        color: Theme.bgHighlight
        Icon {
            anchors.centerIn: parent
            text: art.fallback
            color: Theme.magenta
            font.pixelSize: 16
        }
        Image {
            anchors.fill: parent
            source: art.source
            sourceSize: Qt.size(144, 144)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    component Bar: Rectangle {
        property real value: 0
        property color fill: Theme.magenta
        implicitHeight: 5
        radius: height / 2
        color: Theme.bgHighlight
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, parent.value))
            height: parent.height
            radius: parent.radius
            color: parent.fill
        }
    }
    component View: Item {
        property bool shown: false
        y: 2
        anchors.horizontalCenter: parent.horizontalCenter
        opacity: shown ? 1 : 0
        visible: opacity > 0
        enabled: shown
        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }
        }
    }

    // ───────────── one island per monitor ─────────────
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            anchors.top: true
            margins.top: root.topMargin
            implicitWidth: 480
            implicitHeight: 240
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore   // the bar already reserves this row
            WlrLayershell.namespace: "qs-island"
            WlrLayershell.layer: mode === "note" || mode === "osd" ? WlrLayer.Overlay : WlrLayer.Top
            mask: Region {
                item: island
            }

            property bool open: false
            readonly property bool focused: !Hyprland.focusedMonitor || Hyprland.monitorFor(modelData)?.name === Hyprland.focusedMonitor.name
            readonly property string mode: {
                if (root.note && focused)
                    return "note";
                if (open || (root.pinned && focused))
                    return "open";
                if (osd.running && focused)
                    return "osd";
                return root.playing ? "media" : "idle";
            }

            Notch {
                anchors.horizontalCenter: parent.horizontalCenter
                body: island.width
                bodyHeight: Math.max(38, island.height)   // guard against bounce undershoot
            }

            Rectangle {
                id: island
                anchors.horizontalCenter: parent.horizontalCenter
                width: ({
                        idle: 200,
                        media: 270,
                        osd: 280,
                        open: 380,
                        note: 420
                    })[win.mode]
                height: win.mode === "open" ? openView.height + 4 : win.mode === "note" ? noteView.height + 4 : 38
                color: "transparent"
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 0.9
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 340
                        easing.type: Easing.OutBack
                        easing.overshoot: 0.7
                    }
                }

                HoverHandler {
                    id: hover
                    onHoveredChanged: root.held = hovered
                }
                Timer {
                    interval: 160
                    running: hover.hovered && !win.open
                    onTriggered: win.open = true
                }
                Timer {
                    interval: 400
                    running: !hover.hovered && win.open
                    onTriggered: win.open = false
                }
                MouseArea {
                    anchors.fill: parent
                    onWheel: wheel => root.setVolume(root.volume + (wheel.angleDelta.y > 0 ? 0.02 : -0.02))
                }

                // critical notifications get a red strip
                Rectangle {
                    visible: win.mode === "note" && root.note?.urgency === NotificationUrgency.Critical
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: 80
                    height: 3
                    radius: 1.5
                    color: Theme.red
                }

                // ── idle ──
                View {
                    shown: win.mode === "idle"
                    width: 200
                    height: 34
                    Row {
                        anchors.centerIn: parent
                        spacing: 10
                        Label {
                            text: Qt.formatDateTime(clock.date, "h:mm AP")
                            font.bold: true
                        }
                    }
                }

                // ── now playing, compact ──
                View {
                    shown: win.mode === "media"
                    width: 270
                    height: 34
                    Art {
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        source: root.player?.trackArtUrl ?? ""
                    }
                    Label {
                        x: 38
                        anchors.verticalCenter: parent.verticalCenter
                        width: 132
                        text: root.player?.trackTitle ?? ""
                        font.pixelSize: 12
                    }
                    Label {
                        anchors.right: parent.right
                        anchors.rightMargin: 34
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(clock.date, "h:mm AP")
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                        height: 16
                        spacing: 2
                        Repeater {
                            model: [420, 300, 360]
                            Rectangle {
                                id: eq
                                required property int modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: 4
                                radius: 1.5
                                color: Theme.magenta
                                SequentialAnimation on height {
                                    running: win.mode === "media"
                                    loops: Animation.Infinite
                                    NumberAnimation {
                                        to: 16
                                        duration: eq.modelData
                                    }
                                    NumberAnimation {
                                        to: 4
                                        duration: eq.modelData
                                    }
                                }
                            }
                        }
                    }
                }

                // ── volume / charger ──
                View {
                    shown: win.mode === "osd"
                    width: 280
                    height: 34
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10
                        readonly property bool power: root.osdKind === "power"
                        Icon {
                            text: parent.power ? (root.unplugged ? "battery_android_4" : "bolt") : root.muted ? "volume_off" : "volume_up"
                            color: parent.power ? Theme.green : Theme.magenta
                        }
                        Bar {
                            Layout.fillWidth: true
                            value: parent.power ? root.battery / 100 : root.muted ? 0 : root.volume
                            fill: parent.power ? Theme.green : Theme.magenta
                        }
                        Label {
                            text: (parent.power ? root.battery : Math.round(root.volume * 100)) + "%"
                        }
                    }
                }

                // ── expanded ──
                View {
                    id: openView
                    shown: win.mode === "open"
                    width: 380
                    height: openCol.implicitHeight + 32

                    ColumnLayout {
                        id: openCol
                        x: 18
                        y: 16
                        width: parent.width - 36
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                text: Qt.formatDateTime(clock.date, "h:mm AP")
                                font.pixelSize: 22
                                font.bold: true
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            Label {
                                text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                                color: Theme.fgDark
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: root.player !== null
                            spacing: 12
                            Art {
                                Layout.preferredWidth: 64
                                Layout.preferredHeight: 64
                                source: root.player?.trackArtUrl ?? ""
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Label {
                                    Layout.fillWidth: true
                                    text: root.player?.trackTitle || "Unknown title"
                                    font.bold: true
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: root.player?.trackArtist ?? ""
                                    color: Theme.comment
                                    font.pixelSize: 12
                                }
                                Row {
                                    spacing: 18
                                    Btn {
                                        text: "skip_previous"
                                        enabled: root.player?.canGoPrevious ?? false
                                        onClicked: root.player.previous()
                                    }
                                    Btn {
                                        text: root.playing ? "pause" : "play_arrow"
                                        color: Theme.magenta
                                        enabled: root.player?.canTogglePlaying ?? false
                                        onClicked: root.player.togglePlaying()
                                    }
                                    Btn {
                                        text: "skip_next"
                                        enabled: root.player?.canGoNext ?? false
                                        onClicked: root.player.next()
                                    }
                                }
                            }
                        }

                        Bar {
                            Layout.fillWidth: true
                            visible: (root.player?.positionSupported ?? false) && root.player.length > 0
                            value: visible ? root.player.position / root.player.length : 0
                            fill: Theme.blue
                            Timer {
                                interval: 1000
                                repeat: true
                                running: win.mode === "open" && root.playing
                                onTriggered: root.player.positionChanged()
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Btn {
                                text: root.muted ? "volume_off" : "volume_up"
                                font.pixelSize: 20
                                onClicked: if (root.sink?.audio)
                                    root.sink.audio.muted = !root.muted
                            }
                            Bar {
                                Layout.fillWidth: true
                                value: root.volume
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -7
                                    onPressed: mouse => root.setVolume((mouse.x - 7) / parent.width)
                                    onPositionChanged: mouse => root.setVolume((mouse.x - 7) / parent.width)
                                }
                            }
                            Label {
                                text: Math.round(root.volume * 100) + "%"
                            }
                        }
                    }
                }

                // ── notification: left click opens, right click dismisses ──
                View {
                    id: noteView
                    shown: win.mode === "note"
                    width: 420
                    height: noteCol.implicitHeight + 28

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            const n = root.note;
                            if (!n)
                                return;
                            const def = n.actions.find(a => a.identifier === "default");
                            if (mouse.button === Qt.LeftButton && def)
                                def.invoke();
                            else
                                n.dismiss();
                        }
                    }

                    ColumnLayout {
                        id: noteCol
                        x: 16
                        y: 14
                        width: parent.width - 32
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            Art {
                                Layout.preferredWidth: 44
                                Layout.preferredHeight: 44
                                Layout.alignment: Qt.AlignTop
                                fallback: "notifications"
                                source: {
                                    const n = root.note;
                                    if (!n)
                                        return "";
                                    if (n.image)
                                        return n.image;
                                    const ic = n.appIcon || n.desktopEntry;
                                    if (!ic)
                                        return "";
                                    if (ic.startsWith("/"))
                                        return "file://" + ic;
                                    return ic.indexOf(":/") > 0 ? ic : Quickshell.iconPath(ic, true);
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label {
                                    Layout.fillWidth: true
                                    text: root.note?.appName || "Notification"
                                    color: Theme.comment
                                    font.pixelSize: 11
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: root.note?.summary ?? ""
                                    textFormat: Text.PlainText
                                    font.bold: true
                                }
                                Label {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: root.note?.body ?? ""
                                    textFormat: Text.StyledText
                                    color: Theme.fgDark
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            visible: actions.count > 0
                            spacing: 6
                            Repeater {
                                id: actions
                                model: root.note ? root.note.actions.filter(a => a.identifier !== "default") : []
                                Rectangle {
                                    id: chip
                                    required property var modelData
                                    width: chipText.implicitWidth + 22
                                    height: 26
                                    radius: 13
                                    color: chipArea.containsMouse ? Theme.selection : Theme.bgHighlight
                                    Label {
                                        id: chipText
                                        anchors.centerIn: parent
                                        text: chip.modelData.text
                                        font.pixelSize: 11
                                    }
                                    MouseArea {
                                        id: chipArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: chip.modelData.invoke()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
