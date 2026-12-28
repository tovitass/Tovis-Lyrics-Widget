import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFRow {
    property alias checked: input.checked
    QQC2.Switch {
        id: input
        Layout.alignment: Qt.AlignRight
    }
}
