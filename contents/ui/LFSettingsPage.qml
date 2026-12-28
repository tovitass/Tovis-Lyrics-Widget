import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

Item {
    id: page
    default property alias sections: body.data
    implicitWidth: 650
    implicitHeight: Math.min(560, body.implicitHeight + 24)

    property Item scrollContainer: QQC2.ScrollView {
        id: scroll
        parent: page
        anchors.fill: parent
        clip: true
        contentWidth: availableWidth
        contentHeight: body.implicitHeight + 24
        QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff
        QQC2.ScrollBar.vertical.policy: QQC2.ScrollBar.AsNeeded

        ColumnLayout {
            id: body
            x: 12
            y: 12
            width: Math.max(1, scroll.availableWidth - 24)
            spacing: 12
        }
    }
}
