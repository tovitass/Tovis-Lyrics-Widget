import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_positionMode: positionMode.currentIndex
    property alias cfg_customX: customX.value
    property alias cfg_customY: customY.value
    property alias cfg_travel: travel.value
    property alias cfg_edgePadding: edgePadding.value
    property alias cfg_lineWidth: lineWidth.value
    property alias cfg_lineAlign: lineAlign.currentIndex
    property alias cfg_phraseMode: phraseMode.currentIndex
    property alias cfg_wordSpacing: wordSpacing.value
    property alias cfg_lineGap: lineGap.value
    property alias cfg_rowTilt: rowTilt.value
    property alias cfg_stairStep: stairStep.value
    property alias cfg_sidewaysChance: sidewaysChance.value
    property alias cfg_sidewaysMaxLetters: sidewaysMaxLetters.value

    LFSection {
        title: qsTr("Desktop position")
        subtitle: qsTr("Positions are relative to the transparent widget area. Resize the widget in desktop edit mode.")

        LFChoice {
            id: positionMode
            label: qsTr("Line position")
            hint: qsTr("Stay put, roam around, or follow the cat. Your desktop, your stage!")
            model: [qsTr("Centre"), qsTr("Top left"), qsTr("Top centre"), qsTr("Top right"), qsTr("Centre left"), qsTr("Centre right"), qsTr("Bottom left"), qsTr("Bottom centre"), qsTr("Bottom right"), qsTr("Alternate diagonal"), qsTr("Cycle four corners"), qsTr("Visit nine positions"), qsTr("Roam anywhere"), qsTr("Custom position"), qsTr("Stick to cat")]
        }
        LFSpin {
            id: customX
            label: qsTr("Custom X (%)")
            hint: qsTr("0 is left; 100 is right.")
            minimum: 0; maximum: 100; step: 5
            visible: positionMode.currentIndex === 13
        }
        LFSpin {
            id: customY
            label: qsTr("Custom Y (%)")
            hint: qsTr("0 is top; 100 is bottom.")
            minimum: 0; maximum: 100; step: 5
            visible: positionMode.currentIndex === 13
        }
        LFSpin {
            id: travel
            label: qsTr("Movement range (%)")
            hint: qsTr("How far moving patterns travel from the centre.")
            minimum: 0; maximum: 100; step: 5
            visible: positionMode.currentIndex >= 9 && positionMode.currentIndex <= 12
        }
        LFSpin {
            id: edgePadding
            label: qsTr("Edge padding (px)")
            hint: qsTr("Leave space between lyrics and widget boundaries.")
            minimum: 0; maximum: 100; step: 2
        }
        LFSpin {
            id: lineWidth
            label: qsTr("Maximum width (%)")
            hint: qsTr("Restrict text width to leave more room for movement.")
            minimum: 15; maximum: 100; step: 5
        }
    }
    LFSection {
        title: qsTr("Line composition")

        LFChoice {
            id: lineAlign
            label: qsTr("Row alignment")
            hint: qsTr("Align short rows within a block of text.")
            model: [qsTr("Centre"), qsTr("Left"), qsTr("Right")]
        }
        LFChoice {
            id: phraseMode
            label: qsTr("Line breaks")
            hint: qsTr("Choose how words are grouped into rows.")
            model: [qsTr("Natural wrapping"), qsTr("Short phrases"), qsTr("Alternating row lengths"), qsTr("One word per row")]
        }
        LFSpin {
            id: wordSpacing
            label: qsTr("Word spacing (%)")
            hint: qsTr("Adjust horizontal space between words.")
            minimum: 0; maximum: 200; step: 5
        }
        LFSpin {
            id: lineGap
            label: qsTr("Line spacing (%)")
            hint: qsTr("Gap between rows, relative to font height.")
            minimum: 0; maximum: 100; step: 5
        }
    }
    LFSection {
        title: qsTr("Creative layout")

        LFSpin {
            id: rowTilt
            label: qsTr("Row rotation (°)")
            hint: qsTr("Maximum angle of an entire phrase.")
            minimum: 0; maximum: 20; step: 1
        }
        LFSpin {
            id: stairStep
            label: qsTr("Diagonal step (%)")
            hint: qsTr("Vertical step between neighbouring words.")
            minimum: 0; maximum: 60; step: 5
        }
        LFSpin {
            id: sidewaysChance
            label: qsTr("Sideways words (%)")
            hint: qsTr("Let little words take a sideways detour. :P")
            minimum: 0; maximum: 100; step: 5
        }
        LFSpin {
            id: sidewaysMaxLetters
            label: qsTr("Maximum short word length")
            hint: qsTr("Rotate only words up to this many letters.")
            minimum: 2; maximum: 5; step: 1
            visible: sidewaysChance.value > 0
        }
    }
}
