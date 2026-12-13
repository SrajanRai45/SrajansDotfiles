import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import QtQuick
import "theme"

Scope {
    id: root

    // ───────────── config ─────────────
    property bool testMode: false         // auto-unlocks after 30s. Set false once your password works!
    readonly property string fontName: "JetBrainsMono Nerd Font"

    // ───────────── state (shared by all monitors) ─────────────
    property string password: ""
    property string errorText: ""
    property int testSecondsLeft: 30
    property string wallpaper: ""         // file URL, filled in from pywal

    // pywal saves the path of the current wallpaper in ~/.cache/wal/wal
    FileView {
        id: walFile
        path: Quickshell.env("HOME") + "/.cache/wal/wal"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const p = text().trim();
            // "wal --theme" has no image, so only accept a real path
            root.wallpaper = p.startsWith("/") ? "file://" + p.split("/").map(encodeURIComponent).join("/") : "";
        }
    }

    function lock() {
        if (session.locked)
            return;
        password = "";
        errorText = "";
        testSecondsLeft = 30;
        walFile.reload();
        session.locked = true;
    }

    function submit() {
        if (pam.active || password === "")
            return;
        errorText = "";
        if (!pam.start())
            errorText = "Couldn't start authentication";
    }

    // lock from a keybind or hypridle:  qs ipc call lock lock
    IpcHandler {
        target: "lock"
        function lock(): void {
            root.lock();
        }
    }

    PamContext {
        id: pam

        onPamMessage: {
            if (responseRequired)
                respond(root.password);
        }

        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success)
                session.locked = false;
            else if (result === PamResult.Failed)
                root.errorText = "Wrong password, try again";
            else if (result === PamResult.MaxTries)
                root.errorText = "Too many attempts, wait a moment";
            else
                root.errorText = "Authentication error, check PAM";
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.testMode && session.locked
        onTriggered: {
            root.testSecondsLeft -= 1;
            if (root.testSecondsLeft <= 0) {
                pam.abort();
                session.locked = false;
            }
        }
    }

    WlSessionLock {
        id: session

        WlSessionLockSurface {
            id: surface
            color: Theme.bgDark

            Image {
                id: wall
                anchors.fill: parent
                asynchronous: true
                cache: false
                source: root.wallpaper
                fillMode: Image.PreserveAspectCrop
            }

            // dim the wallpaper so text stays readable
            Rectangle {
                anchors.fill: parent
                visible: wall.status === Image.Ready
                color: Theme.bgDark
                opacity: 0.6
            }

            // click anywhere to get keyboard focus back
            MouseArea {
                anchors.fill: parent
                onClicked: input.forceActiveFocus()
            }

            TextInput {
                id: input
                width: 1
                height: 1
                opacity: 0
                focus: true
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData
                readOnly: pam.active

                Component.onCompleted: {
                    text = root.password;
                    forceActiveFocus();
                }
                onTextEdited: {
                    root.password = text;
                    root.errorText = "";
                }
                onAccepted: root.submit()
                Keys.onEscapePressed: {
                    if (!pam.active)
                        root.password = "";
                }

                Connections {
                    target: root
                    function onPasswordChanged() {
                        if (input.text !== root.password)
                            input.text = root.password;
                    }
                }
            }

            // ── big stacked clock, same layout as the one in your bar ──
            Column {
                id: content

                readonly property int digits: Math.min(surface.height * 0.24, 260)

                anchors {
                    left: parent.left
                    leftMargin: parent.width * 0.09
                    verticalCenter: parent.verticalCenter
                }
                spacing: 24

                Column {
                    spacing: -content.digits * 0.2

                    Text {
                        text: Qt.formatDateTime(clock.date, "hh AP").split(" ")[0]
                        color: Theme.fg
                        font.family: root.fontName
                        font.pixelSize: content.digits
                        font.bold: true
                    }
                    Text {
                        text: Qt.formatDateTime(clock.date, "mm")
                        color: Theme.magenta
                        font.family: root.fontName
                        font.pixelSize: content.digits
                        font.bold: true
                    }
                }

                Row {
                    spacing: 12

                    Text {
                        text: Qt.formatDateTime(clock.date, "AP")
                        color: Theme.yellow
                        font.family: root.fontName
                        font.pixelSize: 18
                    }
                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                        color: Theme.fgDark
                        font.family: root.fontName
                        font.pixelSize: 18
                    }
                }

                // ── password capsule ──
                Rectangle {
                    width: 320
                    height: 52
                    radius: height / 2
                    color: Theme.bgHighlight
                    border.width: 2
                    border.color: root.errorText !== "" ? Theme.red : pam.active ? Theme.blue : "transparent"

                    transform: Translate {
                        id: nudge
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        opacity: pam.active ? 0.4 : 1

                        Repeater {
                            model: Math.min(root.password.length, 18)

                            Rectangle {
                                width: 10
                                height: 10
                                radius: 5
                                color: Theme.magenta
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.password === ""
                        text: root.errorText !== "" ? root.errorText : "Type your password"
                        color: root.errorText !== "" ? Theme.red : Theme.comment
                        font.family: root.fontName
                        font.pixelSize: 13
                    }

                    SequentialAnimation {
                        id: shake
                        NumberAnimation {
                            target: nudge
                            property: "x"
                            to: -12
                            duration: 50
                        }
                        NumberAnimation {
                            target: nudge
                            property: "x"
                            to: 12
                            duration: 80
                        }
                        NumberAnimation {
                            target: nudge
                            property: "x"
                            to: -6
                            duration: 70
                        }
                        NumberAnimation {
                            target: nudge
                            property: "x"
                            to: 0
                            duration: 60
                        }
                    }

                    Connections {
                        target: root
                        function onErrorTextChanged() {
                            if (root.errorText !== "")
                                shake.restart();
                        }
                    }
                }
            }

            // ── battery (hidden on desktops) ──
            Text {
                anchors {
                    left: content.left
                    bottom: parent.bottom
                    bottomMargin: 32
                }
                visible: UPower.displayDevice.isLaptopBattery
                text: Math.round(UPower.displayDevice.percentage * 100) + "% " + (UPower.onBattery ? "on battery" : "plugged in")
                color: Theme.comment
                font.family: root.fontName
                font.pixelSize: 14
            }

            Text {
                anchors {
                    right: parent.right
                    top: parent.top
                    margins: 24
                }
                visible: root.testMode
                text: "Test mode: unlocks in " + root.testSecondsLeft + "s"
                color: Theme.yellow
                font.family: root.fontName
                font.pixelSize: 14
            }
        }
    }
}
