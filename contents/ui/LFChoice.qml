import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFRow {
    id: row
    property alias currentIndex: input.currentIndex
    property alias model: input.model
    signal activated(int index)
    QQC2.ComboBox {
        id: input
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        onActivated: function(index) { row.activated(index) }
    }
}
