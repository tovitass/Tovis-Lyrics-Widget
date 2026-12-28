import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFRow {
    property alias value: input.value
    property alias minimum: input.from
    property alias maximum: input.to
    property alias step: input.stepSize
    QQC2.SpinBox {
        id: input
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        editable: true
    }
}
