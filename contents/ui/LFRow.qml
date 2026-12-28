import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

Item {
    id: row
    property string label: ""
    property string hint: ""
    default property alias controls: controlColumn.data
    Layout.fillWidth: true
    implicitWidth: 280
    implicitHeight: grid.implicitHeight

    property Item gridContainer: GridLayout {
        id: grid
        parent: row
        anchors.left: parent.left
        anchors.right: parent.right
        columns: row.width < 430 ? 1 : 2
        columnSpacing: 14
        rowSpacing: 6

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 3
            QQC2.Label {
                text: row.label
                font.weight: Font.Medium
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            QQC2.Label {
                text: row.hint
                visible: row.hint.length > 0
                font.pixelSize: 12
                opacity: .68
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
        ColumnLayout {
            id: controlColumn
            Layout.fillWidth: grid.columns === 1
            Layout.minimumWidth: 0
            Layout.preferredWidth: grid.columns === 1 ? -1 : Math.min(280, Math.max(145, row.width * .42))
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            spacing: 4
        }
    }
}
