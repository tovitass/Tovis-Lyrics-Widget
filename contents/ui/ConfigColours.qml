import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_colorMode: colorMode.currentIndex
    property alias cfg_textColor: textColor.text
    property alias cfg_accentColor: accentColor.text
    property alias cfg_palette: palette.text
    property alias cfg_textOpacity: textOpacity.value
    property alias cfg_textEffect: textEffect.currentIndex
    property alias cfg_shadowColor: shadowColor.text

    LFSection {
        title: qsTr("Colour style")

        LFChoice {
            id: colorMode
            label: qsTr("Colour mode")
            hint: qsTr("One colour, a gradient, or a full rainbow! Choose how letters and words are coloured.")
            model: [qsTr("Solid"), qsTr("Emphasized words"), qsTr("Palette by word"), qsTr("Rainbow by word"), qsTr("Two-colour gradient"), qsTr("Palette by line"), qsTr("Rainbow by letter"), qsTr("Alternate two colours")]
        }
        LFColour {
            id: textColor
            label: qsTr("Primary colour")
            hint: qsTr("Base text colour, in #RRGGBB format.")
            fallback: "#FFFFFF"
            visible: [0,1,4,7].indexOf(colorMode.currentIndex) !== -1
        }
        LFColour {
            id: accentColor
            label: qsTr("Accent colour")
            hint: qsTr("Second colour for emphasis, gradients or alternating words.")
            fallback: "#A78BFA"
            visible: [1,4,7].indexOf(colorMode.currentIndex) !== -1
        }
        LFText {
            id: palette
            label: qsTr("Custom palette")
            hint: qsTr("Comma-separated hex colours. Used by both palette modes.")
            placeholderText: "#A78BFA, #F7A8DB, #FACD86"
            visible: colorMode.currentIndex === 2 || colorMode.currentIndex === 5
        }
        LFSpin {
            id: textOpacity
            label: qsTr("Opacity (%)")
            hint: qsTr("Lower values make lyrics more transparent.")
            minimum: 10; maximum: 100; step: 5
        }
    }
    LFSection {
        title: qsTr("Readability")

        LFChoice {
            id: textEffect
            label: qsTr("Text edge")
            hint: qsTr("Add an edge effect to stand out against your wallpaper.")
            model: [qsTr("None"), qsTr("Outline"), qsTr("Raised / shadow"), qsTr("Sunken")]
        }
        LFColour {
            id: shadowColor
            label: qsTr("Edge colour")
            hint: qsTr("Colour of the selected outline or shadow.")
            fallback: "#181818"
            visible: textEffect.currentIndex !== 0
        }
    }
}
