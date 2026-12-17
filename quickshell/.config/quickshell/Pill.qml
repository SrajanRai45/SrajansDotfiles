import QtQuick
import QtQuick.Layouts
import "theme"

// A horizontal capsule that lines up whatever you put inside it.
//
//   Pill {
//       BarIcon { icon: "wifi" }
//       BarIcon { icon: "bluetooth" }
//   }
Rectangle {
    id: root

    default property alias content: row.data
    property int padding: 4
    property int spacing: 0

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: 34
    radius: height / 2
    color: Theme.bgDark
    border.width: 1
    border.color: Theme.bgHighlight

    RowLayout {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: root.padding
        spacing: root.spacing
    }
}
