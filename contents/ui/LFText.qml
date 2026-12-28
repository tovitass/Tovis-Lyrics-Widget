import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFRow {
    property alias text: input.text
    property alias placeholderText: input.placeholderText
    QQC2.TextField {
        id: input
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        selectByMouse: true
    }
}
