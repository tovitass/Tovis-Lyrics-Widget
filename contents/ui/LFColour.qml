import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

LFRow {
    id: row
    property alias text: input.text
    property string fallback: "#FFFFFF"
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            implicitWidth: 30
            implicitHeight: 30
            radius: 5
            color: /^#[0-9a-fA-F]{6}$/.test(input.text) ? input.text : row.fallback
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, .3)
        }
        QQC2.TextField {
            id: input
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            placeholderText: row.fallback
            validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
            selectByMouse: true
        }
    }
}
