import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import "CatBeat.js" as Beat

LFSettingsPage {
    id: config
    property alias cfg_catEnabled: catEnabled.checked
    property alias cfg_catStyle: catStyle.currentIndex
    property alias cfg_catSize: catSize.value
    property alias cfg_catOpacity: catOpacity.value
    property alias cfg_catHideOnPause: catHideOnPause.checked
    property alias cfg_catX: catX.value
    property alias cfg_catY: catY.value
    property alias cfg_catWrapText: catWrapText.checked
    property alias cfg_catWrapPadding: catWrapPadding.value
    property alias cfg_catAutoBeat: catAutoBeat.checked
    property alias cfg_catBpm: catBpm.value
    property alias cfg_catOffset: catOffset.value
    property var taps: []
    LFSection {
        title: qsTr("Companion")

        LFToggle {
            id: catEnabled
            label: qsTr("Show cat")
            hint: qsTr("A tiny dancing friend for your lyrics! :3")
        }
        LFChoice {
            id: catStyle
            label: qsTr("Sprite style")
            hint: qsTr("Choose between pixel art and high-resolution sprites.")
            model: [qsTr("Pixel art"), qsTr("High resolution")]
            visible: catEnabled.checked
        }
        LFRow {
            label: qsTr("Sprite preview")
            hint: qsTr("The selected style is highlighted.")
            visible: catEnabled.checked
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: 2
                    delegate: Image {
                        required property int index
                        source: Qt.resolvedUrl("../images/cat/" + (index === 0 ? "pixel-0.png" : "hd-0.png"))
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64
                        fillMode: Image.PreserveAspectFit
                        smooth: index === 1
                        opacity: catStyle.currentIndex === index ? 1 : .45
                    }
                }
            }
        }
        LFSpin {
            id: catSize
            label: qsTr("Size (px)")
            hint: qsTr("Requested sprite width and height.")
            minimum: 24; maximum: 240; step: 4
            visible: catEnabled.checked
        }
        LFSpin {
            id: catOpacity
            label: qsTr("Opacity (%)")
            hint: qsTr("Adjust how visible the cat is.")
            minimum: 10; maximum: 100; step: 5
            visible: catEnabled.checked
        }
        LFToggle {
            id: catHideOnPause
            label: qsTr("Hide when paused")
            hint: qsTr("Hide the sprite if Spotify is paused.")
            visible: catEnabled.checked
        }
    }
    LFSection {
        title: qsTr("Placement")
        visible: catEnabled.checked
        subtitle: qsTr("Controls the sprite independently of lyric placement.")

        LFSpin {
            id: catX
            label: qsTr("Horizontal position (%)")
            hint: qsTr("0 is left; 100 is right.")
            minimum: 0; maximum: 100; step: 5
            visible: catEnabled.checked
        }
        LFSpin {
            id: catY
            label: qsTr("Vertical position (%)")
            hint: qsTr("0 is top; 100 is bottom.")
            minimum: 0; maximum: 100; step: 5
            visible: catEnabled.checked
        }
        LFToggle {
            id: catWrapText
            label: qsTr("Wrap lyrics around cat")
            hint: qsTr("Respect the cat’s personal space :3 Reflow only when lyrics overlap it. Use Stick to cat in Layout to attach text.")
            visible: catEnabled.checked
        }
        LFSpin {
            id: catWrapPadding
            label: qsTr("Text clearance (px)")
            hint: qsTr("Space reserved around the visible sprite in either wrapping mode.")
            minimum: 0; maximum: 50; step: 2
            visible: catEnabled.checked
        }
    }
    LFSection {
        title: qsTr("Tempo")
        subtitle: qsTr("Local audio analysis takes about 8 seconds and never saves audio. BPM-responsive idle and outro modes work even without the cat.")

        LFToggle {
            id: catAutoBeat
            label: qsTr("Automatic cat beat")
            hint: qsTr("Estimate tempo and beat phase from Spotify playback. Requires pactl and parec.")
            visible: catEnabled.checked
        }
        LFSpin {
            id: catBpm
            label: qsTr("Manual / fallback BPM")
            hint: qsTr("Tempo used when automatic analysis is off or uncertain.")
            minimum: 40; maximum: 240; step: 1
        }
        LFRow {
            label: qsTr("Tap tempo")
            hint: qsTr("Tap several beats to set the fallback BPM.")
            QQC2.Button {
                text: qsTr("Tap to beat")
                Layout.fillWidth: true
                onClicked: {
                    config.taps = Beat.tapsAfter(config.taps,Date.now())
                    var tempo = Beat.tempoFor(config.taps)
                    if (tempo > 0) catBpm.value = tempo
                }
            }
        }
        LFSpin {
            id: catOffset
            label: qsTr("Beat offset (ms)")
            hint: qsTr("Fine-tune when the cat bounces relative to the beat.")
            minimum: -1000; maximum: 1000; step: 25
            visible: catEnabled.checked
        }
    }
}
