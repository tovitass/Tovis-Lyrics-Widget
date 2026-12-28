import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_kineticEnabled: kineticEnabled.checked
    property alias cfg_fontFamily: fontFamily.text
    property alias cfg_fontSize: fontSize.value
    property alias cfg_bold: bold.checked
    property alias cfg_italic: italic.checked
    property alias cfg_letterSpacing: letterSpacing.value
    property alias cfg_sizeVariation: sizeVariation.value
    property alias cfg_verticalVariation: verticalVariation.value
    property alias cfg_wordTilt: wordTilt.value

    LFSection {
        title: qsTr("Font")

        LFToggle {
            id: kineticEnabled
            label: qsTr("Animated typography")
            hint: qsTr("Turn off for ordinary, still text without kinetic effects.")
        }
        LFText {
            id: fontFamily
            label: qsTr("Font family")
            hint: qsTr("Name of an installed desktop font.")
            placeholderText: "sans-serif"
        }
        LFSpin {
            id: fontSize
            label: qsTr("Base size (px)")
            hint: qsTr("Starting font size before automatic fitting.")
            minimum: 12; maximum: 160; step: 1
        }
        LFToggle {
            id: bold
            label: qsTr("Bold")
            hint: qsTr("Use a heavier font weight.")
        }
        LFToggle {
            id: italic
            label: qsTr("Italic")
            hint: qsTr("Slant the selected font.")
        }
        LFSpin {
            id: letterSpacing
            label: qsTr("Letter spacing (px)")
            hint: qsTr("Bring letters closer or spread them apart.")
            minimum: -3; maximum: 12; step: 1
        }
    }
    LFSection {
        title: qsTr("Word styling")
        subtitle: qsTr("Changes the shape of the text independently of idle movement.")

        LFSpin {
            id: sizeVariation
            label: qsTr("Size variation (%)")
            hint: qsTr("Big words, little words, dramatic words! Give lyrics more character. :P")
            minimum: 0; maximum: 100; step: 5
        }
        LFSpin {
            id: verticalVariation
            label: qsTr("Height variation (%)")
            hint: qsTr("Vary word proportions and vertical baseline.")
            minimum: 0; maximum: 100; step: 5
        }
        LFSpin {
            id: wordTilt
            label: qsTr("Word tilt (%)")
            hint: qsTr("Give individual words a slight rotation.")
            minimum: 0; maximum: 100; step: 5
        }
    }
}
