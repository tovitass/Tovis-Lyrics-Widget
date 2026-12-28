import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: section
    property string title: ""
    property string subtitle: ""
    default property alias rows: body.data
    Layout.fillWidth: true
    implicitWidth: 300
    implicitHeight: contentLayout.implicitHeight + 26

    property Item panel: Rectangle {
        parent: section
        anchors.fill: parent
        radius: 9
        color: Kirigami.Theme.alternateBackgroundColor
        border.width: 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, .12)
    }
    property Item contentLayout: ColumnLayout {
        parent: section
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 13
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            QQC2.Label {
                visible: section.title.length > 0
                text: section.title
                font.weight: Font.DemiBold
                font.pixelSize: 16
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            QQC2.Label {
                visible: section.subtitle.length > 0
                text: section.subtitle
                opacity: .72
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                font.pixelSize: 12
            }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, .12)
        }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 12
        }
    }
}
